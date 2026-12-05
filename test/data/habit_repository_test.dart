import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/core/constants/app_enums.dart';
import 'package:habitflow/data/database/app_database.dart';
import 'package:habitflow/data/models/habit_draft.dart';
import 'package:habitflow/data/repositories/habit_repository.dart';

HabitDraft buildDraft({
  String title = 'Read ten pages',
  HabitFrequency frequency = HabitFrequency.daily,
  Set<int> weekdays = const {1, 2, 3, 4, 5, 6, 7},
  bool reminderEnabled = false,
  int? reminderMinutes,
}) {
  return HabitDraft(
    title: title,
    description: 'A small daily reading habit.',
    category: HabitCategory.learning,
    iconKey: 'bookOpen',
    colorValue: 0xFFC29A55,
    frequency: frequency,
    weekdays: weekdays,
    reminderEnabled: reminderEnabled,
    reminderMinutes: reminderMinutes,
  );
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase database;
  late HabitRepository repository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = HabitRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('creates a habit and exposes it through the active stream', () async {
    final id = await repository.createHabit(buildDraft());
    final habits = await repository.activeHabitsOnce();
    expect(habits, hasLength(1));
    expect(habits.single.id, id);
    expect(habits.single.title, 'Read ten pages');
    expect(habits.single.category, 'learning');
    expect(habits.single.frequency, 'daily');
    expect(habits.single.weekdays, '1,2,3,4,5,6,7');
    expect(habits.single.weekdaySet, {1, 2, 3, 4, 5, 6, 7});

    final fromStream = await repository.watchActiveHabits().first;
    expect(fromStream, hasLength(1));
  });

  test('rejects invalid drafts before writing', () async {
    expect(
      () => repository.createHabit(buildDraft(title: '   ')),
      throwsA(isA<ArgumentError>()),
    );
    expect(
      () => repository.createHabit(
        buildDraft(frequency: HabitFrequency.custom, weekdays: const {}),
      ),
      throwsA(isA<ArgumentError>()),
    );
    expect(await repository.activeHabitsOnce(), isEmpty);
  });

  test('updates habits without losing creation metadata or history', () async {
    final id = await repository.createHabit(buildDraft());
    final original = (await repository.activeHabitsOnce()).single;
    await repository.toggleCompletion(id, DateTime(2026, 1, 15));

    await repository.updateHabit(id, buildDraft(title: '  Read twenty pages  '));
    final updated = (await repository.activeHabitsOnce()).single;
    expect(updated.title, 'Read twenty pages');
    expect(updated.createdAt, original.createdAt);
    expect(await repository.watchCompletions().first, hasLength(1));
  });

  test('reminders are stored only while enabled', () async {
    final id = await repository.createHabit(
      buildDraft(reminderEnabled: true, reminderMinutes: 7 * 60 + 15),
    );
    var habit = (await repository.activeHabitsOnce()).single;
    expect(habit.reminderEnabled, isTrue);
    expect(habit.reminderMinutes, 7 * 60 + 15);

    await repository.updateHabit(
      id,
      buildDraft(reminderMinutes: 7 * 60 + 15),
    );
    habit = (await repository.activeHabitsOnce()).single;
    expect(habit.reminderEnabled, isFalse);
    expect(habit.reminderMinutes, isNull);
  });

  test('custom weekdays are stored sorted and validated', () async {
    final id = await repository.createHabit(
      buildDraft(
        frequency: HabitFrequency.custom,
        weekdays: const {5, 1, 3},
      ),
    );
    final habit = (await repository.activeHabitsOnce()).single;
    expect(habit.weekdays, '1,3,5');
    expect(habit.weekdaySet, {1, 3, 5});

    expect(
      () => repository.createHabit(
        buildDraft(frequency: HabitFrequency.custom, weekdays: const {0, 2}),
      ),
      throwsA(isA<ArgumentError>()),
    );
    expect(await repository.activeHabitsOnce(), hasLength(1));
    expect(id, greaterThan(0));
  });

  test('toggling one habit never touches another', () async {
    final first = await repository.createHabit(buildDraft(title: 'Read'));
    final second = await repository.createHabit(buildDraft(title: 'Walk'));
    final date = DateTime(2026, 2);

    expect(await repository.toggleCompletion(first, date), isTrue);
    final rows = await database.select(database.habitCompletions).get();
    expect(rows, hasLength(1));
    expect(rows.single.habitId, first);
    expect(rows.single.habitId, isNot(second));

    final ids = await repository.activeHabitsOnce();
    expect(ids, hasLength(2));
  });

  test('deleting one habit keeps the other and its history', () async {
    final first = await repository.createHabit(buildDraft(title: 'Read'));
    final second = await repository.createHabit(buildDraft(title: 'Walk'));
    await repository.toggleCompletion(first, DateTime(2026, 2));
    await repository.toggleCompletion(second, DateTime(2026, 2));

    await repository.deleteHabit(first);
    final habits = await repository.activeHabitsOnce();
    expect(habits, hasLength(1));
    expect(habits.single.id, second);
    final completions = await repository.watchCompletions().first;
    expect(completions, hasLength(1));
    expect(completions.single.habitId, second);
  });

  test('inactive habits are hidden from the library but remain addressable', () async {
    final id = await repository.createHabit(buildDraft());
    await (database.update(database.habits)
          ..where((tbl) => tbl.id.equals(id)))
        .write(const HabitsCompanion(isActive: Value(false)));

    expect(await repository.activeHabitsOnce(), isEmpty);
    expect(await repository.watchActiveHabits().first, isEmpty);
    expect(await repository.habitById(id), isNotNull);
  });

  test('toggle adds, removes and never duplicates a completion', () async {
    final id = await repository.createHabit(buildDraft());
    final date = DateTime(2026, 1, 15);

    expect(await repository.toggleCompletion(id, date), isTrue);
    var rows = await database.select(database.habitCompletions).get();
    expect(rows, hasLength(1));
    expect(rows.single.dateKey, '2026-01-15');

    expect(await repository.toggleCompletion(id, date), isFalse);
    rows = await database.select(database.habitCompletions).get();
    expect(rows, isEmpty);

    await repository.toggleCompletion(id, DateTime(2026, 1, 16, 8));
    rows = await database.select(database.habitCompletions).get();
    expect(rows, hasLength(1));
    expect(rows.single.dateKey, '2026-01-16');

    // The same calendar day is the same record, so a second toggle undoes it.
    await repository.toggleCompletion(id, DateTime(2026, 1, 16, 23, 59));
    rows = await database.select(database.habitCompletions).get();
    expect(rows, isEmpty);
  });

  test('database unique index rejects duplicate rows', () async {
    final id = await repository.createHabit(buildDraft());
    Future<void> insert() {
      return database.into(database.habitCompletions).insert(
            HabitCompletionsCompanion.insert(
              habitId: id,
              dateKey: '2026-01-15',
              completedAt: DateTime(2026, 1, 15, 8),
            ),
          );
    }

    await insert();
    await expectLater(insert(), throwsA(isA<Exception>()));
    expect(
      await database.select(database.habitCompletions).get(),
      hasLength(1),
    );
  });

  test('deleting a habit cascades to its completions', () async {
    final id = await repository.createHabit(buildDraft());
    await repository.toggleCompletion(id, DateTime(2026, 1, 15));
    expect(
      await database.select(database.habitCompletions).get(),
      hasLength(1),
    );

    await repository.deleteHabit(id);
    expect(await repository.activeHabitsOnce(), isEmpty);
    expect(
      await database.select(database.habitCompletions).get(),
      isEmpty,
    );
  });

  test('clearAllData removes habits and completions', () async {
    final first = await repository.createHabit(buildDraft());
    final second = await repository.createHabit(buildDraft(title: 'Walk'));
    await repository.toggleCompletion(first, DateTime(2026, 1, 15));
    await repository.toggleCompletion(second, DateTime(2026, 1, 15));

    await repository.clearAllData();
    expect(await repository.activeHabitsOnce(), isEmpty);
    expect(await repository.watchCompletions().first, isEmpty);
  });

  test('stored habits and completions survive a database reopen', () async {
    final directory = await Directory.systemTemp.createTemp('habitflow_db_');
    final file = File('${directory.path}/habits.sqlite');
    var persisted = AppDatabase.forTesting(NativeDatabase(file));
    var repo = HabitRepository(persisted);
    try {
      final id = await repo.createHabit(
        buildDraft(
          reminderEnabled: true,
          reminderMinutes: 8 * 60,
        ),
      );
      await repo.toggleCompletion(id, DateTime(2026, 1, 15));
      await persisted.close();

      persisted = AppDatabase.forTesting(NativeDatabase(file));
      repo = HabitRepository(persisted);
      final habits = await repo.activeHabitsOnce();
      final completions = await repo.watchCompletions().first;
      expect(habits, hasLength(1));
      expect(habits.single.reminderEnabled, isTrue);
      expect(habits.single.reminderMinutes, 8 * 60);
      expect(completions, hasLength(1));
      expect(completions.single.dateKey, '2026-01-15');
    } finally {
      await persisted.close();
      await directory.delete(recursive: true);
    }
  });
}
