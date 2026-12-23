import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spaceshare/data/repository.dart';
import 'package:spaceshare/domain/models.dart';
import 'package:spaceshare/providers/app_providers.dart';
import 'package:spaceshare/screens/bookings_screen.dart';

class _Reviews implements SpaceShareRepository {
  final submitted = <Review>[];

  @override
  Stream<List<Booking>> watchBookings({String? uid, bool owner = false}) =>
      Stream.value([
        Booking(
          id: 'b',
          spaceId: 's',
          spaceTitle: 'Clifton Private Studio Room',
          renterId: 'r',
          renterName: 'Sara',
          ownerId: 'o',
          startDate: DateTime(2026, 12, 24),
          endDate: DateTime(2026, 12, 26),
          totalPrice: 10400,
          status: BookingStatus.completed,
        ),
      ]);

  @override
  Future<void> submitReview(Review review) async => submitted.add(review);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  for (final width in [320, 360, 412]) {
    testWidgets('Rating fits and submits without a comment at width $width',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width.toDouble(), 800);
      addTearDown(tester.view.reset);
      final repo = _Reviews();
      final owner = width == 412;
      final user = AppUser(
          id: owner ? 'o' : 'r',
          name: 'Test',
          email: 'test@example.org',
          role: owner ? UserRole.owner : UserRole.renter);
      await tester.pumpWidget(ProviderScope(
          overrides: [
            repositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(width == 320 ? 1.4 : 1)),
              child: child!,
            ),
            home: BookingsScreen(user: user),
          )));
      await tester.pumpAndSettle();
      Future<void> open() async {
        await tester.tap(find.text('Leave review'));
        await tester.pumpAndSettle();
        expect(find.byType(TextField), findsNothing);
        expect(find.byIcon(Icons.star), findsNWidgets(5));
        expect(tester.takeException(), isNull);
      }

      await open();
      await tester.tap(find.byTooltip('1 star'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.star_border), findsNWidgets(4));
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(repo.submitted, isEmpty);
      await open();
      for (final stars in [2, 5, 4, 3]) {
        await tester.tap(find.byTooltip('$stars stars'));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.star), findsNWidgets(stars));
      }
      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();
      expect(repo.submitted.single.rating, 3);
      expect(repo.submitted.single.comment, isEmpty);
      expect(repo.submitted.single.targetUserId, owner ? 'r' : 'o');
    });
  }
}
