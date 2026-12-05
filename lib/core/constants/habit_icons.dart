import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class HabitIconOption {
  const HabitIconOption(this.key, this.label, this.icon);

  final String key;
  final String label;
  final IconData icon;
}

/// A deliberately small, consistent icon set used for habits and Discover
/// suggestions. Keys are persisted in the database, so they must remain stable.
const List<HabitIconOption> habitIconOptions = [
  HabitIconOption('leaf', 'Leaf', LucideIcons.leaf),
  HabitIconOption('sun', 'Sun', LucideIcons.sun),
  HabitIconOption('moon', 'Moon', LucideIcons.moon),
  HabitIconOption('droplets', 'Water', LucideIcons.droplets),
  HabitIconOption('dumbbell', 'Workout', LucideIcons.dumbbell),
  HabitIconOption('footprints', 'Walking', LucideIcons.footprints),
  HabitIconOption('bike', 'Cycling', LucideIcons.bike),
  HabitIconOption('apple', 'Nutrition', LucideIcons.apple),
  HabitIconOption('salad', 'Healthy food', LucideIcons.salad),
  HabitIconOption('bed', 'Sleep', LucideIcons.bed),
  HabitIconOption('brain', 'Mind', LucideIcons.brain),
  HabitIconOption('bookOpen', 'Reading', LucideIcons.bookOpen),
  HabitIconOption('penLine', 'Writing', LucideIcons.penLine),
  HabitIconOption('notebookPen', 'Journal', LucideIcons.notebookPen),
  HabitIconOption('code', 'Coding', LucideIcons.code),
  HabitIconOption('languages', 'Language', LucideIcons.languages),
  HabitIconOption('target', 'Focus', LucideIcons.target),
  HabitIconOption('sparkles', 'Mindfulness', LucideIcons.sparkles),
  HabitIconOption('heartPulse', 'Wellbeing', LucideIcons.heartPulse),
  HabitIconOption('timer', 'Timer', LucideIcons.timer),
  HabitIconOption('coffee', 'Coffee', LucideIcons.coffee),
  HabitIconOption('music', 'Music', LucideIcons.music),
  HabitIconOption('wallet', 'Money', LucideIcons.wallet),
  HabitIconOption('users', 'Family', LucideIcons.users),
  HabitIconOption('smile', 'Gratitude', LucideIcons.smile),
  HabitIconOption('wind', 'Breathing', LucideIcons.wind),
  HabitIconOption('feather', 'Light', LucideIcons.feather),
  HabitIconOption('compass', 'Outdoors', LucideIcons.compass),
];

HabitIconOption habitIconFor(String? key) {
  return habitIconOptions.firstWhere(
    (option) => option.key == key,
    orElse: () => habitIconOptions.first,
  );
}

/// Curated accent colours that sit comfortably on both light and dark surfaces.
const List<Color> habitAccentColors = [
  Color(0xFF668B70),
  Color(0xFFC0785A),
  Color(0xFFC29A55),
  Color(0xFF6D8CA8),
  Color(0xFF9180A3),
  Color(0xFFB26A76),
  Color(0xFF5F8F8B),
  Color(0xFFA98467),
];
