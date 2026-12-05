import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/date_x.dart';
import '../utils/habit_stats.dart';
import '../../data/database/app_database.dart';
import '../../data/notifications/notification_service.dart';
import '../../data/repositories/habit_repository.dart';
import '../../data/repositories/settings_store.dart';

/// Overridden with a real instance in `main()` before the app starts, so the
/// first frame already has the persisted theme.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(
    'sharedPreferencesProvider must be overridden at app start.',
  ),
);

final settingsStoreProvider = Provider<SettingsStore>(
  (ref) => SettingsStore(ref.watch(sharedPreferencesProvider)),
);

final reminderSchedulerProvider = Provider<ReminderScheduler>(
  (ref) => NotificationService(),
);

final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(() => unawaited(database.close()));
  return database;
});

final habitRepositoryProvider = Provider<HabitRepository>(
  (ref) => HabitRepository(ref.watch(databaseProvider)),
);

final habitsProvider = StreamProvider<List<Habit>>(
  (ref) => ref.watch(habitRepositoryProvider).watchActiveHabits(),
);

final completionsProvider = StreamProvider<List<HabitCompletion>>(
  (ref) => ref.watch(habitRepositoryProvider).watchCompletions(),
);

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final habitByIdProvider = FutureProvider.family<Habit?, int>(
  (ref, id) => ref.watch(habitRepositoryProvider).habitById(id),
);

/// Emits the current calendar day and refreshes itself at midnight, so a
/// dashboard left open overnight cannot show yesterday's habits.
final todayProvider = StreamProvider<DateTime>((ref) {
  final clock = ref.watch(clockProvider);
  return Stream<DateTime>.multi((controller) {
    Timer? timer;
    void tick() {
      final current = clock();
      controller.add(DateX.day(current));
      final nextMidnight =
          DateTime(current.year, current.month, current.day + 1);
      final wait =
          nextMidnight.difference(current) + const Duration(seconds: 2);
      timer = Timer(wait, tick);
    }

    tick();
    controller.onCancel = () {
      timer?.cancel();
    };
  });
});

@immutable
class AppData {
  const AppData({
    required this.habits,
    required this.completions,
    required this.completionKeys,
    required this.schedules,
    required this.today,
  });

  final List<Habit> habits;
  final List<HabitCompletion> completions;
  final Set<CompletionKey> completionKeys;
  final List<HabitSchedule> schedules;
  final DateTime today;

  bool get hasHabits => habits.isNotEmpty;
}

/// The single source of truth for screens. All values are derived from local
/// streams; nothing here is seeded or fabricated.
final appDataProvider = Provider<AsyncValue<AppData>>((ref) {
  final habits = ref.watch(habitsProvider);
  final completions = ref.watch(completionsProvider);
  final today = ref.watch(todayProvider);

  if (habits.error != null) {
    return AsyncError<AppData>(
      habits.error!,
      habits.stackTrace ?? StackTrace.current,
    );
  }
  if (completions.error != null) {
    return AsyncError<AppData>(
      completions.error!,
      completions.stackTrace ?? StackTrace.current,
    );
  }
  if (today.error != null) {
    return AsyncError<AppData>(
      today.error!,
      today.stackTrace ?? StackTrace.current,
    );
  }

  final habitList = habits.value;
  final completionList = completions.value;
  final day = today.value;
  if (habitList == null || completionList == null || day == null) {
    return const AsyncLoading<AppData>();
  }

  final keys = <CompletionKey>{
    for (final completion in completionList)
      (habitId: completion.habitId, dateKey: completion.dateKey),
  };

  return AsyncData<AppData>(
    AppData(
      habits: habitList,
      completions: completionList,
      completionKeys: keys,
      schedules: habitList.map(_toSchedule).toList(growable: false),
      today: day,
    ),
  );
});

HabitSchedule _toSchedule(Habit habit) {
  return HabitSchedule(
    id: habit.id,
    frequency: habit.frequencyValue,
    weekdays: habit.weekdaySet,
    createdOn: habit.createdOn,
  );
}

void refreshLocalData(WidgetRef ref) {
  ref.invalidate(habitsProvider);
  ref.invalidate(completionsProvider);
}

class SettingsController extends Notifier<AppSettings> {
  SettingsStore get _store => ref.read(settingsStoreProvider);

  @override
  AppSettings build() => _store.read();

  Future<void> setThemeMode(ThemeMode mode) async {
    if (state.themeMode == mode) return;
    state = state.copyWith(themeMode: mode);
    await _store.writeThemeMode(mode);
  }

  Future<void> setHapticsEnabled(bool enabled) async {
    if (state.hapticsEnabled == enabled) return;
    state = state.copyWith(hapticsEnabled: enabled);
    await _store.writeHapticsEnabled(enabled);
  }

  Future<void> setFirstDayOfWeek(int weekday) async {
    if (weekday != DateTime.monday && weekday != DateTime.sunday) return;
    if (state.firstDayOfWeek == weekday) return;
    state = state.copyWith(firstDayOfWeek: weekday);
    await _store.writeFirstDayOfWeek(weekday);
  }

  /// Returns false when the user declines the Android notification permission.
  Future<bool> setNotificationsEnabled(bool enabled) async {
    if (enabled) {
      final granted =
          await ref.read(reminderSchedulerProvider).requestPermission();
      if (!granted) return false;
    } else {
      await ref.read(reminderSchedulerProvider).cancelAll();
    }
    state = state.copyWith(notificationsEnabled: enabled);
    await _store.writeNotificationsEnabled(enabled);
    return true;
  }

  Future<void> resetPreferences() async {
    await _store.reset();
    state = _store.read();
  }
}

final settingsProvider =
    NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

bool hapticsEnabled(WidgetRef ref) =>
    ref.read(settingsProvider.select((settings) => settings.hapticsEnabled));
