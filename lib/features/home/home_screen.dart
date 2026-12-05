import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/constants/app_enums.dart';
import '../../core/constants/habit_icons.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/date_x.dart';
import '../../core/utils/habit_stats.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/async_content.dart';
import '../../core/widgets/completion_button.dart';
import '../../core/widgets/habit_card.dart';
import '../../core/widgets/surface_card.dart';
import '../../data/database/app_database.dart';
import '../../data/seed/discover_suggestions.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(appDataProvider);
    return Scaffold(
      backgroundColor: AppTokens.of(context).background,
      body: SafeArea(
        bottom: false,
        child: AsyncContent<AppData>(
          value: dataAsync,
          onRetry: () => refreshLocalData(ref),
          builder: (data) => _HomeBody(data: data),
        ),
      ),
    );
  }
}

class _HomeBody extends ConsumerWidget {
  const _HomeBody({required this.data});

  final AppData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppTokens.of(context);
    final scheduleById = {
      for (final schedule in data.schedules) schedule.id: schedule,
    };
    final todayHabits = data.habits
        .where((habit) => scheduleById[habit.id]!.isScheduledOn(data.today))
        .toList(growable: false);
    final summary = summarizeDay(
      schedules: data.schedules,
      completions: data.completionKeys,
      date: data.today,
    );
    final streak = currentGlobalStreak(
      schedules: data.schedules,
      completions: data.completionKeys,
      today: data.today,
    );
    final hasHabits = data.habits.isNotEmpty;

    return CustomScrollView(
      key: const ValueKey('home-scroll'),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.sm, Space.screen, 0),
          sliver: SliverToBoxAdapter(
            child: _GreetingHeader(
              today: data.today,
              hasHabits: hasHabits,
              streak: streak,
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.lg, Space.screen, 0),
          sliver: SliverToBoxAdapter(
            child: hasHabits
                ? _ProgressHero(
                    summary: summary,
                    activeCount: data.habits.length,
                    streak: streak,
                  )
                : _WelcomeHero(
                    onCreate: () => context.push('/habit/new'),
                  ),
          ),
        ),
        if (hasHabits) ...[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(Space.screen, Space.xl, Space.screen, Space.sm),
            sliver: SliverToBoxAdapter(
              child: _TodayHeading(summary: summary),
            ),
          ),
          if (todayHabits.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: Space.screen),
              sliver: SliverToBoxAdapter(
                child: _RestDayCard(
                  activeCount: data.habits.length,
                  onOpenHabits: () => context.go('/habits'),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: Space.screen),
              sliver: SliverList.separated(
                itemCount: todayHabits.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: Space.sm),
                itemBuilder: (context, index) {
                  final habit = todayHabits[index];
                  final completed = data.completionKeys.contains(
                    (habitId: habit.id, dateKey: DateX.key(data.today)),
                  );
                  return HabitCard(
                    habit: habit,
                    completed: completed,
                    streak: currentHabitStreak(
                      schedule: scheduleById[habit.id]!,
                      completions: data.completionKeys,
                      today: data.today,
                    ),
                    onToggle: () => unawaited(
                      _toggle(
                        context,
                        ref,
                        habit,
                        data.today,
                      ),
                    ),
                    onTap: () => context.push(
                      '/habit/${habit.id}/edit',
                      extra: habit,
                    ),
                  );
                },
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              Space.xl,
              Space.screen,
              Space.sm,
            ),
            sliver: SliverToBoxAdapter(
              child: SectionHeader(
                title: 'This week',
                actionLabel: 'Statistics',
                onAction: () => context.go('/statistics'),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: Space.screen),
            sliver: SliverToBoxAdapter(
              child: _WeeklyStrip(data: data),
            ),
          ),
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(
              Space.screen,
              Space.lg,
              Space.screen,
              0,
            ),
            sliver: SliverToBoxAdapter(child: _QuietFooterNote()),
          ),
        ] else ...[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(Space.screen, Space.xxl, Space.screen, Space.sm),
            sliver: SliverToBoxAdapter(
              child: SectionHeader(
                title: 'Begin with a small one',
                actionLabel: 'Discover',
                onAction: () => context.push('/habits/discover'),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 188,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: Space.screen),
                itemCount: starterSuggestions.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(width: Space.sm),
                itemBuilder: (context, index) {
                  final suggestion = starterSuggestions[index];
                  return _StarterCard(
                    suggestion: suggestion,
                    onAdd: () => unawaited(
                      _addSuggestion(context, ref, suggestion),
                    ),
                  );
                },
              ),
            ),
          ),
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(Space.screen, Space.xxl, Space.screen, 0),
            sliver: SliverToBoxAdapter(child: _HowItWorks()),
          ),
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(Space.screen, Space.md, Space.screen, 0),
            sliver: SliverToBoxAdapter(child: _PrivacyNote()),
          ),
        ],
        SliverToBoxAdapter(
          child: SizedBox(height: t.isDark ? 128 : 124),
        ),
      ],
    );
  }

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    Habit habit,
    DateTime today,
  ) async {
    triggerHaptic(ref, strength: HapticStrength.medium);
    try {
      await ref
          .read(habitRepositoryProvider)
          .toggleCompletion(habit.id, today);
    } catch (_) {
      if (context.mounted) {
        showAppSnackBar(
          context,
          'That change could not be saved. Please try again.',
          error: true,
        );
      }
    }
  }

  Future<void> _addSuggestion(
    BuildContext context,
    WidgetRef ref,
    DiscoverSuggestion suggestion,
  ) async {
    triggerHaptic(ref, strength: HapticStrength.medium);
    try {
      await ref.read(habitRepositoryProvider).createHabit(suggestion.toDraft());
      if (context.mounted) {
        showAppSnackBar(context, '${suggestion.title} added to today.');
      }
    } catch (_) {
      if (context.mounted) {
        showAppSnackBar(
          context,
          'Could not add that habit. Please try again.',
          error: true,
        );
      }
    }
  }
}

