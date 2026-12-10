import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../tokens/duo_colors.dart';
import '../tokens/duo_spacing.dart';
import '../tokens/duo_typography.dart';

/// Card-style dialog with 2px border and `DuoElevation.dialog`.
class DuoModal extends StatelessWidget {
  const DuoModal({
    super.key,
    required this.title,
    required this.child,
    this.actions = const [],
    this.onClose,
  });

  final String title;
  final Widget child;
  final List<Widget> actions;
  final VoidCallback? onClose;

  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    required Widget child,
    List<Widget> actions = const [],
    bool barrierDismissible = true,
  }) {
    return showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (dialogContext) => DuoModal(
        title: title,
        actions: actions,
        onClose: () => Navigator.of(dialogContext).pop(),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(DuoSpacing.s5),
      child: Container(
        padding: const EdgeInsets.all(DuoSpacing.s5),
        decoration: BoxDecoration(
          color: colors.surfaceOverlay,
          borderRadius: DuoRadius.borderMd,
          border: Border.all(color: colors.surfaceBorder, width: 2),
          boxShadow: DuoElevation.dialog(colors),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: DuoTypography.h2.copyWith(color: colors.textPrimary),
                  ),
                ),
                if (onClose != null)
                  SizedBox(
                    width: DuoSpacing.minTouchTarget,
                    height: DuoSpacing.minTouchTarget,
                    child: IconButton(
                      onPressed: onClose,
                      tooltip: 'Close dialog',
                      icon: Icon(
                        LucideIcons.x,
                        size: DuoIconSize.md,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: DuoSpacing.s3),
            Flexible(
              child: SingleChildScrollView(child: child),
            ),
            if (actions.isNotEmpty) ...[
              const SizedBox(height: DuoSpacing.s5),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: DuoSpacing.s3,
                runSpacing: DuoSpacing.s2,
                children: actions,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Rounded bottom sheet container with drag handle and optional title.
class DuoBottomSheet extends StatelessWidget {
  const DuoBottomSheet({
    super.key,
    required this.child,
    this.title,
  });

  final Widget child;
  final String? title;

  static Future<T?> show<T>(
    BuildContext context, {
    required Widget child,
    String? title,
    bool isScrollControlled = true,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: isScrollControlled,
      backgroundColor: Colors.transparent,
      builder: (_) => DuoBottomSheet(title: title, child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceOverlay,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(DuoRadius.md),
        ),
        border: Border.all(color: colors.surfaceBorder, width: 2),
      ),
      padding: EdgeInsets.fromLTRB(
        DuoSpacing.s5,
        DuoSpacing.s3,
        DuoSpacing.s5,
        DuoSpacing.s5 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.surfaceBorderStrong,
                  borderRadius: DuoRadius.borderPill,
                ),
              ),
            ),
            if (title != null) ...[
              const SizedBox(height: DuoSpacing.s4),
              Text(
                title!,
                style: DuoTypography.h2.copyWith(color: colors.textPrimary),
              ),
            ],
            const SizedBox(height: DuoSpacing.s4),
            child,
          ],
        ),
      ),
    );
  }
}

/// High-contrast tooltip wrapper.
class DuoTooltip extends StatelessWidget {
  const DuoTooltip({
    super.key,
    required this.message,
    required this.child,
  });

  final String message;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    return Tooltip(
      message: message,
      padding: const EdgeInsets.symmetric(
        horizontal: DuoSpacing.s3,
        vertical: DuoSpacing.s2,
      ),
      decoration: BoxDecoration(
        color: colors.isDark ? colors.surfaceOverlay : DuoPalette.eel,
        borderRadius: DuoRadius.borderSm,
        border: Border.all(color: colors.surfaceBorder, width: 1.5),
      ),
      textStyle: DuoTypography.body.copyWith(
        fontSize: 13,
        color: colors.isDark ? colors.textPrimary : DuoPalette.white,
      ),
      child: child,
    );
  }
}
