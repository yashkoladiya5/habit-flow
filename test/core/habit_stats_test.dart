// ignore_for_file: avoid_redundant_argument_values

import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/core/constants/app_enums.dart';
import 'package:habitflow/core/utils/date_x.dart';
import 'package:habitflow/core/utils/habit_stats.dart';

HabitSchedule daily(
  int id, {
  DateTime? created,
  HabitFrequency frequency = HabitFrequency.daily,
  Set<int> weekdays = const {1, 2, 3, 4, 5, 6, 7},
}) {
  return HabitSchedule(
    id: id,
    frequency: frequency,
    weekdays: weekdays,
    createdOn: created ?? DateTime(2026, 1, 1),
  );
}

Set<CompletionKey> completionsFor(
  int habitId,
  List<DateTime> days,
) {
  return {
    for (final day in days)
      (habitId: habitId, dateKey: DateX.key(day)),
  };
}

void main() {
  group('scheduling', () {
    test('daily habits are scheduled from their creation day', () {
      final schedule = daily(1, created: DateTime(2026, 2, 3));
      expect(schedule.isScheduledOn(DateTime(2026, 2, 2)), isFalse);
      expect(schedule.isScheduledOn(DateTime(2026, 2, 3)), isTrue);
      expect(schedule.isScheduledOn(DateTime(2027, 8, 1)), isTrue);
    });

    test('custom habits only occur on selected weekdays', () {
      final schedule = daily(
        1,
        frequency: HabitFrequency.custom,
        weekdays: {1, 3, 5},
      );
      // 2026-01-05 is Monday, 6 Tuesday, 7 Wednesday.
      expect(schedule.isScheduledOn(DateTime(2026, 1, 5)), isTrue);
      expect(schedule.isScheduledOn(DateTime(2026, 1, 6)), isFalse);
      expect(schedule.isScheduledOn(DateTime(2026, 1, 7)), isTrue);
    });
  });

  group('daily summary', () {
    test('counts scheduled and completed habits', () {
      final schedules = [daily(1), daily(2), daily(3)];
      final completions = {
        ...completionsFor(1, [DateTime(2026, 1, 10)]),
        ...completionsFor(3, [DateTime(2026, 1, 10)]),
      };
      final summary = summarizeDay(
        schedules: schedules,
        completions: completions,
        date: DateTime(2026, 1, 10),
      );
      expect(summary.scheduled, 3);
      expect(summary.completed, 2);
      expect(summary.pending, 1);
      expect(summary.ratio, closeTo(2 / 3, 0.0001));
      expect(summary.isPerfect, isFalse);
    });
  });

  group('global streak', () {
    test('counts completed days and treats today as still open', () {
      final schedules = [daily(1)];
      final completions = completionsFor(1, [
        DateTime(2026, 1, 8),
        DateTime(2026, 1, 9),
        DateTime(2026, 1, 10),
      ]);
      expect(
        currentGlobalStreak(
          schedules: schedules,
          completions: completions,
          today: DateTime(2026, 1, 11),
        ),
        3,
      );
    });

    test('includes today when it is already perfect', () {
      final schedules = [daily(1)];
      final completions = completionsFor(1, [
        DateTime(2026, 1, 9),
        DateTime(2026, 1, 10),
        DateTime(2026, 1, 11),
      ]);
      expect(
        currentGlobalStreak(
          schedules: schedules,
          completions: completions,
          today: DateTime(2026, 1, 11),
        ),
        3,
      );
    });

    test('a missed scheduled day resets the run', () {
      final schedules = [daily(1)];
      final completions = completionsFor(1, [
        DateTime(2026, 1, 8),
        DateTime(2026, 1, 10),
      ]);
      expect(
        currentGlobalStreak(
          schedules: schedules,
          completions: completions,
          today: DateTime(2026, 1, 11),
        ),
        1,
      );
    });

    test('unscheduled days do not break streak', () {
      final schedules = [
        daily(
          1,
          frequency: HabitFrequency.custom,
          weekdays: {1, 3, 5},
        ),
      ];
      // Mon 5, Wed 7, Fri 9 completed; Sunday 11 is not scheduled.
      final completions = completionsFor(1, [
        DateTime(2026, 1, 5),
        DateTime(2026, 1, 7),
        DateTime(2026, 1, 9),
      ]);
      expect(
        currentGlobalStreak(
          schedules: schedules,
          completions: completions,
          today: DateTime(2026, 1, 11),
        ),
        3,
      );
    });

    test('best streak keeps the longest historical run', () {
      final schedules = [daily(1)];
      final completions = completionsFor(1, [
        DateTime(2026, 1, 1),
        DateTime(2026, 1, 2),
        DateTime(2026, 1, 3),
        DateTime(2026, 1, 8),
        DateTime(2026, 1, 9),
      ]);
      expect(
        bestGlobalStreak(
          schedules: schedules,
          completions: completions,
          today: DateTime(2026, 1, 11),
        ),
        3,
      );
      expect(
        currentGlobalStreak(
          schedules: schedules,
          completions: completions,
          today: DateTime(2026, 1, 11),
        ),
        0,
      );
    });
  });

  group('habit streak', () {
    test('counts occurrences, not calendar days', () {
      final schedule = daily(
        1,
        frequency: HabitFrequency.custom,
        weekdays: {1, 3, 5},
      );
      final completions = completionsFor(1, [
        DateTime(2026, 1, 5),
        DateTime(2026, 1, 7),
        DateTime(2026, 1, 9),
      ]);
      expect(
        currentHabitStreak(
          schedule: schedule,
          completions: completions,
          today: DateTime(2026, 1, 11),
        ),
        3,
      );
    });

    test('missing one scheduled occurrence breaks the run', () {
      final schedule = daily(1);
      final completions = completionsFor(1, [
        DateTime(2026, 1, 1),
        DateTime(2026, 1, 3),
        DateTime(2026, 1, 4),
      ]);
      expect(
        currentHabitStreak(
          schedule: schedule,
          completions: completions,
          today: DateTime(2026, 1, 4),
        ),
        2,
      );
      expect(
        bestHabitStreak(
          schedule: schedule,
          completions: completions,
          today: DateTime(2026, 1, 4),
        ),
        2,
      );
    });
  });

  group('edge cases', () {
    test('a habit is never scheduled before it was created', () {
      final schedule = daily(1, created: DateTime(2026, 3, 10));
      final summary = summarizeDay(
        schedules: [schedule],
        completions: const {},
        date: DateTime(2026, 3, 9),
      );
      expect(summary.scheduled, 0);
      expect(summary.isPerfect, isFalse);
    });

    test('completions on unscheduled days do not count', () {
      final schedule = daily(
        1,
        frequency: HabitFrequency.custom,
        weekdays: {1},
      );
      final summary = summarizeDay(
        schedules: [schedule],
        completions: completionsFor(1, [DateTime(2026, 1, 6)]),
        date: DateTime(2026, 1, 6),
      );
      expect(summary.scheduled, 0);
      expect(summary.completed, 0);
    });

    test('habit streak includes today once it is completed', () {
      final schedule = daily(1);
      final completions = completionsFor(1, [
        DateTime(2026, 1, 9),
        DateTime(2026, 1, 10),
      ]);
      expect(
        currentHabitStreak(
          schedule: schedule,
          completions: completions,
          today: DateTime(2026, 1, 10),
        ),
        2,
      );
    });

    test('habit streak treats an unfinished today as still open', () {
      final schedule = daily(1);
      final completions = completionsFor(1, [DateTime(2026, 1, 9)]);
      expect(
        currentHabitStreak(
          schedule: schedule,
          completions: completions,
          today: DateTime(2026, 1, 10),
        ),
        1,
      );
    });

    test('best habit streak spans gaps without resetting on off days', () {
      final schedule = daily(
        1,
        frequency: HabitFrequency.custom,
        weekdays: {1, 3, 5},
      );
      // Mon 5, Wed 7, Fri 9 of 2026, then Fri 16, Mon 19.
      final completions = completionsFor(1, [
        DateTime(2026, 1, 5),
        DateTime(2026, 1, 7),
        DateTime(2026, 1, 9),
        DateTime(2026, 1, 16),
        DateTime(2026, 1, 19),
      ]);
      expect(
        bestHabitStreak(
          schedule: schedule,
          completions: completions,
          today: DateTime(2026, 1, 19),
        ),
        3,
      );
    });

    test('totals count unique records', () {
      expect(totalCompletions(const {}), 0);
      expect(
        totalCompletions({
          (habitId: 1, dateKey: '2026-01-01'),
          (habitId: 1, dateKey: '2026-01-02'),
          (habitId: 2, dateKey: '2026-01-01'),
        }),
        3,
      );
    });
  });

  group('month statistics', () {
    test('counts only up to today in the current month', () {
      final schedules = [daily(1)];
      final completions = completionsFor(1, [
        DateTime(2026, 1, 1),
        DateTime(2026, 1, 2),
        DateTime(2026, 1, 5),
      ]);
      final stats = monthStats(
        schedules: schedules,
        completions: completions,
        month: DateTime(2026, 1, 1),
        today: DateTime(2026, 1, 10),
      );
      expect(stats.scheduled, 10);
      expect(stats.completed, 3);
      expect(stats.activeDays, 3);
      expect(stats.perfectDays, 3);
    });

    test('future months are empty', () {
      final stats = monthStats(
        schedules: [daily(1)],
        completions: const {},
        month: DateTime(2026, 5, 1),
        today: DateTime(2026, 1, 10),
      );
      expect(stats.scheduled, 0);
      expect(stats.completed, 0);
      expect(stats.ratio, 0);
    });

    test('previous months use the full month', () {
      final stats = monthStats(
        schedules: [daily(1, created: DateTime(2025, 12, 1))],
        completions: completionsFor(1, [
          DateTime(2025, 12, 1),
          DateTime(2025, 12, 31),
        ]),
        month: DateTime(2025, 12, 1),
        today: DateTime(2026, 1, 10),
      );
      expect(stats.scheduled, 31);
      expect(stats.completed, 2);
    });

    test('builds every day in a leap February', () {
      final days = monthDays(
        schedules: const [],
        completions: const {},
        month: DateTime(2024, 2, 1),
      );
      expect(days.length, 29);
      expect(days.containsKey('2024-02-29'), isTrue);
    });
  });

  group('consistency and series', () {
    test('last thirty days counts only scheduled days', () {
      final schedule = daily(
        1,
        created: DateTime(2026, 1, 5),
        frequency: HabitFrequency.custom,
        weekdays: {1, 3, 5},
      );
      // Jan 5, 7, 9 of 2026 are the only scheduled days in the window.
      final completions = completionsFor(1, [
        DateTime(2026, 1, 5),
        DateTime(2026, 1, 9),
      ]);
      final data = habitConsistency(
        schedules: [schedule],
        completions: completions,
        today: DateTime(2026, 1, 11),
        days: 30,
      ).single;
      expect(data.scheduled, 3);
      expect(data.completed, 2);
      expect(data.rate, closeTo(2 / 3, 0.0001));
    });

    test('weekly series ends on today', () {
      final series = lastNDays(
        schedules: [daily(1)],
        completions: completionsFor(1, [DateTime(2026, 1, 15)]),
        today: DateTime(2026, 1, 15),
        days: 7,
      );
      expect(series.length, 7);
      expect(series.last.date, DateTime(2026, 1, 15));
      expect(series.last.completed, 1);
      expect(series.first.date, DateTime(2026, 1, 9));
    });
  });
}
