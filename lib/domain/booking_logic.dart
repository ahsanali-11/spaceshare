import 'models.dart';

// We can test these rules with sample bookings without starting Flutter or Firebase.
class BookingLogic {
  // An owner can approve a pending request, but cannot reopen a cancelled one.
  static bool canChange(BookingStatus from, BookingStatus to) => switch (from) {
        BookingStatus.pending => [
            BookingStatus.approved,
            BookingStatus.rejected,
            BookingStatus.cancelled
          ].contains(to),
        BookingStatus.approved =>
          [BookingStatus.confirmed, BookingStatus.cancelled].contains(to),
        BookingStatus.confirmed => to == BookingStatus.completed,
        _ => false,
      };

  // Check the listing here. Firestore checks for clashes with other bookings.
  static void checkAvailability(Space space, Booking booking) {
    if (space.isArchived || space.ownerId != booking.ownerId) {
      throw Exception('This listing is no longer available.');
    }
    if (!booking.endDate.isAfter(booking.startDate)) {
      throw Exception('Choose a later checkout date.');
    }
    if (datesBetween(booking.startDate, booking.endDate)
        .any(space.blockedDates.contains)) {
      throw Exception('These dates are blocked by the host.');
    }
  }

  // One guest can arrive on the same day another leaves.
  static bool overlaps(
    DateTime aStart,
    DateTime aEnd,
    DateTime bStart,
    DateTime bEnd,
  ) {
    return aStart.isBefore(bEnd) && bStart.isBefore(aEnd);
  }

  // We charge by calendar day, with a minimum charge of one day.
  static double calculateTotal(Space space, DateTime start, DateTime end) {
    final startDay = DateTime(start.year, start.month, start.day);
    final endDay = DateTime(end.year, end.month, end.day);
    final units = endDay.difference(startDay).inDays;
    return space.price * (units < 1 ? 1 : units);
  }

  // A stay from May 10 to May 13 reserves May 10, 11 and 12. Checkout is on the 13th.
  static List<String> datesBetween(DateTime start, DateTime end) {
    final startDay = DateTime(start.year, start.month, start.day);
    final endDay = DateTime(end.year, end.month, end.day);
    final days = endDay.difference(startDay).inDays;
    final count = days < 1 ? 1 : days;
    return List.generate(count, (i) {
      final d = startDay.add(Duration(days: i));
      return formatDateKey(d);
    });
  }

  static String formatDateKey(DateTime d) {
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  // Group consecutive dates so a week of unavailable days fits in one label.
  static List<String> groupDateRanges(Iterable<String> dateKeys) {
    final dates = dateKeys
        .map(DateTime.tryParse)
        .whereType<DateTime>()
        .map((d) => DateTime(d.year, d.month, d.day))
        .toSet()
        .toList()
      ..sort();
    if (dates.isEmpty) return const [];

    final ranges = <String>[];
    var rangeStart = dates.first;
    var rangeEnd = dates.first;

    for (var i = 1; i < dates.length; i++) {
      final current = dates[i];
      if (current.difference(rangeEnd).inDays == 1) {
        rangeEnd = current;
      } else {
        ranges.add(_formatRange(rangeStart, rangeEnd));
        rangeStart = current;
        rangeEnd = current;
      }
    }
    ranges.add(_formatRange(rangeStart, rangeEnd));
    return ranges;
  }

  static String _formatRange(DateTime start, DateTime end) {
    final s = formatDateKey(start);
    if (start == end) return s;
    return '$s → ${formatDateKey(end)}';
  }

  static bool canReview(BookingStatus status) =>
      status == BookingStatus.confirmed || status == BookingStatus.completed;

  // Three stars leaves the score unchanged. Each star above or below it changes the score by four.
  static int calculateTrustScore(int currentScore, int rating) {
    final delta = (rating - 3) * 4; // 5★: +8, 4★: +4, 3★: 0, 2★: -4, 1★: -8
    return (currentScore + delta).clamp(0, 100);
  }
}
