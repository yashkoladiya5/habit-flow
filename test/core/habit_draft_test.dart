import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/core/constants/app_enums.dart';
import 'package:habitflow/data/models/habit_draft.dart';

HabitDraft draft({
  String title = 'Read ten pages',
  String? description = 'A small daily reading habit.',
  HabitFrequency frequency = HabitFrequency.daily,
  Set<int> weekdays = const {},
  bool reminderEnabled = false,
  int? reminderMinutes,
}) {
  return HabitDraft(
    title: title,
    description: description,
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
  group('normalisation', () {
    test('trims the title and folds an empty note to null', () {
      final value = draft(title: '  Walk  ', description: '   ');
      expect(value.normalizedTitle, 'Walk');
      expect(value.normalizedDescription, isNull);
    });

    test('keeps a trimmed note', () {
      expect(draft(description: '  Ten pages  ').normalizedDescription,
          'Ten pages');
    });

    test('daily habits normalise to every weekday', () {
      expect(
        draft(weekdays: const {1, 3}).normalizedWeekdays,
        {1, 2, 3, 4, 5, 6, 7},
      );
    });

    test('custom habits keep only valid weekdays', () {
      final value = draft(
        frequency: HabitFrequency.custom,
        weekdays: const {1, 3, 9, -1},
      );
      expect(value.normalizedWeekdays, {1, 3});
    });
  });

  group('validation', () {
    test('requires a non-blank title', () {
      expect(HabitValidators.title(null), isNotNull);
      expect(HabitValidators.title('   '), isNotNull);
      expect(HabitValidators.title('A'), isNull);
    });

    test('caps the title at the shared limit', () {
      expect(HabitValidators.title('a' * HabitLimits.titleMax), isNull);
      expect(HabitValidators.title('a' * (HabitLimits.titleMax + 1)), isNotNull);
    });

    test('caps the note at the shared limit', () {
      expect(HabitValidators.description(null), isNull);
      expect(HabitValidators.description('a' * HabitLimits.descriptionMax),
          isNull);
      expect(
        HabitValidators.description('a' * (HabitLimits.descriptionMax + 1)),
        isNotNull,
      );
    });

    test('custom cadence needs at least one day', () {
      expect(HabitValidators.weekdays(HabitFrequency.custom, const {}),
          isNotNull);
      expect(HabitValidators.weekdays(HabitFrequency.custom, const {1}), isNull);
      expect(HabitValidators.weekdays(HabitFrequency.daily, const {}), isNull);
    });

    test('rejects out-of-range weekdays', () {
      expect(HabitValidators.weekdays(HabitFrequency.custom, const {0}),
          isNotNull);
      expect(HabitValidators.weekdays(HabitFrequency.custom, const {8}),
          isNotNull);
    });

    test('reminders require a valid minute of day', () {
      expect(HabitValidators.reminder(false, null), isNull);
      expect(HabitValidators.reminder(true, null), isNotNull);
      expect(HabitValidators.reminder(true, -1), isNotNull);
      expect(HabitValidators.reminder(true, 24 * 60), isNotNull);
      expect(HabitValidators.reminder(true, 0), isNull);
      expect(HabitValidators.reminder(true, 23 * 60 + 59), isNull);
    });

    test('assertValid throws for an invalid draft', () {
      expect(() => draft(title: '  ').assertValid(), throwsArgumentError);
      expect(() => draft().assertValid(), returnsNormally);
    });
  });

  group('copyWith', () {
    test('clears the note and reminder explicitly', () {
      final base = HabitDraft(
        title: 'Read',
        description: 'Note',
        category: HabitCategory.learning,
        iconKey: 'bookOpen',
        colorValue: 1,
        frequency: HabitFrequency.daily,
        weekdays: const {1},
        reminderEnabled: true,
        reminderMinutes: 480,
      );
      final cleared = base.copyWith(
        clearDescription: true,
        clearReminder: true,
      );
      expect(cleared.description, isNull);
      expect(cleared.reminderMinutes, isNull);
      expect(cleared.reminderEnabled, isFalse);
    });
  });
}
