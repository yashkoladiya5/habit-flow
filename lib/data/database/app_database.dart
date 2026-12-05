import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

class Habits extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1, max: 60)();
  TextColumn get description => text().nullable()();
  TextColumn get category => text()();
  TextColumn get iconKey => text()();
  IntColumn get colorValue => integer()();
  TextColumn get frequency => text()();
  TextColumn get weekdays => text().withDefault(const Constant(''))();
  BoolColumn get reminderEnabled =>
      boolean().withDefault(const Constant(false))();
  IntColumn get reminderMinutes => integer().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
}

@TableIndex(name: 'habit_completions_date', columns: {#dateKey})
class HabitCompletions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get habitId =>
      integer().references(Habits, #id, onDelete: KeyAction.cascade)();
  TextColumn get dateKey => text().withLength(min: 10, max: 10)();
  DateTimeColumn get completedAt => dateTime()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
        {habitId, dateKey},
      ];
}

@DriftDatabase(tables: [Habits, HabitCompletions])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'habitflow'));

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator migrator) async {
        await migrator.createAll();
      },
      onUpgrade: (Migrator migrator, int from, int to) async {
        // Schema version 1 is the first public release. Future upgrades should
        // step through each version here so user data survives app updates.
        if (from < to) {
          throw UnsupportedError(
            'No migration registered from schema $from to $to.',
          );
        }
      },
      beforeOpen: (details) async {
        await customStatement('PRAGMA foreign_keys = ON');
      },
    );
  }
}
