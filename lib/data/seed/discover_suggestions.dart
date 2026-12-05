import '../../core/constants/app_enums.dart';
import '../../core/constants/habit_icons.dart';
import '../models/habit_draft.dart';

class DiscoverSuggestion {
  const DiscoverSuggestion({
    required this.id,
    required this.title,
    required this.description,
    required this.discoverCategory,
    required this.category,
    required this.iconKey,
    required this.colorValue,
  });

  final String id;
  final String title;
  final String description;
  final DiscoverCategory discoverCategory;
  final HabitCategory category;
  final String iconKey;
  final int colorValue;

  HabitDraft toDraft() {
    return HabitDraft(
      title: title,
      description: description,
      category: category,
      iconKey: iconKey,
      colorValue: colorValue,
      frequency: HabitFrequency.daily,
      weekdays: const {1, 2, 3, 4, 5, 6, 7},
    );
  }
}

/// Bundled with the app. No network request is ever made to fetch these.
const List<DiscoverSuggestion> discoverSuggestions = [
  DiscoverSuggestion(
    id: 'wake-early',
    title: 'Wake up 30 minutes earlier',
    description: 'A calmer start, before the day asks anything of you.',
    discoverCategory: DiscoverCategory.morningRoutine,
    category: HabitCategory.lifestyle,
    iconKey: 'sun',
    colorValue: 0xFFC29A55,
  ),
  DiscoverSuggestion(
    id: 'make-bed',
    title: 'Make the bed',
    description: 'A two-minute win that makes the whole room feel settled.',
    discoverCategory: DiscoverCategory.morningRoutine,
    category: HabitCategory.lifestyle,
    iconKey: 'bed',
    colorValue: 0xFFA98467,
  ),
  DiscoverSuggestion(
    id: 'morning-light',
    title: 'Get ten minutes of morning light',
    description: 'Step outside or sit by a window before opening your phone.',
    discoverCategory: DiscoverCategory.morningRoutine,
    category: HabitCategory.health,
    iconKey: 'sun',
    colorValue: 0xFFC29A55,
  ),
  DiscoverSuggestion(
    id: 'screen-free-morning',
    title: 'Phone-free first hour',
    description: 'Let your attention belong to you before the world gets it.',
    discoverCategory: DiscoverCategory.morningRoutine,
    category: HabitCategory.personalGrowth,
    iconKey: 'feather',
    colorValue: 0xFF9180A3,
  ),
  DiscoverSuggestion(
    id: 'drink-water',
    title: 'Drink more water',
    description: 'Keep a glass nearby and finish it before each meal.',
    discoverCategory: DiscoverCategory.health,
    category: HabitCategory.health,
    iconKey: 'droplets',
    colorValue: 0xFF6D8CA8,
  ),
  DiscoverSuggestion(
    id: 'sleep-on-time',
    title: 'Lights out on time',
    description: 'Set a gentle cutoff and give tomorrow a rested version of you.',
    discoverCategory: DiscoverCategory.health,
    category: HabitCategory.health,
    iconKey: 'moon',
    colorValue: 0xFF6D8CA8,
  ),
  DiscoverSuggestion(
    id: 'floss',
    title: 'Floss before bed',
    description: 'A tiny habit your future self will quietly thank you for.',
    discoverCategory: DiscoverCategory.health,
    category: HabitCategory.health,
    iconKey: 'smile',
    colorValue: 0xFF5F8F7B,
  ),
  DiscoverSuggestion(
    id: 'walk',
    title: 'Take a 20-minute walk',
    description: 'No pace to hit. Just fresh air and a little movement.',
    discoverCategory: DiscoverCategory.fitness,
    category: HabitCategory.fitness,
    iconKey: 'footprints',
    colorValue: 0xFF668B70,
  ),
  DiscoverSuggestion(
    id: 'strength',
    title: 'Move with intention',
    description: 'A short strength or mobility session counts. Ten minutes is enough.',
    discoverCategory: DiscoverCategory.fitness,
    category: HabitCategory.fitness,
    iconKey: 'dumbbell',
    colorValue: 0xFFC0785A,
  ),
  DiscoverSuggestion(
    id: 'stretch',
    title: 'Stretch for five minutes',
    description: 'Unwind the places where the day has made you narrow.',
    discoverCategory: DiscoverCategory.fitness,
    category: HabitCategory.fitness,
    iconKey: 'wind',
    colorValue: 0xFF9180A3,
  ),
  DiscoverSuggestion(
    id: 'cycle',
    title: 'Ride your bike',
    description: 'A commute, an errand or a loop around the block — all of it counts.',
    discoverCategory: DiscoverCategory.fitness,
    category: HabitCategory.fitness,
    iconKey: 'bike',
    colorValue: 0xFF5F8F7B,
  ),
  DiscoverSuggestion(
    id: 'plan-day',
    title: 'Plan the day in three lines',
    description: 'Pick the three things that would make today feel complete.',
    discoverCategory: DiscoverCategory.productivity,
    category: HabitCategory.productivity,
    iconKey: 'penLine',
    colorValue: 0xFFC29A55,
  ),
  DiscoverSuggestion(
    id: 'deep-work',
    title: 'One focused session',
    description: 'Twenty-five minutes, one task, notifications out of sight.',
    discoverCategory: DiscoverCategory.productivity,
    category: HabitCategory.productivity,
    iconKey: 'timer',
    colorValue: 0xFFC0785A,
  ),
  DiscoverSuggestion(
    id: 'inbox',
    title: 'Clear the inbox',
    description: 'Process what needs a reply. Archive the rest without guilt.',
    discoverCategory: DiscoverCategory.productivity,
    category: HabitCategory.productivity,
    iconKey: 'target',
    colorValue: 0xFF6D8CA8,
  ),
  DiscoverSuggestion(
    id: 'tidy-desk',
    title: 'Reset your workspace',
    description: 'Five minutes before you stop working, put the day back in order.',
    discoverCategory: DiscoverCategory.productivity,
    category: HabitCategory.lifestyle,
    iconKey: 'layers',
    colorValue: 0xFFA98467,
  ),
  DiscoverSuggestion(
    id: 'read-pages',
    title: 'Read ten pages',
    description: 'Small and repeatable beats ambitious and occasional.',
    discoverCategory: DiscoverCategory.reading,
    category: HabitCategory.learning,
    iconKey: 'bookOpen',
    colorValue: 0xFFC29A55,
  ),
  DiscoverSuggestion(
    id: 'read-fiction',
    title: 'Read for pleasure',
    description: 'A chapter of something you love, with no other purpose.',
    discoverCategory: DiscoverCategory.reading,
    category: HabitCategory.lifestyle,
    iconKey: 'coffee',
    colorValue: 0xFFA98467,
  ),
  DiscoverSuggestion(
    id: 'language',
    title: 'Practice a language',
    description: 'Ten focused minutes, the same time each day, builds real recall.',
    discoverCategory: DiscoverCategory.learning,
    category: HabitCategory.learning,
    iconKey: 'languages',
    colorValue: 0xFF6D8CA8,
  ),
  DiscoverSuggestion(
    id: 'code',
    title: 'Write a little code',
    description: 'One small exercise a day compounds faster than a weekend sprint.',
    discoverCategory: DiscoverCategory.learning,
    category: HabitCategory.learning,
    iconKey: 'code',
    colorValue: 0xFF668B70,
  ),
  DiscoverSuggestion(
    id: 'instrument',
    title: 'Practice an instrument',
    description: 'Fifteen minutes of deliberate practice, with your phone elsewhere.',
    discoverCategory: DiscoverCategory.learning,
    category: HabitCategory.learning,
    iconKey: 'music',
    colorValue: 0xFF9180A3,
  ),
  DiscoverSuggestion(
    id: 'gratitude',
    title: 'Name three good things',
    description: 'Not journaling. Just three specific things worth noticing.',
    discoverCategory: DiscoverCategory.personalDevelopment,
    category: HabitCategory.personalGrowth,
    iconKey: 'sparkles',
    colorValue: 0xFF9180A3,
  ),
  DiscoverSuggestion(
    id: 'meditate',
    title: 'Sit quietly for five minutes',
    description: 'Breathe, notice, return. No perfect state required.',
    discoverCategory: DiscoverCategory.personalDevelopment,
    category: HabitCategory.personalGrowth,
    iconKey: 'brain',
    colorValue: 0xFF5F8F7B,
  ),
  DiscoverSuggestion(
    id: 'journal',
    title: 'Write one honest page',
    description: 'A page you never have to show anyone. Clarity tends to follow.',
    discoverCategory: DiscoverCategory.personalDevelopment,
    category: HabitCategory.personalGrowth,
    iconKey: 'notebookPen',
    colorValue: 0xFFC0785A,
  ),
  DiscoverSuggestion(
    id: 'kind-act',
    title: 'Do one small kindness',
    description: 'A message, a hand, a moment of real attention for someone else.',
    discoverCategory: DiscoverCategory.personalDevelopment,
    category: HabitCategory.lifestyle,
    iconKey: 'users',
    colorValue: 0xFFB26A76,
  ),
];

/// A gentle trio for an otherwise blank first day.
const List<String> starterSuggestionIds = [
  'drink-water',
  'walk',
  'read-pages',
];

List<DiscoverSuggestion> get starterSuggestions => [
      for (final id in starterSuggestionIds)
        discoverSuggestions.firstWhere((suggestion) => suggestion.id == id),
    ];

DiscoverSuggestion? suggestionForTitle(String title) {
  for (final suggestion in discoverSuggestions) {
    if (suggestion.title == title) return suggestion;
  }
  return null;
}

/// Icon metadata is resolved from the same registry the habit editor uses.
String suggestionIconKey(DiscoverSuggestion suggestion) => suggestion.iconKey;

HabitIconOption suggestionIcon(DiscoverSuggestion suggestion) =>
    habitIconFor(suggestion.iconKey);