class _WeeklyStrip extends StatelessWidget {
  const _WeeklyStrip({required this.data});

  final AppData data;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final points = lastNDays(
      schedules: data.schedules,
      completions: data.completionKeys,
      today: data.today,
    );
    final completed = points.fold<int>(0, (sum, day) => sum + day.completed);
    final scheduled = points.fold<int>(0, (sum, day) => sum + day.scheduled);

    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(
        Space.md,
        Space.md,
        Space.md,
        Space.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  scheduled == 0
                      ? 'No check-ins scheduled yet'
                      : '$completed of $scheduled check-ins',
                  style: textTheme.bodySmall?.copyWith(color: t.inkMuted),
                ),
              ),
              Text(
                'Last 7 days',
                style: textTheme.labelSmall?.copyWith(
                  color: t.inkFaint,
                  fontSize: 9,
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          SizedBox(
            height: 58,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final point in points)
                  Expanded(
                    child: _WeekBar(
                      point: point,
                      isToday: DateX.isSameDay(point.date, data.today),
                      tokens: t,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekBar extends StatelessWidget {
  const _WeekBar({
    required this.point,
    required this.isToday,
    required this.tokens,
  });

  final DayPoint point;
  final bool isToday;
  final AppTokens tokens;

  @override
  Widget build(BuildContext context) {
    const maxHeight = 34.0;
    final filled = point.scheduled == 0
        ? 0.0
        : point.ratio <= 0
            ? 2.0
            : 5 + (maxHeight - 5) * point.ratio;
    final color = isToday
        ? tokens.primaryDeep
        : point.ratio >= 0.999
            ? tokens.primary
            : tokens.primary.withValues(alpha: 0.55);
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        SizedBox(
          height: maxHeight,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Container(
                width: 13,
                height: maxHeight,
                decoration: BoxDecoration(
                  color: tokens.surfaceMuted,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              if (point.scheduled > 0)
                Container(
                  width: 13,
                  height: filled,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: Space.xs),
        Text(
          weekdayNarrowLabels[point.date.weekday - 1],
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: 9,
                letterSpacing: 0.2,
                color: isToday ? tokens.primaryDeep : tokens.inkFaint,
                fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
              ),
        ),
      ],
    );
  }
}

class _GreetingHeader extends ConsumerWidget {
  const _GreetingHeader({
    required this.today,
    required this.hasHabits,
    required this.streak,
  });

  final DateTime today;
  final bool hasHabits;
  final int streak;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final now = ref.watch(clockProvider)();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Eyebrow(DateX.fullDate(today)),
                  const SizedBox(height: Space.xs),
                  Text(
                    '${DateX.greeting(now)},',
                    style: textTheme.displayMedium?.copyWith(
                      fontSize: 40,
                      color: t.ink,
                    ),
                  ),
                ],
              ),
            ),
            if (hasHabits) ...[
              const SizedBox(width: Space.sm),
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: StreakPill(streak: streak, compact: true),
              ),
            ],
          ],
        ),
        const SizedBox(height: 2),
        Text(
          hasHabits
              ? 'A little progress, kept gently.'
              : 'A private place for the habits that matter.',
          style: textTheme.bodyMedium?.copyWith(color: t.inkMuted),
        ),
      ],
    );
  }
}

