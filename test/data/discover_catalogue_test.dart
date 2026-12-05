import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/core/constants/app_enums.dart';
import 'package:habitflow/core/constants/habit_icons.dart';
import 'package:habitflow/data/seed/discover_suggestions.dart';

void main() {
  test('the bundled catalogue is present and unique', () {
    expect(discoverSuggestions, isNotEmpty);
    final ids = discoverSuggestions.map((s) => s.id).toList();
    final titles = discoverSuggestions.map((s) => s.title).toList();
    expect(ids.toSet(), hasLength(ids.length));
    expect(titles.toSet(), hasLength(titles.length));
  });

  test('every suggestion produces a valid daily habit', () {
    for (final suggestion in discoverSuggestions) {
      final draft = suggestion.toDraft();
      expect(draft.validate(), isNull, reason: suggestion.id);
      expect(draft.frequency, HabitFrequency.daily);
      expect(draft.normalizedWeekdays, {1, 2, 3, 4, 5, 6, 7});
      expect(draft.reminderEnabled, isFalse);
      expect(draft.title.trim(), isNotEmpty);
      expect(draft.description, isNotNull);
    }
  });

  test('every suggestion uses a bundled icon and every discover category', () {
    final iconKeys = habitIconOptions.map((option) => option.key).toSet();
    for (final suggestion in discoverSuggestions) {
      expect(iconKeys, contains(suggestion.iconKey), reason: suggestion.id);
    }
    final used = discoverSuggestions.map((s) => s.discoverCategory).toSet();
    expect(used, containsAll(DiscoverCategory.values));
  });
}
