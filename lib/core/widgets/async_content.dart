import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_tokens.dart';

class AsyncContent<T> extends StatelessWidget {
  const AsyncContent({
    super.key,
    required this.value,
    required this.builder,
    this.onRetry,
    this.loadingLabel = 'Gathering your day',
  });

  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final VoidCallback? onRetry;
  final String loadingLabel;

  @override
  Widget build(BuildContext context) {
    if (value.hasValue) return builder(value.requireValue);
    if (value.hasError) {
      return AppErrorView(onRetry: onRetry);
    }
    return AppLoading(label: loadingLabel);
  }
}

class AppLoading extends StatelessWidget {
  const AppLoading({super.key, this.label = 'Gathering your day'});

  final String label;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Space.huge),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: t.primary,
                backgroundColor: t.surfaceStrong,
              ),
            ),
            const SizedBox(height: Space.md),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: t.inkFaint,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class AppErrorView extends StatelessWidget {
  const AppErrorView({super.key, this.onRetry});

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Space.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: t.surfaceMuted,
                shape: BoxShape.circle,
                border: Border.all(color: t.border),
              ),
              child: Icon(LucideIcons.circleAlert, color: t.danger, size: 24),
            ),
            const SizedBox(height: Space.md),
            Text(
              'Something interrupted us',
              textAlign: TextAlign.center,
              style: textTheme.titleLarge,
            ),
            const SizedBox(height: Space.xs),
            Text(
              'Your local data could not be opened. Nothing has been uploaded '
              'or lost — try loading it again.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: t.inkMuted),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: Space.lg),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(LucideIcons.rotateCcw, size: 16),
                label: const Text('Try again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class StreakPill extends StatelessWidget {
  const StreakPill({
    super.key,
    required this.streak,
    this.onDark = false,
    this.compact = false,
  });

  final int streak;
  final bool onDark;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final foreground = onDark ? t.heroInk : t.primaryDeep;
    final background = onDark
        ? Colors.white.withValues(alpha: 0.12)
        : t.primarySoft;
    final label = streak <= 0
        ? 'Start a streak'
        : '$streak day${streak == 1 ? '' : 's'}';
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? Space.xs : Space.sm,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(
          color: onDark
              ? Colors.white.withValues(alpha: 0.12)
              : t.primary.withValues(alpha: 0.14),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            LucideIcons.flame,
            size: compact ? 13 : 15,
            color: onDark ? const Color(0xFFF0CE9E) : const Color(0xFFB77A4F),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w700,
                  fontSize: compact ? 11 : 12,
                ),
          ),
        ],
      ),
    );
  }
}
