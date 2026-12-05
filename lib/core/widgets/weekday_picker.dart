import 'package:flutter/material.dart';

import '../constants/app_enums.dart';
import '../theme/app_tokens.dart';

class WeekdayPicker extends StatelessWidget {
  const WeekdayPicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final Set<int> selected;
  final ValueChanged<Set<int>> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 6.0;
        final width = (constraints.maxWidth - gap * 6) / 7;
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var day = 1; day <= 7; day++)
              _DayChip(
                width: width,
                day: day,
                selected: selected.contains(day),
                colors: t,
                onTap: () {
                  final next = selected.toSet();
                  if (!next.add(day)) next.remove(day);
                  onChanged(next);
                },
              ),
          ],
        );
      },
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.width,
    required this.day,
    required this.selected,
    required this.colors,
    required this.onTap,
  });

  final double width;
  final int day;
  final bool selected;
  final AppTokens colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: weekdayShortLabels[day - 1],
      child: GestureDetector(
        key: ValueKey('weekday-$day'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: width,
          height: 46,
          decoration: BoxDecoration(
            color: selected ? colors.primaryDeep : colors.surfaceMuted,
            borderRadius: BorderRadius.circular(Radii.sm),
            border: Border.all(
              color: selected ? colors.primaryDeep : colors.border,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            weekdayNarrowLabels[day - 1],
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: selected ? colors.onPrimary : colors.inkMuted,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
      ),
    );
  }
}
