import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../tokens/duo_colors.dart';
import '../tokens/duo_motion.dart';
import '../tokens/duo_spacing.dart';
import '../tokens/duo_typography.dart';
import 'duo_button.dart';

/// Card-style dialog with 2px border, `DuoElevation.dialog`, blurred backdrop,
/// and expressive spring entrance (`translateY(30) scale(0.9) -> 0 scale(1)`).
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
    final disabled = DuoMotion.isDisabled(context);
    return showGeneralDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black.withValues(alpha: 0.5),
      transitionDuration: disabled ? Duration.zero : DuoMotion.expressive,
      pageBuilder: (dialogContext, _, _) => DuoModal(
        title: title,
        actions: actions,
        onClose: () => Navigator.of(dialogContext).pop(),
        child: child,
      ),
      transitionBuilder: (context, anim, _, dialogChild) {
        if (disabled) return dialogChild;
        final fade = CurvedAnimation(
          parent: anim,
          curve: DuoMotion.easeStandard,
        );
        final spring = CurvedAnimation(
          parent: anim,
          curve: DuoMotion.easeExpressive,
        );
        return BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 6 * fade.value,
            sigmaY: 6 * fade.value,
          ),
          child: FadeTransition(
            opacity: fade,
            child: Transform.translate(
              offset: Offset(0, 30 * (1 - spring.value)),
              child: Transform.scale(
                scale: 0.9 + 0.1 * spring.value,
                child: dialogChild,
              ),
            ),
          ),
        );
      },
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

class DuoDropdownItem {
  const DuoDropdownItem({
    required this.label,
    required this.onTap,
    this.icon,
    this.isDanger = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool isDanger;
}

/// Animated dropdown menu matching `.dropdown-preview` in `styles.css`.
class DuoDropdown extends StatefulWidget {
  const DuoDropdown({
    super.key,
    required this.label,
    required this.items,
  });

  final String label;
  final List<DuoDropdownItem> items;

  @override
  State<DuoDropdown> createState() => _DuoDropdownState();
}

class _DuoDropdownState extends State<DuoDropdown>
    with SingleTickerProviderStateMixin {
  final LayerLink _link = LayerLink();
  OverlayEntry? _entry;
  late final AnimationController _controller;
  bool _open = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: DuoMotion.standard,
    );
  }

  @override
  void dispose() {
    _removeEntry();
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    if (_open) {
      _close();
    } else {
      _showMenu();
    }
  }

  void _showMenu() {
    final overlay = Overlay.of(context);
    final box = context.findRenderObject() as RenderBox?;
    _entry = OverlayEntry(
      builder: (_) {
        final colors = context.duoColors;
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _close,
              ),
            ),
            CompositedTransformFollower(
              link: _link,
              showWhenUnlinked: false,
              offset: Offset(0, (box?.size.height ?? 48) + 8),
              child: Material(
                color: Colors.transparent,
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    final t = DuoMotion.isDisabled(context)
                        ? 1.0
                        : DuoMotion.easeExpressive.transform(_controller.value);
                    return Opacity(
                      opacity: _controller.value.clamp(0.0, 1.0),
                      child: Transform.translate(
                        offset: Offset(0, -8 * (1 - t)),
                        child: Transform.scale(
                          alignment: Alignment.topLeft,
                          scale: 0.97 + 0.03 * t,
                          child: child,
                        ),
                      ),
                    );
                  },
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 200),
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: colors.surfaceOverlay,
                      borderRadius: DuoRadius.borderSm,
                      border: Border.all(color: colors.surfaceBorder, width: 2),
                      boxShadow: DuoElevation.overlay(colors),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: widget.items.map((item) {
                        final fg = item.isDanger
                            ? colors.dangerText
                            : colors.textPrimary;
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            _close();
                            item.onTap();
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (item.icon != null) ...[
                                  Icon(item.icon, size: DuoIconSize.sm, color: fg),
                                  const SizedBox(width: 10),
                                ],
                                Text(
                                  item.label,
                                  style: DuoTypography.bodyBold.copyWith(
                                    fontSize: 13.5,
                                    color: fg,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
    overlay.insert(_entry!);
    setState(() => _open = true);
    if (DuoMotion.isDisabled(context)) {
      _controller.value = 1.0;
    } else {
      _controller.forward(from: 0);
    }
  }

  Future<void> _close() async {
    if (!_open) return;
    setState(() => _open = false);
    if (!DuoMotion.isDisabled(context)) {
      await _controller.reverse();
    }
    _removeEntry();
  }

  void _removeEntry() {
    _entry?.remove();
    _entry = null;
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _link,
      child: DuoButton(
        label: widget.label,
        variant: DuoButtonVariant.ghost,
        trailingIcon:
            _open ? LucideIcons.chevronUp : LucideIcons.chevronDown,
        onPressed: _toggle,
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
