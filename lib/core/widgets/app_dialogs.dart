import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/app_shell.dart';
import '../theme/app_tokens.dart';
import 'shell_toast.dart';

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  bool destructive = false,
  IconData? icon,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.42),
    builder: (dialogContext) {
      final t = AppTokens.of(dialogContext);
      final textTheme = Theme.of(dialogContext).textTheme;
      return Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: Space.xl),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.xl),
        ),
        child: Padding(
          padding: const EdgeInsets.all(Space.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: destructive ? t.danger.withValues(alpha: 0.1) : t.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon ??
                      (destructive
                          ? LucideIcons.circleAlert
                          : LucideIcons.info),
                  color: destructive ? t.danger : t.primaryDeep,
                  size: 23,
                ),
              ),
              const SizedBox(height: Space.md),
              Text(
                title,
                textAlign: TextAlign.center,
                style: textTheme.headlineSmall?.copyWith(color: t.ink),
              ),
              const SizedBox(height: Space.xs),
              Text(
                message,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: t.inkMuted,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: Space.xl),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        foregroundColor: t.inkMuted,
                      ),
                      child: Text(cancelLabel),
                    ),
                  ),
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(dialogContext).pop(true),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        backgroundColor:
                            destructive ? t.danger : t.primaryDeep,
                        foregroundColor:
                            destructive ? Colors.white : t.onPrimary,
                      ),
                      child: Text(confirmLabel),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  return result ?? false;
}

void showAppSnackBar(
  BuildContext context,
  String message, {
  IconData icon = LucideIcons.check,
  bool error = false,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  // Inside the main shell, use the anchored toast so messages never float
  // awkwardly above the floating action button.
  if (context.findAncestorWidgetOfExactType<AppShell>() != null) {
    showShellToast(
      context,
      message,
      icon: icon,
      error: error,
      actionLabel: actionLabel,
      onAction: onAction,
    );
    return;
  }

  final t = AppTokens.of(context);
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              error ? LucideIcons.circleAlert : icon,
              size: 18,
              color: error ? t.danger : (t.isDark ? t.primary : const Color(0xFFBBD7C1)),
            ),
            const SizedBox(width: Space.sm),
            Expanded(child: Text(message)),
          ],
        ),
        action: actionLabel != null
            ? SnackBarAction(label: actionLabel, onPressed: onAction ?? () {})
            : null,
      ),
    );
}
