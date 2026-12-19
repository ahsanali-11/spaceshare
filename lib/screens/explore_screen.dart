import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../core/space_image.dart';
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

    return FlutterMap(
      options: MapOptions(
        initialCenter: LatLng(firstCoords.lat, firstCoords.lng),
        initialZoom: 12,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.ahsan.spaceshare',
        ),
        MarkerLayer(markers: markers),
      ],
    );
  }

  Widget _buildListingCard(Space space) {
    final images = space.allImages;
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
            SpaceImage(
              source: images.isNotEmpty ? images.first : '',
              width: double.infinity,
              height: 170,
              fallbackIconSize: 48,
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          space.title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${space.city} • ${space.category} • Capacity ${space.capacity}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (space.ownerName.isNotEmpty || space.reviewCount > 0) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              if (space.ownerName.isNotEmpty)
                                Flexible(
                                  child: Text(
                                    'Host: ${space.ownerName}',
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ),
                              if (space.ownerName.isNotEmpty &&
                                  space.reviewCount > 0)
                                const Text(' • '),
                              if (space.reviewCount > 0) ...[
                                const Icon(
                                  Icons.star,
                                  size: 14,
                                  color: Colors.amber,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  '${space.averageRating.toStringAsFixed(1)} (${space.reviewCount})',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  Text(
                    'PKR ${space.price.toStringAsFixed(0)}/day',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: const Color(0xFF12345A),
                          fontWeight: FontWeight.bold,
                        ),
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search by title or city...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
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
      floatingActionButton: FloatingActionButton.small(
        onPressed: () => ref.invalidate(spacesProvider),
        child: const Icon(Icons.refresh),
      ),
    );
  }
}
