import 'package:drift/drift.dart' as drift;

import '../domain/models.dart';
import 'firebase_service.dart';
import 'local_database.dart';

class SpaceShareRepository {
  SpaceShareRepository({required this.local, required this.remote});

  final LocalDatabase local;
  final FirebaseService remote;

  // load spaces from firestore when online, otherwise fall back to local sqlite cache
  Future<List<Space>> loadSpaces({
    void Function(bool isOffline)? onOfflineChanged,
  }) async {
    try {
      final online = await remote.getSpaces();
      onOfflineChanged?.call(false);
      // clear old cache so archived listings don't stay visible offline
      await local.replaceSpaces(online.map((s) => CachedSpacesCompanion.insert(
        id: s.id,
        ownerId: s.ownerId,
        title: s.title,
        description: s.description,
        category: s.category,
        city: s.city,
        price: s.price,
        capacity: s.capacity,
        imageUrl: drift.Value(s.imageUrl),
        isArchived: drift.Value(s.isArchived),
      )).toList());
      return online;
    } catch (_) {
      onOfflineChanged?.call(true);
      final cached = await local.getCachedSpaces();
      return cached.map((s) => Space(
        id: s.id, ownerId: s.ownerId, title: s.title,
        description: s.description, category: s.category,
        city: s.city, price: s.price, capacity: s.capacity,
        imageUrl: s.imageUrl, isArchived: s.isArchived,
      )).toList();
    }
  }

  Future<void> createSpace(Space space) async {
    await remote.saveSpace(space);
    await local.saveSpaces([CachedSpacesCompanion.insert(
      id: space.id, ownerId: space.ownerId, title: space.title,
      description: space.description, category: space.category,
      city: space.city, price: space.price, capacity: space.capacity,
      imageUrl: drift.Value(space.imageUrl),
    )]);
  }
}
