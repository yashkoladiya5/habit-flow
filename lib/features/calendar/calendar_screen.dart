import 'dart:math' as math;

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
import '../../core/widgets/surface_card.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/habit_repository.dart';

class CalendarScreen extends ConsumerWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(appDataProvider);
    final settings = ref.watch(settingsProvider);
    return Scaffold(
      backgroundColor: AppTokens.of(context).background,
      body: SafeArea(
        bottom: false,
        child: AsyncContent<AppData>(
          value: dataAsync,
          onRetry: () => refreshLocalData(ref),
          builder: (data) => _CalendarBody(
            data: data,
            firstDayOfWeek: settings.firstDayOfWeek,
          ),
        ),
      ),
    );
  }
}

class _CalendarBody extends StatefulWidget {
  const _CalendarBody({required this.data, required this.firstDayOfWeek});

  final AppData data;
  final int firstDayOfWeek;

  @override
  State<_CalendarBody> createState() => _CalendarBodyState();
}

class _CalendarBodyState extends State<_CalendarBody> {
  late DateTime _visibleMonth;
  late DateTime _selectedDay;

  @override
  void initState() {
    super.initState();
    _visibleMonth = DateTime(widget.data.today.year, widget.data.today.month);
    _selectedDay = widget.data.today;
  }

  @override
  void didUpdateWidget(covariant _CalendarBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!DateX.isSameDay(oldWidget.data.today, widget.data.today)) {
      _visibleMonth = DateTime(widget.data.today.year, widget.data.today.month);
      _selectedDay = widget.data.today;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    if (widget.data.habits.isEmpty) {
      return CustomScrollView(
        key: const ValueKey('calendar-scroll'),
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
                eyebrow: 'YOUR HISTORY',
                title: 'Calendar',
                subtitle: 'A month at a glance.',
                padding: EdgeInsets.zero,
              ),
            ),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              icon: LucideIcons.calendarDays,
              title: 'No days to mark yet',
              message:
                  'Your calendar fills in as you check in. Create a habit to '
                  'begin a history that belongs entirely to you.',
              primaryAction: FilledButton.icon(
                onPressed: () => context.push('/habit/new'),
                icon: const Icon(LucideIcons.plus, size: 18),
                label: const Text('Create a habit'),
              ),
            ),
          ),
        ],
      );
    }

    final days = monthDays(
      schedules: widget.data.schedules,
      completions: widget.data.completionKeys,
      month: _visibleMonth,
    );
    final month = monthStats(
      schedules: widget.data.schedules,
      completions: widget.data.completionKeys,
      month: _visibleMonth,
      today: widget.data.today,
    );
    final selectedSummary = days[DateX.key(_selectedDay)] ??
        summarizeDay(
          schedules: widget.data.schedules,
          completions: widget.data.completionKeys,
          date: _selectedDay,
        );
    final scheduledHabits = widget.data.habits
        .where(
          (habit) => HabitSchedule(
            id: habit.id,
            frequency: habit.frequencyValue,
            weekdays: habit.weekdaySet,
            createdOn: habit.createdOn,
          ).isScheduledOn(_selectedDay),
        )
        .toList(growable: false);
    final selectedKey = DateX.key(_selectedDay);
    final isCurrentMonth = _visibleMonth.year == widget.data.today.year &&
        _visibleMonth.month == widget.data.today.month;

    return CustomScrollView(
      key: const ValueKey('calendar-scroll'),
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
              eyebrow: 'YOUR HISTORY',
              title: 'Calendar',
              subtitle: 'Every mark is a day you showed up.',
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
            child: _MonthNavigator(
              month: _visibleMonth,
              isCurrentMonth: isCurrentMonth,
              onPrevious: () => _changeMonth(-1),
              onNext: () => _changeMonth(1),
              onToday: () {
                setState(() {
                  _visibleMonth = DateTime(
                    widget.data.today.year,
                    widget.data.today.month,
                  );
                  _selectedDay = widget.data.today;
                });
              },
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
            child: SurfaceCard(
              padding: const EdgeInsets.fromLTRB(
                Space.sm,
                Space.md,
                Space.sm,
                Space.md,
              ),
              child: Column(
                children: [
                  _WeekdayLabels(firstDayOfWeek: widget.firstDayOfWeek),
                  const SizedBox(height: Space.xs),
                  _MonthGrid(
                    visibleMonth: _visibleMonth,
                    firstDayOfWeek: widget.firstDayOfWeek,
                    selectedDay: _selectedDay,
                    today: widget.data.today,
                    days: days,
                    onSelect: (date) {
                      setState(() => _selectedDay = date);
                    },
                  ),
                ],
              ),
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
            child: _MonthProgressStrip(month: month),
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
            child: _SelectedDayHeader(
              date: _selectedDay,
              isToday: DateX.isSameDay(_selectedDay, widget.data.today),
              completed: selectedSummary.completed,
              scheduled: selectedSummary.scheduled,
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Space.screen),
          sliver: SliverToBoxAdapter(
            child: _SelectedDayDetails(
              habits: scheduledHabits,
              completedIds: {
                for (final habit in scheduledHabits)
                  if (widget.data.completionKeys.contains(
                    (habitId: habit.id, dateKey: selectedKey),
                  ))
                    habit.id,
              },
              isFuture: _selectedDay.isAfter(widget.data.today),
              hasScheduled: selectedSummary.scheduled > 0,
              earliestHabitDate: widget.data.habits
                  .map((habit) => habit.createdOn)
                  .reduce((a, b) => a.isBefore(b) ? a : b),
              selectedDay: _selectedDay,
              tokens: t,
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 128)),
      ],
    );
  }

  void _changeMonth(int delta) {
    final next = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    final lastDay = DateX.daysInMonth(next.year, next.month);
    final day = math.min(_selectedDay.day, lastDay);
    var selected = DateTime(next.year, next.month, day);
    if (isSameMonth(next, widget.data.today) && _selectedDay.day == widget.data.today.day) {
      selected = widget.data.today;
    }
    setState(() {
      _visibleMonth = next;
      _selectedDay = selected;
    });
  }

  bool isSameMonth(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;
}

