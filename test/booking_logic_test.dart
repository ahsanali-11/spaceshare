import 'package:flutter_test/flutter_test.dart';
import 'package:spaceshare/domain/booking_logic.dart';
import 'package:spaceshare/domain/models.dart';

void main() {
  const sampleSpace = Space(
    id: 'space-1',
    ownerId: 'owner-1',
    title: 'Guest Room',
    description: 'Cozy room',
    category: 'room',
    city: 'Islamabad',
    price: 3000,
    capacity: 2,
  );

  group('BookingLogic', () {
    test('overlaps detects intersecting ranges and ignores adjacent ranges', () {
      final aStart = DateTime(2026, 12, 10);
      final aEnd = DateTime(2026, 12, 12);

      expect(
        BookingLogic.overlaps(
          aStart,
          aEnd,
          DateTime(2026, 12, 11),
          DateTime(2026, 12, 14),
        ),
        isTrue,
      );

      expect(
        BookingLogic.overlaps(
          aStart,
          aEnd,
          DateTime(2026, 12, 12),
          DateTime(2026, 12, 14),
        ),
        isFalse,
      );
    });

    test('calculateTotal multiplies price by whole days with 1-day minimum', () {
      expect(
        BookingLogic.calculateTotal(
          sampleSpace,
          DateTime(2026, 12, 10, 18, 30),
          DateTime(2026, 12, 12, 0, 0),
        ),
        6000,
      );

      expect(
        BookingLogic.calculateTotal(
          sampleSpace,
          DateTime(2026, 12, 10),
          DateTime(2026, 12, 10),
        ),
        3000,
      );
    });

    test('datesBetween returns formatted YYYY-MM-DD lock keys', () {
      final keys = BookingLogic.datesBetween(
        DateTime(2026, 12, 10),
        DateTime(2026, 12, 13),
      );
      expect(keys, ['2026-12-10', '2026-12-11', '2026-12-12']);
    });

    test('groupDateRanges merges consecutive dates and keeps single days', () {
      final ranges = BookingLogic.groupDateRanges([
        '2026-12-10',
        '2026-12-11',
        '2026-12-12',
        '2026-12-15',
      ]);
      expect(ranges, ['2026-12-10 → 2026-12-12', '2026-12-15']);
    });

    test('canReview is true for confirmed and completed bookings', () {
      expect(BookingLogic.canReview(BookingStatus.completed), isTrue);
      expect(BookingLogic.canReview(BookingStatus.confirmed), isTrue);
      expect(BookingLogic.canReview(BookingStatus.pending), isFalse);
    });

    test('calculateTrustScore clamps within 0..100', () {
      expect(BookingLogic.calculateTrustScore(50, 5), 58);
      expect(BookingLogic.calculateTrustScore(50, 1), 42);
      expect(BookingLogic.calculateTrustScore(96, 5), 100);
      expect(BookingLogic.calculateTrustScore(3, 1), 0);
    });
  });
}
