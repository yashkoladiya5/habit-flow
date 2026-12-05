import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/app/app.dart';
import 'package:habitflow/core/providers/app_providers.dart';
import 'package:habitflow/core/utils/date_x.dart';
import 'package:habitflow/data/database/app_database.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_reminder_scheduler.dart';

class TestHarness {
  const TestHarness({
    required this.database,
    required this.preferences,
    required this.scheduler,
    required this.today,
  });

  final AppDatabase database;
  final SharedPreferences preferences;
  final FakeReminderScheduler scheduler;
  final DateTime today;
}

/// Boots the real application against an in-memory database, fixed clock and a
/// fake notification scheduler. This exercises routing, providers and widgets
/// without any platform channels.
Future<TestHarness> pumpHabitFlow(
  WidgetTester tester, {
  AppDatabase? database,
  SharedPreferences? preferences,
  FakeReminderScheduler? scheduler,
  DateTime? today,
  Size surfaceSize = const Size(430, 932),
}) async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  if (preferences == null) {
    SharedPreferences.setMockInitialValues({});
  }
  final prefs = preferences ?? await SharedPreferences.getInstance();
  final db = database ?? AppDatabase.forTesting(NativeDatabase.memory());
  final fakeScheduler = scheduler ?? FakeReminderScheduler();
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = surfaceSize;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.binding.setSurfaceSize(surfaceSize);
  final currentDay = today ?? DateX.today();
  final now = DateTime(
    currentDay.year,
    currentDay.month,
    currentDay.day,
    9,
    30,
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        databaseProvider.overrideWithValue(db),
        reminderSchedulerProvider.overrideWithValue(fakeScheduler),
        todayProvider.overrideWithValue(AsyncData(currentDay)),
        clockProvider.overrideWithValue(() => now),
      ],
      child: const HabitFlowApp(),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));

  return TestHarness(
    database: db,
    preferences: prefs,
    scheduler: fakeScheduler,
    today: currentDay,
  );
}
