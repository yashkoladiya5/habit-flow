import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// The six habit categories available to the user.
enum HabitCategory {
  health,
  fitness,
  productivity,
  learning,
  personalGrowth,
  lifestyle;

  static HabitCategory fromStorage(String? value) {
    return HabitCategory.values.firstWhere(
      (category) => category.name == value,
      orElse: () => HabitCategory.health,
    );
  }
}

extension HabitCategoryMeta on HabitCategory {
  String get label => switch (this) {
        HabitCategory.health => 'Health',
        HabitCategory.fitness => 'Fitness',
        HabitCategory.productivity => 'Productivity',
        HabitCategory.learning => 'Learning',
        HabitCategory.personalGrowth => 'Personal growth',
        HabitCategory.lifestyle => 'Lifestyle',
      };

  IconData get icon => switch (this) {
        HabitCategory.health => LucideIcons.heartPulse,
        HabitCategory.fitness => LucideIcons.dumbbell,
        HabitCategory.productivity => LucideIcons.target,
        HabitCategory.learning => LucideIcons.bookOpen,
        HabitCategory.personalGrowth => LucideIcons.sparkles,
        HabitCategory.lifestyle => LucideIcons.coffee,
      };

  Color get color => switch (this) {
        HabitCategory.health => const Color(0xFF5F8F7B),
        HabitCategory.fitness => const Color(0xFFC0785A),
        HabitCategory.productivity => const Color(0xFFC29A55),
        HabitCategory.learning => const Color(0xFF6D8CA8),
        HabitCategory.personalGrowth => const Color(0xFF9180A3),
        HabitCategory.lifestyle => const Color(0xFFA98467),
      };
}

enum HabitFrequency {
  daily,
  custom;

  static HabitFrequency fromStorage(String? value) {
    return HabitFrequency.values.firstWhere(
      (frequency) => frequency.name == value,
      orElse: () => HabitFrequency.daily,
    );
  }

  String get label => switch (this) {
        HabitFrequency.daily => 'Every day',
        HabitFrequency.custom => 'Specific days',
      };
}

const List<String> weekdayShortLabels = [
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];

const List<String> weekdayNarrowLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

String weekdaySentence(Set<int> weekdays) {
  if (weekdays.isEmpty) return 'No days selected';
  if (weekdays.length == 7) return 'Every day';
  const weekdaysOnly = {1, 2, 3, 4, 5};
  if (weekdays.length == 5 && weekdays.containsAll(weekdaysOnly)) {
    return 'Weekdays';
  }
  const weekend = {6, 7};
  if (weekdays.length == 2 && weekdays.containsAll(weekend)) {
    return 'Weekends';
  }
  final sorted = weekdays.toList()..sort();
  return sorted.map((day) => weekdayShortLabels[day - 1]).join(', ');
}

/// Categories used only by the bundled Discover catalogue.
enum DiscoverCategory {
  morningRoutine,
  health,
  fitness,
  productivity,
  reading,
  learning,
  personalDevelopment;

  String get label => switch (this) {
        DiscoverCategory.morningRoutine => 'Morning routine',
        DiscoverCategory.health => 'Health',
        DiscoverCategory.fitness => 'Fitness',
        DiscoverCategory.productivity => 'Productivity',
        DiscoverCategory.reading => 'Reading',
        DiscoverCategory.learning => 'Learning',
        DiscoverCategory.personalDevelopment => 'Personal development',
      };
}
