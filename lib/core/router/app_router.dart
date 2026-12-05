import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/database/app_database.dart';
import '../../features/about/about_screen.dart';
import '../../features/calendar/calendar_screen.dart';
import '../../features/habits/add_edit_habit_screen.dart';
import '../../features/habits/discover_screen.dart';
import '../../features/habits/habits_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/statistics/statistics_screen.dart';
import '../theme/app_tokens.dart';
import '../widgets/surface_card.dart';
import '../../app/app_shell.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'root');

GoRouter createAppRouter() {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/home',
    restorationScopeId: 'habitflow-router',
    routes: [
      GoRoute(
        path: '/',
        redirect: (context, state) => '/home',
      ),
      StatefulShellRoute.indexedStack(
        restorationScopeId: 'habitflow-shell',
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            restorationScopeId: 'branch-home',
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            restorationScopeId: 'branch-habits',
            routes: [
              GoRoute(
                path: '/habits',
                builder: (context, state) => const HabitsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            restorationScopeId: 'branch-statistics',
            routes: [
              GoRoute(
                path: '/statistics',
                builder: (context, state) => const StatisticsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            restorationScopeId: 'branch-calendar',
            routes: [
              GoRoute(
                path: '/calendar',
                builder: (context, state) => const CalendarScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            restorationScopeId: 'branch-settings',
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/habit/new',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _fadePage(
          state,
          const AddEditHabitScreen(),
        ),
      ),
      GoRoute(
        path: '/habit/:id/edit',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) {
          final habitId = int.tryParse(state.pathParameters['id'] ?? '');
          final habit = state.extra is Habit ? state.extra as Habit : null;
          return _fadePage(
            state,
            AddEditHabitScreen(habitId: habitId, initialHabit: habit),
          );
        },
      ),
      GoRoute(
        path: '/habits/discover',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _fadePage(
          state,
          const DiscoverScreen(),
        ),
      ),
      GoRoute(
        path: '/about',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => _fadePage(
          state,
          const AboutScreen(),
        ),
      ),
    ],
    errorBuilder: (context, state) => const _RouteNotFound(),
  );
}

CustomTransitionPage<void> _fadePage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 240),
    reverseTransitionDuration: const Duration(milliseconds: 200),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.018),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _RouteNotFound extends StatelessWidget {
  const _RouteNotFound();

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Scaffold(
      backgroundColor: t.background,
      body: SafeArea(
        child: EmptyState(
          icon: LucideIcons.compass,
          title: 'That page wandered off',
          message: 'The link you followed does not match a screen in HabitFlow.',
          primaryAction: FilledButton(
            onPressed: () => context.go('/home'),
            child: const Text('Back to home'),
          ),
        ),
      ),
    );
  }
}
