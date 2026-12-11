import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../tokens/duo_colors.dart';
import '../tokens/duo_motion.dart';
import '../tokens/duo_spacing.dart';
import '../tokens/duo_typography.dart';
import 'duo_selection.dart';

enum DuoCardVariant { standard, elevated, green, disabled }

/// Card container with 2px border, tiered elevation, and optional tactile press feedback.
class DuoCard extends StatefulWidget {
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
  State<DuoCard> createState() => _DuoCardState();
}

class _DuoCardState extends State<DuoCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final (bg, border, shadows) = switch (widget.variant) {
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
          colors.isDark
              ? colors.brandPrimary.withValues(alpha: 0.35)
              : DuoPalette.green200,
          DuoElevation.content(colors),
        ),
      DuoCardVariant.disabled => (
          colors.surfaceSunken,
          colors.surfaceBorder,
          const <BoxShadow>[],
        ),
    };

    final interactive =
        widget.onTap != null && widget.variant != DuoCardVariant.disabled;
    final duration = DuoMotion.resolve(context, DuoMotion.standard);

    final card = AnimatedContainer(
      duration: duration,
      curve: DuoMotion.easeExpressive,
      padding: widget.padding,
      transform: Matrix4.translationValues(0, _pressed ? 2.0 : 0.0, 0),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: DuoRadius.borderMd,
        border: Border.all(color: border, width: 2),
        boxShadow: _pressed ? const [] : shadows,
      ),
      child: widget.child,
    );

    if (!interactive) {
      return widget.variant == DuoCardVariant.disabled
          ? Opacity(opacity: 0.55, child: card)
          : card;
    }

    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: DuoSpacing.minTouchTarget),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          onTap: widget.onTap,
          child: card,
        ),
      ),
    );
  }
}

enum DuoChipVariant { primary, success, danger, warning, info, premium, neutral }

enum DuoChipSize { sm, md }

/// Colored semantic pill chip with 2px semantic border.
class DuoChip extends StatelessWidget {
  const DuoChip({
    super.key,
    required this.label,
    this.variant = DuoChipVariant.neutral,
    this.size = DuoChipSize.md,
    this.icon,
  });

  final String label;
  final DuoChipVariant variant;
  final DuoChipSize size;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final (bg, fg, border) = switch (variant) {
      DuoChipVariant.primary || DuoChipVariant.success => (
          colors.successPale,
          colors.successText,
          colors.isDark
              ? DuoPalette.green300.withValues(alpha: 0.35)
              : DuoPalette.green200,
        ),
      DuoChipVariant.danger => (
          colors.dangerPale,
          colors.dangerText,
          colors.isDark
              ? DuoPalette.red400.withValues(alpha: 0.35)
              : DuoPalette.red200,
        ),
      DuoChipVariant.warning => (
          colors.warningPale,
          colors.warningText,
          colors.isDark
              ? DuoPalette.orange300.withValues(alpha: 0.35)
              : DuoPalette.yellow200,
        ),
      DuoChipVariant.info => (
          colors.infoPale,
          colors.infoText,
          colors.isDark
              ? DuoPalette.blue400.withValues(alpha: 0.35)
              : DuoPalette.blue200,
        ),
      DuoChipVariant.premium => (
          colors.premiumPale,
          colors.premiumText,
          colors.isDark
              ? DuoPalette.purple200.withValues(alpha: 0.35)
              : DuoPalette.purple200,
        ),
      DuoChipVariant.neutral => (
          colors.surfaceSunken,
          colors.textSecondary,
          colors.surfaceBorder,
        ),
    };

    final padding = size == DuoChipSize.sm
        ? const EdgeInsets.symmetric(horizontal: 10, vertical: 5)
        : const EdgeInsets.symmetric(horizontal: 14, vertical: DuoSpacing.s2);
    final iconSize = size == DuoChipSize.sm ? 12.0 : DuoIconSize.sm;
    final fontSize = size == DuoChipSize.sm ? 11.5 : 13.0;

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: DuoRadius.borderPill,
        border: Border.all(color: border, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: iconSize, color: fg),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: DuoTypography.caption.copyWith(
              fontSize: fontSize,
              color: fg,
              letterSpacing: 0.2,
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
      constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: DuoRadius.borderPill,
      ),
      child: Center(
        widthFactor: 1.0,
        child: Text(
          label,
          style: DuoTypography.caption.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w900,
            color: fg,
            letterSpacing: 0.4,
          ),
        ),
      ),
    );
  }
}

