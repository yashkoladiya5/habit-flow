import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/app/app.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:habitflow/core/constants/app_enums.dart';
import 'package:habitflow/core/utils/date_x.dart';
import 'package:habitflow/core/widgets/completion_button.dart';
import 'package:habitflow/core/widgets/habit_card.dart';
import 'package:habitflow/data/database/app_database.dart';
import 'package:habitflow/data/repositories/habit_repository.dart';

import 'helpers/test_app.dart';

Future<int> seedHabit(
  TestHarness harness, {
  required String title,
  HabitCategory category = HabitCategory.health,
  HabitFrequency frequency = HabitFrequency.daily,
  Set<int> weekdays = const {1, 2, 3, 4, 5, 6, 7},
  DateTime? createdOn,
  String? description,
  bool reminderEnabled = false,
  int? reminderMinutes,
}) {
  return harness.database.into(harness.database.habits).insert(
        HabitsCompanion.insert(
          title: title,
          description: Value(description),
          category: category.name,
          iconKey: 'bookOpen',
          colorValue: 0xFF5F8F7B,
          frequency: frequency.name,
          weekdays: Value(
            frequency == HabitFrequency.daily
                ? '1,2,3,4,5,6,7'
                : (weekdays.toList()..sort()).join(','),
          ),
          reminderEnabled: Value(reminderEnabled),
          reminderMinutes: Value(reminderEnabled ? reminderMinutes : null),
          createdAt: createdOn ?? harness.today,
        ),
      );
}

Future<void> seedCompletion(
  TestHarness harness,
  int habitId,
  DateTime date,
) {
  return harness.database.into(harness.database.habitCompletions).insert(
        HabitCompletionsCompanion.insert(
          habitId: habitId,
          dateKey: DateX.key(date),
          completedAt: date,
        ),
      );
}

Future<void> openAddHabit(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('add-habit')));
  await tester.pumpAndSettle();
}

Future<void> saveHabit(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('save-habit')));
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pumpAndSettle();
}

Future<void> closeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 10));
}


Future<void> revealInEditor(WidgetTester tester, Finder target) async {
  final scroll = find.byKey(const ValueKey('editor-scroll'));
  for (var i = 0; i < 16; i++) {
    final center = tester.getCenter(target);
    if (center.dy > 140 && center.dy < 740) return;
    await tester.drag(
      scroll,
      Offset(0, center.dy >= 740 ? -200 : 200),
    );
    await tester.pumpAndSettle();
  }
}

