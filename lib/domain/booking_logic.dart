import 'models.dart';

class BookingLogic {
  static bool overlaps(
    DateTime aStart,
    DateTime aEnd,
    DateTime bStart,
    DateTime bEnd,
  ) {
    return aStart.isBefore(bEnd) && bStart.isBefore(aEnd);
  }

  static double calculateTotal(Space space, DateTime start, DateTime end) {
    final startDay = DateTime(start.year, start.month, start.day);
    final endDay = DateTime(end.year, end.month, end.day);
    final units = endDay.difference(startDay).inDays;
    return space.price * (units < 1 ? 1 : units);
  }

  /// Generates `YYYY-MM-DD` keys for every night/day in `[start, end)`.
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

  static bool canReview(BookingStatus status) =>
      status == BookingStatus.confirmed || status == BookingStatus.completed;

  /// Adjusts Trust Score (0-100) based on a 1-5 star rating.
  static int calculateTrustScore(int currentScore, int rating) {
    final delta = (rating - 3) * 4; // 5★: +8, 4★: +4, 3★: 0, 2★: -4, 1★: -8
    return (currentScore + delta).clamp(0, 100);
  }
}
