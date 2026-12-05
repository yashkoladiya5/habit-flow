import 'package:fl_chart/fl_chart.dart';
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
import '../../core/widgets/async_content.dart';
import '../../core/widgets/completion_button.dart';
import '../../core/widgets/surface_card.dart';
import '../../data/database/app_database.dart';

class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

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
          builder: (data) => _StatisticsBody(data: data),
        ),
      ),
    );
  }
}

class _StatisticsBody extends ConsumerWidget {
  const _StatisticsBody({required this.data});

  final AppData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppTokens.of(context);
    if (data.habits.isEmpty) {
      return CustomScrollView(
        key: const ValueKey('statistics-scroll'),
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              Space.sm,
              Space.screen,
              0,
            ),
            sliver: SliverToBoxAdapter(
              child: ScreenHeader(
                eyebrow: 'INSIGHTS',
                title: 'Statistics',
                subtitle: DateX.monthYear(data.today),
                padding: EdgeInsets.zero,
              ),
            ),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              icon: LucideIcons.chartNoAxesColumn,
              title: 'Your story starts on day one',
              message:
                  'Once you add a habit and begin checking in, this is where '
                  'your streaks, consistency and quiet wins will live.',
              primaryAction: FilledButton.icon(
                onPressed: () => context.push('/habit/new'),
                icon: const Icon(LucideIcons.plus, size: 18),
                label: const Text('Create a habit'),
              ),
              secondaryAction: TextButton.icon(
                onPressed: () => context.push('/habits/discover'),
                icon: const Icon(LucideIcons.compass, size: 17),
                label: const Text('Find inspiration'),
              ),
            ),
          ),
        ],
      );
    }

    final week = lastNDays(
      schedules: data.schedules,
      completions: data.completionKeys,
      today: data.today,
    );
    final currentStreak = currentGlobalStreak(
      schedules: data.schedules,
      completions: data.completionKeys,
      today: data.today,
    );
    final bestStreak = bestGlobalStreak(
      schedules: data.schedules,
      completions: data.completionKeys,
      today: data.today,
    );
    final month = monthStats(
      schedules: data.schedules,
      completions: data.completionKeys,
      month: data.today,
      today: data.today,
    );
    final consistency = habitConsistency(
      schedules: data.schedules,
      completions: data.completionKeys,
      today: data.today,
    );
    final habitById = {for (final habit in data.habits) habit.id: habit};
    final weekScheduled = week.fold<int>(0, (sum, day) => sum + day.scheduled);
    final weekCompleted = week.fold<int>(0, (sum, day) => sum + day.completed);
    final weekRate =
        weekScheduled == 0 ? 0.0 : weekCompleted / weekScheduled;

    return CustomScrollView(
      key: const ValueKey('statistics-scroll'),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            Space.sm,
            Space.screen,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: ScreenHeader(
              eyebrow: 'INSIGHTS',
              title: 'Statistics',
              subtitle: DateX.monthYear(data.today),
              padding: EdgeInsets.zero,
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            Space.lg,
            Space.screen,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: Row(
              children: [
                Expanded(
                  child: MetricTile(
                    label: 'Streak',
                    value: '$currentStreak',
                    suffix: 'd',
                    icon: LucideIcons.flame,
                  ),
                ),
                const SizedBox(width: Space.xs),
                Expanded(
                  child: MetricTile(
                    label: 'Best',
                    value: '$bestStreak',
                    suffix: 'd',
                    icon: LucideIcons.trophy,
                    accent: const Color(0xFFC29A55),
                  ),
                ),
                const SizedBox(width: Space.xs),
                Expanded(
                  child: MetricTile(
                    label: 'Check-ins',
                    value: '${data.completionKeys.length}',
                    icon: LucideIcons.circleCheck,
                    accent: t.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            Space.lg,
            Space.screen,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: _WeekChartCard(
              week: week,
              today: data.today,
              rate: weekRate,
              completed: weekCompleted,
              scheduled: weekScheduled,
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            Space.md,
            Space.screen,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: _MonthCard(month: month, today: data.today, data: data),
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
              title: 'Consistency',
              actionLabel: 'Last 30 days',
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.screen),
          sliver: SliverToBoxAdapter(
            child: SurfaceCard(
              padding: const EdgeInsets.fromLTRB(
                Space.md,
                Space.xs,
                Space.md,
                Space.xs,
              ),
              child: Column(
                children: [
                  for (var index = 0; index < consistency.length; index++) ...[
                    if (index > 0) const AppDivider(),
                    _ConsistencyRow(
                      habit: habitById[consistency[index].habitId]!,
                      data: consistency[index],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 128)),
      ],
    );
  }
}

class _WeekChartCard extends StatelessWidget {
  const _WeekChartCard({
    required this.week,
    required this.today,
    required this.rate,
    required this.completed,
    required this.scheduled,
  });

  final List<DayPoint> week;
  final DateTime today;
  final double rate;
  final int completed;
  final int scheduled;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Last 7 days', style: textTheme.titleLarge),
                    const SizedBox(height: 2),
                    Text(
                      scheduled == 0
                          ? 'No scheduled days yet'
                          : '$completed of $scheduled check-ins',
                      style: textTheme.bodySmall?.copyWith(color: t.inkMuted),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.sm,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: t.primarySoft,
                  borderRadius: BorderRadius.circular(Radii.pill),
                ),
                child: Text(
                  '${(rate * 100).round()}%',
                  style: textTheme.labelMedium?.copyWith(
                    color: t.primaryDeep,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.lg),
          SizedBox(
            height: 186,
            child: BarChart(
              BarChartData(
                maxY: 100,
                minY: 0,
                alignment: BarChartAlignment.spaceAround,
                barTouchData: BarTouchData(enabled: false),
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  drawVerticalLine: false,
                  horizontalInterval: 50,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: t.chartGrid,
                    strokeWidth: 1,
                    dashArray: [4, 4],
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      interval: 50,
                      getTitlesWidget: (value, meta) {
                        if (value != 0 && value != 50 && value != 100) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Text(
                            '${value.toInt()}',
                            style: textTheme.labelSmall?.copyWith(
                              fontSize: 9,
                              color: t.inkFaint,
                              letterSpacing: 0,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index < 0 || index >= week.length) {
                          return const SizedBox.shrink();
                        }
                        final day = week[index];
                        final isToday = DateX.isSameDay(day.date, today);
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            weekdayNarrowLabels[day.date.weekday - 1],
                            style: textTheme.labelSmall?.copyWith(
                              fontSize: 9.5,
                              letterSpacing: 0.2,
                              color: isToday ? t.primaryDeep : t.inkFaint,
                              fontWeight: isToday
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var index = 0; index < week.length; index++)
                    BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: week[index].ratio * 100,
                          width: 17,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(5),
                          ),
                          color: DateX.isSameDay(week[index].date, today)
                              ? t.primaryDeep
                              : t.primary,
                          backDrawRodData: BackgroundBarChartRodData(
                            show: true,
                            toY: 100,
                            color: t.surfaceMuted,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthCard extends StatelessWidget {
  const _MonthCard({
    required this.month,
    required this.today,
    required this.data,
  });

  final MonthStats month;
  final DateTime today;
  final AppData data;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final lastDays = lastNDays(
      schedules: data.schedules,
      completions: data.completionKeys,
      today: today,
      days: 28,
    );
    return SurfaceCard(
            child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Eyebrow('MONTH IN VIEW'),
                    const SizedBox(height: 4),
                    Text(
                      DateX.monthYear(today),
                      style: textTheme.titleLarge,
                    ),
                  ],
                ),
              ),
              Icon(LucideIcons.calendarRange, size: 18, color: t.inkFaint),
            ],
          ),
          const SizedBox(height: Space.md),
          Row(
            children: [
              ProgressRing(
                value: month.ratio,
                size: 88,
                strokeWidth: 7,
                color: t.primaryDeep,
                trackColor: t.surfaceStrong,
                child: Text(
                  '${(month.ratio * 100).round()}%',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              const SizedBox(width: Space.lg),
              Expanded(
                child: Column(
                  children: [
                    _MonthStat(
                      label: 'Check-ins',
                      value: '${month.completed}',
                      detail: 'of ${month.scheduled}',
                    ),
                    const SizedBox(height: Space.xs),
                    Row(
                      children: [
                        Expanded(
                          child: _MonthStat(
                            label: 'Active days',
                            value: '${month.activeDays}',
                          ),
                        ),
                        Expanded(
                          child: _MonthStat(
                            label: 'Perfect days',
                            value: '${month.perfectDays}',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          AppDivider(),
          const SizedBox(height: Space.sm),
          Row(
            children: [
              Text(
                'Last 4 weeks',
                style: textTheme.bodySmall?.copyWith(color: t.inkMuted),
              ),
              const Spacer(),
              _HeatLegend(color: t.primary.withValues(alpha: 0.22)),
              const SizedBox(width: 4),
              _HeatLegend(color: t.primary.withValues(alpha: 0.55)),
              const SizedBox(width: 4),
              _HeatLegend(color: t.primaryDeep),
            ],
          ),
          const SizedBox(height: Space.sm),
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 5.0;
              final width = (constraints.maxWidth - gap * 6) / 7;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final day in lastDays)
                    _HeatCell(
                      width: width,
                      ratio: day.ratio,
                      scheduled: day.scheduled,
                      isToday: DateX.isSameDay(day.date, today),
                      tokens: t,
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MonthStat extends StatelessWidget {
  const _MonthStat({required this.label, required this.value, this.detail});

  final String label;
  final String value;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: textTheme.labelSmall?.copyWith(
            fontSize: 8.5,
            color: t.inkFaint,
            letterSpacing: 0.7,
          ),
        ),
        const SizedBox(height: 1),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            if (detail != null) ...[
              const SizedBox(width: 3),
              Text(
                detail!,
                style: textTheme.bodySmall?.copyWith(color: t.inkFaint),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _HeatCell extends StatelessWidget {
  const _HeatCell({
    required this.width,
    required this.ratio,
    required this.scheduled,
    required this.isToday,
    required this.tokens,
  });

  final double width;
  final double ratio;
  final int scheduled;
  final bool isToday;
  final AppTokens tokens;

  @override
  Widget build(BuildContext context) {
    final Color color;
    if (scheduled == 0) {
      color = tokens.surfaceMuted;
    } else if (ratio >= 0.999) {
      color = tokens.primaryDeep;
    } else if (ratio > 0) {
      color = tokens.primary.withValues(alpha: 0.28 + ratio * 0.4);
    } else {
      color = tokens.surfaceStrong;
    }
    return Container(
      width: width,
      height: width * 0.72,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3),
        border: isToday ? Border.all(color: tokens.ink, width: 1.2) : null,
      ),
    );
  }
}

class _HeatLegend extends StatelessWidget {
  const _HeatLegend({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

class _ConsistencyRow extends StatelessWidget {
  const _ConsistencyRow({required this.habit, required this.data});

  final Habit habit;
  final HabitConsistency data;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final rate = data.rate;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.sm),
      child: Row(
        children: [
          IconBadge(
            icon: habitIconFor(habit.iconKey).icon,
            color: Color(habit.colorValue),
            size: 36,
            iconSize: 17,
            radius: Radii.xs,
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        habit.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: Space.xs),
                    Text(
                      data.scheduled == 0
                          ? '—'
                          : '${(rate * 100).round()}%',
                      style: textTheme.labelMedium?.copyWith(
                        color: t.primaryDeep,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(Radii.pill),
                  child: LinearProgressIndicator(
                    value: data.scheduled == 0 ? 0 : rate,
                    minHeight: 5,
                    backgroundColor: t.surfaceStrong,
                    color: t.primary,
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
