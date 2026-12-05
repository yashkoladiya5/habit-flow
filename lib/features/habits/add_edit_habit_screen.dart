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
import '../../core/utils/date_x.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/app_segmented.dart';
import '../../core/widgets/async_content.dart';
import '../../core/widgets/shell_toast.dart';
import '../../core/widgets/surface_card.dart';
import '../../core/widgets/weekday_picker.dart';
import '../../data/database/app_database.dart';
import '../../data/models/habit_draft.dart';
import '../../data/repositories/habit_repository.dart';

class AddEditHabitScreen extends ConsumerWidget {
  const AddEditHabitScreen({
    super.key,
    this.habitId,
    this.initialHabit,
  });

  final int? habitId;
  final Habit? initialHabit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (initialHabit != null) {
      return _HabitEditor(habit: initialHabit);
    }
    if (habitId == null) {
      return const _HabitEditor();
    }
    final habitAsync = ref.watch(habitByIdProvider(habitId!));
    return habitAsync.when(
      data: (habit) => habit == null
          ? const _HabitNotFoundScreen()
          : _HabitEditor(habit: habit),
      loading: () => const _EditorStatusScreen(
        title: 'Edit habit',
        child: AppLoading(label: 'Opening your habit'),
      ),
      error: (error, stackTrace) => _EditorStatusScreen(
        title: 'Edit habit',
        child: AppErrorView(
          onRetry: () => ref.invalidate(habitByIdProvider(habitId!)),
        ),
      ),
    );
  }

  static void _close(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/habits');
    }
  }
}

class _HabitNotFound extends StatelessWidget {
  const _HabitNotFound();

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: LucideIcons.search,
      title: 'Habit not found',
      message: 'This habit may have been deleted. Head back to your library.',
      primaryAction: FilledButton(
        onPressed: () => context.go('/habits'),
        child: const Text('Back to habits'),
      ),
    );
  }
}

class _HabitNotFoundScreen extends StatelessWidget {
  const _HabitNotFoundScreen();

  @override
  Widget build(BuildContext context) {
    return const _EditorStatusScreen(
      title: 'Edit habit',
      child: _HabitNotFound(),
    );
  }
}

class _EditorStatusScreen extends StatelessWidget {
  const _EditorStatusScreen({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Scaffold(
      backgroundColor: t.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(LucideIcons.chevronLeft),
          onPressed: () => AddEditHabitScreen._close(context),
        ),
        title: Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: t.inkMuted,
              ),
        ),
      ),
      body: SafeArea(top: false, child: child),
    );
  }
}

class _HabitEditor extends ConsumerStatefulWidget {
  const _HabitEditor({this.habit});

  final Habit? habit;

  @override
  ConsumerState<_HabitEditor> createState() => _HabitEditorState();
}

