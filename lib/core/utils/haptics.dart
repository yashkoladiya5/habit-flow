import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';

enum HapticStrength { light, medium, selection }

/// Respects the user's haptic preference, so no widget needs to know where the
/// setting lives.
void triggerHaptic(WidgetRef ref, {HapticStrength strength = HapticStrength.light}) {
  final enabled = ref.read(settingsProvider).hapticsEnabled;
  if (!enabled) return;
  unawaited(
    switch (strength) {
      HapticStrength.light => HapticFeedback.lightImpact(),
      HapticStrength.medium => HapticFeedback.mediumImpact(),
      HapticStrength.selection => HapticFeedback.selectionClick(),
    },
  );
}