/// Metric tile displaying a label, prominent value (with optional numeric count-up),
/// and optional clean subtitle or trend chip.
class DuoMetricTile extends StatelessWidget {
  const DuoMetricTile({
    super.key,
    required this.label,
    required this.value,
    this.numericTarget,
    this.numericSuffix = '',
    this.subtitle,
    this.subtitleColor,
    this.trendLabel,
    this.trendVariant = DuoChipVariant.neutral,
    this.icon,
    this.accentColor,
    this.padding = const EdgeInsets.all(DuoSpacing.s4),
  });

  final String label;
  final String value;
  final int? numericTarget;
  final String numericSuffix;
  final String? subtitle;
  final Color? subtitleColor;
  final String? trendLabel;
  final DuoChipVariant trendVariant;
  final IconData? icon;
  final Color? accentColor;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final duration = DuoMotion.resolve(
      context,
      const Duration(milliseconds: 1000),
    );

    return DuoCard(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DuoTypography.caption.copyWith(
                    fontSize: 10.5,
                    letterSpacing: 1.0,
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: DuoSpacing.s2),
          if (numericTarget != null)
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: numericTarget!.toDouble()),
              duration: duration,
              curve: DuoMotion.easeStandard,
              builder: (context, animated, _) {
                return Text(
                  '${animated.round()}$numericSuffix',
                  style: DuoTypography.h1.copyWith(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: colors.textPrimary,
                  ),
                );
              },
            )
          else
            Text(
              value,
              style: DuoTypography.h1.copyWith(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: colors.textPrimary,
              ),
            ),
          if (subtitle != null) ...[
            const SizedBox(height: DuoSpacing.s1),
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: DuoTypography.bodyBold.copyWith(
                fontSize: 12.5,
                color: subtitleColor ?? colors.textSecondary,
              ),
            ),
          ] else if (trendLabel != null) ...[
            const SizedBox(height: DuoSpacing.s2),
            DuoChip(
              label: trendLabel!,
              variant: trendVariant,
              size: DuoChipSize.sm,
            ),
          ],
        ],
      ),
    );
  }
}

enum DuoAvatarSize { sm, md, lg, xl }

enum DuoAvatarVariant { primary, info, warning, premium, danger }

/// Branded circular or rounded-square avatar matching `.avatar` in `styles.css`.
class DuoAvatar extends StatelessWidget {
  const DuoAvatar({
    super.key,
    this.initials,
    this.icon,
    this.size = DuoAvatarSize.md,
    this.variant = DuoAvatarVariant.primary,
    this.square = false,
  });

  final String? initials;
  final IconData? icon;
  final DuoAvatarSize size;
  final DuoAvatarVariant variant;
  final bool square;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final (dim, fontSize, iconSize, borderWidth) = switch (size) {
      DuoAvatarSize.sm => (32.0, 13.0, DuoIconSize.sm, 2.0),
      DuoAvatarSize.md => (48.0, 18.0, 22.0, 3.0),
      DuoAvatarSize.lg => (64.0, 24.0, 30.0, 3.0),
      DuoAvatarSize.xl => (88.0, 32.0, 42.0, 4.0),
    };
    final bg = switch (variant) {
      DuoAvatarVariant.primary => colors.brandPrimary,
      DuoAvatarVariant.info => colors.info,
      DuoAvatarVariant.warning => colors.warning,
      DuoAvatarVariant.premium => colors.premium,
      DuoAvatarVariant.danger => colors.danger,
    };
    final fg = variant == DuoAvatarVariant.warning
        ? DuoPalette.yellow800
        : colors.textOnBrand;
    final radius = square
        ? const BorderRadius.all(Radius.circular(12))
        : DuoRadius.borderPill;

    return Container(
      width: dim,
      height: dim,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius,
        border: Border.all(
          color: colors.isDark ? colors.surfaceSunken : colors.surfaceBase,
          width: borderWidth,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.surfaceBorder,
            spreadRadius: 2,
            blurRadius: 0,
          ),
        ],
      ),
      child: Center(
        child: icon != null
            ? Icon(icon, size: iconSize, color: fg)
            : Text(
                (initials ?? '?').toUpperCase(),
                style: TextStyle(
                  fontFamily: DuoTypography.fontFamily,
                  fontSize: fontSize,
                  fontWeight: FontWeight.w900,
                  color: fg,
                ),
              ),
      ),
    );
  }
}

