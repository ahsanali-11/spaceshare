import 'models.dart';

class BookingLogic {
  // check if two date ranges overlap each other
  static bool overlaps(
    DateTime aStart,
    DateTime aEnd,
    DateTime bStart,
    DateTime bEnd,
  ) {
    return aStart.isBefore(bEnd) && bStart.isBefore(aEnd);
  }

  // multiply daily price by number of days (minimum 1 day)
  static double calculateTotal(Space space, DateTime start, DateTime end) {
    final startDay = DateTime(start.year, start.month, start.day);
    final endDay = DateTime(end.year, end.month, end.day);
    final units = endDay.difference(startDay).inDays;
    return space.price * (units < 1 ? 1 : units);
  }

  // turn a start/end range into daily yyyy-mm-dd keys for firestore locks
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

  // merge consecutive booked dates into clean start -> end ranges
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

  // adjust user trust score (0-100) from a 1 to 5 star rating
  static int calculateTrustScore(int currentScore, int rating) {
    final delta = (rating - 3) * 4; // 5★: +8, 4★: +4, 3★: 0, 2★: -4, 1★: -8
    return (currentScore + delta).clamp(0, 100);
  }
}
