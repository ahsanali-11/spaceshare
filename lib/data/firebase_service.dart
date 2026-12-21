import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

import '../domain/booking_logic.dart';
import '../domain/models.dart';

class FirebaseService {
  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  FirebaseStorage get _storage => FirebaseStorage.instance;

  User? get currentUser => _auth.currentUser;

  Future<UserCredential> signIn(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email, password: password);

  Future<UserCredential> signUp(String email, String password) =>
      _auth.createUserWithEmailAndPassword(email: email, password: password);

  Future<void> signOut() => _auth.signOut();

  Future<void> saveUser(AppUser user) =>
      _db.collection('users').doc(user.id).set(user.toMap());

  Future<AppUser?> getUser(String id) async {
    final doc = await _db.collection('users').doc(id).get();
    if (!doc.exists || doc.data() == null) return null;
    return AppUser.fromMap(doc.data()!, docId: doc.id);
  }

  // upload an image to firebase storage, or fall back to base64 if storage isn't set up
  Future<String> _uploadImage(String path, XFile file) async {
    final bytes = await file.readAsBytes();
    try {
      final ref = _storage.ref(path);
      await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
      return await ref.getDownloadURL();
    } on FirebaseException catch (e) {
      // fallback if firebase storage bucket is not provisioned yet
      if (e.code == 'object-not-found' && bytes.lengthInBytes <= 300 * 1024) {
        return 'data:image/jpeg;base64,${base64Encode(bytes)}';
      }
      rethrow;
    }
  }

  Future<String> uploadProfileImage(String userId, XFile file) {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    return _uploadImage('profiles/$userId/$stamp.jpg', file);
  }

  Future<String> uploadSpaceImage(
    String spaceId,
    XFile file, {
    int index = 0,
  }) {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    return _uploadImage('spaces/$spaceId/${index}_$stamp.jpg', file);
  }

  Future<List<String>> uploadSpaceImages(
    String spaceId,
    List<XFile> files,
  ) async {
    final urls = <String>[];
    for (var i = 0; i < files.length; i++) {
      urls.add(await uploadSpaceImage(spaceId, files[i], index: i));
    }
    return urls;
  }

  Future<void> saveSpace(Space space) =>
      _db.collection('spaces').doc(space.id).set(space.toMap());

  Future<void> archiveSpace(String spaceId) =>
      _db.collection('spaces').doc(spaceId).update({'isArchived': true});

  Future<List<Space>> getSpaces() async {
    final snapshot = await _db
        .collection('spaces')
        .where('isArchived', isEqualTo: false)
        .get();
    return snapshot.docs
        .map((d) => Space.fromMap(d.data(), docId: d.id))
        .toList();
  }

  Future<List<Space>> getOwnerSpaces(String ownerId) async {
    final snapshot = await _db
        .collection('spaces')
        .where('ownerId', isEqualTo: ownerId)
        .where('isArchived', isEqualTo: false)
        .get();
    return snapshot.docs
        .map((d) => Space.fromMap(d.data(), docId: d.id))
        .toList();
  }

  Future<List<String>> getBookedDates(String spaceId) async {
    final snapshot = await _db
        .collection('spaces')
        .doc(spaceId)
        .collection('booked_days')
        .get();
    final dates = snapshot.docs.map((d) => d.id).toList()..sort();
    return dates;
  }

  // save a pending booking request after checking dates aren't already approved/locked
  Future<void> createBookingRequest(Booking booking) async {
    final dateKeys = BookingLogic.datesBetween(booking.startDate, booking.endDate);
    final spaceRef = _db.collection('spaces').doc(booking.spaceId);

    for (final key in dateKeys) {
      final lockSnap = await spaceRef.collection('booked_days').doc(key).get();
      if (lockSnap.exists) {
        throw Exception('Selected dates are already booked ($key).');
      }
    }
    await _db.collection('bookings').doc(booking.id).set(booking.toMap());
  }

  // approve a booking inside a transaction and lock each day to stop double bookings
  Future<void> approveBookingWithLock(Booking booking) async {
    final dateKeys = BookingLogic.datesBetween(booking.startDate, booking.endDate);
    final spaceRef = _db.collection('spaces').doc(booking.spaceId);
    final bookingRef = _db.collection('bookings').doc(booking.id);

    await _db.runTransaction((tx) async {
      for (final key in dateKeys) {
        final lockRef = spaceRef.collection('booked_days').doc(key);
        final lockSnap = await tx.get(lockRef);
        if (lockSnap.exists) {
          throw Exception('Selected dates are already booked by another approved request ($key).');
        }
      }
      for (final key in dateKeys) {
        final lockRef = spaceRef.collection('booked_days').doc(key);
        tx.set(lockRef, {
          'bookingId': booking.id,
          'renterId': booking.renterId,
        });
      }
      tx.update(bookingRef, {'status': BookingStatus.approved.name});
    });
  }

  // free locked dates when a booking is rejected or cancelled
  Future<void> releaseBookingDates(
    String spaceId,
    DateTime start,
    DateTime end,
  ) async {
    final dateKeys = BookingLogic.datesBetween(start, end);
    final spaceRef = _db.collection('spaces').doc(spaceId);
    final batch = _db.batch();
    for (final key in dateKeys) {
      batch.delete(spaceRef.collection('booked_days').doc(key));
    }
    await batch.commit();
  }

  Future<List<Booking>> getBookings(String userId, {required bool owner}) async {
    final field = owner ? 'ownerId' : 'renterId';
    final snapshot = await _db
        .collection('bookings')
        .where(field, isEqualTo: userId)
        .get();
    return snapshot.docs
        .map((d) => Booking.fromMap(d.data(), docId: d.id))
        .toList();
  }

  Future<void> updateBookingStatus(String bookingId, BookingStatus status) =>
      _db.collection('bookings').doc(bookingId).update({'status': status.name});

  // save review and update both the target user's trust score and space rating
  Future<void> submitReview(Review review) async {
    final reviewRef = _db.collection('reviews').doc(review.id);
    final userRef = _db.collection('users').doc(review.targetUserId);
    final spaceRef = _db.collection('spaces').doc(review.spaceId);

    await _db.runTransaction((tx) async {
      final existingReview = await tx.get(reviewRef);
      if (existingReview.exists) {
        throw Exception('You have already reviewed this booking.');
      }
      final userSnap = await tx.get(userRef);
      final spaceSnap = await tx.get(spaceRef);

      final currentScore =
          (userSnap.data()?['trustScore'] as num? ?? 50).toInt();
      final nextScore =
          BookingLogic.calculateTrustScore(currentScore, review.rating);

      tx.set(reviewRef, review.toMap());
      if (userSnap.exists) {
        tx.update(userRef, {'trustScore': nextScore});
      }
      if (spaceSnap.exists) {
        final data = spaceSnap.data()!;
        final oldCount = (data['reviewCount'] as num? ?? 0).toInt();
        final oldAvg = (data['averageRating'] as num? ?? 0).toDouble();
        final newCount = oldCount + 1;
        final newAvg = ((oldAvg * oldCount) + review.rating) / newCount;
        tx.update(spaceRef, {
          'reviewCount': newCount,
          'averageRating': double.parse(newAvg.toStringAsFixed(2)),
        });
      }
    });
  }
}
