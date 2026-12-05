import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_tokens.dart';

/// A lightweight, app-styled toast that lives inside the main shell, above the
/// floating navigation bar and beside the floating action button.
@immutable
class AppToastData {
  const AppToastData({
    required this.id,
    required this.message,
    required this.icon,
    required this.error,
    this.actionLabel,
    this.onAction,
    this.bottomOffset = 0,
  });

  final int id;
  final String message;
  final IconData icon;
  final bool error;
  final String? actionLabel;
  final VoidCallback? onAction;
  final double bottomOffset;
}

final shellToastProvider =
    NotifierProvider<ShellToastController, AppToastData?>(
  ShellToastController.new,
);

final routeToastProvider =
    NotifierProvider<ShellToastController, AppToastData?>(
  ShellToastController.new,
);

class ShellToastController extends Notifier<AppToastData?> {
  Timer? _timer;
  int _nextId = 0;

  @override
  AppToastData? build() {
    ref.onDispose(() => _timer?.cancel());
    return null;
  }

  void show(
    String message, {
    IconData icon = LucideIcons.check,
    bool error = false,
    String? actionLabel,
    VoidCallback? onAction,
    double bottomOffset = 0,
  }) {
    _timer?.cancel();
    state = AppToastData(
      id: _nextId++,
      message: message,
      icon: icon,
      error: error,
      actionLabel: actionLabel,
      onAction: onAction,
      bottomOffset: bottomOffset,
    );
    _timer = Timer(
      Duration(seconds: actionLabel != null ? 6 : 4),
      dismiss,
    );
  }

  void dismiss() {
    _timer?.cancel();
    _timer = null;
    if (state == null) return;
    state = null;
  }
}

/// Shows a toast above the shell navigation bar. Safe to call from any screen
/// inside the app's [ProviderScope].
void showShellToast(
  BuildContext context,
  String message, {
  IconData icon = LucideIcons.check,
  bool error = false,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  ProviderScope.containerOf(context, listen: false)
      .read(shellToastProvider.notifier)
      .show(
        message,
        icon: icon,
        error: error,
        actionLabel: actionLabel,
        onAction: onAction,
      );
}

/// Shows a toast above the current route, outside the shell. Used by
/// full-screen routes such as the habit editor and Discover.
void showRouteToast(
  BuildContext context,
  String message, {
  IconData icon = LucideIcons.check,
  bool error = false,
  String? actionLabel,
  VoidCallback? onAction,
  double bottomOffset = 0,
}) {
  ProviderScope.containerOf(context, listen: false)
      .read(routeToastProvider.notifier)
      .show(
        message,
        icon: icon,
        error: error,
        actionLabel: actionLabel,
        onAction: onAction,
        bottomOffset: bottomOffset,
      );
}

class ShellToast extends ConsumerWidget {
  const ShellToast({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(shellToastProvider);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.25),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: data == null
          ? const SizedBox.shrink(key: ValueKey('shell-toast-empty'))
          : _ShellToastBody(
              key: ValueKey('shell-toast-${data.id}'),
              data: data,
              onDismiss: () =>
                  ref.read(shellToastProvider.notifier).dismiss(),
            ),
    );
  }
}

class RouteToastHost extends ConsumerWidget {
  const RouteToastHost({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(routeToastProvider);
    if (data == null) return const SizedBox.shrink();
    final media = MediaQuery.of(context);
    final bottom = math.max(media.viewInsets.bottom, media.viewPadding.bottom) +
        Space.md +
        data.bottomOffset;
    return Positioned(
      left: Space.md,
      right: Space.md,
      bottom: bottom,
      child: Material(
        type: MaterialType.transparency,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) {
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.25),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            );
          },
          child: _ShellToastBody(
            key: ValueKey('route-toast-${data.id}'),
            data: data,
            onDismiss: () => ref.read(routeToastProvider.notifier).dismiss(),
          ),
        ),
      ),
    );
  }
}

class _ShellToastBody extends StatelessWidget {
  const _ShellToastBody({
    super.key,
    required this.data,
    required this.onDismiss,
  });

  final AppToastData data;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final background = t.isDark ? t.surfaceStrong : t.ink;
    final foreground = t.isDark ? t.ink : t.surface;
    final accent = t.isDark ? t.primary : const Color(0xFFBBD7C1);

    return Semantics(
      container: true,
      liveRegion: true,
      child: GestureDetector(
        onTap: onDismiss,
        behavior: HitTestBehavior.opaque,
        child: Container(
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(Radii.md),
            border: Border.all(
              color: t.isDark ? t.border : Colors.transparent,
            ),
            boxShadow: [
              BoxShadow(
                color: t.shadow,
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: EdgeInsets.fromLTRB(
            Space.sm + 2,
            Space.xs + 2,
            data.actionLabel == null ? Space.sm + 2 : Space.xxs,
            Space.xs + 2,
          ),
          child: Row(
            children: [
              Icon(
                data.error ? LucideIcons.circleAlert : data.icon,
                size: 18,
                color: data.error ? t.danger : accent,
              ),
              const SizedBox(width: Space.xs + 2),
              Expanded(
                child: Text(
                  data.message,
                  style: textTheme.bodyMedium?.copyWith(
                    color: foreground,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (data.actionLabel != null)
                TextButton(
                  onPressed: () {
                    onDismiss();
                    data.onAction?.call();
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: accent,
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.xs + 2,
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    data.actionLabel!,
                    style: textTheme.labelMedium?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
