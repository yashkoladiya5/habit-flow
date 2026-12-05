import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../core/utils/date_x.dart';
import '../database/app_database.dart';
import '../repositories/habit_repository.dart';
import '../repositories/settings_store.dart';

/// Small seam so widget tests can run without platform channels.
abstract interface class ReminderScheduler {
  Future<void> initialize();

  Future<bool> requestPermission();

  Future<bool> hasPermission();

  Future<void> rescheduleAll(
    Iterable<Habit> habits,
    AppSettings settings,
  );

  Future<void> cancelAll();

  Future<void> cancelForHabit(int habitId);

  Future<void> openSystemSettings();
}

class NotificationService implements ReminderScheduler {
  NotificationService();

  static const String _channelId = 'habit_reminders';
  static const String _channelName = 'Habit reminders';
  static const String _channelDescription =
      'Nudges for habits you have chosen to be reminded about.';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _available = true;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    try {
      tz_data.initializeTimeZones();
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (_) {
        // Keep the timezone package default. Android reports a valid IANA name,
        // so this path is only reached on unsupported platforms.
      }

      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_habitflow'),
        ),
      );

      await _android?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDescription,
          importance: Importance.high,
        ),
      );
      _initialized = true;
    } catch (_) {
      _available = false;
    }
  }

  @override
  Future<bool> requestPermission() async {
    await initialize();
    if (!_available) return false;
    try {
      final result = await _android?.requestNotificationsPermission();
      return result ?? true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> hasPermission() async {
    await initialize();
    if (!_available) return false;
    try {
      final result = await _android?.areNotificationsEnabled();
      return result ?? true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> rescheduleAll(
    Iterable<Habit> habits,
    AppSettings settings,
  ) async {
    await initialize();
    if (!_available) return;
    try {
      await _plugin.cancelAll();
      if (!settings.notificationsEnabled) return;
      if (!await hasPermission()) return;

      for (final habit in habits) {
        if (!habit.reminderEnabled || habit.reminderMinutes == null) continue;
        await _scheduleHabit(habit);
      }
    } catch (_) {
      // A failed reminder must never take the app down. The user still has the
      // habit tracker and can re-enable reminders from settings.
    }
  }

  @override
  Future<void> cancelAll() async {
    await initialize();
    if (!_available) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {
      // Ignore platform failures.
    }
  }

  @override
  Future<void> cancelForHabit(int habitId) async {
    await initialize();
    if (!_available) return;
    try {
      await _plugin.cancel(id: _baseId(habitId));
      for (var weekday = 1; weekday <= 7; weekday++) {
        await _plugin.cancel(id: _baseId(habitId) + weekday);
      }
    } catch (_) {
      // Ignore platform failures.
    }
  }

  @override
  Future<void> openSystemSettings() async {
    await initialize();
    if (!_available) return;
    try {
      await _android?.openAppNotificationSettings();
    } catch (_) {
      // Ignore platform failures.
    }
  }

  Future<void> _scheduleHabit(Habit habit) async {
    final minutes = habit.reminderMinutes;
    if (minutes == null) return;
    final hour = minutes ~/ 60;
    final minute = minutes % 60;
    final now = tz.TZDateTime.now(tz.local);
    final baseId = _baseId(habit.id);

    if (habit.frequencyValue.name == 'daily') {
      var scheduled =
          tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
      if (!scheduled.isAfter(now)) {
        scheduled = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          now.day + 1,
          hour,
          minute,
        );
      }
      await _zone(
        id: baseId,
        habit: habit,
        scheduled: scheduled,
        match: DateTimeComponents.time,
      );
      return;
    }

    for (final weekday in habit.weekdaySet) {
      var daysAhead = (weekday - now.weekday) % 7;
      if (daysAhead == 0 &&
          (hour * 60 + minute) <= (now.hour * 60 + now.minute)) {
        daysAhead = 7;
      }
      final scheduled = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day + daysAhead,
        hour,
        minute,
      );
      await _zone(
        id: baseId + weekday,
        habit: habit,
        scheduled: scheduled,
        match: DateTimeComponents.dayOfWeekAndTime,
      );
    }
  }

  Future<void> _zone({
    required int id,
    required Habit habit,
    required tz.TZDateTime scheduled,
    required DateTimeComponents match,
  }) {
    return _plugin.zonedSchedule(
      id: id,
      title: 'HabitFlow',
      body: 'A gentle reminder: ${habit.title}',
      scheduledDate: scheduled,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.high,
          priority: Priority.high,
          icon: 'ic_stat_habitflow',
          category: AndroidNotificationCategory.reminder,
          visibility: NotificationVisibility.private,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: match,
    );
  }

  int _baseId(int habitId) => habitId * 10;
}

/// Used by tests and by platforms where reminders should stay silent.
class NoopReminderScheduler implements ReminderScheduler {
  const NoopReminderScheduler();

  @override
  Future<void> cancelAll() async {}

  @override
  Future<void> cancelForHabit(int habitId) async {}

  @override
  Future<bool> hasPermission() async => false;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> openSystemSettings() async {}

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> rescheduleAll(
    Iterable<Habit> habits,
    AppSettings settings,
  ) async {}
}

/// Formats a reminder time for display.
String reminderLabel(Habit habit) {
  final minutes = habit.reminderMinutes;
  if (minutes == null) return '';
  return DateX.timeLabel(minutes);
}
