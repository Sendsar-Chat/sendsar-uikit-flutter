import 'package:flutter/material.dart';

import '../../theme/sendsar_chat_theme.dart';

/// Visual variant for [SendsarStatusDialog].
enum SendsarDialogType {
  success,
  error,
  warning,
  info,
}

/// Reusable modal popup dialog with **Success**, **Error**, **Warning**, and
/// **Info** variants.
class SendsarStatusDialog extends StatelessWidget {
  const SendsarStatusDialog({
    super.key,
    required this.type,
    required this.title,
    required this.message,
    this.primaryLabel,
    this.secondaryLabel,
    this.onPrimary,
    this.onSecondary,
  });

  final SendsarDialogType type;
  final String title;
  final String message;

  /// Primary action button text. Defaults per [type]:
  /// `Done` (success), `Try again` (error), `Discard` (warning), `Got it` (info).
  final String? primaryLabel;

  /// Optional secondary action button text (e.g. `Cancel` or `Keep editing`).
  final String? secondaryLabel;

  final VoidCallback? onPrimary;
  final VoidCallback? onSecondary;

  /// Shows a [SendsarStatusDialog] with a smooth spring/fade transition and
  /// returns `true` if the primary action was tapped, `false` if the secondary
  /// action was tapped, or `null` if dismissed.
  static Future<bool?> show(
    BuildContext context, {
    required SendsarDialogType type,
    required String title,
    required String message,
    String? primaryLabel,
    String? secondaryLabel,
    bool barrierDismissible = true,
  }) {
    return showGeneralDialog<bool>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, _, __) => SendsarStatusDialog(
        type: type,
        title: title,
        message: message,
        primaryLabel: primaryLabel,
        secondaryLabel: secondaryLabel,
        onPrimary: () => Navigator.pop(ctx, true),
        onSecondary: () => Navigator.pop(ctx, false),
      ),
      transitionBuilder: (ctx, animation, _, child) {
        final isReversing = animation.status == AnimationStatus.reverse;
        final curved = CurvedAnimation(
          parent: animation,
          curve: isReversing ? Curves.easeInCubic : Curves.easeOutCubic,
        );
        final scale = Tween<double>(
          begin: isReversing ? 0.9 : 1.15,
          end: 1.0,
        ).animate(curved);

        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: scale,
            child: child,
          ),
        );
      },
    );
  }

  static Future<bool?> showSuccess(
    BuildContext context, {
    required String title,
    required String message,
    String primaryLabel = 'Done',
    String? secondaryLabel,
    bool barrierDismissible = true,
  }) =>
      show(
        context,
        type: SendsarDialogType.success,
        title: title,
        message: message,
        primaryLabel: primaryLabel,
        secondaryLabel: secondaryLabel,
        barrierDismissible: barrierDismissible,
      );

  static Future<bool?> showError(
    BuildContext context, {
    required String title,
    required String message,
    String primaryLabel = 'Try again',
    String? secondaryLabel = 'Cancel',
    bool barrierDismissible = true,
  }) =>
      show(
        context,
        type: SendsarDialogType.error,
        title: title,
        message: message,
        primaryLabel: primaryLabel,
        secondaryLabel: secondaryLabel,
        barrierDismissible: barrierDismissible,
      );

  static Future<bool?> showWarning(
    BuildContext context, {
    required String title,
    required String message,
    String primaryLabel = 'Discard',
    String? secondaryLabel = 'Keep editing',
    bool barrierDismissible = true,
  }) =>
      show(
        context,
        type: SendsarDialogType.warning,
        title: title,
        message: message,
        primaryLabel: primaryLabel,
        secondaryLabel: secondaryLabel,
        barrierDismissible: barrierDismissible,
      );

  static Future<bool?> showInfo(
    BuildContext context, {
    required String title,
    required String message,
    String primaryLabel = 'Got it',
    String? secondaryLabel,
    bool barrierDismissible = true,
  }) =>
      show(
        context,
        type: SendsarDialogType.info,
        title: title,
        message: message,
        primaryLabel: primaryLabel,
        secondaryLabel: secondaryLabel,
        barrierDismissible: barrierDismissible,
      );

  String get _resolvedPrimaryLabel =>
      primaryLabel ??
      switch (type) {
        SendsarDialogType.success => 'Done',
        SendsarDialogType.error => 'Try again',
        SendsarDialogType.warning => 'Discard',
        SendsarDialogType.info => 'Got it',
      };

  @override
  Widget build(BuildContext context) {
    final theme = context.sendsarTheme;
    final (iconData, iconColor, iconBg) = switch (type) {
      SendsarDialogType.success => (
          Icons.check_rounded,
          const Color(0xFF16A34A),
          const Color(0xFF16A34A).withValues(alpha: 0.14),
        ),
      SendsarDialogType.error => (
          Icons.close_rounded,
          theme.error,
          theme.error.withValues(alpha: 0.14),
        ),
      SendsarDialogType.warning => (
          Icons.warning_amber_rounded,
          const Color(0xFFD97706),
          const Color(0xFFD97706).withValues(alpha: 0.16),
        ),
      SendsarDialogType.info => (
          Icons.info_outline_rounded,
          theme.accent,
          theme.accentSoft,
        ),
    };

    final isWarning = type == SendsarDialogType.warning;
    final primaryBg = isWarning ? const Color(0xFFB91C1C) : theme.accent;

    return Dialog(
      backgroundColor: theme.surface,
      elevation: 8,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(iconData, color: iconColor, size: 28),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: theme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: theme.textSecondary,
                ),
              ),
              const SizedBox(height: 22),
              if (isWarning && secondaryLabel != null) ...[
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.accent,
                      side: BorderSide(color: theme.accent),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: onSecondary ?? () => Navigator.pop(context, false),
                    child: Text(
                      secondaryLabel!,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              SizedBox(
                width: double.infinity,
                height: 44,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: primaryBg,
                    foregroundColor: theme.bubbleSelfText,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: onPrimary ?? () => Navigator.pop(context, true),
                  child: Text(
                    _resolvedPrimaryLabel,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              if (!isWarning && secondaryLabel != null) ...[
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  height: 40,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: theme.accent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: onSecondary ?? () => Navigator.pop(context, false),
                    child: Text(
                      secondaryLabel!,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
