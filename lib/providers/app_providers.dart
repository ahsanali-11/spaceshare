import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
export '../data/repository.dart' show friendlyError;
import '../data/local_database.dart';
import '../data/repository.dart';
import '../domain/models.dart';

// main.dart supplies these objects once. Tests can supply their own versions.
final databaseProvider = Provider<LocalDatabase>(
    (ref) => throw UnimplementedError('Database not initialized'));

final repositoryProvider = Provider<SpaceShareRepository>(
    (ref) => throw UnimplementedError('Repository not initialized'));

// Screens watching this profile rebuild when the user changes their photo or signs out.
final currentUserProvider = StateProvider<AppUser?>((ref) => null);

final isOfflineModeProvider = StateProvider<bool>((ref) => false);

// Explore watches this list to show a spinner, matching spaces or a retry button.
final spacesProvider = FutureProvider<List<Space>>((ref) async {
  // Reload the listings when connectivity changes, even if the user stays on Explore.
  ref.watch(connectionProvider);
  // An older request may finish after a refresh. Ignore its offline flag in that case.
  var active = true;
  ref.onDispose(() => active = false);
  return ref.watch(repositoryProvider).loadSpaces(
    onOfflineChanged: (offline) {
      if (active) ref.read(isOfflineModeProvider.notifier).state = offline;
    },
  );
});

// Riverpod keeps a separate result for each owner ID.
final ownerSpacesProvider =
    FutureProvider.family<List<Space>, String>((ref, ownerId) async {
  return ref.watch(repositoryProvider).getOwnerSpaces(ownerId);
});

// Wi-Fi can be connected even when the server is unreachable. We also check the request.
final connectionProvider = StreamProvider<bool>((ref) async* {
  final connectivity = Connectivity();
  yield !(await connectivity.checkConnectivity())
      .contains(ConnectivityResult.none);
  yield* connectivity.onConnectivityChanged
      .map((list) => !list.contains(ConnectivityResult.none))
      .distinct();
});

// Watch the current account only. Riverpod stops listening when the last screen leaves.
final savedProvider = StreamProvider.autoDispose<Set<String>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const <String>{});
  return ref.watch(repositoryProvider).watchSaved(user.id);
});

final ownerBookingsProvider = StreamProvider.autoDispose
    .family<List<Booking>, String>((ref, id) =>
        ref.watch(repositoryProvider).watchBookings(uid: id, owner: true));
