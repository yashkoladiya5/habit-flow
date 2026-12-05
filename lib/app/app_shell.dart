import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/theme/app_tokens.dart';
import '../core/utils/haptics.dart';
import '../core/widgets/shell_toast.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const List<_Branch> _branches = [
    _Branch(label: 'Home', icon: LucideIcons.home),
    _Branch(label: 'Habits', icon: LucideIcons.listChecks),
    _Branch(label: 'Statistics', icon: LucideIcons.chartNoAxesColumn),
    _Branch(label: 'Calendar', icon: LucideIcons.calendarDays),
    _Branch(label: 'Settings', icon: LucideIcons.settings),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppTokens.of(context);
    final currentIndex = navigationShell.currentIndex;
    final showFab = currentIndex == 0 || currentIndex == 1;

    // Mirrors the height of [_FloatingNavBar] so toasts can sit right above it.
    final navHeight =
        math.max(MediaQuery.paddingOf(context).bottom, Space.xs) + 4 + 70;

    return Scaffold(
      extendBody: true,
      backgroundColor: t.background,
      body: Stack(
        children: [
          navigationShell,
          AnimatedPositioned(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            left: Space.md,
            right: showFab ? Space.md + 56 + Space.sm : Space.md,
            bottom: navHeight + Space.sm,
            child: const ShellToast(),
          ),
        ],
      ),
      floatingActionButton: AnimatedScale(
        scale: showFab ? 1 : 0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        child: showFab
            ? FloatingActionButton(
                key: const ValueKey('add-habit'),
                heroTag: 'new-habit-fab',
                tooltip: 'New habit',
                onPressed: () {
                  triggerHaptic(ref, strength: HapticStrength.selection);
                  context.push('/habit/new');
                },
                backgroundColor: t.primaryDeep,
                foregroundColor: t.onPrimary,
                elevation: 2,
                highlightElevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Radii.md),
                ),
                child: const Icon(LucideIcons.plus, size: 23),
              )
            : const SizedBox.shrink(),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: _FloatingNavBar(
        currentIndex: currentIndex,
        branches: _branches,
        onSelect: (index) {
          triggerHaptic(ref, strength: HapticStrength.selection);
          navigationShell.goBranch(
            index,
            initialLocation: index == currentIndex,
          );
        },
      ),
    );
  }
}

class _Branch {
  const _Branch({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

class _FloatingNavBar extends StatelessWidget {
  const _FloatingNavBar({
    required this.currentIndex,
    required this.branches,
    required this.onSelect,
  });

  final int currentIndex;
  final List<_Branch> branches;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: Space.xs),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.md, 0, Space.md, 4),
        child: Container(
          height: 70,
          decoration: BoxDecoration(
            color: t.surface,
            borderRadius: BorderRadius.circular(Radii.xl),
            border: Border.all(color: t.border),
            boxShadow: [
              BoxShadow(
                color: t.shadow,
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              for (var index = 0; index < branches.length; index++)
                Expanded(
                  child: _NavItem(
                    branch: branches[index],
                    selected: index == currentIndex,
                    onTap: () => onSelect(index),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.branch,
    required this.selected,
    required this.onTap,
  });

  final _Branch branch;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      selected: selected,
      label: branch.label,
      child: InkWell(
        key: ValueKey('nav-${branch.label.toLowerCase()}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.md),
        splashColor: t.primary.withValues(alpha: 0.05),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 190),
              curve: Curves.easeOutCubic,
              width: 40,
              height: 28,
              decoration: BoxDecoration(
                color: selected ? t.primarySoft : Colors.transparent,
                borderRadius: BorderRadius.circular(Radii.xs),
              ),
              child: Icon(
                branch.icon,
                size: 19,
                color: selected ? t.primaryDeep : t.inkFaint,
              ),
            ),
            const SizedBox(height: 3),
            SizedBox(
              height: 12,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  branch.label,
                  maxLines: 1,
                  style: textTheme.labelSmall?.copyWith(
                    fontSize: 9,
                    letterSpacing: 0.1,
                    color: selected ? t.primaryDeep : t.inkFaint,
                    fontWeight:
                        selected ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
