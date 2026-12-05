// ignore_for_file: avoid_redundant_argument_values

import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/core/utils/date_x.dart';

void main() {
  group('DateX', () {
    test('normalises to local midnight', () {
      final result = DateX.day(DateTime(2026, 7, 9, 18, 42, 10, 500));
      expect(result, DateTime(2026, 7, 9));
      expect(result.hour, 0);
      expect(result.minute, 0);
    });

    test('date keys are stable and parse round-trip', () {
      expect(DateX.key(DateTime(2026, 1, 5)), '2026-01-05');
      expect(DateX.key(DateTime(2026, 12, 31)), '2026-12-31');
      expect(DateX.parseKey('2024-02-29'), DateTime(2024, 2, 29));
    });

    test('adds days across month and year boundaries', () {
      expect(DateX.addDays(DateTime(2026, 1, 31), 1), DateTime(2026, 2, 1));
      expect(DateX.addDays(DateTime(2026, 12, 31), 1), DateTime(2027, 1, 1));
      expect(DateX.addDays(DateTime(2026, 3, 1), -1), DateTime(2026, 2, 28));
    });

    test('handles leap years correctly', () {
      expect(DateX.daysInMonth(2024, 2), 29);
      expect(DateX.daysInMonth(2026, 2), 28);
      expect(DateX.daysInMonth(2024, 12), 31);
      expect(DateX.addDays(DateTime(2024, 2, 28), 1), DateTime(2024, 2, 29));
    });

    test('starts weeks on the configured day', () {
      // 2026-01-15 is a Thursday.
      final thursday = DateTime(2026, 1, 15);
      expect(DateX.startOfWeek(thursday, DateTime.monday), DateTime(2026, 1, 12));
      expect(DateX.startOfWeek(thursday, DateTime.sunday), DateTime(2026, 1, 11));
      expect(
        DateX.daysOfWeek(DateX.startOfWeek(thursday, DateTime.monday)).length,
        7,
      );
    });

    test('builds an inclusive range', () {
      final range = DateX.range(DateTime(2026, 1, 30), DateTime(2026, 2, 2));
      expect(range, [
        DateTime(2026, 1, 30),
        DateTime(2026, 1, 31),
        DateTime(2026, 2, 1),
        DateTime(2026, 2, 2),
      ]);
      expect(DateX.range(DateTime(2026, 2, 2), DateTime(2026, 2, 1)), isEmpty);
    });

    test('greeting follows the time of day', () {
      expect(DateX.greeting(DateTime(2026, 1, 1, 4)), 'Still awake');
      expect(DateX.greeting(DateTime(2026, 1, 1, 8)), 'Good morning');
      expect(DateX.greeting(DateTime(2026, 1, 1, 14)), 'Good afternoon');
      expect(DateX.greeting(DateTime(2026, 1, 1, 19)), 'Good evening');
      expect(DateX.greeting(DateTime(2026, 1, 1, 23)), 'Good night');
    });

    test('time labels are formatted from minutes', () {
      final label = DateX.timeLabel(8 * 60 + 5);
      expect(label, contains('8:05'));
    });
  });
}
