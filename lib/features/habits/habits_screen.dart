import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/constants/app_enums.dart';
import '../../core/constants/habit_icons.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/date_x.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/async_content.dart';
import '../../core/widgets/habit_card.dart';
import '../../core/widgets/surface_card.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/habit_repository.dart';

class HabitsScreen extends ConsumerStatefulWidget {
  const HabitsScreen({super.key});

  @override
  ConsumerState<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends ConsumerState<HabitsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  bool _searchOpen = false;
  HabitCategory? _category;

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final dataAsync = ref.watch(appDataProvider);
    return Scaffold(
      backgroundColor: t.background,
      body: SafeArea(
        bottom: false,
        child: AsyncContent<AppData>(
          value: dataAsync,
          onRetry: () => refreshLocalData(ref),
          builder: (data) => _buildContent(context, data),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, AppData data) {
    final t = AppTokens.of(context);
    final todayKey = DateX.key(data.today);
    final todayCompleted = data.habits
        .where(
          (habit) => data.completionKeys.contains(
            (habitId: habit.id, dateKey: todayKey),
          ),
        )
        .length;
    final query = _searchController.text.trim().toLowerCase();
    final filtered = data.habits.where((habit) {
      final categoryMatches =
          _category == null || habit.categoryValue == _category;
      if (!categoryMatches) return false;
      if (query.isEmpty) return true;
      return habit.title.toLowerCase().contains(query) ||
          (habit.description ?? '').toLowerCase().contains(query) ||
          habit.categoryValue.label.toLowerCase().contains(query);
    }).toList(growable: false);
    final categories = {
      for (final habit in data.habits) habit.categoryValue,
    }.toList()
      ..sort((a, b) => a.index.compareTo(b.index));

    return CustomScrollView(
      key: const ValueKey('habits-scroll'),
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
              eyebrow: 'YOUR LIBRARY',
              title: 'My habits',
              subtitle: data.habits.isEmpty
                  ? 'The habits you keep, all in one place.'
                  : '${data.habits.length} active · $todayCompleted done today',
              padding: EdgeInsets.zero,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _HeaderAction(
                    icon: LucideIcons.compass,
                    label: 'Discover habits',
                    onTap: () => context.push('/habits/discover'),
                  ),
                  const SizedBox(width: Space.xs),
                  _HeaderAction(
                    icon: _searchOpen ? LucideIcons.x : LucideIcons.search,
                    label: _searchOpen ? 'Close search' : 'Search habits',
                    selected: _searchOpen,
                    onTap: () {
                      setState(() {
                        _searchOpen = !_searchOpen;
                        if (!_searchOpen) {
                          _searchController.clear();
                          _searchFocus.unfocus();
                        }
                      });
                      if (_searchOpen) {
                        Future<void>.delayed(
                          const Duration(milliseconds: 80),
                          _searchFocus.requestFocus,
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_searchOpen)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              Space.md,
              Space.screen,
              0,
            ),
            sliver: SliverToBoxAdapter(
              child: TextField(
                controller: _searchController,
                focusNode: _searchFocus,
                textInputAction: TextInputAction.search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search by name or category',
                  prefixIcon: const Icon(LucideIcons.search, size: 18),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(LucideIcons.x, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        ),
                ),
              ),
            ),
          ),
        if (data.habits.isNotEmpty && categories.length > 1)
          SliverToBoxAdapter(
            child: SizedBox(
              height: 60,
              child: ListView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  Space.screen,
                  Space.md,
                  Space.screen,
                  0,
                ),
                children: [
                  _FilterChip(
                    label: 'All',
                    selected: _category == null,
                    onTap: () => setState(() => _category = null),
                  ),
                  for (final category in categories) ...[
                    const SizedBox(width: Space.xs),
                    _FilterChip(
                      label: category.label,
                      color: category.color,
                      selected: _category == category,
                      onTap: () => setState(
                        () => _category =
                            _category == category ? null : category,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        if (data.habits.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              icon: LucideIcons.leaf,
              title: 'Your first habit starts here',
              message:
                  'Name something you would like to do more often. Keep it '
                  'small enough that a busy day cannot talk you out of it.',
              primaryAction: FilledButton.icon(
                onPressed: () => context.push('/habit/new'),
                icon: const Icon(LucideIcons.plus, size: 18),
                label: const Text('Create a habit'),
              ),
              secondaryAction: TextButton.icon(
                onPressed: () => context.push('/habits/discover'),
                icon: const Icon(LucideIcons.compass, size: 17),
                label: const Text('Browse Discover'),
              ),
            ),
          )
        else if (filtered.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              icon: LucideIcons.search,
              title: 'No habits found',
              message:
                  'Try a different word, or clear the filters to see all of '
                  'your habits again.',
              compact: true,
              primaryAction: OutlinedButton(
                onPressed: () {
                  setState(() {
                    _category = null;
                    _searchController.clear();
                    _searchOpen = false;
                  });
                },
                child: const Text('Clear filters'),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              Space.md,
              Space.screen,
              0,
            ),
            sliver: SliverList.separated(
              itemCount: filtered.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(height: Space.sm),
              itemBuilder: (context, index) {
                final habit = filtered[index];
                final completed = data.completionKeys.contains(
                  (habitId: habit.id, dateKey: todayKey),
                );
                return HabitCard(
                  habit: habit,
                  completed: completed,
                  showDescription: true,
                  streak: currentStreakForHabit(
                    habit,
                    data.completionKeys,
                    data.today,
                  ),
                  onToggle: () => unawaited(
                    _toggle(context, habit, data.today),
                  ),
                  onTap: () => context.push(
                    '/habit/${habit.id}/edit',
                    extra: habit,
                  ),
                  trailing: SizedBox(
                    width: 34,
                    height: 44,
                    child: IconButton(
                      tooltip: 'More actions for ${habit.title}',
                      onPressed: () => _showActions(context, habit),
                      icon: const Icon(LucideIcons.ellipsis, size: 18),
                      color: t.inkFaint,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ),
                );
              },
            ),
          ),
        if (filtered.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              Space.md,
              Space.screen,
              0,
            ),
            sliver: SliverToBoxAdapter(
              child: SurfaceCard(
                onTap: () => context.push('/habits/discover'),
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.md,
                  vertical: Space.sm,
                ),
                child: Row(
                  children: [
                    IconBadge(
                      icon: LucideIcons.compass,
                      color: t.primary,
                      size: 38,
                      iconSize: 18,
                      radius: Radii.xs,
                    ),
                    const SizedBox(width: Space.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Find another small habit',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'Browse the bundled Discover library.',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: t.inkMuted),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      LucideIcons.chevronRight,
                      size: 17,
                      color: t.inkFaint,
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 128)),
      ],
    );
  }

  Future<void> _toggle(
    BuildContext context,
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

  Future<void> _showActions(BuildContext context, Habit habit) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      builder: (sheetContext) {
        final t = AppTokens.of(sheetContext);
        final textTheme = Theme.of(sheetContext).textTheme;
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              0,
              Space.screen,
              Space.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconBadge(
                      icon: habitIconFor(habit.iconKey).icon,
                      color: Color(habit.colorValue),
                      size: 42,
                      iconSize: 20,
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
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            habit.categoryValue.label,
                            style: textTheme.bodySmall?.copyWith(
                              color: t.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Space.md),
                _SheetAction(
                  icon: LucideIcons.pencil,
                  label: 'Edit habit',
                  onTap: () => Navigator.of(sheetContext).pop('edit'),
                ),
                _SheetAction(
                  icon: LucideIcons.trash2,
                  label: 'Delete habit',
                  destructive: true,
                  onTap: () => Navigator.of(sheetContext).pop('delete'),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (!context.mounted || action == null) return;

    if (action == 'edit') {
      unawaited(context.push('/habit/${habit.id}/edit', extra: habit));
      return;
    }

    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete “${habit.title}”?',
      message:
          'This removes the habit and its completion history from this '
          'device. It cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
      icon: LucideIcons.trash2,
    );
    if (!confirmed || !context.mounted) return;

    triggerHaptic(ref, strength: HapticStrength.medium);
    try {
      await ref.read(reminderSchedulerProvider).cancelForHabit(habit.id);
      await ref.read(habitRepositoryProvider).deleteHabit(habit.id);
      if (context.mounted) {
        showAppSnackBar(context, '${habit.title} deleted.');
      }
    } catch (_) {
      if (context.mounted) {
        showAppSnackBar(
          context,
          'Could not delete that habit. Please try again.',
          error: true,
        );
      }
    }
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        child: Material(
          color: selected ? t.primarySoft : t.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.sm),
            side: BorderSide(color: selected ? t.primary.withValues(alpha: 0.2) : t.border),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(Radii.sm),
            child: SizedBox(
              width: 44,
              height: 44,
              child: Icon(
                icon,
                size: 20,
                color: selected ? t.primaryDeep : t.inkMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(
            horizontal: Space.sm + 2,
            vertical: 9,
          ),
          decoration: BoxDecoration(
            color: selected ? t.primaryDeep : t.surface,
            borderRadius: BorderRadius.circular(Radii.pill),
            border: Border.all(
              color: selected ? t.primaryDeep : t.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (color != null) ...[
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: selected ? t.onPrimary : color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: selected ? t.onPrimary : t.inkMuted,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetAction extends StatelessWidget {
  const _SheetAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final color = destructive ? t.danger : t.ink;
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: Space.xs),
      leading: Icon(icon, size: 20, color: color),
      title: Text(
        label,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
      ),
      trailing: Icon(
        LucideIcons.chevronRight,
        size: 17,
        color: t.inkFaint,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.sm),
      ),
    );
  }
}