class _ProgressHero extends StatelessWidget {
  const _ProgressHero({
    required this.summary,
    required this.activeCount,
    required this.streak,
  });

  final DailySummary summary;
  final int activeCount;
  final int streak;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final percent = (summary.ratio * 100).round();
    final pendingCopy = summary.scheduled == 0
        ? 'Nothing is scheduled for today.'
        : summary.pending == 0
            ? 'Everything is done. Enjoy the quiet.'
            : '${summary.pending} still waiting — one at a time.';

    return ClipRRect(
      borderRadius: BorderRadius.circular(Radii.xl),
      child: Stack(
        children: [
          Positioned(
            top: -70,
            right: -56,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.06),
                  width: 26,
                ),
              ),
            ),
          ),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: t.hero,
              borderRadius: BorderRadius.circular(Radii.xl),
            ),
            padding: const EdgeInsets.all(Space.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Eyebrow("TODAY'S PROGRESS", color: t.heroMuted),
                          const SizedBox(height: Space.sm),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Flexible(
                                child: Text(
                                  '${summary.completed}',
                                  style: textTheme.displayLarge?.copyWith(
                                    fontSize: 48,
                                    color: t.heroInk,
                                    height: 1,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'of ${summary.scheduled}',
                                style: textTheme.displaySmall?.copyWith(
                                  fontSize: 24,
                                  color: t.heroMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            pendingCopy,
                            style: textTheme.bodySmall?.copyWith(
                              color: t.heroMuted,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: Space.md),
                    ProgressRing(
                      value: summary.ratio,
                      size: 94,
                      strokeWidth: 7,
                      color: t.heroInk,
                      trackColor: t.heroTrack,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$percent%',
                            style: textTheme.titleLarge?.copyWith(
                              color: t.heroInk,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                            ),
                          ),
                          Text(
                            'done',
                            style: textTheme.labelSmall?.copyWith(
                              color: t.heroMuted,
                              fontSize: 8.5,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Space.lg),
                Container(
                  height: 1,
                  color: Colors.white.withValues(alpha: 0.1),
                ),
                const SizedBox(height: Space.sm + 2),
                Row(
                  children: [
                    _HeroStat(label: 'Active', value: '$activeCount'),
                    _HeroStat(label: 'Done', value: '${summary.completed}'),
                    _HeroStat(label: 'Pending', value: '${summary.pending}'),
                    if (streak > 0)
                      _HeroStat(
                        label: 'Streak',
                        value: '$streak',
                        isLast: true,
                      )
                    else
                      _HeroStat(label: 'Streak', value: '—', isLast: true),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: Container(
        decoration: isLast
            ? null
            : BoxDecoration(
                border: Border(
                  right: BorderSide(
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
              ),
        padding: EdgeInsets.only(left: isLast ? 0 : 0, right: Space.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: textTheme.titleLarge?.copyWith(
                color: t.heroInk,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              style: textTheme.labelSmall?.copyWith(
                color: t.heroMuted,
                fontSize: 8.5,
                letterSpacing: 0.9,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomeHero extends StatelessWidget {
  const _WelcomeHero({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(Radii.xl),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: t.hero,
          borderRadius: BorderRadius.circular(Radii.xl),
        ),
        padding: const EdgeInsets.all(Space.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(Radii.xs),
                  ),
                  child: Icon(
                    LucideIcons.leaf,
                    size: 18,
                    color: t.heroInk,
                  ),
                ),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Eyebrow('WELCOME TO HABITFLOW', color: t.heroMuted),
                ),
              ],
            ),
            const SizedBox(height: Space.xl),
            Text(
              'Small steps,\nkept daily.',
              style: textTheme.displayMedium?.copyWith(
                color: t.heroInk,
                fontSize: 42,
                height: 1.02,
              ),
            ),
            const SizedBox(height: Space.sm),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: Text(
                'Choose one habit to begin. No accounts, no noise — just a quiet '
                'record of showing up.',
                style: textTheme.bodyMedium?.copyWith(
                  color: t.heroMuted,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: Space.lg),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(LucideIcons.plus, size: 18),
              label: const Text('Create your first habit'),
              style: FilledButton.styleFrom(
                backgroundColor: t.heroInk,
                foregroundColor: t.hero,
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(horizontal: Space.lg),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayHeading extends StatelessWidget {
  const _TodayHeading({required this.summary});

  final DailySummary summary;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Text('Today', style: textTheme.headlineSmall),
        const SizedBox(width: Space.xs),
        if (summary.scheduled > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: t.primarySoft,
              borderRadius: BorderRadius.circular(Radii.pill),
            ),
            child: Text(
              '${summary.completed}/${summary.scheduled}',
              style: textTheme.labelSmall?.copyWith(
                color: t.primaryDeep,
                letterSpacing: 0.2,
              ),
            ),
          ),
        const Spacer(),
        Text(
          summary.pending == 0 && summary.scheduled > 0
              ? 'All done'
              : DateX.fullDate(summary.date).split(',').first,
          style: textTheme.bodySmall?.copyWith(color: t.inkFaint),
        ),
      ],
    );
  }
}

class _RestDayCard extends StatelessWidget {
  const _RestDayCard({
    required this.activeCount,
    required this.onOpenHabits,
  });

  final int activeCount;
  final VoidCallback onOpenHabits;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return SurfaceCard(
      padding: const EdgeInsets.all(Space.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBadge(
            icon: LucideIcons.sun,
            color: const Color(0xFFC29A55),
          ),
          const SizedBox(width: Space.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('A lighter day', style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    )),
                const SizedBox(height: 4),
                Text(
                  'Nothing is scheduled today. Rest is part of a rhythm that lasts.',
                  style: textTheme.bodySmall?.copyWith(color: t.inkMuted),
                ),
                const SizedBox(height: Space.xs),
                TextButton(
                  onPressed: onOpenHabits,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text('View $activeCount active habits'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuietFooterNote extends StatelessWidget {
  const _QuietFooterNote();

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Row(
      children: [
        Icon(LucideIcons.shieldCheck, size: 14, color: t.inkFaint),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            'Your habits stay on this device.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: t.inkFaint,
                ),
          ),
        ),
      ],
    );
  }
}

class _StarterCard extends StatelessWidget {
  const _StarterCard({required this.suggestion, required this.onAdd});

  final DiscoverSuggestion suggestion;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final accent = Color(suggestion.colorValue);
    return SizedBox(
      width: 218,
      child: SurfaceCard(
        onTap: onAdd,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconBadge(
                  icon: habitIconFor(suggestion.iconKey).icon,
                  color: accent,
                  size: 38,
                  iconSize: 18,
                  radius: Radii.xs,
                ),
                const Spacer(),
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: t.surfaceMuted,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(LucideIcons.plus, size: 15, color: t.inkMuted),
                ),
              ],
            ),
            const Spacer(),
            Text(
              suggestion.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              suggestion.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                color: t.inkMuted,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('How it works', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: Space.sm),
        SurfaceCard(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.md,
            vertical: Space.xs,
          ),
          child: Column(
            children: [
              _Step(
                icon: LucideIcons.plus,
                title: 'Name one thing',
                body: 'Pick a habit, a few days and an icon that feels like you.',
              ),
              AppDivider(indent: 44),
              _Step(
                icon: LucideIcons.circleCheck,
                title: 'Check in daily',
                body: 'One tap keeps the record. Miss a day and you simply continue.',
              ),
              AppDivider(indent: 44),
              _Step(
                icon: LucideIcons.flame,
                title: 'Watch the rhythm',
                body: 'Streaks and gentle stats live only on this device.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: t.primarySoft,
              borderRadius: BorderRadius.circular(Radii.xs),
            ),
            child: Icon(icon, size: 16, color: t.primaryDeep),
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: textTheme.bodySmall?.copyWith(color: t.inkMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(Space.md),
      decoration: BoxDecoration(
        color: t.primarySoft,
        borderRadius: BorderRadius.circular(Radii.md),
        border: Border.all(color: t.primary.withValues(alpha: 0.12)),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.shieldCheck, size: 18, color: t.primaryDeep),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Text(
              'Offline by design. No account, no analytics, no cloud.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: t.primaryDeep,
                    height: 1.4,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
