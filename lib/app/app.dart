import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/providers/app_providers.dart';
import '../core/router/app_router.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/app_tokens.dart';
import '../core/widgets/shell_toast.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = createAppRouter();
  ref.onDispose(router.dispose);
  return router;
});

class HabitFlowApp extends ConsumerWidget {
  const HabitFlowApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'HabitFlow',
      debugShowCheckedModeBanner: false,
      restorationScopeId: 'habitflow-app',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.themeMode,
      themeAnimationDuration: const Duration(milliseconds: 260),
      themeAnimationCurve: Curves.easeOutCubic,
      routerConfig: router,
      builder: (context, child) {
        final tokens = AppTokens.of(context);
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness:
                tokens.isDark ? Brightness.light : Brightness.dark,
            statusBarBrightness:
                tokens.isDark ? Brightness.dark : Brightness.light,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarDividerColor: Colors.transparent,
            systemNavigationBarIconBrightness:
                tokens.isDark ? Brightness.light : Brightness.dark,
            systemNavigationBarContrastEnforced: false,
          ),
          child: _ReminderSync(
            child: Stack(
              children: [
                child ?? const SizedBox.shrink(),
                const RouteToastHost(),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Reschedules local reminders after habit edits and after returning from the
/// system settings screen. Scheduling is always derived from the database, so a
/// failed notification can never corrupt the user's habit data.
class _ReminderSync extends ConsumerStatefulWidget {
  const _ReminderSync({required this.child});

  final Widget child;

  @override
  ConsumerState<_ReminderSync> createState() => _ReminderSyncState();
}

class _ReminderSyncState extends ConsumerState<_ReminderSync>
    with WidgetsBindingObserver {
  Timer? _debounce;
  bool _running = false;
  bool _pending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _schedule());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _debounce?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _schedule();
  }

  void _schedule() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      unawaited(_sync());
    });
  }

  Future<void> _sync() async {
    if (_running) {
      _pending = true;
      return;
    }
    _running = true;
    try {
      final habits = await ref.read(habitRepositoryProvider).activeHabitsOnce();
      final settings = ref.read(settingsProvider);
      await ref
          .read(reminderSchedulerProvider)
          .rescheduleAll(habits, settings);
    } catch (_) {
      // Reminder failures are silent by design; the tracker keeps working.
    } finally {
      _running = false;
      if (_pending) {
        _pending = false;
        _schedule();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(habitsProvider, (previous, next) {
      if (next.hasValue) _schedule();
    });
    ref.listen(
      settingsProvider.select((settings) => settings.notificationsEnabled),
      (previous, next) {
        if (previous != next) _schedule();
      },
    );
    return widget.child;
  }
}
