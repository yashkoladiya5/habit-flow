import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/database/app_database.dart';
import '../../data/repositories/habit_repository.dart';
import '../constants/app_enums.dart';
import '../constants/habit_icons.dart';
import '../theme/app_tokens.dart';
import '../utils/date_x.dart';
import '../utils/habit_stats.dart';
import 'completion_button.dart';
import 'surface_card.dart';

class HabitCard extends StatelessWidget {
  const HabitCard({
    super.key,
    required this.habit,
    required this.completed,
    required this.onToggle,
    this.onTap,
    this.streak = 0,
    this.trailing,
    this.showDescription = false,
  });

  final Habit habit;
  final bool completed;
  final VoidCallback onToggle;
  final VoidCallback? onTap;
  final int streak;
  final Widget? trailing;
  final bool showDescription;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final accent = Color(habit.colorValue);
    final borderRadius = BorderRadius.circular(Radii.lg);

    return Semantics(
      button: onTap != null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: completed ? t.surfaceMuted : t.surface,
          borderRadius: borderRadius,
          border: Border.all(
            color: completed
                ? t.primary.withValues(alpha: t.isDark ? 0.24 : 0.18)
                : t.border,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: borderRadius,
          child: InkWell(
            onTap: onTap,
            borderRadius: borderRadius,
            splashColor: t.primary.withValues(alpha: 0.05),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.md,
                Space.sm + 2,
                Space.sm,
                Space.sm + 2,
              ),
              child: Row(
                children: [
                  IconBadge(
                    icon: habitIconFor(habit.iconKey).icon,
                    color: accent,
                  ),
                  const SizedBox(width: Space.sm + 2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          habit.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(
                            color: completed ? t.inkMuted : t.ink,
                            fontWeight: FontWeight.w700,
                            decoration:
                                completed ? TextDecoration.lineThrough : null,
                            decorationColor: t.inkFaint,
                          ),
                        ),
                        const SizedBox(height: 3),
                        _MetaLine(habit: habit, completed: completed),
                        if (showDescription &&
                            habit.description != null &&
                            habit.description!.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            habit.description!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: t.inkFaint,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.xs),
                  if (streak > 1) ...[
                    _StreakBadge(streak: streak, muted: completed),
                    const SizedBox(width: Space.xs),
                  ],
                  CompletionButton(
                    completed: completed,
                    onTap: onToggle,
                    semanticLabel:
                        '${completed ? 'Undo' : 'Complete'} ${habit.title}',
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 2),
                    trailing!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.habit, required this.completed});

  final Habit habit;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final category = habit.categoryValue;
    final schedule = habit.frequencyValue == HabitFrequency.daily
        ? 'Daily'
        : weekdaySentence(habit.weekdaySet);
    final reminder = habit.reminderEnabled && habit.reminderMinutes != null
        ? ' · ${DateX.timeLabel(habit.reminderMinutes!)}'
        : '';
    return Row(
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: category.color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            '${category.label} · $schedule$reminder',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              color: completed ? t.inkFaint : t.inkMuted,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}

class _StreakBadge extends StatelessWidget {
  const _StreakBadge({required this.streak, required this.muted});

  final int streak;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final color = muted ? t.inkFaint : const Color(0xFFB77A4F);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(LucideIcons.flame, size: 14, color: color),
        const SizedBox(width: 2),
        Text(
          '$streak',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}

/// Card used by the Discover catalogue. Kept separate from [HabitCard] because
/// a suggestion is not yet a persisted habit and has no completion state.
class SuggestionCard extends StatelessWidget {
  const SuggestionCard({
    super.key,
    required this.title,
    required this.description,
    required this.categoryLabel,
    required this.icon,
    required this.color,
    required this.added,
    required this.onAdd,
  });

  final String title;
  final String description;
  final String categoryLabel;
  final IconData icon;
  final Color color;
  final bool added;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return SurfaceCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBadge(icon: icon, color: color),
          const SizedBox(width: Space.sm + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: textTheme.bodySmall?.copyWith(
                    color: t.inkMuted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: Space.xs),
                Text(
                  categoryLabel.toUpperCase(),
                  style: textTheme.labelSmall?.copyWith(
                    color: color,
                    fontSize: 9,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: Space.xs),
          _AddButton(added: added, onAdd: onAdd),
        ],
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.added, required this.onAdd});

  final bool added;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return SizedBox(
      width: 40,
      height: 40,
      child: Material(
        color: added ? t.primarySoft : t.surfaceMuted,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: added ? null : onAdd,
          child: Icon(
            added ? LucideIcons.check : LucideIcons.plus,
            size: 18,
            color: added ? t.primaryDeep : t.inkMuted,
          ),
        ),
      ),
    );
  }
}

/// Convenience for screens that need a habit's persisted streak.
int currentStreakForHabit(
  Habit habit,
  Set<({int habitId, String dateKey})> completions,
  DateTime today,
) {
  return currentHabitStreak(
    schedule: HabitSchedule(
      id: habit.id,
      frequency: habit.frequencyValue,
      weekdays: habit.weekdaySet,
      createdOn: habit.createdOn,
    ),
    completions: completions,
    today: today,
  );
}