class _HabitEditorState extends ConsumerState<_HabitEditor> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  late HabitCategory _category;
  late String _iconKey;
  late int _colorValue;
  late HabitFrequency _frequency;
  late Set<int> _weekdays;
  late bool _reminderEnabled;
  late int _reminderMinutes;

  String? _weekdayError;
  bool _saving = false;

  bool get _isEditing => widget.habit != null;

  @override
  void initState() {
    super.initState();
    final habit = widget.habit;
    _titleController = TextEditingController(text: habit?.title ?? '');
    _descriptionController =
        TextEditingController(text: habit?.description ?? '');
    _category = habit?.categoryValue ?? HabitCategory.health;
    _iconKey = habit?.iconKey ?? habitIconOptions.first.key;
    _colorValue = habit?.colorValue ?? habitAccentColors.first.toARGB32();
    _frequency = habit?.frequencyValue ?? HabitFrequency.daily;
    _weekdays = habit?.weekdaySet.isNotEmpty == true
        ? habit!.weekdaySet
        : {1, 2, 3, 4, 5};
    _reminderEnabled = habit?.reminderEnabled ?? false;
    _reminderMinutes = habit?.reminderMinutes ?? 8 * 60;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: t.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(LucideIcons.chevronLeft),
          onPressed: () => AddEditHabitScreen._close(context),
        ),
        title: Text(
          _isEditing ? 'Edit habit' : 'New habit',
          style: textTheme.titleMedium?.copyWith(color: t.inkMuted),
        ),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: 'Delete habit',
              onPressed: _saving ? null : _deleteHabit,
              icon: const Icon(LucideIcons.trash2, size: 20),
              color: t.danger,
            ),
          const SizedBox(width: Space.xs),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  key: const ValueKey('editor-scroll'),
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    Space.screen,
                    Space.xs,
                    Space.screen,
                    Space.xxl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Eyebrow(_isEditing ? 'MAKE IT YOURS' : 'A NEW RHYTHM'),
                      const SizedBox(height: Space.xs),
                      Text(
                        _isEditing
                            ? 'Refine your\nhabit.'
                            : 'What would you\nlike to begin?',
                        style: textTheme.displaySmall?.copyWith(
                          fontSize: 33,
                          height: 1.06,
                          color: t.ink,
                        ),
                      ),
                      const SizedBox(height: Space.xs),
                      Text(
                        _isEditing
                            ? 'Adjust the details without losing your history.'
                            : 'Keep it specific and small enough to repeat.',
                        style: textTheme.bodyMedium?.copyWith(color: t.inkMuted),
                      ),
                      const SizedBox(height: Space.xl),
                      _FieldLabel('Habit name'),
                      const SizedBox(height: Space.xs),
                      TextFormField(
                        controller: _titleController,
                        maxLength: HabitLimits.titleMax,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.sentences,
                        validator: HabitValidators.title,
                        decoration: const InputDecoration(
                          hintText: 'e.g. Read ten pages',
                          counterText: '',
                        ),
                      ),
                      const SizedBox(height: Space.lg),
                      _FieldLabel('Note', optional: true),
                      const SizedBox(height: Space.xs),
                      TextFormField(
                        controller: _descriptionController,
                        maxLength: HabitLimits.descriptionMax,
                        maxLines: 3,
                        minLines: 2,
                        textCapitalization: TextCapitalization.sentences,
                        validator: HabitValidators.description,
                        decoration: const InputDecoration(
                          hintText: 'A sentence about why this matters.',
                          counterText: '',
                        ),
                      ),
                      const SizedBox(height: Space.xl),
                      const _SectionLabel('Category'),
                      const SizedBox(height: Space.sm),
                      Wrap(
                        spacing: Space.xs,
                        runSpacing: Space.xs,
                        children: [
                          for (final category in HabitCategory.values)
                            _CategoryChip(
                              category: category,
                              selected: _category == category,
                              onTap: () {
                                triggerHaptic(ref, strength: HapticStrength.selection);
                                setState(() => _category = category);
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: Space.xl),
                      const _SectionLabel('Appearance'),
                      const SizedBox(height: Space.sm),
                      SurfaceCard(
                                                child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _FieldLabel('Icon'),
                            const SizedBox(height: Space.sm),
                            SizedBox(
                              height: 48,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                physics: const BouncingScrollPhysics(),
                                itemCount: habitIconOptions.length,
                                separatorBuilder: (context, index) =>
                                    const SizedBox(width: 7),
                                itemBuilder: (context, index) {
                                  final option = habitIconOptions[index];
                                  final selected = option.key == _iconKey;
                                  return Tooltip(
                                    message: option.label,
                                    child: Semantics(
                                      button: true,
                                      selected: selected,
                                      label: option.label,
                                      child: GestureDetector(
                                        onTap: () {
                                          triggerHaptic(
                                            ref,
                                            strength: HapticStrength.selection,
                                          );
                                          setState(() => _iconKey = option.key);
                                        },
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 160,
                                          ),
                                          width: 48,
                                          height: 48,
                                          decoration: BoxDecoration(
                                            color: selected
                                                ? t.primaryDeep
                                                : t.surfaceMuted,
                                            borderRadius:
                                                BorderRadius.circular(Radii.sm),
                                            border: Border.all(
                                              color: selected
                                                  ? t.primaryDeep
                                                  : t.border,
                                            ),
                                          ),
                                          child: Icon(
                                            option.icon,
                                            size: 20,
                                            color: selected
                                                ? t.onPrimary
                                                : t.inkMuted,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: Space.md),
                            _FieldLabel('Colour'),
                            const SizedBox(height: Space.sm),
                            Wrap(
                              spacing: Space.sm,
                              runSpacing: Space.xs,
                              children: [
                                for (final color in habitAccentColors)
                                  _ColorDot(
                                    color: color,
                                    selected:
                                        color.toARGB32() == _colorValue,
                                    onTap: () {
                                      triggerHaptic(
                                        ref,
                                        strength: HapticStrength.selection,
                                      );
                                      setState(
                                        () => _colorValue = color.toARGB32(),
                                      );
                                    },
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: Space.xl),
                      const _SectionLabel('Cadence'),
                      const SizedBox(height: Space.sm),
                      SurfaceCard(
                                                child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppSegmented<HabitFrequency>(
                              value: _frequency,
                              onChanged: (value) {
                                triggerHaptic(
                                  ref,
                                  strength: HapticStrength.selection,
                                );
                                setState(() {
                                  _frequency = value;
                                  _weekdayError = null;
                                });
                              },
                              options: const [
                                SegmentOption(
                                  value: HabitFrequency.daily,
                                  label: 'Every day',
                                  icon: LucideIcons.sun,
                                ),
                                SegmentOption(
                                  value: HabitFrequency.custom,
                                  label: 'Specific days',
                                  icon: LucideIcons.calendarDays,
                                ),
                              ],
                            ),
                            AnimatedSize(
                              duration: const Duration(milliseconds: 200),
                              curve: Curves.easeOutCubic,
                              alignment: Alignment.topCenter,
                              child: _frequency == HabitFrequency.custom
                                  ? Padding(
                                      padding: const EdgeInsets.only(
                                        top: Space.md,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          WeekdayPicker(
                                            selected: _weekdays,
                                            onChanged: (next) {
                                              setState(() {
                                                _weekdays = next;
                                                _weekdayError = null;
                                              });
                                            },
                                          ),
                                          if (_weekdayError != null) ...[
                                            const SizedBox(height: Space.xs),
                                            Text(
                                              _weekdayError!,
                                              style: textTheme.bodySmall
                                                  ?.copyWith(color: t.danger),
                                            ),
                                          ],
                                        ],
                                      ),
                                    )
                                  : const SizedBox(width: double.infinity),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: Space.xl),
                      const _SectionLabel('Reminder'),
                      const SizedBox(height: Space.sm),
                      SurfaceCard(
                                                child: Column(
                          children: [
                            Row(
                              children: [
                                IconBadge(
                                  icon: LucideIcons.bell,
                                  color: const Color(0xFFC29A55),
                                  size: 42,
                                  iconSize: 19,
                                ),
                                const SizedBox(width: Space.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Daily reminder',
                                        style: textTheme.titleSmall?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'A local notification on scheduled days.',
                                        style: textTheme.bodySmall?.copyWith(
                                          color: t.inkMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Switch(
                                  key: const ValueKey('reminder-switch'),
                                  value: _reminderEnabled,
                                  onChanged: (value) => unawaited(
                                    _setReminderEnabled(value),
                                  ),
                                ),
                              ],
                            ),
                            AnimatedSize(
                              duration: const Duration(milliseconds: 200),
                              curve: Curves.easeOutCubic,
                              alignment: Alignment.topCenter,
                              child: _reminderEnabled
                                  ? Column(
                                      children: [
                                        const SizedBox(height: Space.xs),
                                        AppDivider(indent: 54),
                                        InkWell(
                                          onTap: _pickTime,
                                          borderRadius: BorderRadius.circular(
                                            Radii.sm,
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: Space.sm,
                                              horizontal: Space.xxs,
                                            ),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  LucideIcons.clock,
                                                  size: 18,
                                                  color: t.inkMuted,
                                                ),
                                                const SizedBox(width: Space.sm),
                                                Expanded(
                                                  child: Text(
                                                    'Remind me at',
                                                    style: textTheme.bodyMedium
                                                        ?.copyWith(
                                                      color: t.inkMuted,
                                                    ),
                                                  ),
                                                ),
                                                Text(
                                                  DateX.timeLabel(
                                                    _reminderMinutes,
                                                  ),
                                                  style: textTheme.titleSmall
                                                      ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                    color: t.primaryDeep,
                                                  ),
                                                ),
                                                const SizedBox(width: 2),
                                                Icon(
                                                  LucideIcons.chevronRight,
                                                  size: 16,
                                                  color: t.inkFaint,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    )
                                  : const SizedBox(width: double.infinity),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: Space.md),
                      Row(
                        children: [
                          Icon(
                            LucideIcons.shieldCheck,
                            size: 14,
                            color: t.inkFaint,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Reminders are scheduled by your device. Nothing is sent to a server.',
                              style: textTheme.bodySmall?.copyWith(
                                color: t.inkFaint,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_isEditing) ...[
                        const SizedBox(height: Space.xxl),
                        TextButton.icon(
                          onPressed: _saving ? null : _deleteHabit,
                          style: TextButton.styleFrom(
                            foregroundColor: t.danger,
                            minimumSize: const Size(0, 44),
                            padding: const EdgeInsets.symmetric(
                              horizontal: Space.xs,
                            ),
                          ),
                          icon: const Icon(LucideIcons.trash2, size: 17),
                          label: const Text('Delete this habit'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            _SaveBar(
              isEditing: _isEditing,
              saving: _saving,
              onSave: _save,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _setReminderEnabled(bool value) async {
    if (!value) {
      setState(() => _reminderEnabled = false);
      return;
    }

    final scheduler = ref.read(reminderSchedulerProvider);
    var allowed = ref.read(settingsProvider).notificationsEnabled;
    if (!allowed) {
      allowed =
          await ref.read(settingsProvider.notifier).setNotificationsEnabled(true);
    } else {
      allowed = await scheduler.hasPermission();
      if (!allowed) {
        allowed = await scheduler.requestPermission();
      }
    }
    if (!mounted) return;
    if (!allowed) {
      showAppSnackBar(
        context,
        'Notifications are turned off. Enable them in system settings to use reminders.',
        icon: LucideIcons.bellOff,
        actionLabel: 'Settings',
        onAction: () => unawaited(scheduler.openSystemSettings()),
        bottomOffset: 80,
      );
      return;
    }
    triggerHaptic(ref, strength: HapticStrength.selection);
    setState(() => _reminderEnabled = true);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: _reminderMinutes ~/ 60,
        minute: _reminderMinutes % 60,
      ),
      helpText: 'Reminder time',
      confirmText: 'Set',
    );
    if (picked == null || !mounted) return;
    triggerHaptic(ref, strength: HapticStrength.selection);
    setState(() => _reminderMinutes = picked.hour * 60 + picked.minute);
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    final valid = _formKey.currentState?.validate() ?? false;
    if (_frequency == HabitFrequency.custom && _weekdays.isEmpty) {
      setState(() => _weekdayError = 'Choose at least one day.');
      return;
    }
    if (!valid) return;
    setState(() => _saving = true);
    triggerHaptic(ref, strength: HapticStrength.medium);

    final draft = HabitDraft(
      title: _titleController.text,
      description: _descriptionController.text,
      category: _category,
      iconKey: _iconKey,
      colorValue: _colorValue,
      frequency: _frequency,
      weekdays: _weekdays,
      reminderEnabled: _reminderEnabled,
      reminderMinutes: _reminderEnabled ? _reminderMinutes : null,
    );

    try {
      final repository = ref.read(habitRepositoryProvider);
      if (_isEditing) {
        await repository.updateHabit(widget.habit!.id, draft);
      } else {
        await repository.createHabit(draft);
      }
      if (!mounted) return;
      showShellToast(
        context,
        _isEditing ? 'Habit updated.' : 'Habit ready. One day at a time.',
      );
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnackBar(
        context,
        'Could not save this habit. Please try again.',
        error: true,
        bottomOffset: 80,
      );
    }
  }

  Future<void> _deleteHabit() async {
    final habit = widget.habit;
    if (habit == null || _saving) return;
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
    if (!confirmed || !mounted) return;

    setState(() => _saving = true);
    triggerHaptic(ref, strength: HapticStrength.medium);
    try {
      await ref.read(reminderSchedulerProvider).cancelForHabit(habit.id);
      await ref.read(habitRepositoryProvider).deleteHabit(habit.id);
      if (!mounted) return;
      showShellToast(context, '${habit.title} deleted.');
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnackBar(
        context,
        'Could not delete that habit. Please try again.',
        error: true,
        bottomOffset: 80,
      );
    }
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label, {this.optional = false});

  final String label;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Row(
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        if (optional) ...[
          const SizedBox(width: 6),
          Text(
            'optional',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: t.inkFaint,
                  fontSize: 11,
                ),
          ),
        ],
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: AppTokens.of(context).inkFaint,
          ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final HabitCategory category;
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
            horizontal: Space.sm,
            vertical: 9,
          ),
          decoration: BoxDecoration(
            color: selected ? t.primarySoft : t.surface,
            borderRadius: BorderRadius.circular(Radii.pill),
            border: Border.all(
              color: selected ? t.primary : t.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                category.icon,
                size: 15,
                color: selected ? t.primaryDeep : category.color,
              ),
              const SizedBox(width: 6),
              Text(
                category.label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: selected ? t.primaryDeep : t.inkMuted,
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

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final checkColor =
        color.computeLuminance() > 0.55 ? const Color(0xFF202720) : Colors.white;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Accent colour',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? t.ink : Colors.transparent,
              width: 2,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.35),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: selected
              ? Icon(LucideIcons.check, size: 16, color: checkColor)
              : null,
        ),
      ),
    );
  }
}

class _SaveBar extends StatelessWidget {
  const _SaveBar({
    required this.isEditing,
    required this.saving,
    required this.onSave,
  });

  final bool isEditing;
  final bool saving;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.background,
        border: Border(top: BorderSide(color: t.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            Space.sm,
            Space.screen,
            Space.sm,
          ),
          child: FilledButton(
            key: const ValueKey('save-habit'),
            onPressed: saving ? null : onSave,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (saving)
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: t.onPrimary,
                    ),
                  )
                else
                  const Icon(LucideIcons.check, size: 18),
                const SizedBox(width: Space.xs),
                Text(
                  saving
                      ? 'Saving…'
                      : isEditing
                          ? 'Save changes'
                          : 'Create habit',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
