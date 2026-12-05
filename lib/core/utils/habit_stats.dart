import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../constants/app_enums.dart';
import 'date_x.dart';

/// A completion identity. Records give structural equality for fast lookups.
typedef CompletionKey = ({int habitId, String dateKey});

/// The scheduling-relevant view of a habit, kept free of database and UI
/// concerns so the streak and statistics engine is easy to test.
@immutable
class HabitSchedule {
  const HabitSchedule({
    required this.id,
    required this.frequency,
    required this.weekdays,
    required this.createdOn,
  });

  final int id;
  final HabitFrequency frequency;
  final Set<int> weekdays;
  final DateTime createdOn;

  bool isScheduledOn(DateTime date) {
    final d = DateX.day(date);
    if (d.isBefore(createdOn)) return false;
    return switch (frequency) {
      HabitFrequency.daily => true,
      HabitFrequency.custom => weekdays.contains(d.weekday),
    };
  }
}

@immutable
class DailySummary {
  const DailySummary({
    required this.date,
    required this.scheduled,
    required this.completed,
  });

  final DateTime date;
  final int scheduled;
  final int completed;

  int get pending => math.max(0, scheduled - completed);

  double get ratio => scheduled == 0 ? 0 : completed / scheduled;

  bool get isPerfect => scheduled > 0 && completed >= scheduled;
}

@immutable
class DayPoint {
  const DayPoint({
    required this.date,
    required this.scheduled,
    required this.completed,
  });

  final DateTime date;
  final int scheduled;
  final int completed;

  double get ratio => scheduled == 0 ? 0 : completed / scheduled;

  bool get hasScheduled => scheduled > 0;

  bool get isPerfect => scheduled > 0 && completed >= scheduled;
}

@immutable
class MonthStats {
  const MonthStats({
    required this.completed,
    required this.scheduled,
    required this.activeDays,
    required this.perfectDays,
  });

  final int completed;
  final int scheduled;
  final int activeDays;
  final int perfectDays;

  double get ratio => scheduled == 0 ? 0 : completed / scheduled;
}

@immutable
class HabitConsistency {
  const HabitConsistency({
    required this.habitId,
    required this.completed,
    required this.scheduled,
  });

  final int habitId;
  final int completed;
  final int scheduled;

  double get rate => scheduled == 0 ? 0 : completed / scheduled;
}

@immutable
class StatisticsSnapshot {
  const StatisticsSnapshot({
    required this.totalCompletions,
    required this.month,
    required this.days,
    required this.currentStreak,
    required this.bestStreak,
    required this.overallRatio,
  });

  final int totalCompletions;
  final MonthStats month;
  final List<DayPoint> days;
  final int currentStreak;
  final int bestStreak;
  final double overallRatio;
}

/// Returns the daily summary for [date].
DailySummary summarizeDay({
  required List<HabitSchedule> schedules,
  required Set<CompletionKey> completions,
  required DateTime date,
}) {
  final normalized = DateX.day(date);
  final key = DateX.key(normalized);
  var scheduled = 0;
  var completed = 0;
  for (final schedule in schedules) {
    if (!schedule.isScheduledOn(normalized)) continue;
    scheduled++;
    if (completions.contains((habitId: schedule.id, dateKey: key))) {
      completed++;
    }
  }
  return DailySummary(
    date: normalized,
    scheduled: scheduled,
    completed: completed,
  );
}

bool _wasCompleted(
  Set<CompletionKey> completions,
  int habitId,
  DateTime date,
) {
  return completions.contains(
    (habitId: habitId, dateKey: DateX.key(date)),
  );
}

/// Consecutive days (ending today, or yesterday when today is still open) on
/// which every scheduled habit was completed. Days with nothing scheduled are
/// neutral and do not break a streak.
int currentGlobalStreak({
  required List<HabitSchedule> schedules,
  required Set<CompletionKey> completions,
  required DateTime today,
}) {
  if (schedules.isEmpty) return 0;
  final earliest = _earliestCreation(schedules);
  var cursor = DateX.day(today);

  final todaySummary = summarizeDay(
    schedules: schedules,
    completions: completions,
    date: cursor,
  );
  if (todaySummary.scheduled > 0 && !todaySummary.isPerfect) {
    cursor = DateX.addDays(cursor, -1);
  }

  var streak = 0;
  while (!cursor.isBefore(earliest)) {
    final summary = summarizeDay(
      schedules: schedules,
      completions: completions,
      date: cursor,
    );
    if (summary.scheduled == 0) {
      cursor = DateX.addDays(cursor, -1);
      continue;
    }
    if (!summary.isPerfect) break;
    streak++;
    cursor = DateX.addDays(cursor, -1);
  }
  return streak;
}

int bestGlobalStreak({
  required List<HabitSchedule> schedules,
  required Set<CompletionKey> completions,
  required DateTime today,
}) {
  if (schedules.isEmpty) return 0;
  final earliest = _earliestCreation(schedules);
  final end = DateX.day(today);
  var cursor = earliest;
  var run = 0;
  var best = 0;
  while (!cursor.isAfter(end)) {
    final summary = summarizeDay(
      schedules: schedules,
      completions: completions,
      date: cursor,
    );
    if (summary.scheduled > 0) {
      if (summary.isPerfect) {
        run++;
        best = math.max(best, run);
      } else {
        run = 0;
      }
    }
    cursor = DateX.addDays(cursor, 1);
  }
  return best;
}