Future<void> scrollSettingsTo(WidgetTester tester, Finder target) async {
  await tester.dragUntilVisible(
    target,
    find.byKey(const ValueKey('settings-scroll')),
    const Offset(0, -260),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('creating and completing habits', () {
    testWidgets('validates the form, creates a habit and toggles a check-in',
        (tester) async {
      final harness = await pumpHabitFlow(tester);

      await openAddHabit(tester);
      await saveHabit(tester);
      expect(find.text('Give your habit a name.'), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField).first,
        '  Morning walk  ',
      );
      await saveHabit(tester);

      expect(find.text('Morning walk'), findsWidgets);
      expect(find.text('Habit ready. One day at a time.'), findsOneWidget);
      final rows = await harness.database.select(harness.database.habits).get();
      expect(rows, hasLength(1));
      expect(rows.single.title, 'Morning walk');

      await tester.tap(find.byType(CompletionButton).first);
      await tester.pumpAndSettle();
      expect(
        await harness.database.select(harness.database.habitCompletions).get(),
        hasLength(1),
      );
      expect(find.text('1 of 1 check-ins'), findsWidgets);

      await tester.tap(find.byType(CompletionButton).first);
      await tester.pumpAndSettle();
      expect(
        await harness.database.select(harness.database.habitCompletions).get(),
        isEmpty,
      );

      await closeApp(tester);
    });

    testWidgets('custom cadence validates days and shows a rest day',
        (tester) async {
      final harness = await pumpHabitFlow(tester);
      final tomorrow = DateX.addDays(harness.today, 1);

      await openAddHabit(tester);
      await tester.enterText(find.byType(TextFormField).first, 'Gym session');
      await revealInEditor(
        tester,
        find.byKey(const ValueKey('segment-Specific days')),
      );
      await tester.tap(find.byKey(const ValueKey('segment-Specific days')));
      await tester.pumpAndSettle();

      await revealInEditor(tester, find.byKey(const ValueKey('weekday-1')));
      for (var day = 1; day <= 5; day++) {
        await tester.tap(find.byKey(ValueKey('weekday-$day')));
        await tester.pump();
      }
      await saveHabit(tester);
      expect(find.text('Choose at least one day.'), findsOneWidget);

      await tester.tap(find.byKey(ValueKey('weekday-${tomorrow.weekday}')));
      await tester.pump();
      await saveHabit(tester);

      expect(
        find.textContaining('Nothing is scheduled today'),
        findsOneWidget,
      );
      final rows = await harness.database.select(harness.database.habits).get();
      expect(rows.single.frequency, 'custom');
      expect(rows.single.weekdaySet, {tomorrow.weekday});

      await tester.tap(find.byKey(const ValueKey('nav-habits')));
      await tester.pumpAndSettle();
      expect(find.text('Gym session'), findsOneWidget);

      await closeApp(tester);
    });

    testWidgets('editing keeps history and can enable a reminder',
        (tester) async {
      final harness = await pumpHabitFlow(tester);

      await openAddHabit(tester);
      await tester.enterText(find.byType(TextFormField).first, 'Read');
      await saveHabit(tester);
      await tester.tap(find.byType(CompletionButton).first);
      await tester.pumpAndSettle();
      expect(
        await harness.database.select(harness.database.habitCompletions).get(),
        hasLength(1),
      );

      await tester.tap(find.byType(HabitCard).first);
      await tester.pumpAndSettle();
      expect(find.text('Refine your\nhabit.'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).first, 'Read more');
      await revealInEditor(tester, find.byKey(const ValueKey('reminder-switch')));
      await tester.tap(find.byKey(const ValueKey('reminder-switch')));
      await tester.pumpAndSettle();
      expect(find.text('Remind me at'), findsOneWidget);

      await revealInEditor(tester, find.text('Remind me at'));
      await tester.tap(find.text('Remind me at'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Set'));
      await tester.pumpAndSettle();

      await saveHabit(tester);
      expect(find.text('Read more'), findsWidgets);
      expect(find.text('Habit updated.'), findsOneWidget);

      final rows = await harness.database.select(harness.database.habits).get();
      expect(rows.single.title, 'Read more');
      expect(rows.single.reminderEnabled, isTrue);
      expect(rows.single.reminderMinutes, 8 * 60);
      expect(
        await harness.database.select(harness.database.habitCompletions).get(),
        hasLength(1),
      );

      await tester.pump(const Duration(milliseconds: 500));
      expect(
        harness.scheduler.lastScheduledHabits.any(
          (habit) => habit.title == 'Read more' && habit.reminderEnabled,
        ),
        isTrue,
      );

      await closeApp(tester);
    });

    testWidgets('denied notification permission leaves a reminder disabled',
        (tester) async {
      final harness = await pumpHabitFlow(tester);
      harness.scheduler.permissionGranted = false;

      await openAddHabit(tester);
      await tester.enterText(find.byType(TextFormField).first, 'Meditate');
      await revealInEditor(tester, find.byKey(const ValueKey('reminder-switch')));
      await tester.tap(find.byKey(const ValueKey('reminder-switch')));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Notifications are turned off'),
        findsOneWidget,
      );
      expect(
        tester.widget<Switch>(find.byKey(const ValueKey('reminder-switch'))).value,
        isFalse,
      );

      await saveHabit(tester);
      final rows = await harness.database.select(harness.database.habits).get();
      expect(rows.single.reminderEnabled, isFalse);
      expect(rows.single.reminderMinutes, isNull);

      await tester.pump(const Duration(seconds: 5));
      expect(
        find.textContaining('Notifications are turned off'),
        findsNothing,
      );

      await closeApp(tester);
    });
  });

  group('library', () {
    testWidgets('search and category filters narrow the library', (tester) async {
      final harness = await pumpHabitFlow(tester);
      await seedHabit(harness, title: 'Morning walk', category: HabitCategory.fitness);
      await seedHabit(harness, title: 'Read ten pages', category: HabitCategory.learning);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('nav-habits')));
      await tester.pumpAndSettle();
      expect(find.text('Morning walk'), findsOneWidget);
      expect(find.text('Read ten pages'), findsOneWidget);

      await tester.tap(find.byTooltip('Search habits'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'walk');
      await tester.pumpAndSettle();
      expect(find.text('Morning walk'), findsOneWidget);
      expect(find.text('Read ten pages'), findsNothing);

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('No habits found'), findsOneWidget);
      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();
      expect(find.text('Morning walk'), findsOneWidget);
      expect(find.text('Read ten pages'), findsOneWidget);

      await tester.tap(find.text('Learning').first);
      await tester.pumpAndSettle();
      expect(find.text('Read ten pages'), findsOneWidget);
      expect(find.text('Morning walk'), findsNothing);

      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
      expect(find.text('Morning walk'), findsOneWidget);

      await closeApp(tester);
    });

    testWidgets('the actions sheet deletes a habit with confirmation',
        (tester) async {
      final harness = await pumpHabitFlow(tester);
      await seedHabit(harness, title: 'Morning walk');
      await seedHabit(harness, title: 'Read ten pages');
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('nav-habits')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('More actions for Morning walk'));
      await tester.pumpAndSettle();
      expect(find.text('Edit habit'), findsOneWidget);
      expect(find.text('Delete habit'), findsOneWidget);

      await tester.tap(find.text('Delete habit'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Morning walk'), findsNothing);
      expect(find.text('Read ten pages'), findsOneWidget);
      expect(find.text('Morning walk deleted.'), findsOneWidget);
      final rows = await harness.database.select(harness.database.habits).get();
      expect(rows, hasLength(1));

      await closeApp(tester);
    });
  });

  group('discover', () {
    testWidgets('filters the catalogue, adds and undoes a suggestion',
        (tester) async {
      final harness = await pumpHabitFlow(tester);

      await tester.tap(find.text('Discover').first);
      await tester.pumpAndSettle();
      expect(find.text('A SMALL LIBRARY OF BEGINNINGS'), findsOneWidget);

      await tester.tap(find.text('Morning routine'));
      await tester.pumpAndSettle();
      final card = find.byType(SuggestionCard).first;
      final addIcon = find.descendant(
        of: card,
        matching: find.byIcon(LucideIcons.plus),
      );
      await tester.tap(addIcon);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(find.textContaining('added.'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(await harness.database.select(harness.database.habits).get(),
          hasLength(1));
      expect(
        find.descendant(of: card, matching: find.byIcon(LucideIcons.check)),
        findsOneWidget,
      );

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(await harness.database.select(harness.database.habits).get(),
          isEmpty);
      expect(
        find.descendant(of: card, matching: find.byIcon(LucideIcons.plus)),
        findsOneWidget,
      );

      await closeApp(tester);
    });
  });

  group('insights', () {
    testWidgets('statistics and calendar reflect real history', (tester) async {
      final harness = await pumpHabitFlow(tester);
      final id = await seedHabit(
        harness,
        title: 'Morning walk',
        createdOn: DateX.addDays(harness.today, -10),
      );
      await seedCompletion(harness, id, harness.today);
      await seedCompletion(harness, id, DateX.addDays(harness.today, -1));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('nav-statistics')));
      await tester.pumpAndSettle();
      expect(find.text('Statistics'), findsWidgets);
      expect(find.text('Last 7 days'), findsOneWidget);
      expect(find.text('2 of 7 check-ins'), findsOneWidget);
      expect(find.text('Consistency'), findsOneWidget);
      await tester.drag(
        find.byKey(const ValueKey('statistics-scroll')),
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
      expect(find.text('Morning walk'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('nav-calendar')));
      await tester.pumpAndSettle();
      expect(find.text('Calendar'), findsWidgets);
      expect(find.text(DateX.monthYear(harness.today)), findsOneWidget);
      expect(find.text('Completed'), findsOneWidget);
      expect(find.text('TODAY'), findsOneWidget);

      await tester.tap(find.byTooltip('Previous month'));
      await tester.pumpAndSettle();
      expect(find.text('Back to today'), findsOneWidget);
      await tester.tap(find.text('Back to today'));
      await tester.pumpAndSettle();
      expect(find.text('TODAY'), findsOneWidget);

      await closeApp(tester);
    });

    testWidgets('empty states are shown without habits', (tester) async {
      await pumpHabitFlow(tester);

      await tester.tap(find.byKey(const ValueKey('nav-statistics')));
      await tester.pumpAndSettle();
      expect(find.text('Your story starts on day one'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('nav-calendar')));
      await tester.pumpAndSettle();
      expect(find.text('No days to mark yet'), findsOneWidget);

      await closeApp(tester);
    });
  });

  group('settings', () {
    testWidgets('theme, week start, haptics and reset persist', (tester) async {
      final harness = await pumpHabitFlow(tester);

      await tester.tap(find.byKey(const ValueKey('nav-settings')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('segment-Dark')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark,
      );
      expect(harness.preferences.getString('settings.theme_mode'), 'dark');

      await tester.tap(find.byKey(const ValueKey('segment-Sunday')));
      await tester.pumpAndSettle();
      expect(harness.preferences.getInt('settings.first_day_of_week'), 7);

      final hapticsTile = find.widgetWithText(SwitchListTile, 'Haptic feedback');
      await tester.tap(
        find.descendant(of: hapticsTile, matching: find.byType(Switch)),
      );
      await tester.pumpAndSettle();
      expect(harness.preferences.getBool('settings.haptics_enabled'), isFalse);

      await scrollSettingsTo(tester, find.text('Reset preferences'));
      await tester.tap(find.text('Reset preferences'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Reset'));
      await tester.pumpAndSettle();

      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.system,
      );
      expect(harness.preferences.getString('settings.theme_mode'), isNull);
      expect(harness.preferences.getBool('settings.haptics_enabled'), isNull);
      expect(find.text('Preferences reset.'), findsOneWidget);

      await closeApp(tester);
    });

    testWidgets('notification denial explains the system setting', (tester) async {
      final harness = await pumpHabitFlow(tester);
      harness.scheduler.permissionGranted = false;

      await tester.tap(find.byKey(const ValueKey('nav-settings')));
      await tester.pumpAndSettle();

      final remindersTile =
          find.widgetWithText(SwitchListTile, 'Habit reminders');
      await tester.tap(
        find.descendant(of: remindersTile, matching: find.byType(Switch)),
      );
      await tester.pumpAndSettle();
      expect(harness.scheduler.cancelAllCalls, greaterThanOrEqualTo(1));
      expect(
        harness.preferences.getBool('settings.notifications_enabled'),
        isFalse,
      );

      await tester.tap(
        find.descendant(of: remindersTile, matching: find.byType(Switch)),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Android has notifications turned off for HabitFlow.'),
        findsOneWidget,
      );
      expect(
        harness.preferences.getBool('settings.notifications_enabled'),
        isFalse,
      );

      await tester.tap(find.widgetWithText(TextButton, 'Settings'));
      await tester.pumpAndSettle();
      expect(harness.scheduler.openSettingsCalls, 1);

      await closeApp(tester);
    });

    testWidgets('clearing all data empties the library', (tester) async {
      final harness = await pumpHabitFlow(tester);
      final id = await seedHabit(harness, title: 'Morning walk');
      await seedCompletion(harness, id, harness.today);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('nav-settings')));
      await tester.pumpAndSettle();
      await scrollSettingsTo(tester, find.text('Clear all data'));
      await tester.tap(find.text('Clear all data'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Clear data'));
      await tester.pumpAndSettle();

      expect(harness.scheduler.cancelAllCalls, greaterThanOrEqualTo(1));
      expect(await harness.database.select(harness.database.habits).get(),
          isEmpty);
      expect(
        await harness.database.select(harness.database.habitCompletions).get(),
        isEmpty,
      );
      expect(find.text('All habit data has been cleared.'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('nav-home')));
      await tester.pumpAndSettle();
      expect(find.text('Create your first habit'), findsOneWidget);

      await closeApp(tester);
    });

    testWidgets('about screen opens and returns to settings', (tester) async {
      await pumpHabitFlow(tester);

      await tester.tap(find.byKey(const ValueKey('nav-settings')));
      await tester.pumpAndSettle();
      await scrollSettingsTo(tester, find.text('About & privacy'));
      await tester.tap(find.text('About & privacy'));
      await tester.pumpAndSettle();

      expect(find.text('PRIVACY POLICY'), findsOneWidget);
      expect(find.textContaining('Version'), findsOneWidget);
      expect(find.text('HabitFlow'), findsWidgets);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsWidgets);

      await closeApp(tester);
    });
  });

  group('navigation and resilience', () {
    testWidgets('the add button only exists on the two library tabs',
        (tester) async {
      await pumpHabitFlow(tester);
      expect(find.byKey(const ValueKey('add-habit')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('nav-habits')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('add-habit')), findsOneWidget);

      for (final tab in ['statistics', 'calendar', 'settings']) {
        await tester.tap(find.byKey(ValueKey('nav-$tab')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('add-habit')), findsNothing);
      }

      await closeApp(tester);
    });

    testWidgets('editing a habit by id loads a single app bar', (tester) async {
      final harness = await pumpHabitFlow(tester);
      final id = await seedHabit(harness, title: 'Morning walk');
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      );
      unawaited(container.read(routerProvider).push('/habit/$id/edit'));
      await tester.pumpAndSettle();

      expect(find.byType(AppBar), findsOneWidget);
      expect(find.text('Edit habit'), findsOneWidget);
      expect(find.textContaining('Refine your'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(AppBar), findsNothing);

      await closeApp(tester);
    });

    testWidgets('a compact phone has no layout overflows', (tester) async {
      await pumpHabitFlow(tester, surfaceSize: const Size(360, 640));
      expect(tester.takeException(), isNull);

      for (final tab in ['habits', 'statistics', 'calendar', 'settings']) {
        await tester.tap(find.byKey(ValueKey('nav-$tab')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: tab);
      }

      await tester.tap(find.byKey(const ValueKey('nav-home')));
      await tester.pumpAndSettle();
      await openAddHabit(tester);
      expect(tester.takeException(), isNull);
      await tester.enterText(find.byType(TextFormField).first, 'Tiny screen');
      await saveHabit(tester);
      expect(tester.takeException(), isNull);

      await closeApp(tester);
    });
  });
}
