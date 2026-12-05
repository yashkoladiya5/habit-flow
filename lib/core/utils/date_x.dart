import 'package:intl/intl.dart';

/// Date helpers. All habit dates are normalised to local midnight and stored
/// as `yyyy-MM-dd` keys, which keeps them stable across time zones, daylight
/// saving changes and database restarts.
abstract final class DateX {
  static DateTime day(DateTime date) => DateTime(date.year, date.month, date.day);

  static DateTime today([DateTime? now]) => day(now ?? DateTime.now());

  static String key(DateTime date) {
    final d = day(date);
    final month = d.month.toString().padLeft(2, '0');
    final dayNumber = d.day.toString().padLeft(2, '0');
    return '${d.year.toString().padLeft(4, '0')}-$month-$dayNumber';
  }

  static DateTime parseKey(String value) {
    final parts = value.split('-');
    if (parts.length != 3) return DateTime(1970);
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static DateTime addDays(DateTime date, int days) =>
      DateTime(date.year, date.month, date.day + days);

  static int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

  static DateTime startOfWeek(DateTime date, int firstDayOfWeek) {
    final normalized = day(date);
    final diff = (normalized.weekday - firstDayOfWeek + 7) % 7;
    return addDays(normalized, -diff);
  }

  static List<DateTime> daysOfWeek(DateTime weekStart) =>
      List<DateTime>.generate(7, (index) => addDays(weekStart, index));

  static String monthYear(DateTime date) => DateFormat('MMMM yyyy').format(date);

  static String monthShort(DateTime date) => DateFormat('MMM').format(date);

  static String weekdayShort(DateTime date) => DateFormat('EEE').format(date);

  static String weekdayLong(DateTime date) => DateFormat('EEEE').format(date);

  static String monthDay(DateTime date) => DateFormat('MMM d').format(date);

  static String fullDate(DateTime date) => DateFormat('EEEE, MMMM d').format(date);

  static String compactDate(DateTime date) => DateFormat('MMM d, yyyy').format(date);

  static String timeLabel(int minutesFromMidnight) {
    final hour = minutesFromMidnight ~/ 60;
    final minute = minutesFromMidnight % 60;
    final value = DateTime(2000, 1, 1, hour, minute);
    return DateFormat.jm().format(value);
  }

  static String greeting(DateTime now) {
    final hour = now.hour;
    if (hour < 5) return 'Still awake';
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    if (hour < 21) return 'Good evening';
    return 'Good night';
  }

  /// Inclusive date range key set.
  static List<DateTime> range(DateTime start, DateTime end) {
    final first = day(start);
    final last = day(end);
    if (last.isBefore(first)) return const [];
    final count = last.difference(first).inDays + 1;
    return List<DateTime>.generate(count, (index) => addDays(first, index));
  }
}
