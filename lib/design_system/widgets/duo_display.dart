import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../tokens/duo_colors.dart';
import '../tokens/duo_spacing.dart';
import '../tokens/duo_typography.dart';
import 'duo_selection.dart';

enum DuoCardVariant { standard, elevated, green, disabled }

/// Card container with 2px border and tiered elevation.
class DuoCard extends StatelessWidget {
  const DuoCard({
    super.key,
    required this.child,
    this.variant = DuoCardVariant.standard,
    this.padding = const EdgeInsets.all(DuoSpacing.s4),
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final DuoCardVariant variant;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final (bg, border, shadows) = switch (variant) {
      DuoCardVariant.standard => (
          colors.surfaceRaised,
          colors.surfaceBorder,
          DuoElevation.content(colors),
        ),
      DuoCardVariant.elevated => (
          colors.surfaceOverlay,
          colors.surfaceBorder,
          DuoElevation.overlay(colors),
        ),
      DuoCardVariant.green => (
          colors.brandPrimaryPale,
          colors.brandPrimary,
          DuoElevation.content(colors),
        ),
      DuoCardVariant.disabled => (
          colors.surfaceSunken,
          colors.surfaceBorder,
          const <BoxShadow>[],
        ),
    };

    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: DuoRadius.borderMd,
        border: Border.all(color: border, width: 2),
        boxShadow: shadows,
      ),
      child: child,
    );

    if (onTap == null || variant == DuoCardVariant.disabled) {
      return card;
    }

    return Semantics(
      button: true,
      label: semanticLabel,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: DuoSpacing.minTouchTarget),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: card,
        ),
      ),
    );
  }
}

enum DuoChipVariant { primary, success, danger, warning, info, premium, neutral }

/// Colored semantic pill chip.
class DuoChip extends StatelessWidget {
  const DuoChip({
    super.key,
    required this.label,
    this.variant = DuoChipVariant.neutral,
    this.icon,
  });

  final String label;
  final DuoChipVariant variant;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final (bg, fg) = switch (variant) {
      DuoChipVariant.primary => (colors.brandPrimaryPale, colors.successText),
      DuoChipVariant.success => (colors.successPale, colors.successText),
      DuoChipVariant.danger => (colors.dangerPale, colors.dangerText),
      DuoChipVariant.warning => (colors.warningPale, colors.warningText),
      DuoChipVariant.info => (colors.infoPale, colors.infoText),
      DuoChipVariant.premium => (colors.premiumPale, colors.premiumText),
      DuoChipVariant.neutral => (colors.surfaceSunken, colors.textSecondary),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DuoSpacing.s3,
        vertical: DuoSpacing.s1,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: DuoRadius.borderPill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: DuoIconSize.sm, color: fg),
            const SizedBox(width: DuoSpacing.s1),
          ],
          Text(
            label,
            style: DuoTypography.caption.copyWith(
              color: fg,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact count badge.
class DuoBadge extends StatelessWidget {
  const DuoBadge({
    super.key,
    required this.label,
    this.variant = DuoChipVariant.primary,
  });

  final String label;
  final DuoChipVariant variant;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final (bg, fg) = switch (variant) {
      DuoChipVariant.primary => (colors.brandPrimary, colors.textOnBrand),
      DuoChipVariant.success => (colors.success, colors.textOnBrand),
      DuoChipVariant.danger => (colors.danger, colors.textOnBrand),
      DuoChipVariant.warning => (colors.warning, DuoPalette.yellow800),
      DuoChipVariant.info => (colors.info, colors.textOnBrand),
      DuoChipVariant.premium => (colors.premium, colors.textOnBrand),
      DuoChipVariant.neutral => (colors.surfaceBorder, colors.textPrimary),
    };

    return Container(
      constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
      padding: const EdgeInsets.symmetric(
        horizontal: DuoSpacing.s2,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: DuoRadius.borderPill,
      ),
      child: Center(
        widthFactor: 1.0,
        child: Text(
          label,
          style: DuoTypography.caption.copyWith(
            color: fg,
            letterSpacing: 0.4,
          ),
        ),
      ),
    );
  }
}

/// Metric tile displaying a label, prominent value, and optional trend chip.
class DuoMetricTile extends StatelessWidget {
  const DuoMetricTile({
    super.key,
    required this.label,
    required this.value,
    this.trendLabel,
    this.trendVariant = DuoChipVariant.neutral,
    this.icon,
    this.accentColor,
  });

  final String label;
  final String value;
  final String? trendLabel;
  final DuoChipVariant trendVariant;
  final IconData? icon;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    return DuoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: DuoIconSize.sm,
                  color: accentColor ?? colors.textSecondary,
                ),
                const SizedBox(width: DuoSpacing.s2),
              ],
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  maxLines: 2,
                  softWrap: true,
                  style: DuoTypography.caption.copyWith(
                    fontSize: 11,
                    letterSpacing: 0.5,
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: DuoSpacing.s2),
          Text(
            value,
            style: DuoTypography.h1.copyWith(color: colors.textPrimary),
          ),
          if (trendLabel != null) ...[
            const SizedBox(height: DuoSpacing.s2),
            DuoChip(label: trendLabel!, variant: trendVariant),
          ],
        ],
      ),
    );
  }
}

