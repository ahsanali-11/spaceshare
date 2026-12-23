import '../core/profile_avatar.dart';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../core/external_launcher.dart';
import '../core/space_image.dart';
import '../core/space_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/app_providers.dart';

import '../domain/booking_logic.dart';
import '../domain/models.dart';
import 'booking_screen.dart';

class SpaceDetailsScreen extends ConsumerWidget {
  const SpaceDetailsScreen({super.key, required this.space});
  final Space space;

  // show full-screen zoomable photo when tapping any listing image
  void _openFullScreenPhoto(BuildContext context, String source) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(12),
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            InteractiveViewer(
              child: Center(
                child: SpaceImage(source: source, fit: BoxFit.contain),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                color: Colors.white,
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderImage(BuildContext context) {
    final images = space.allImages;
    if (images.isEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: const SpaceImage(
          source: '',
          height: 220,
          width: double.infinity,
          fallbackIconSize: 64,
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 260,
        width: double.infinity,
        child: PageView.builder(
          itemCount: images.length,
          itemBuilder: (context, index) => GestureDetector(
            onTap: () => _openFullScreenPhoto(context, images[index]),
            child: Stack(
              fit: StackFit.expand,
              children: [
                SpaceImage(source: images[index], fallbackIconSize: 64),
                if (images.length > 1)
                  Positioned(
                    bottom: 8,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${index + 1} / ${images.length}',
                        style:
                            const TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coords = space.resolvedCoordinates;
    final position = LatLng(coords.lat, coords.lng);

    return Scaffold(
      appBar: AppBar(title: const Text('Space details')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeaderImage(context),
            const SizedBox(height: 16),
            Text(
              space.title,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 16,
                  color: Color(0xFF64748B),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    '${space.city} • ${space.category == 'venue' ? 'Event Venue' : 'Guest Room'} • Capacity ${space.capacity}',
                    style: const TextStyle(color: Color(0xFF475569)),
                  ),
                ),
                if (space.reviewCount > 0) ...[
                  const Icon(Icons.star, size: 18, color: Colors.amber),
                  const SizedBox(width: 4),
                  Text(
                    '${space.averageRating.toStringAsFixed(1)} (${space.reviewCount})',
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
// Fetch the latest host name and trust score.
            FutureBuilder<AppUser?>(
              future: ref.read(repositoryProvider).getUser(space.ownerId),
              builder: (context, snapshot) {
                final owner = snapshot.data;
                final ownerName = owner?.name.isNotEmpty == true
                    ? owner!.name
                    : (space.ownerName.isNotEmpty
                        ? space.ownerName
                        : 'SpaceShare Host');
                final trust = owner?.trustScore;
                return Card(
                  child: ListTile(
                    leading: ProfileAvatar(owner?.profileImageUrl ?? ''),
                    title: Text('Hosted by $ownerName'),
                    subtitle: Text(
                      trust != null
                          ? 'Trust Score: $trust/100'
                          : 'Verified host',
                    ),
                    trailing: const Icon(
                      Icons.verified_user_outlined,
                      color: Color(0xFF159D98),
                    ),
                  ),
                );
              },
            ),
            if (space.address.isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.location_on_outlined, size: 18),
                  const SizedBox(width: 4),
                  Expanded(child: Text(space.address)),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Text('About this space',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(space.description, style: const TextStyle(height: 1.5)),
            if (space.rules.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('House rules',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(space.rules),
            ],
            if (space.contactPhone.isNotEmpty) ...[
              const SizedBox(height: 16),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.chat, color: Colors.green),
                  title: const Text('Contact owner on WhatsApp'),
                  subtitle: Text(space.contactPhone),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: () => ExternalLauncher.openWhatsApp(
                    context,
                    space.contactPhone,
                    message:
                        'Hi, I am interested in your SpaceShare listing "${space.title}".',
                  ),
                ),
              ),
            ],
            // load booked dates from firestore and merge with owner-blocked dates into red ranges
            FutureBuilder<List<String>>(
              future: ref.read(repositoryProvider).getBookedDates(space.id),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Text(friendlyError(snapshot.error!));
                }
                if (!snapshot.hasData) return const LinearProgressIndicator();
                final booked = snapshot.data ?? const <String>[];
                final ranges = BookingLogic.groupDateRanges({
                  ...space.blockedDates,
                  ...booked,
                });
                if (ranges.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    Text(
                      'Booked / Unavailable dates',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: ranges
                          .map(
                            (r) => Chip(
                              backgroundColor: Colors.red.shade50,
                              side: BorderSide(color: Colors.red.shade300),
                              avatar: Icon(
                                Icons.event_busy,
                                size: 16,
                                color: Colors.red.shade800,
                              ),
                              label: Text(
                                r,
                                style: TextStyle(color: Colors.red.shade800),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                Text('Location',
                    style: Theme.of(context).textTheme.titleMedium),
                TextButton.icon(
                  onPressed: () => ExternalLauncher.openGoogleMaps(
                    context,
                    coords.lat,
                    coords.lng,
                  ),
                  icon: const Icon(Icons.directions_outlined, size: 18),
                  label: const Text('Open in Google Maps'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (ref.watch(connectionProvider).valueOrNull != false)
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  height: 220,
                  width: double.infinity,
                  child: SpaceMap(
                    center: position,
                    zoom: 14,
                    markers: [
                      Marker(
                        point: position,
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
            const SizedBox(height: 20),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
        ),
        child: SafeArea(
            top: false,
            child: Consumer(builder: (context, ref, _) {
              final state = ref.watch(savedProvider);
              final saved = state.valueOrNull?.contains(space.id) ?? false;
              final user = ref.watch(currentUserProvider);
              return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('PKR ${space.price.toStringAsFixed(0)} / day',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    if (state.hasError) Text(friendlyError(state.error!)),
                    const SizedBox(height: 8),
                    Row(children: [
                      Expanded(
                          flex: 2,
                          child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 48),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6)),
                              onPressed: user == null || state.isLoading
                                  ? null
                                  : () async {
                                      if (state.hasError) {
                                        ref.invalidate(savedProvider);
                                        return;
                                      }
                                      // Firestore updates this button locally, even when the phone is offline.
                                      try {
                                        await ref
                                            .read(repositoryProvider)
                                            .setSaved(
                                                user.id, space.id, !saved);
                                      } catch (e) {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(SnackBar(
                                                  content:
                                                      Text(friendlyError(e))));
                                        }
                                      }
                                    },
                              child: Text(state.hasError
                                  ? 'Retry'
                                  : saved
                                      ? 'Unsave'
                                      : 'Save'))),
                      const SizedBox(width: 10),
                      Expanded(
                          flex: 3,
                          child: FilledButton(
                              style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6)),
                              onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          BookingScreen(space: space))),
                              child: const Text('Request dates',
                                  textAlign: TextAlign.center))),
                    ])
                  ]);
            })),
      ),
    );
  }
}
