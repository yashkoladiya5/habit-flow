import '../../core/constants/app_enums.dart';

/// Validation limits shared by the form, the draft model and the database
/// repository. Keeping them in one place prevents invalid rows from slipping in.
abstract final class HabitLimits {
  static const int titleMax = 60;
  static const int descriptionMax = 240;
}

class HabitDraft {
  const HabitDraft({
    required this.title,
    required this.category,
    required this.iconKey,
    required this.colorValue,
    required this.frequency,
    required this.weekdays,
    this.description,
    this.reminderEnabled = false,
    this.reminderMinutes,
  });

  final String title;
  final String? description;
  final HabitCategory category;
  final String iconKey;
  final int colorValue;
  final HabitFrequency frequency;
  final Set<int> weekdays;
  final bool reminderEnabled;
  final int? reminderMinutes;

  HabitDraft copyWith({
    String? title,
    String? description,
    HabitCategory? category,
    String? iconKey,
    int? colorValue,
    HabitFrequency? frequency,
    Set<int>? weekdays,
    bool? reminderEnabled,
    int? reminderMinutes,
    bool clearDescription = false,
    bool clearReminder = false,
  }) {
    return HabitDraft(
      title: title ?? this.title,
      description: clearDescription ? null : (description ?? this.description),
      category: category ?? this.category,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      frequency: frequency ?? this.frequency,
      weekdays: weekdays ?? this.weekdays,
      reminderEnabled:
          clearReminder ? false : (reminderEnabled ?? this.reminderEnabled),
      reminderMinutes:
          clearReminder ? null : (reminderMinutes ?? this.reminderMinutes),
    );
  }

  String get normalizedTitle => title.trim();

  String? get normalizedDescription {
    final trimmed = description?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  Set<int> get normalizedWeekdays => frequency == HabitFrequency.daily
      ? const {1, 2, 3, 4, 5, 6, 7}
      : (weekdays.toSet()..removeWhere((day) => day < 1 || day > 7));

  String? validate() {
    final titleError = HabitValidators.title(title);
    if (titleError != null) return titleError;
    final descriptionError = HabitValidators.description(description);
    if (descriptionError != null) return descriptionError;
    final weekdayError = HabitValidators.weekdays(frequency, weekdays);
    if (weekdayError != null) return weekdayError;
    final reminderError =
        HabitValidators.reminder(reminderEnabled, reminderMinutes);
    if (reminderError != null) return reminderError;
    return null;
  }

  void assertValid() {
    final error = validate();
    if (error != null) {
      throw ArgumentError.value(error, 'HabitDraft', 'Invalid habit');
    }
  }
}

abstract final class HabitValidators {
  static String? title(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Give your habit a name.';
    if (trimmed.length > HabitLimits.titleMax) {
      return 'Keep the name under ${HabitLimits.titleMax} characters.';
    }
    return null;
  }

  static String? description(String? value) {
    if (value == null) return null;
    if (value.trim().length > HabitLimits.descriptionMax) {
      return 'Keep the note under ${HabitLimits.descriptionMax} characters.';
    }
    return null;
  }

  static String? weekdays(HabitFrequency frequency, Set<int> weekdays) {
    if (frequency == HabitFrequency.custom && weekdays.isEmpty) {
      return 'Choose at least one day.';
    }
    if (weekdays.any((day) => day < 1 || day > 7)) {
      return 'One of the selected days is invalid.';
    }
    return null;
  }

  static String? reminder(bool enabled, int? minutes) {
    if (!enabled) return null;
    if (minutes == null) return 'Choose a reminder time.';
    if (minutes < 0 || minutes > 1439) return 'Choose a valid reminder time.';
    return null;
  }
}
