import 'dart:async';
import 'package:spaceshare/screens/booking_screen.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spaceshare/data/repository.dart';
import 'package:spaceshare/domain/booking_logic.dart';
import 'package:spaceshare/domain/models.dart';
import 'package:spaceshare/providers/app_providers.dart';
import 'package:spaceshare/screens/explore_screen.dart';

const room = Space(
    id: '1',
    ownerId: 'host',
    title: 'Garden room',
    description: '',
    category: 'room',
    city: 'Islamabad',
    price: 3000,
    capacity: 2,
    blockedDates: ['2027-05-02']);
const renter = AppUser(
    id: 'r', name: 'Renter', email: 'r@example.org', role: UserRole.renter);

class TestRepository implements SpaceShareRepository {
  final changes = StreamController<Set<String>>.broadcast();
  @override
  Stream<Set<String>> watchSaved(String uid) => changes.stream;
  @override
  Future<void> setSaved(String uid, String id, bool saved) async {
    expect(uid, renter.id);
    changes.add(saved ? {id} : {});
  }

  @override
  Future<AppUser?> getUser(String id) async => null;
  @override
  Future<List<String>> getBookedDates(String id) async => [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('permissions and malformed data cannot trigger offline fallback', () {
    expect(isNetworkError(TimeoutException('timeout')), isTrue);
    expect(
        isNetworkError(
            FirebaseException(plugin: 'cloud_firestore', code: 'unavailable')),
        isTrue);
    expect(
        isNetworkError(FirebaseException(
            plugin: 'cloud_firestore', code: 'permission-denied')),
        isFalse);
    expect(isNetworkError(const FormatException()), isFalse);
  });
  test(
      'cancelled requests cannot be approved and confirmed stays cannot be rejected',
      () {
    expect(
        BookingLogic.canChange(BookingStatus.pending, BookingStatus.approved),
        isTrue);
    expect(
        BookingLogic.canChange(BookingStatus.approved, BookingStatus.cancelled),
        isTrue);
    expect(
        BookingLogic.canChange(BookingStatus.cancelled, BookingStatus.approved),
        isFalse);
    expect(
        BookingLogic.canChange(BookingStatus.confirmed, BookingStatus.rejected),
        isFalse);
  });
  test('blocked nights reject a stay but checkout is exclusive', () {
    Booking stay(int end) => Booking(
        id: 'b',
        spaceId: '1',
        spaceTitle: room.title,
        renterId: 'r',
        ownerId: 'host',
        startDate: DateTime(2027, 5, 1),
        endDate: DateTime(2027, 5, end),
        totalPrice: 3000,
        status: BookingStatus.pending);
    expect(
        () => BookingLogic.checkAvailability(room, stay(3)), throwsException);
    expect(
        () => BookingLogic.checkAvailability(room, stay(2)), returnsNormally);
  });
  testWidgets(
      'small phone saves offline, keeps sync silent and removes a saved space',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = TestRepository();
    addTearDown(repo.changes.close);
    await tester.pumpWidget(ProviderScope(overrides: [
      repositoryProvider.overrideWithValue(repo),
      currentUserProvider.overrideWith((ref) => renter),
      connectionProvider.overrideWith((ref) => Stream.value(false)),
      spacesProvider.overrideWith((ref) async => [room]),
    ], child: const MaterialApp(home: ExploreScreen())));
    await tester.pumpAndSettle();
    repo.changes.add(const <String>{});
    await tester.pumpAndSettle();
    expect(find.text('Save'), findsNothing);
    await tester.tap(find.text('Garden room'));
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text('Save')).dy,
        closeTo(tester.getCenter(find.text('Request dates')).dy, 1));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Unsave'), findsOneWidget);
    expect(find.textContaining('Waiting to sync'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.textContaining('Waiting to sync'), findsNothing);
    expect(find.textContaining('Showing cached spaces'), findsOneWidget);
    await tester.tap(find.byTooltip('Saved spaces'));
    await tester.pumpAndSettle();
    expect(find.text('Garden room'), findsOneWidget);
    await tester.tap(find.text('Garden room'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unsave'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.textContaining('No cached listings'), findsOneWidget);
  });

  testWidgets('booking screen fits narrow devices and requires connectivity',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = TestRepository();
    addTearDown(repo.changes.close);
    await tester.pumpWidget(ProviderScope(overrides: [
      repositoryProvider.overrideWithValue(repo),
      connectionProvider.overrideWith((ref) => Stream.value(false)),
    ], child: const MaterialApp(home: BookingScreen(space: room))));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byType(FilledButton), 150,
        scrollable: find.byType(Scrollable).first);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
    expect(find.text('Connect to send request'), findsOneWidget);
  });
}
