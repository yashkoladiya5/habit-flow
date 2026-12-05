import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/app_segmented.dart';
import '../../core/widgets/surface_card.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppTokens.of(context);
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);

    return Scaffold(
      backgroundColor: t.background,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          key: const ValueKey('settings-scroll'),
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
                  eyebrow: 'MAKE IT YOURS',
                  title: 'Settings',
                  subtitle: 'A few quiet choices, kept on this device.',
                  padding: EdgeInsets.zero,
                ),
              ),
            ),
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(
                Space.screen,
                Space.xl,
                Space.screen,
                Space.xs,
              ),
              sliver: SliverToBoxAdapter(child: Eyebrow('APPEARANCE')),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: Space.screen),
              sliver: SliverToBoxAdapter(
                child: SurfaceCard(
                                    child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Theme',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Warm light, deep dark, or follow the system.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: t.inkMuted,
                            ),
                      ),
                      const SizedBox(height: Space.sm),
                      AppSegmented<ThemeMode>(
                        value: settings.themeMode,
                        onChanged: (mode) {
                          triggerHaptic(
                            ref,
                            strength: HapticStrength.selection,
                          );
                          unawaited(controller.setThemeMode(mode));
                        },
                        options: const [
                          SegmentOption(
                            value: ThemeMode.light,
                            label: 'Light',
                            icon: LucideIcons.sun,
                          ),
                          SegmentOption(
                            value: ThemeMode.dark,
                            label: 'Dark',
                            icon: LucideIcons.moon,
                          ),
                          SegmentOption(
                            value: ThemeMode.system,
                            label: 'System',
                            icon: LucideIcons.monitor,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(
                Space.screen,
                Space.xl,
                Space.screen,
                Space.xs,
              ),
              sliver: SliverToBoxAdapter(child: Eyebrow('PREFERENCES')),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: Space.screen),
              sliver: SliverToBoxAdapter(
                child: SurfaceCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.md,
                    vertical: Space.xs,
                  ),
                  child: Column(
                    children: [
                      _SettingRow(
                        icon: LucideIcons.calendarDays,
                        title: 'First day of week',
                        subtitle: 'Controls how the calendar month is laid out.',
                        trailing: const SizedBox.shrink(),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: Space.sm),
                        child: AppSegmented<int>(
                          value: settings.firstDayOfWeek,
                          onChanged: (day) {
                            triggerHaptic(
                              ref,
                              strength: HapticStrength.selection,
                            );
                            unawaited(controller.setFirstDayOfWeek(day));
                          },
                          options: const [
                            SegmentOption(
                              value: DateTime.monday,
                              label: 'Monday',
                            ),
                            SegmentOption(
                              value: DateTime.sunday,
                              label: 'Sunday',
                            ),
                          ],
                        ),
                      ),
                      const AppDivider(),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: settings.hapticsEnabled,
                        onChanged: (value) {
                          triggerHaptic(
                            ref,
                            strength: HapticStrength.selection,
                          );
                          unawaited(controller.setHapticsEnabled(value));
                        },
                        secondary: _RowIcon(
                          icon: LucideIcons.smartphone,
                          color: t.primary,
                        ),
                        title: const Text('Haptic feedback'),
                        subtitle: const Text('A subtle tap when you check in.'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(
                Space.screen,
                Space.xl,
                Space.screen,
                Space.xs,
              ),
              sliver: SliverToBoxAdapter(child: Eyebrow('REMINDERS')),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: Space.screen),
              sliver: SliverToBoxAdapter(
                child: SurfaceCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.md,
                    vertical: Space.xs,
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: settings.notificationsEnabled,
                        onChanged: (value) => unawaited(
                          _setNotifications(context, ref, value),
                        ),
                        secondary: _RowIcon(
                          icon: LucideIcons.bell,
                          color: const Color(0xFFC29A55),
                        ),
                        title: const Text('Habit reminders'),
                        subtitle: const Text(
                          'Nudges only for habits where you set a time.',
                        ),
                      ),
                      const AppDivider(),
                      TextButton.icon(
                        onPressed: () => unawaited(
                          ref
                              .read(reminderSchedulerProvider)
                              .openSystemSettings(),
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: t.inkMuted,
                          alignment: Alignment.centerLeft,
                          minimumSize: const Size.fromHeight(44),
                          padding: EdgeInsets.zero,
                        ),
                        icon: const Icon(LucideIcons.settings, size: 17),
                        label: const Text('Open system notification settings'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(
                Space.screen,
                Space.xl,
                Space.screen,
                Space.xs,
              ),
              sliver: SliverToBoxAdapter(child: Eyebrow('DATA')),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: Space.screen),
              sliver: SliverToBoxAdapter(
                child: SurfaceCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.md,
                    vertical: Space.xs,
                  ),
                  child: Column(
                    children: [
                      _SettingRow(
                        icon: LucideIcons.database,
                        iconColor: t.inkMuted,
                        title: 'Clear all data',
                        subtitle: 'Remove every habit and completion.',
                        onTap: () => unawaited(
                          _clearData(context, ref),
                        ),
                        trailing: Icon(
                          LucideIcons.chevronRight,
                          size: 18,
                          color: t.inkFaint,
                        ),
                        destructive: true,
                      ),
                      const AppDivider(),
                      _SettingRow(
                        icon: LucideIcons.rotateCcw,
                        iconColor: t.inkMuted,
                        title: 'Reset preferences',
                        subtitle: 'Restore theme, week start and toggles.',
                        onTap: () => unawaited(
                          _resetPreferences(context, ref),
                        ),
                        trailing: Icon(
                          LucideIcons.chevronRight,
                          size: 18,
                          color: t.inkFaint,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(
                Space.screen,
                Space.xl,
                Space.screen,
                Space.xs,
              ),
              sliver: SliverToBoxAdapter(child: Eyebrow('ABOUT')),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: Space.screen),
              sliver: SliverToBoxAdapter(
                child: SurfaceCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.md,
                    vertical: Space.xs,
                  ),
                  child: _SettingRow(
                    icon: LucideIcons.shieldCheck,
                    iconColor: t.primary,
                    title: 'About & privacy',
                    subtitle: 'How HabitFlow keeps your data local.',
                    onTap: () => context.push('/about'),
                    trailing: Icon(
                      LucideIcons.chevronRight,
                      size: 18,
                      color: t.inkFaint,
                    ),
                  ),
                ),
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
                child: Center(
                  child: Text(
                    'HabitFlow · offline, private, yours',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: t.inkFaint,
                        ),
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 128)),
          ],
        ),
      ),
    );
  }

  Future<void> _setNotifications(
    BuildContext context,
    WidgetRef ref,
    bool value,
  ) async {
    triggerHaptic(ref, strength: HapticStrength.selection);
    final granted =
        await ref.read(settingsProvider.notifier).setNotificationsEnabled(value);
    if (!context.mounted) return;
    if (value && !granted) {
      showAppSnackBar(
        context,
        'Android has notifications turned off for HabitFlow.',
        icon: LucideIcons.bellOff,
        actionLabel: 'Settings',
        onAction: () => unawaited(
          ref.read(reminderSchedulerProvider).openSystemSettings(),
        ),
      );
    }
  }

  Future<void> _clearData(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Clear all data?',
      message:
          'Every habit and every completion will be removed from this device. '
          'Your preferences will stay. This cannot be undone.',
      confirmLabel: 'Clear data',
      destructive: true,
      icon: LucideIcons.trash2,
    );
    if (!confirmed || !context.mounted) return;

    triggerHaptic(ref, strength: HapticStrength.medium);
    try {
      await ref.read(reminderSchedulerProvider).cancelAll();
      await ref.read(habitRepositoryProvider).clearAllData();
      if (context.mounted) {
        showAppSnackBar(context, 'All habit data has been cleared.');
      }
    } catch (_) {
      if (context.mounted) {
        showAppSnackBar(
          context,
          'Could not clear the data. Please try again.',
          error: true,
        );
      }
    }
  }

  Future<void> _resetPreferences(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Reset preferences?',
      message:
          'Theme, notification, haptic and week-start choices return to their '
          'defaults. Your habits and history are kept.',
      confirmLabel: 'Reset',
      icon: LucideIcons.rotateCcw,
    );
    if (!confirmed || !context.mounted) return;

    triggerHaptic(ref, strength: HapticStrength.selection);
    await ref.read(settingsProvider.notifier).resetPreferences();
    if (context.mounted) {
      showAppSnackBar(context, 'Preferences reset.');
    }
  }
}

class _RowIcon extends StatelessWidget {
  const _RowIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color.withValues(alpha: t.isDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(Radii.xs),
      ),
      child: Icon(icon, size: 17, color: color),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.iconColor,
    this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final Color? iconColor;
  final VoidCallback? onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.sm),
      child: Row(
        children: [
          _RowIcon(icon: icon, color: iconColor ?? t.primary),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: destructive ? t.danger : t.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: textTheme.bodySmall?.copyWith(color: t.inkMuted),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: Space.sm),
            trailing!,
          ],
        ],
      ),
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.sm),
        child: content,
      ),
    );
  }
}
