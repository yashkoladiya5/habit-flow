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
import '../../core/utils/haptics.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/async_content.dart';
import '../../core/widgets/habit_card.dart';
import '../../data/database/app_database.dart';
import '../../data/seed/discover_suggestions.dart';

class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  DiscoverCategory? _category;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final habitsAsync = ref.watch(habitsProvider);
    return Scaffold(
      backgroundColor: t.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(LucideIcons.chevronLeft),
          onPressed: () => context.canPop() ? context.pop() : context.go('/habits'),
        ),
        title: Text(
          'Discover',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: t.inkMuted,
              ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: AsyncContent<List<Habit>>(
          value: habitsAsync,
          onRetry: () => ref.invalidate(habitsProvider),
          builder: (habits) => _buildContent(context, habits),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, List<Habit> habits) {
    final t = AppTokens.of(context);
    final existingTitles = {
      for (final habit in habits) habit.title.trim().toLowerCase(),
    };
    final suggestions = _category == null
        ? discoverSuggestions
        : discoverSuggestions
            .where((suggestion) => suggestion.discoverCategory == _category)
            .toList(growable: false);

    return CustomScrollView(
      key: const ValueKey('discover-scroll'),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            Space.xs,
            Space.screen,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow('A SMALL LIBRARY OF BEGINNINGS'),
                const SizedBox(height: Space.xs),
                Text(
                  'Discover',
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontSize: 34,
                      ),
                ),
                const SizedBox(height: Space.xs),
                Text(
                  'Pre-written starting points, bundled on this device. Add one '
                  'in a tap, then make it yours.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: t.inkMuted,
                      ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 64,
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
                _CategoryFilter(
                  label: 'All',
                  selected: _category == null,
                  onTap: () => setState(() => _category = null),
                ),
                for (final category in DiscoverCategory.values) ...[
                  const SizedBox(width: Space.xs),
                  _CategoryFilter(
                    label: category.label,
                    selected: _category == category,
                    onTap: () => setState(
                      () => _category = _category == category ? null : category,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            Space.xs,
            Space.screen,
            0,
          ),
          sliver: SliverList.separated(
            itemCount: suggestions.length,
            separatorBuilder: (context, index) =>
                const SizedBox(height: Space.sm),
            itemBuilder: (context, index) {
              final suggestion = suggestions[index];
              final added =
                  existingTitles.contains(suggestion.title.trim().toLowerCase());
              return SuggestionCard(
                title: suggestion.title,
                description: suggestion.description,
                categoryLabel: suggestion.discoverCategory.label,
                icon: habitIconFor(suggestion.iconKey).icon,
                color: Color(suggestion.colorValue),
                added: added,
                onAdd: () => unawaited(_add(context, suggestion)),
              );
            },
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            Space.xl,
            Space.screen,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: Row(
              children: [
                Icon(LucideIcons.lock, size: 14, color: t.inkFaint),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'This catalogue is stored inside the app. No content is '
                    'downloaded or refreshed remotely.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: t.inkFaint,
                          height: 1.4,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
      ],
    );
  }

  Future<void> _add(BuildContext context, DiscoverSuggestion suggestion) async {
    triggerHaptic(ref, strength: HapticStrength.medium);
    final repository = ref.read(habitRepositoryProvider);
    try {
      final id = await repository.createHabit(suggestion.toDraft());
      if (!context.mounted) return;
      showAppSnackBar(
        context,
        '${suggestion.title} added.',
        actionLabel: 'Undo',
        onAction: () => unawaited(repository.deleteHabit(id)),
      );
    } catch (_) {
      if (!context.mounted) return;
      showAppSnackBar(
        context,
        'Could not add that habit. Please try again.',
        error: true,
      );
    }
  }
}

class _CategoryFilter extends StatelessWidget {
  const _CategoryFilter({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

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
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: selected ? t.primaryDeep : t.surface,
            borderRadius: BorderRadius.circular(Radii.pill),
            border: Border.all(color: selected ? t.primaryDeep : t.border),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: selected ? t.onPrimary : t.inkMuted,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
      ),
    );
  }
}
