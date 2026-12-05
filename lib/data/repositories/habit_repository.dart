import 'package:drift/drift.dart';

import '../../core/constants/app_enums.dart';
import '../../core/utils/date_x.dart';
import '../database/app_database.dart';
import '../models/habit_draft.dart';

class HabitRepository {
  HabitRepository(this._db);

  final AppDatabase _db;

  Stream<List<Habit>> watchActiveHabits() {
    final query = _db.select(_db.habits)
      ..where((tbl) => tbl.isActive.equals(true))
      ..orderBy([
        (tbl) => OrderingTerm.asc(tbl.createdAt),
        (tbl) => OrderingTerm.asc(tbl.id),
      ]);
    return query.watch();
  }

  Stream<List<HabitCompletion>> watchCompletions() {
    final query = _db.select(_db.habitCompletions)
      ..orderBy([(tbl) => OrderingTerm.desc(tbl.dateKey)]);
    return query.watch();
  }

  Future<List<Habit>> activeHabitsOnce() {
    final query = _db.select(_db.habits)
      ..where((tbl) => tbl.isActive.equals(true))
      ..orderBy([(tbl) => OrderingTerm.asc(tbl.createdAt)]);
    return query.get();
  }

  Future<Habit?> habitById(int id) {
    final query = _db.select(_db.habits)..where((tbl) => tbl.id.equals(id));
    return query.getSingleOrNull();
  }

  Future<int> createHabit(HabitDraft draft) {
    draft.assertValid();
    return _db.into(_db.habits).insert(
          HabitsCompanion.insert(
            title: draft.normalizedTitle,
            description: Value(draft.normalizedDescription),
            category: draft.category.name,
            iconKey: draft.iconKey,
            colorValue: draft.colorValue,
            frequency: draft.frequency.name,
            weekdays: Value(_encodeWeekdays(draft.normalizedWeekdays)),
            reminderEnabled: Value(draft.reminderEnabled),
            reminderMinutes: Value(
              draft.reminderEnabled ? draft.reminderMinutes : null,
            ),
            createdAt: DateTime.now(),
          ),
        );
  }

  Future<void> updateHabit(int id, HabitDraft draft) {
    draft.assertValid();
    return (_db.update(_db.habits)..where((tbl) => tbl.id.equals(id))).write(
      HabitsCompanion(
        title: Value(draft.normalizedTitle),
        description: Value(draft.normalizedDescription),
        category: Value(draft.category.name),
        iconKey: Value(draft.iconKey),
        colorValue: Value(draft.colorValue),
        frequency: Value(draft.frequency.name),
        weekdays: Value(_encodeWeekdays(draft.normalizedWeekdays)),
        reminderEnabled: Value(draft.reminderEnabled),
        reminderMinutes: Value(
          draft.reminderEnabled ? draft.reminderMinutes : null,
        ),
      ),
    );
  }

  Future<void> deleteHabit(int id) {
    return (_db.delete(_db.habits)..where((tbl) => tbl.id.equals(id))).go();
  }

  /// Adds a completion for [date], or removes it when one already exists.
  /// The unique index on (habit_id, date_key) is the final guard against
  /// duplicate records.
  Future<bool> toggleCompletion(int habitId, DateTime date) {
    return _db.transaction(() async {
      final key = DateX.key(date);
      final existing = await (_db.select(_db.habitCompletions)
            ..where(
              (tbl) =>
                  tbl.habitId.equals(habitId) & tbl.dateKey.equals(key),
            ))
          .getSingleOrNull();
      if (existing != null) {
        await (_db.delete(_db.habitCompletions)
              ..where((tbl) => tbl.id.equals(existing.id)))
            .go();
        return false;
      }
      await _db.into(_db.habitCompletions).insert(
            HabitCompletionsCompanion.insert(
              habitId: habitId,
              dateKey: key,
              completedAt: DateTime.now(),
            ),
            mode: InsertMode.insertOrIgnore,
          );
      return true;
    });
  }

  Future<void> clearAllData() {
    return _db.transaction(() async {
      await _db.delete(_db.habitCompletions).go();
      await _db.delete(_db.habits).go();
    });
  }

  static String _encodeWeekdays(Set<int> weekdays) {
    final sorted = weekdays.toList()..sort();
    return sorted.join(',');
  }
}

extension HabitRowX on Habit {
  HabitCategory get categoryValue => HabitCategory.fromStorage(category);

  HabitFrequency get frequencyValue => HabitFrequency.fromStorage(frequency);

  Set<int> get weekdaySet {
    if (weekdays.trim().isEmpty) return const {};
    return weekdays
        .split(',')
        .map((value) => int.tryParse(value.trim()))
        .whereType<int>()
        .where((day) => day >= 1 && day <= 7)
        .toSet();
  }

  DateTime get createdOn => DateX.day(createdAt);
}