/// Consecutive scheduled occurrences of one habit that were completed. If the
/// habit is scheduled today but not yet done, today is treated as still open.
int currentHabitStreak({
  required HabitSchedule schedule,
  required Set<CompletionKey> completions,
  required DateTime today,
}) {
  var cursor = DateX.day(today);
  if (schedule.isScheduledOn(cursor) &&
      !_wasCompleted(completions, schedule.id, cursor)) {
    cursor = DateX.addDays(cursor, -1);
  }
  var streak = 0;
  while (!cursor.isBefore(schedule.createdOn)) {
    if (!schedule.isScheduledOn(cursor)) {
      cursor = DateX.addDays(cursor, -1);
      continue;
    }
    if (!_wasCompleted(completions, schedule.id, cursor)) break;
    streak++;
    cursor = DateX.addDays(cursor, -1);
  }
  return streak;
}

int bestHabitStreak({
  required HabitSchedule schedule,
  required Set<CompletionKey> completions,
  required DateTime today,
}) {
  final end = DateX.day(today);
  var cursor = schedule.createdOn;
  var run = 0;
  var best = 0;
  while (!cursor.isAfter(end)) {
    if (schedule.isScheduledOn(cursor)) {
      if (_wasCompleted(completions, schedule.id, cursor)) {
        run++;
        best = math.max(best, run);
      } else {
        run = 0;
      }
    }
    cursor = DateX.addDays(cursor, 1);
  }
  return best;
}

List<DayPoint> lastNDays({
  required List<HabitSchedule> schedules,
  required Set<CompletionKey> completions,
  required DateTime today,
  int days = 7,
}) {
  final end = DateX.day(today);
  return List<DayPoint>.generate(days, (index) {
    final date = DateX.addDays(end, -(days - 1 - index));
    final summary = summarizeDay(
      schedules: schedules,
      completions: completions,
      date: date,
    );
    return DayPoint(
      date: date,
      scheduled: summary.scheduled,
      completed: summary.completed,
    );
  });
}

/// Calendar records for every day in the month, used by the calendar grid.
Map<String, DailySummary> monthDays({
  required List<HabitSchedule> schedules,
  required Set<CompletionKey> completions,
  required DateTime month,
}) {
  final total = DateX.daysInMonth(month.year, month.month);
  final result = <String, DailySummary>{};
  for (var day = 1; day <= total; day++) {
    final date = DateTime(month.year, month.month, day);
    result[DateX.key(date)] = summarizeDay(
      schedules: schedules,
      completions: completions,
      date: date,
    );
  }
  return result;
}

MonthStats monthStats({
  required List<HabitSchedule> schedules,
  required Set<CompletionKey> completions,
  required DateTime month,
  required DateTime today,
}) {
  final first = DateTime(month.year, month.month);
  final last = DateTime(month.year, month.month + 1, 0);
  final now = DateX.day(today);
  final monthStart = DateTime(month.year, month.month);
  final currentMonthStart = DateTime(now.year, now.month);
  if (monthStart.isAfter(currentMonthStart)) {
    return const MonthStats(
      completed: 0,
      scheduled: 0,
      activeDays: 0,
      perfectDays: 0,
    );
  }
  final end = monthStart == currentMonthStart ? now : last;
  var completed = 0;
  var scheduled = 0;
  var activeDays = 0;
  var perfectDays = 0;
  for (final date in DateX.range(first, end)) {
    final summary = summarizeDay(
      schedules: schedules,
      completions: completions,
      date: date,
    );
    if (summary.scheduled == 0) continue;
    completed += summary.completed;
    scheduled += summary.scheduled;
    if (summary.completed > 0) activeDays++;
    if (summary.isPerfect) perfectDays++;
  }
  return MonthStats(
    completed: completed,
    scheduled: scheduled,
    activeDays: activeDays,
    perfectDays: perfectDays,
  );
}

List<HabitConsistency> habitConsistency({
  required List<HabitSchedule> schedules,
  required Set<CompletionKey> completions,
  required DateTime today,
  int days = 30,
}) {
  final end = DateX.day(today);
  final start = DateX.addDays(end, -(days - 1));
  return schedules.map((schedule) {
    var scheduled = 0;
    var completed = 0;
    var cursor = schedule.createdOn.isAfter(start) ? schedule.createdOn : start;
    while (!cursor.isAfter(end)) {
      if (schedule.isScheduledOn(cursor)) {
        scheduled++;
        if (_wasCompleted(completions, schedule.id, cursor)) completed++;
      }
      cursor = DateX.addDays(cursor, 1);
    }
    return HabitConsistency(
      habitId: schedule.id,
      completed: completed,
      scheduled: scheduled,
    );
  }).toList();
}

int totalCompletions(Iterable<CompletionKey> completions) =>
    completions.length;

DateTime _earliestCreation(List<HabitSchedule> schedules) {
  var earliest = schedules.first.createdOn;
  for (final s in schedules.skip(1)) {
    if (s.createdOn.isBefore(earliest)) earliest = s.createdOn;
  }
  return earliest;
}
