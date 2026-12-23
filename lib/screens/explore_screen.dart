import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../core/space_image.dart';
import '../core/space_map.dart';
import '../domain/models.dart';
import '../providers/app_providers.dart';
import 'space_details_screen.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key, this.savedOnly = false});
  final bool savedOnly;

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  bool _showMap = false;
  String _searchQuery = '';
  String _categoryFilter = 'all';

  // Filter the list already on the phone so typing still works offline.
  List<Space> _filterSpaces(List<Space> items) {
    final query = _searchQuery.trim().toLowerCase();
    return items.where((space) {
      if (_categoryFilter != 'all' && space.category != _categoryFilter) {
        return false;
      }
      if (query.isEmpty) return true;
      return space.title.toLowerCase().contains(query) ||
          space.city.toLowerCase().contains(query);
    }).toList();
  }

  // render all matching spaces as clickable price pins on openstreetmap
  Widget _buildMap(List<Space> items) {
    final firstCoords = items.first.resolvedCoordinates;
    final markers = items.map((space) {
      final coords = space.resolvedCoordinates;
      return Marker(
        point: LatLng(coords.lat, coords.lng),
        width: 110,
        height: 60,
        child: GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SpaceDetailsScreen(space: space),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF12345A),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'PKR ${space.price.toStringAsFixed(0)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Icon(Icons.location_pin, color: Colors.red, size: 30),
            ],
          ),
        ),
      );
    }).toList();

    return SpaceMap(
      center: LatLng(firstCoords.lat, firstCoords.lng),
      zoom: 12,
      markers: markers,
    );
  }

  Widget _buildListingCard(Space space, bool isWide) {
    final images = space.allImages;
    final categoryLabel =
        space.category == 'venue' ? 'Event Venue' : 'Guest Room';

    final imageBox = Stack(
      children: [
        SpaceImage(
          source: images.isNotEmpty ? images.first : '',
          width: isWide ? 240 : double.infinity,
          height: isWide ? 180 : 208,
          fallbackIconSize: 48,
        ),
        Positioned(
          top: 10,
          left: 10,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              categoryLabel,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 10,
          right: 10,
          child: _priceTag(space.price),
        ),
      ],
    );

    final detailsBox = Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  space.title,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              if (space.reviewCount > 0) ...[
                const Icon(Icons.star, size: 16, color: Colors.amber),
                const SizedBox(width: 3),
                Text(
                  '${space.averageRating.toStringAsFixed(1)} (${space.reviewCount})',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ],
          ),
          if (isWide && space.description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              space.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: const Color(0xFF475569),
                  ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 15,
                color: Color(0xFF64748B),
              ),
              const SizedBox(width: 4),
              Expanded(
                  child: Text(
                      '${space.city} \u00b7 Up to ${space.capacity} guests',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall)),
            ],
          ),
        ],
      ),
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SpaceDetailsScreen(space: space),
          ),
        ),
        child: isWide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [imageBox, Expanded(child: detailsBox)],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [imageBox, detailsBox],
              ),
      ),
    );
  }

  Widget _priceTag(double price) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFF12345A),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          'PKR ${price.toStringAsFixed(0)} / day',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final spaces = ref.watch(spacesProvider);
    final saved = ref.watch(savedProvider);
    final isOffline = ref.watch(isOfflineModeProvider) ||
        ref.watch(connectionProvider).valueOrNull == false;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.savedOnly ? 'Saved spaces' : 'Explore spaces'),
        actions: [
          if (!widget.savedOnly)
            IconButton(
                tooltip: 'Saved spaces',
                icon: const Icon(Icons.bookmark_border),
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const ExploreScreen(savedOnly: true)))),
          IconButton(
            tooltip: _showMap ? 'Show list' : 'Show map',
            icon: Icon(_showMap ? Icons.list : Icons.map_outlined),
            onPressed:
                isOffline ? null : () => setState(() => _showMap = !_showMap),
          ),
        ],
      ),
      body: Column(
        children: [
          if (isOffline || saved.hasError)
            Material(
                color: const Color(0xFFE3F3F1),
                child: ListTile(
                    dense: true,
                    leading: Icon(
                        saved.hasError ? Icons.sync_problem : Icons.cloud_off),
                    title: Text(saved.hasError
                        ? friendlyError(saved.error!)
                        : 'Offline \u00b7 Showing cached spaces'),
                    trailing: IconButton(
                        tooltip: 'Retry',
                        icon: const Icon(Icons.refresh),
                        onPressed: () {
                          ref.invalidate(spacesProvider);
                          ref.invalidate(savedProvider);
                        }))),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Column(
              children: [
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search by name or city',
                    prefixIcon: Icon(Icons.search),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _searchQuery = v),
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    ChoiceChip(
                      label: const Text('All'),
                      selected: _categoryFilter == 'all',
                      onSelected: (_) =>
                          setState(() => _categoryFilter = 'all'),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Guest rooms'),
                      selected: _categoryFilter == 'room',
                      onSelected: (_) =>
                          setState(() => _categoryFilter = 'room'),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Venues'),
                      selected: _categoryFilter == 'venue',
                      onSelected: (_) =>
                          setState(() => _categoryFilter = 'venue'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: spaces.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(friendlyError(e)),
                TextButton(
                    onPressed: () => ref.invalidate(spacesProvider),
                    child: const Text('Retry'))
              ])),
              data: (allItems) {
                if (widget.savedOnly && saved.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (widget.savedOnly && saved.hasError) {
                  return const Center(child: Text('Saved spaces unavailable.'));
                }
                // Saved spaces uses the same search and category filters as Explore.
                final items = _filterSpaces(widget.savedOnly
                    ? allItems
                        .where((s) => saved.valueOrNull?.contains(s.id) == true)
                        .toList()
                    : allItems);
                if (items.isEmpty) {
                  return Center(
                      child: SingleChildScrollView(
                          padding: const EdgeInsets.all(24),
                          child: Column(children: [
                            Text(
                                _categoryFilter != 'all' ||
                                        _searchQuery.isNotEmpty
                                    ? 'No matches. Try a different city or category.'
                                    : isOffline
                                        ? 'No cached listings here. Reconnect to refresh.'
                                        : widget.savedOnly
                                            ? 'Open a space and tap Save to see it here.'
                                            : 'No spaces available yet.',
                                textAlign: TextAlign.center),
                            TextButton(
                                onPressed: () => ref.invalidate(spacesProvider),
                                child: const Text('Refresh'))
                          ])));
                }
                if (_showMap && !isOffline) return _buildMap(items);
                return RefreshIndicator(
                    onRefresh: () async {
                      await ref
                          .refresh(spacesProvider.future)
                          .catchError((_) => <Space>[]);
                    },
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      itemCount: items.length,
                      itemBuilder: (context, index) => LayoutBuilder(
                          builder: (_, limits) => _buildListingCard(
                              items[index], limits.maxWidth >= 640)),
                    ));
              },
            ),
          ),
        ],
      ),
    );
  }
}
