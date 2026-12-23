import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/space_image.dart';
import '../domain/models.dart';
import '../providers/app_providers.dart';
import 'manage_listing_screen.dart';

class OwnerDashboardScreen extends ConsumerWidget {
  const OwnerDashboardScreen({super.key, required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // watch active listings belonging to this owner
    final ownerSpaces = ref.watch(ownerSpacesProvider(user.id));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Owner dashboard'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(ownerSpacesProvider(user.id)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF12345A),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome, ${user.name}',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 4),
                ref.watch(ownerBookingsProvider(user.id)).when(
                    loading: () => const LinearProgressIndicator(),
                    error: (e, _) => Text(friendlyError(e),
                        style: const TextStyle(color: Colors.white)),
                    data: (bookings) {
                      final count = bookings
                          .where((b) => b.status == BookingStatus.pending)
                          .length;
                      return Text(
                          count == 0
                              ? 'All caught up \u00b7 No pending requests'
                              : '$count pending in Bookings',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 16));
                    }),
                const SizedBox(height: 16),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF00756F),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ManageListingScreen(user: user),
                    ),
                  ),
                  icon: const Icon(Icons.add_home_work),
                  label: const Text('Add a space'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Your listings',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              ownerSpaces.maybeWhen(
                data: (items) => Text(
                  '${items.length} active',
                  style: const TextStyle(color: Color(0xFF64748B)),
                ),
                orElse: () => const SizedBox.shrink(),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ownerSpaces.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text(friendlyError(e)),
            data: (items) {
              if (items.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No active listings yet. Create one above.'),
                  ),
                );
              }
              return Column(
                children: items.map((space) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SpaceImage(
                          source: space.allImages.isNotEmpty
                              ? space.allImages.first
                              : '',
                          width: 64,
                          height: 56,
                        ),
                      ),
                      title: Text(space.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        '${space.city} • PKR ${space.price.toStringAsFixed(0)} / day',
                      ),
                      trailing: const Icon(Icons.edit_outlined),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ManageListingScreen(
                            user: user,
                            existingSpace: space,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
