import 'package:habitflow/data/database/app_database.dart';
import 'package:habitflow/data/notifications/notification_service.dart';
import 'package:habitflow/data/repositories/settings_store.dart';

class FakeReminderScheduler implements ReminderScheduler {
  bool permissionGranted = true;
  int rescheduleCalls = 0;
  int cancelAllCalls = 0;
  int openSettingsCalls = 0;
  List<Habit> lastScheduledHabits = const [];
  AppSettings? lastSettings;

  @override
  Future<void> cancelAll() async {
    cancelAllCalls++;
  }

  @override
  Future<void> cancelForHabit(int habitId) async {}

  @override
  Future<bool> hasPermission() async => permissionGranted;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> openSystemSettings() async {
    openSettingsCalls++;
  }

  @override
  Future<bool> requestPermission() async => permissionGranted;

  @override
  Future<void> rescheduleAll(
    Iterable<Habit> habits,
    AppSettings settings,
  ) async {
    rescheduleCalls++;
    lastScheduledHabits = habits.toList(growable: false);
    lastSettings = settings;
  }
}
