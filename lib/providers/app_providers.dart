import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/firebase_service.dart';
import '../data/local_database.dart';
import '../data/repository.dart';
import '../domain/models.dart';

// overridden at startup in main.dart with the initialized sqlite and repo instances
final databaseProvider = Provider<LocalDatabase>((ref) =>
    throw UnimplementedError('Database not initialized'));

final repositoryProvider = Provider<SpaceShareRepository>((ref) =>
    throw UnimplementedError('Repository not initialized'));

// holds the currently signed-in user profile and offline flag
final currentUserProvider = StateProvider<AppUser?>((ref) => null);

final isOfflineModeProvider = StateProvider<bool>((ref) => false);

// loads all active spaces (online first, sqlite fallback when offline)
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
