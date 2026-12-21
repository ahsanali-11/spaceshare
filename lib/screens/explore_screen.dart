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
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  bool _showMap = false;
  String _searchQuery = '';
  String _categoryFilter = 'all';

  // filter loaded spaces by selected category and search query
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

  Widget _buildListingCard(Space space) {
    final images = space.allImages;
    final categoryLabel = space.category == 'venue' ? 'Event Venue' : 'Guest Room';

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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                SpaceImage(
                  source: images.isNotEmpty ? images.first : '',
                  width: double.infinity,
                  height: 180,
                  fallbackIconSize: 48,
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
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
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF12345A),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'PKR ${space.price.toStringAsFixed(0)} / day',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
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
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 15,
                        color: Color(0xFF64748B),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${space.city} • Capacity ${space.capacity}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: const Color(0xFF475569),
                            ),
                      ),
                      if (space.ownerName.isNotEmpty) ...[
                        const Spacer(),
                        Text(
                          'Host: ${space.ownerName}',
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: const Color(0xFF159D98),
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spaces = ref.watch(spacesProvider);
    final isOffline = ref.watch(isOfflineModeProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore spaces'),
        actions: [
          IconButton(
            tooltip: 'Refresh listings',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(spacesProvider),
          ),
          IconButton(
            tooltip: _showMap ? 'Show list' : 'Show map',
            icon: Icon(_showMap ? Icons.list : Icons.map_outlined),
            onPressed: () => setState(() => _showMap = !_showMap),
          ),
        ],
      ),
      body: Column(
        children: [
          if (isOffline)
            MaterialBanner(
              content: const Text('Offline mode — showing saved listings'),
              leading: const Icon(Icons.cloud_off),
              actions: [
                TextButton(
                  onPressed: () => ref.invalidate(spacesProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Column(
              children: [
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search by title or city...',
                    prefixIcon: Icon(Icons.search),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _searchQuery = v),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    ChoiceChip(
                      label: const Text('All'),
                      selected: _categoryFilter == 'all',
                      onSelected: (_) => setState(() => _categoryFilter = 'all'),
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
              error: (e, _) => Center(child: Text('Could not load spaces: $e')),
              data: (allItems) {
                final items = _filterSpaces(allItems);
                if (items.isEmpty) {
                  return Center(
                    child: Text(
                      allItems.isEmpty
                          ? 'No spaces yet. Owners can add the first listing.'
                          : 'No spaces match your search/filter.',
                    ),
                  );
                }
                if (_showMap) return _buildMap(items);
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  itemBuilder: (context, index) => _buildListingCard(items[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
