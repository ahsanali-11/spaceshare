import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/firebase_service.dart';
import '../data/local_database.dart';
import '../data/repository.dart';
import '../domain/models.dart';

final databaseProvider = Provider<LocalDatabase>((ref) =>
    throw UnimplementedError('Database not initialized'));

final repositoryProvider = Provider<SpaceShareRepository>((ref) =>
    throw UnimplementedError('Repository not initialized'));

final currentUserProvider = StateProvider<AppUser?>((ref) => null);

final isOfflineModeProvider = StateProvider<bool>((ref) => false);

final spacesProvider = FutureProvider<List<Space>>((ref) async {
  return ref.watch(repositoryProvider).loadSpaces(
    onOfflineChanged: (offline) {
      ref.read(isOfflineModeProvider.notifier).state = offline;
    },
  );
});

final ownerSpacesProvider =
    FutureProvider.family<List<Space>, String>((ref, ownerId) async {
  return FirebaseService().getOwnerSpaces(ownerId);
});
