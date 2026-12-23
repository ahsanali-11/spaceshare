import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:image_picker/image_picker.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/drift.dart' as drift;

import '../domain/models.dart';
import 'firebase_service.dart';
import 'local_database.dart';

// Screens ask the repository for data. It decides when to use Firebase or the local cache.
class SpaceShareRepository {
  SpaceShareRepository({required this.local, required this.remote});

  final LocalDatabase local;
  final FirebaseService remote;

  // Try the server first so renters see the latest listings whenever possible.
  Future<List<Space>> loadSpaces({
    void Function(bool isOffline)? onOfflineChanged,
  }) async {
    try {
      if ((await Connectivity().checkConnectivity())
          .contains(ConnectivityResult.none)) {
        throw TimeoutException('Offline');
      }
      final online =
          await remote.getSpaces().timeout(const Duration(seconds: 8));
      onOfflineChanged?.call(false);
      // Replacing the list removes any spaces that owners have since archived.
      await local.replaceSpaces(online
          .map((s) => CachedSpacesCompanion.insert(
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
              ))
          .toList());
      return online;
    } catch (error) {
      if (!isNetworkError(error)) rethrow;
      onOfflineChanged?.call(true);
      final cached = await local.getCachedSpaces();
      return cached
          .map((s) => Space(
                id: s.id,
                ownerId: s.ownerId,
                title: s.title,
                description: s.description,
                category: s.category,
                city: s.city,
                price: s.price,
                capacity: s.capacity,
                imageUrl: s.imageUrl,
                isArchived: s.isArchived,
              ))
          .toList();
    }
  }

  Stream<List<Space>> watchListings() => remote.watchListings();
  Stream<List<AppUser>> watchUsers() => remote.watchUsers();
  Stream<List<Booking>> watchBookings({String? uid, bool owner = false}) =>
      remote.watchBookings(uid: uid, owner: owner);
  Stream<Set<String>> watchSaved(String uid) => remote.watchSaved(uid);
  Future<void> setSaved(String uid, String id, bool saved) =>
      remote.setSaved(uid, id, saved);
  Future<void> changeStatus(Booking booking, BookingStatus next) =>
      remote.changeStatus(booking, next);
  Future<void> createBookingRequest(Booking booking) =>
      remote.createBookingRequest(booking);
  Future<void> submitReview(Review review) => remote.submitReview(review);
  Future<List<String>> getBookedDates(String id) => remote.getBookedDates(id);
  Future<List<Space>> getOwnerSpaces(String id) => remote.getOwnerSpaces(id);
  Future<void> setArchived(String id, bool value) =>
      remote.setArchived(id, value);
  Future<void> saveSpace(Space space) => remote.saveSpace(space);
  Future<String> uploadProfileImage(String uid, XFile image) =>
      remote.uploadProfileImage(uid, image);
  Future<List<String>> uploadSpaceImages(String id, List<XFile> files) =>
      remote.uploadSpaceImages(id, files);
  Future<AppUser?> getUser(String id) => remote.getUser(id);
  Future<void> saveUser(AppUser user) => remote.saveUser(user);
  Future<void> signOut() => remote.signOut();
  Future<AppUser?> cachedProfile() => remote.cachedProfile();
  Future<({String uid, String? displayName})> authenticate(
      String email, String password, bool creating) async {
    final credential = creating
        ? await remote.signUp(email, password)
        : await remote.signIn(email, password);
    final user = credential.user;
    if (user == null) throw Exception('Sign in again.');
    return (uid: user.uid, displayName: user.displayName);
  }
}

// Only connection failures and timeouts should switch us to cached listings.
bool isNetworkError(Object e) =>
    e is TimeoutException ||
    e is FirebaseException &&
        const {'unavailable', 'deadline-exceeded', 'network-request-failed'}
            .contains(e.code);

// Keep error messages consistent across screens, including sign-in and booking.
String friendlyError(Object e) {
  if (isNetworkError(e)) {
    return 'Cannot reach the server. Check your connection and try again.';
  }
  if (e is FirebaseException) {
    if (e.code == 'permission-denied') {
      return 'Access denied. Check your account permissions.';
    }
    return e.message ?? 'Could not complete this action. Try again.';
  }
  return e is Exception && e.toString().startsWith('Exception: ')
      ? e.toString().substring(11)
      : 'Something went wrong. Please try again.';
}