class _MonthNavigator extends StatelessWidget {
  const _MonthNavigator({
    required this.month,
    required this.isCurrentMonth,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
  });

  final DateTime month;
  final bool isCurrentMonth;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        _NavButton(
          icon: LucideIcons.chevronLeft,
          label: 'Previous month',
          onTap: onPrevious,
        ),
        Expanded(
          child: Column(
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: Text(
                  DateX.monthYear(month),
                  key: ValueKey('${month.year}-${month.month}'),
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (!isCurrentMonth)
                GestureDetector(
                  onTap: onToday,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      'Back to today',
                      style: textTheme.labelMedium?.copyWith(
                        color: t.primaryDeep,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        _NavButton(
          icon: LucideIcons.chevronRight,
          label: 'Next month',
          onTap: onNext,
        ),
      ],
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Tooltip(
      message: label,
      child: Material(
        color: t.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.sm),
          side: BorderSide(color: t.border),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(Radii.sm),
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(icon, size: 19, color: t.inkMuted),
          ),
        ),
      ),
    );
  }
}

class _WeekdayLabels extends StatelessWidget {
  const _WeekdayLabels({required this.firstDayOfWeek});

  final int firstDayOfWeek;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final ordered = List<int>.generate(
      7,
      (index) => ((firstDayOfWeek - 1 + index) % 7) + 1,
    );
    return Row(
      children: [
        for (final weekday in ordered)
          Expanded(
            child: Center(
              child: Text(
                weekdayNarrowLabels[weekday - 1],
                style: textTheme.labelSmall?.copyWith(
                  color: weekday >= 6 ? t.inkFaint : t.inkMuted,
                  fontSize: 9.5,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.visibleMonth,
    required this.firstDayOfWeek,
    required this.selectedDay,
    required this.today,
    required this.days,
    required this.onSelect,
  });

  final DateTime visibleMonth;
  final int firstDayOfWeek;
  final DateTime selectedDay;
  final DateTime today;
  final Map<String, DailySummary> days;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final firstOfMonth = DateTime(visibleMonth.year, visibleMonth.month);
    final weekStart = DateX.startOfWeek(firstOfMonth, firstDayOfWeek);
    final leading = firstOfMonth.difference(weekStart).inDays;
    final totalDays = DateX.daysInMonth(visibleMonth.year, visibleMonth.month);
    final cells = leading + totalDays;
    final rows = (cells / 7).ceil();

    return Column(
      children: [
        for (var row = 0; row < rows; row++)
          Row(
            children: [
              for (var column = 0; column < 7; column++)
                Expanded(
                  child: _buildCell(
                    context,
                    DateX.addDays(weekStart, row * 7 + column),
                    firstOfMonth,
                    totalDays,
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildCell(
    BuildContext context,
    DateTime date,
    DateTime firstOfMonth,
    int totalDays,
  ) {
    if (date.isBefore(firstOfMonth) ||
        date.isAfter(DateX.addDays(firstOfMonth, totalDays - 1))) {
      return const SizedBox(height: 52);
    }
    final summary = days[DateX.key(date)];
    return _CalendarCell(
      date: date,
      summary: summary,
      selected: DateX.isSameDay(date, selectedDay),
      isToday: DateX.isSameDay(date, today),
      onTap: () => onSelect(date),
    );
  }
}

class _CalendarCell extends StatelessWidget {
  const _CalendarCell({
    required this.date,
    required this.summary,
    required this.selected,
    required this.isToday,
    required this.onTap,
  });

  final DateTime date;
  final DailySummary? summary;
  final bool selected;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final scheduled = summary?.scheduled ?? 0;
    final completed = summary?.completed ?? 0;
    final perfect = summary?.isPerfect ?? false;
    final background = selected
        ? t.primaryDeep
        : perfect
            ? t.primarySoft
            : Colors.transparent;
    final foreground =
        selected ? t.onPrimary : (perfect ? t.primaryDeep : t.ink);

    return Semantics(
      button: true,
      selected: selected,
      label:
          '${DateX.fullDate(date)}, $completed of $scheduled habits completed',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1.5, vertical: 3),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: double.infinity,
              height: 46,
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(Radii.sm - 2),
                border: isToday && !selected
                    ? Border.all(color: t.primary, width: 1.2)
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${date.day}',
                    style: textTheme.labelMedium?.copyWith(
                      color: foreground,
                      fontWeight: perfect || selected
                          ? FontWeight.w800
                          : FontWeight.w600,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  _CompletionDots(
                    scheduled: scheduled,
                    completed: completed,
                    selected: selected,
                    perfect: perfect,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CompletionDots extends StatelessWidget {
  const _CompletionDots({
    required this.scheduled,
    required this.completed,
    required this.selected,
    required this.perfect,
  });

  final int scheduled;
  final int completed;
  final bool selected;
  final bool perfect;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final count = completed.clamp(0, 3);
    if (count == 0) {
      return const SizedBox(height: 5);
    }
    return SizedBox(
      height: 5,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var index = 0; index < count; index++)
            Container(
              width: 4,
              height: 4,
              margin: const EdgeInsets.symmetric(horizontal: 0.7),
              decoration: BoxDecoration(
                color: selected
                    ? t.onPrimary
                    : perfect
                        ? t.primaryDeep
                        : t.primary,
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}

class _MonthProgressStrip extends StatelessWidget {
  const _MonthProgressStrip({required this.month});

  final MonthStats month;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return SurfaceCard(
            child: Column(
        children: [
          Row(
            children: [
              Icon(LucideIcons.chartNoAxesColumn, size: 16, color: t.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  month.scheduled == 0
                      ? 'No scheduled habits this month'
                      : '${month.completed} of ${month.scheduled} check-ins this month',
                  style: textTheme.bodySmall?.copyWith(color: t.inkMuted),
                ),
              ),
              Text(
                '${(month.ratio * 100).round()}%',
                style: textTheme.labelMedium?.copyWith(
                  color: t.primaryDeep,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(Radii.pill),
            child: LinearProgressIndicator(
              value: month.ratio,
              minHeight: 5,
              backgroundColor: t.surfaceStrong,
              color: t.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectedDayHeader extends StatelessWidget {
  const _SelectedDayHeader({
    required this.date,
    required this.isToday,
    required this.completed,
    required this.scheduled,
  });

  final DateTime date;
  final bool isToday;
  final int completed;
  final int scheduled;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Eyebrow(DateX.weekdayLong(date)),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    DateX.monthDay(date),
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (isToday) ...[
                    const SizedBox(width: Space.xs),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: t.primarySoft,
                        borderRadius: BorderRadius.circular(Radii.pill),
                      ),
                      child: Text(
                        'TODAY',
                        style: textTheme.labelSmall?.copyWith(
                          color: t.primaryDeep,
                          fontSize: 8,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        if (scheduled > 0)
          Text(
            '$completed / $scheduled completed',
            style: textTheme.bodySmall?.copyWith(color: t.inkMuted),
          ),
      ],
    );
  }
}

class _SelectedDayDetails extends StatelessWidget {
  const _SelectedDayDetails({
    required this.habits,
    required this.completedIds,
    required this.isFuture,
    required this.hasScheduled,
    required this.earliestHabitDate,
    required this.selectedDay,
    required this.tokens,
  });

  final List<Habit> habits;
  final Set<int> completedIds;
  final bool isFuture;
  final bool hasScheduled;
  final DateTime earliestHabitDate;
  final DateTime selectedDay;
  final AppTokens tokens;

  @override
  Widget build(BuildContext context) {
    if (!hasScheduled) {
      final beforeStart = selectedDay.isBefore(earliestHabitDate);
      return SurfaceCard(
        padding: const EdgeInsets.all(Space.lg),
        child: Row(
          children: [
            Icon(
              isFuture ? LucideIcons.clock3 : LucideIcons.sun,
              size: 20,
              color: tokens.inkFaint,
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Text(
                beforeStart
                    ? 'HabitFlow had not started yet on this day.'
                    : isFuture
                        ? 'Nothing scheduled here yet. A quiet day ahead.'
                        : 'No habits were scheduled on this day.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: tokens.inkMuted,
                      height: 1.45,
                    ),
              ),
            ),
          ],
        ),
      );
    }

    return SurfaceCard(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.md,
        vertical: Space.xs,
      ),
      child: Column(
        children: [
          for (var index = 0; index < habits.length; index++) ...[
            if (index > 0) const AppDivider(),
            _HistoryRow(
              habit: habits[index],
              completed: completedIds.contains(habits[index].id),
              isFuture: isFuture,
            ),
          ],
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    required this.habit,
    required this.completed,
    required this.isFuture,
  });

  final Habit habit;
  final bool completed;
  final bool isFuture;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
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
                Text(
                  habit.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: completed ? t.inkMuted : t.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isFuture
                      ? 'Scheduled'
                      : completed
                          ? 'Completed'
                          : 'Not completed',
                  style: textTheme.bodySmall?.copyWith(
                    color: completed
                        ? t.primaryDeep
                        : isFuture
                            ? t.inkFaint
                            : t.inkMuted,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            completed
                ? LucideIcons.circleCheck
                : isFuture
                    ? LucideIcons.clock3
                    : LucideIcons.circle,
            size: 20,
            color: completed
                ? t.primaryDeep
                : isFuture
                    ? t.inkFaint
                    : t.border,
          ),
        ],
      ),
    );
  }
}
