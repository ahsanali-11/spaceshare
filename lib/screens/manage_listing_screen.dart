import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:uuid/uuid.dart';

import '../core/external_launcher.dart';
import '../core/space_image.dart';
import '../core/space_map.dart';

import '../domain/booking_logic.dart';
import '../domain/models.dart';
import '../providers/app_providers.dart';

class ManageListingScreen extends ConsumerStatefulWidget {
  const ManageListingScreen({
    super.key,
    required this.user,
    this.existingSpace,
  });

  final AppUser user;
  final Space? existingSpace;

  @override
  ConsumerState<ManageListingScreen> createState() =>
      _ManageListingScreenState();
}

class _ManageListingScreenState extends ConsumerState<ManageListingScreen> {
  late final TextEditingController title;
  late final TextEditingController description;
  late final TextEditingController city;
  late final TextEditingController price;
  late final TextEditingController capacity;
  late final TextEditingController rules;
  late final TextEditingController address;
  late final TextEditingController contactPhone;
  late String category;
  late List<String> _blockedDates;
  late LatLng _selectedLocation;

  late List<String> _existingImageUrls;
  final List<({XFile file, Uint8List bytes})> _newImages = [];
  bool saving = false;
  bool locating = false;
  final MapController _mapController = MapController();

  bool get _isEditing => widget.existingSpace != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingSpace;
    title = TextEditingController(text: existing?.title ?? '');
    description = TextEditingController(text: existing?.description ?? '');
    city = TextEditingController(text: existing?.city ?? 'Islamabad');
    price = TextEditingController(
      text: existing != null ? existing.price.toStringAsFixed(0) : '',
    );
    capacity = TextEditingController(
      text: existing != null ? existing.capacity.toString() : '2',
    );
    rules = TextEditingController(text: existing?.rules ?? '');
    address = TextEditingController(text: existing?.address ?? '');
    contactPhone = TextEditingController(text: existing?.contactPhone ?? '');
    category = existing?.category ?? 'room';
    _blockedDates = List<String>.from(existing?.blockedDates ?? const []);
    _existingImageUrls = List<String>.from(existing?.allImages ?? const []);
    final coords = existing?.resolvedCoordinates;
    _selectedLocation = coords != null
        ? LatLng(coords.lat, coords.lng)
        : const LatLng(33.6844, 73.0479);
  }

  Future<void> _pickImages() async {
    final picked = await ImagePicker().pickMultiImage(
      maxWidth: 800,
      imageQuality: 65,
    );
    if (picked.isEmpty) return;
    // Keep the bytes for the preview and the original file for upload when the owner taps Save.
    final loaded = <({XFile file, Uint8List bytes})>[];
    for (final item in picked) {
      loaded.add((file: item, bytes: await item.readAsBytes()));
    }
    if (!mounted) return;
    setState(() => _newImages.addAll(loaded));
  }

  Future<void> _addBlockedDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null || !mounted) return;
    final key = BookingLogic.formatDateKey(picked);
    if (!_blockedDates.contains(key)) {
      setState(() => _blockedDates.add(key));
    }
  }

  Future<void> _useCurrentLocation() async {
    setState(() => locating = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Location services are disabled.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Location permission denied.');
      }
      final pos = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      final next = LatLng(pos.latitude, pos.longitude);
      setState(() => _selectedLocation = next);
      _mapController.move(next, 15);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  // validate all required listing fields, upload photos, and save to firestore
  Future<void> save() async {
    final parsedPrice = double.tryParse(price.text.trim());
    final parsedCapacity = int.tryParse(capacity.text.trim());
    final normalizedPhone =
        ExternalLauncher.normalizePhoneForWhatsApp(contactPhone.text.trim());

    String? error;
    if (_existingImageUrls.isEmpty && _newImages.isEmpty) {
      error = 'Please add at least one photo of your space.';
    } else if (title.text.trim().isEmpty) {
      error = 'Please enter a listing title.';
    } else if (description.text.trim().isEmpty) {
      error = 'Please enter a description.';
    } else if (city.text.trim().isEmpty) {
      error = 'Please enter a city.';
    } else if (address.text.trim().isEmpty) {
      error = 'Please enter the street address.';
    } else if (normalizedPhone.length < 10) {
      error =
          'Please enter a valid contact / WhatsApp number (at least 10 digits).';
    } else if (parsedPrice == null || parsedPrice <= 0) {
      error = 'Please enter a valid price per day (PKR).';
    } else if (parsedCapacity == null || parsedCapacity < 1) {
      error = 'Please enter a capacity of at least 1.';
    }

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
      return;
    }

    final validPrice = parsedPrice!;
    final validCapacity = parsedCapacity!;

    setState(() => saving = true);
    try {
      final service = ref.read(repositoryProvider);
      // Reuse the listing ID when editing so we update the same space instead of creating a duplicate.
      final spaceId = widget.existingSpace?.id ?? const Uuid().v4();
      final uploadedUrls = _newImages.isEmpty
          ? const <String>[]
          : await service.uploadSpaceImages(
              spaceId,
              _newImages.map((e) => e.file).toList(),
            );
      // Keep the photos the owner left in place and add the new ones.
      final allImageUrls = [..._existingImageUrls, ...uploadedUrls];

      final space = Space(
        id: spaceId,
        ownerId: widget.user.id,
        title: title.text.trim(),
        description: description.text.trim(),
        category: category,
        city: city.text.trim(),
        price: validPrice,
        capacity: validCapacity,
        imageUrl: allImageUrls.isNotEmpty ? allImageUrls.first : '',
        imageUrls: allImageUrls,
        latitude: _selectedLocation.latitude,
        longitude: _selectedLocation.longitude,
        rules: rules.text.trim(),
        blockedDates: _blockedDates,
        address: address.text.trim(),
        contactPhone: contactPhone.text.trim(),
        ownerName: widget.user.name,
        averageRating: widget.existingSpace?.averageRating ?? 0,
        reviewCount: widget.existingSpace?.reviewCount ?? 0,
      );
      await service.saveSpace(space);
      ref.invalidate(spacesProvider);
      ref.invalidate(ownerSpacesProvider(widget.user.id));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditing ? 'Listing updated.' : 'Listing saved.'),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Could not save listing: ${friendlyError(e)}')),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _archive() async {
    final existing = widget.existingSpace;
    if (existing == null) return;
    setState(() => saving = true);
    try {
      await ref.read(repositoryProvider).setArchived(existing.id, true);
      ref.invalidate(spacesProvider);
      ref.invalidate(ownerSpacesProvider(widget.user.id));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Listing archived.')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Could not archive listing: ${friendlyError(e)}')),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  void dispose() {
    title.dispose();
    description.dispose();
    city.dispose();
    price.dispose();
    capacity.dispose();
    rules.dispose();
    address.dispose();
    contactPhone.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Widget _buildImagePreview() {
    final total = _existingImageUrls.length + _newImages.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (total > 0)
          SizedBox(
            height: 120,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: total,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final isExisting = index < _existingImageUrls.length;
                return Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: isExisting
                          ? SpaceImage(
                              source: _existingImageUrls[index],
                              width: 120,
                              height: 120,
                            )
                          : Image.memory(
                              _newImages[index - _existingImageUrls.length]
                                  .bytes,
                              width: 120,
                              height: 120,
                              fit: BoxFit.cover,
                            ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: CircleAvatar(
                        radius: 12,
                        backgroundColor: Colors.black54,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          iconSize: 14,
                          color: Colors.white,
                          icon: const Icon(Icons.close),
                          onPressed: saving
                              ? null
                              : () => setState(() {
                                    if (isExisting) {
                                      _existingImageUrls.removeAt(index);
                                    } else {
                                      _newImages.removeAt(
                                        index - _existingImageUrls.length,
                                      );
                                    }
                                  }),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        if (total > 0) const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: saving ? null : _pickImages,
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: Text(
            total == 0 ? 'Add listing photos' : 'Add more photos ($total)',
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit space' : 'Add a space'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildImagePreview(),
          const SizedBox(height: 14),
          TextField(
            controller: title,
            decoration: const InputDecoration(
              labelText: 'Listing title',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: category,
            decoration: const InputDecoration(
              labelText: 'Category',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'room', child: Text('Guest room')),
              DropdownMenuItem(value: 'venue', child: Text('Event venue')),
            ],
            onChanged: (v) => setState(() => category = v ?? 'room'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: description,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Description',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: rules,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'House rules (optional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: city,
            decoration: const InputDecoration(
              labelText: 'City',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: address,
            decoration: const InputDecoration(
              labelText: 'Street address *',
              hintText: 'e.g. House 12, Street 4, Sector F-8/3',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: contactPhone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Contact / WhatsApp number *',
              hintText: 'e.g. 03001234567',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: price,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Price per day (PKR) *',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: capacity,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Capacity',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(
                'Blocked dates',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              TextButton.icon(
                onPressed: _addBlockedDate,
                icon: const Icon(Icons.event_busy, size: 18),
                label: const Text('Block date'),
              ),
            ],
          ),
          if (_blockedDates.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: _blockedDates
                  .map(
                    (d) => Chip(
                      label: Text(d),
                      onDeleted: () => setState(() => _blockedDates.remove(d)),
                    ),
                  )
                  .toList(),
            ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(
                'Pin location on map',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              TextButton.icon(
                onPressed: locating ? null : _useCurrentLocation,
                icon: const Icon(Icons.my_location, size: 18),
                label: Text(locating ? 'Locating...' : 'Use current'),
              ),
            ],
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 220,
              child: SpaceMap(
                controller: _mapController,
                center: _selectedLocation,
                onTap: (pos) => setState(() => _selectedLocation = pos),
                markers: [
                  Marker(
                    point: _selectedLocation,
                    width: 40,
                    height: 40,
                    child: const Icon(
                      Icons.location_pin,
                      color: Colors.red,
                      size: 40,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Lat: ${_selectedLocation.latitude.toStringAsFixed(5)}, '
            'Lng: ${_selectedLocation.longitude.toStringAsFixed(5)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: saving ? null : save,
            child: Text(
              saving
                  ? 'Saving...'
                  : (_isEditing ? 'Update listing' : 'Save listing'),
            ),
          ),
          if (_isEditing) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: saving ? null : _archive,
              icon: const Icon(Icons.archive_outlined),
              label: const Text('Archive listing'),
            ),
          ],
        ],
      ),
    );
  }
}
