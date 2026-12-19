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
          Text(
            'Welcome, ${user.name}',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          const Text('Manage your spaces and booking requests.'),
          const SizedBox(height: 20),
          Card(
            child: ListTile(
              leading: const Icon(Icons.add_home_work),
              title: const Text('Create a listing'),
              subtitle: const Text('Add a room or event venue'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ManageListingScreen(user: user),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Your listings',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ownerSpaces.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text('Could not load your listings: $e'),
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
                          width: 48,
                          height: 48,
                        ),
                      ),
                      title: Text(space.title),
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
