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

  Future<void> saveUser(AppUser user) => _db
      .collection('users')
      .doc(user.id)
      .set(user.toMap(), SetOptions(merge: true));

  Future<AppUser?> cachedProfile() async {
    final user = currentUser;
    if (user == null) return null;
    try {
      final snapshot = await _db
          .collection('users')
          .doc(user.uid)
          .get(const GetOptions(source: Source.cache));
      final data = snapshot.data();
      if (data == null) return null;
      final profile = AppUser.fromMap(data, docId: user.uid);
      return profile.id == user.uid && profile.role == UserRole.renter
          ? profile
          : null;
    } on FirebaseException {
      return null;
    }
  }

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

  Future<String> uploadProfileImage(String uid, XFile image) async {
    final url = await _uploadImage(
        'profiles/$uid/${DateTime.now().microsecondsSinceEpoch}.jpg', image);
    await _db.collection('users').doc(uid).update({'profileImageUrl': url});
    return url;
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

  Future<List<Space>> getSpaces() async {
    final snapshot = await _db
        .collection('spaces')
        .where('isArchived', isEqualTo: false)
        .get(const GetOptions(source: Source.server));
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

  // A pending request checks availability but only approval reserves days.
  Future<void> createBookingRequest(Booking booking) =>
      _changeBooking(booking, null);

  Future<void> changeStatus(Booking booking, BookingStatus next) =>
      _changeBooking(booking, next);

  Future<void> _changeBooking(Booking input, BookingStatus? next) async {
    final ref = _db.collection('bookings').doc(input.id);
    await _db.runTransaction((tx) async {
      var booking = input;
      if (next != null) {
        final data = (await tx.get(ref)).data();
        if (data == null) throw Exception('This request no longer exists.');
        booking = Booking.fromMap(data, docId: ref.id);
        if (booking.status != input.status ||
            !BookingLogic.canChange(booking.status, next)) {
          throw Exception('Booking status changed. Check the latest status.');
        }
      }
      final spaceRef = _db.collection('spaces').doc(booking.spaceId);
      final reserve = next == BookingStatus.approved;
      final release = next == BookingStatus.cancelled &&
          booking.status == BookingStatus.approved;
      // The host may have blocked a date since the renter opened the listing.
      if (next == null || reserve) {
        final data = (await tx.get(spaceRef)).data();
        if (data == null) throw Exception('Listing unavailable.');
        final space = Space.fromMap(data, docId: spaceRef.id);
        BookingLogic.checkAvailability(space, booking);
        if (next == null &&
            BookingLogic.calculateTotal(
                    space, booking.startDate, booking.endDate) !=
                booking.totalPrice) {
          throw Exception('Price changed. Refresh the listing before booking.');
        }
      }
      if (next == null || reserve || release) {
        // Each reserved day has its own document. Overlapping requests compete for the same days.
        final locks =
            BookingLogic.datesBetween(booking.startDate, booking.endDate)
                .map((day) => spaceRef.collection('booked_days').doc(day))
                .toList();
        // Firestore transactions require all reads before any writes.
        for (final lock in locks) {
          final snap = await tx.get(lock);
          if (release) {
            // Only release a day if this booking owns it.
            if (snap.data()?['bookingId'] != ref.id) {
              throw Exception('Reservation dates changed. Contact the owner.');
            }
          } else if (snap.exists) {
            throw Exception(
                'Already booked on ${lock.id}. Choose different dates.');
          }
        }
        for (final lock in locks) {
          if (reserve) {
            tx.set(lock, {'bookingId': ref.id, 'renterId': booking.renterId});
          }
          if (release) tx.delete(lock);
        }
      }
      if (next == null) {
        tx.set(ref, booking.toMap());
      } else {
        tx.update(ref, {'status': next.name});
      }
    });
  }

  // Keep a false value when a space is unsaved so we can track the removal while offline.
  CollectionReference<Map<String, dynamic>> _saved(String uid) =>
      _db.collection('users').doc(uid).collection('savedSpaces');

  Future<void> setSaved(String uid, String id, bool saved) =>
      _saved(uid).doc(id).set({'saved': saved});

  // Firestore updates the local list immediately and syncs changes in the background.
  Stream<Set<String>> watchSaved(String uid) => _saved(uid).snapshots().map(
        (snap) => snap.docs
            .where((doc) => doc.data()['saved'] == true)
            .map((doc) => doc.id)
            .toSet(),
      );

  Stream<List<Booking>> watchBookings({String? uid, bool owner = false}) {
    Query<Map<String, dynamic>> query = _db.collection('bookings');
    // Renters see their own requests. Owners see requests for their spaces. Admins request the full list.
    if (uid != null) {
      query = query.where(owner ? 'ownerId' : 'renterId', isEqualTo: uid);
    }
    return query.snapshots().map((s) =>
        s.docs.map((d) => Booking.fromMap(d.data(), docId: d.id)).toList());
  }

  Stream<List<Space>> watchListings() =>
      _db.collection('spaces').snapshots().map((s) =>
          s.docs.map((d) => Space.fromMap(d.data(), docId: d.id)).toList());
  Stream<List<AppUser>> watchUsers() =>
      _db.collection('users').snapshots().map((s) =>
          s.docs.map((d) => AppUser.fromMap(d.data(), docId: d.id)).toList());
  Future<void> setArchived(String id, bool value) =>
      _db.collection('spaces').doc(id).update({'isArchived': value});

  // Save the review and scores together so a failed write cannot leave them out of step.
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
        // Use the previous average and count so we do not have to read every review.
        final newAvg = ((oldAvg * oldCount) + review.rating) / newCount;
        tx.update(spaceRef, {
          'reviewCount': newCount,
          'averageRating': double.parse(newAvg.toStringAsFixed(2)),
        });
      }
    });
  }
}