/// Icon-box list row with optional subtitle, chevron, or toggle.
class DuoListItem extends StatelessWidget {
  const DuoListItem({
    super.key,
    required this.title,
    this.subtitle,
    this.leadingIcon,
    this.leadingColor,
    this.trailing,
    this.showChevron = false,
    this.toggleValue,
    this.onToggleChanged,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final IconData? leadingIcon;
  final Color? leadingColor;
  final Widget? trailing;
  final bool showChevron;
  final bool? toggleValue;
  final ValueChanged<bool>? onToggleChanged;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final iconAccent = leadingColor ?? colors.info;

    Widget? resolvedTrailing = trailing;
    if (resolvedTrailing == null && toggleValue != null) {
      resolvedTrailing = DuoToggle(
        value: toggleValue!,
        onChanged: onToggleChanged,
        semanticLabel: title,
      );
    } else if (resolvedTrailing == null && showChevron) {
      resolvedTrailing = Icon(
        LucideIcons.chevronRight,
        size: DuoIconSize.md,
        color: colors.textSecondary,
      );
    }

    return Semantics(
      button: onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: DuoSpacing.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: DuoSpacing.s3,
              vertical: DuoSpacing.s2,
            ),
            child: Row(
              children: [
                if (leadingIcon != null) ...[
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: iconAccent.withValues(alpha: 0.14),
                      borderRadius: DuoRadius.borderSm,
                    ),
                    child: Icon(
                      leadingIcon,
                      size: DuoIconSize.md,
                      color: iconAccent,
                    ),
                  ),
                  const SizedBox(width: DuoSpacing.s3),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: DuoTypography.bodyBold.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: DuoTypography.body.copyWith(
                            fontSize: 13,
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (resolvedTrailing != null) ...[
                  const SizedBox(width: DuoSpacing.s2),
                  resolvedTrailing,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _DuoDividerStyle { solid, dashed, labeled }

/// Solid, dashed, or labeled section divider.
class DuoDivider extends StatelessWidget {
  const DuoDivider._({
    super.key,
    required _DuoDividerStyle style,
    this.label,
  }) : _style = style;

  factory DuoDivider.solid({Key? key}) =>
      DuoDivider._(key: key, style: _DuoDividerStyle.solid);

  factory DuoDivider.dashed({Key? key}) =>
      DuoDivider._(key: key, style: _DuoDividerStyle.dashed);

  factory DuoDivider.labeled(String label, {Key? key}) =>
      DuoDivider._(key: key, style: _DuoDividerStyle.labeled, label: label);

  final _DuoDividerStyle _style;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    switch (_style) {
      case _DuoDividerStyle.solid:
        return Container(height: 2, color: colors.surfaceBorder);
      case _DuoDividerStyle.dashed:
        return SizedBox(
          height: 2,
          width: double.infinity,
          child: CustomPaint(
            painter: _DashedLinePainter(color: colors.surfaceBorder),
          ),
        );
      case _DuoDividerStyle.labeled:
        return Row(
          children: [
            Expanded(child: Container(height: 2, color: colors.surfaceBorder)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: DuoSpacing.s3),
              child: Text(
                (label ?? '').toUpperCase(),
                style: DuoTypography.caption.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ),
            Expanded(child: Container(height: 2, color: colors.surfaceBorder)),
          ],
        );
    }
  }
}

class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2;
    const dash = 6.0;
    const gap = 4.0;
    double x = 0;
    while (x < size.width) {
      final end = (x + dash).clamp(0.0, size.width);
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset(end, size.height / 2),
        paint,
      );
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) =>
      oldDelegate.color != color;
}
