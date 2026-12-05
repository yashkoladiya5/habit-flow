import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/core/widgets/completion_button.dart';
import 'package:habitflow/core/widgets/habit_card.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'helpers/test_app.dart';

void main() {
  testWidgets('first launch shows a composed, useful empty dashboard', (
    tester,
  ) async {
    await pumpHabitFlow(tester);

    expect(find.textContaining('Small steps'), findsWidgets);
    expect(find.text('Create your first habit'), findsOneWidget);
    expect(find.text('Begin with a small one'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('How it works'), findsOneWidget);
    expect(find.text('Today'), findsNothing);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Habits'), findsOneWidget);
    expect(find.text('Calendar'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('can validate, create, complete and restore a habit', (
    tester,
  ) async {
    final harness = await pumpHabitFlow(tester);

    await tester.tap(find.text('Create your first habit'));
    await tester.pumpAndSettle();
    expect(find.textContaining('What would you'), findsOneWidget);

    await tester.tap(find.text('Create habit'));
    await tester.pumpAndSettle();
    expect(find.text('Give your habit a name.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Morning walk');
    await tester.tap(find.text('Create habit'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(find.text('Morning walk'), findsOneWidget);
    // Feedback is shown as the anchored shell toast, never as a Scaffold
    // snackbar that would float above the floating action button.
    expect(find.text('Habit ready. One day at a time.'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(await harness.database.select(harness.database.habits).get(),
        hasLength(1));

    final completion = tester.widget<CompletionButton>(
      find.byType(CompletionButton),
    );
    expect(completion.completed, isFalse);

    await tester.tap(find.byType(CompletionButton));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(
      await harness.database.select(harness.database.habitCompletions).get(),
      hasLength(1),
    );

    // Simulate a cold restart with the same on-device database and preferences.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pumpAndSettle();
    await pumpHabitFlow(
      tester,
      database: harness.database,
      preferences: harness.preferences,
      scheduler: harness.scheduler,
      today: harness.today,
    );

    expect(find.text('Morning walk'), findsOneWidget);
    final restored = tester.widget<CompletionButton>(
      find.byType(CompletionButton),
    );
    expect(restored.completed, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('theme selection persists and tab navigation works', (
    tester,
  ) async {
    final harness = await pumpHabitFlow(tester);

    await tester.tap(find.byKey(const ValueKey('nav-settings')));
    await tester.pumpAndSettle();
    expect(find.text('Theme'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    expect(harness.preferences.getString('settings.theme_mode'), 'dark');

    await tester.tap(find.byKey(const ValueKey('nav-calendar')));
    await tester.pumpAndSettle();
    expect(find.text('No days to mark yet'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('nav-statistics')));
    await tester.pumpAndSettle();
    expect(find.text('Your story starts on day one'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pumpAndSettle();
    await pumpHabitFlow(
      tester,
      database: harness.database,
      preferences: harness.preferences,
      scheduler: harness.scheduler,
      today: harness.today,
    );
    final restartedApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(restartedApp.themeMode, ThemeMode.dark);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('discover adds a bundled suggestion without network access', (
    tester,
  ) async {
    final harness = await pumpHabitFlow(tester);

    await tester.ensureVisible(find.text('Discover'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discover'));
    await tester.pumpAndSettle();
    expect(find.text('A SMALL LIBRARY OF BEGINNINGS'), findsOneWidget);
    expect(find.textContaining('Pre-written starting points'), findsOneWidget);

    final firstCard = find.byType(SuggestionCard).first;
    await tester.tap(
      find.descendant(of: firstCard, matching: find.byIcon(LucideIcons.plus)),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(await harness.database.select(harness.database.habits).get(),
        hasLength(1));
    expect(find.textContaining('added.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });
}