/// Overlapping avatar group with `-12px` horizontal spacing.
class DuoAvatarGroup extends StatelessWidget {
  const DuoAvatarGroup({super.key, required this.avatars});

  final List<DuoAvatar> avatars;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(avatars.length, (i) {
        return Transform.translate(
          offset: Offset(i == 0 ? 0 : -12.0 * i, 0),
          child: avatars[i],
        );
      }),
    );
  }
}

class DuoAccordionItem {
  const DuoAccordionItem({required this.title, required this.body});

  final String title;
  final String body;
}

/// Expandable accordion list matching `.accordion` in `styles.css`.
class DuoAccordion extends StatefulWidget {
  const DuoAccordion({
    super.key,
    required this.items,
    this.initialOpenIndex,
  });

  final List<DuoAccordionItem> items;
  final int? initialOpenIndex;

  @override
  State<DuoAccordion> createState() => _DuoAccordionState();
}

class _DuoAccordionState extends State<DuoAccordion> {
  int? _openIndex;

  @override
  void initState() {
    super.initState();
    _openIndex = widget.initialOpenIndex;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final duration = DuoMotion.resolve(context, DuoMotion.expressive);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(widget.items.length, (i) {
        final item = widget.items[i];
        final isOpen = _openIndex == i;

        return Padding(
          padding: EdgeInsets.only(
            bottom: i == widget.items.length - 1 ? 0 : DuoSpacing.s2,
          ),
          child: AnimatedContainer(
            duration: DuoMotion.resolve(context, DuoMotion.micro),
            decoration: BoxDecoration(
              color: colors.surfaceRaised,
              borderRadius: DuoRadius.borderSm,
              border: Border.all(
                color: isOpen ? colors.brandPrimary : colors.surfaceBorder,
                width: 2,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () =>
                      setState(() => _openIndex = isOpen ? null : i),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: DuoSpacing.minTouchTarget,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: DuoSpacing.s4,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.title,
                              style: DuoTypography.bodyBold.copyWith(
                                fontWeight: FontWeight.w800,
                                color: colors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: DuoSpacing.s3),
                          AnimatedRotation(
                            turns: isOpen ? 0.5 : 0.0,
                            duration: duration,
                            curve: DuoMotion.easeExpressive,
                            child: Icon(
                              LucideIcons.chevronDown,
                              size: DuoIconSize.md,
                              color: isOpen
                                  ? (colors.isDark
                                      ? colors.successText
                                      : colors.brandPrimaryDeep)
                                  : colors.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                AnimatedSize(
                  duration: duration,
                  curve: DuoMotion.easeStandard,
                  alignment: Alignment.topCenter,
                  child: isOpen
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              item.body,
                              style: DuoTypography.body.copyWith(
                                fontSize: 14,
                                color: colors.textSecondary,
                              ),
                            ),
                          ),
                        )
                      : const SizedBox(width: double.infinity, height: 0),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

/// Staggered reveal entrance animation (`opacity 0->1`, `translateY 24->0`).
class DuoReveal extends StatefulWidget {
  const DuoReveal({
    super.key,
    required this.child,
    this.delay = Duration.zero,
  });

  final Widget child;
  final Duration delay;

  @override
  State<DuoReveal> createState() => _DuoRevealState();
}

class _DuoRevealState extends State<DuoReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _translateY;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: DuoMotion.celebration,
    );
    _opacity = CurvedAnimation(
      parent: _controller,
      curve: DuoMotion.easeStandard,
    );
    _translateY = Tween<double>(begin: 24, end: 0).animate(
      CurvedAnimation(parent: _controller, curve: DuoMotion.easeExpressive),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (DuoMotion.isDisabled(context)) {
      _controller.value = 1.0;
    } else if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      Future<void>.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (DuoMotion.isDisabled(context)) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Opacity(
          opacity: _opacity.value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, _translateY.value),
            child: child,
          ),
        );
      },
      child: widget.child,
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
