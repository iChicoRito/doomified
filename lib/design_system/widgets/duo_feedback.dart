import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../tokens/duo_colors.dart';
import '../tokens/duo_motion.dart';
import '../tokens/duo_spacing.dart';
import '../tokens/duo_typography.dart';
import 'duo_button.dart';

enum DuoAlertVariant { success, info, warning, error }

/// 5px left-border semantic alert banner.
class DuoAlert extends StatelessWidget {
  const DuoAlert({
    super.key,
    required this.message,
    this.title,
    this.variant = DuoAlertVariant.info,
    this.onDismiss,
  });

  final String message;
  final String? title;
  final DuoAlertVariant variant;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final (accent, bg, textColor, icon) = switch (variant) {
      DuoAlertVariant.success => (
          colors.success,
          colors.successPale,
          colors.successText,
          LucideIcons.checkCircle2,
        ),
      DuoAlertVariant.info => (
          colors.info,
          colors.infoPale,
          colors.infoText,
          LucideIcons.info,
        ),
      DuoAlertVariant.warning => (
          colors.warning,
          colors.warningPale,
          colors.warningText,
          LucideIcons.alertTriangle,
        ),
      DuoAlertVariant.error => (
          colors.danger,
          colors.dangerPale,
          colors.dangerText,
          LucideIcons.alertCircle,
        ),
    };

    return Semantics(
      liveRegion: true,
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: DuoRadius.borderSm,
          border: Border.all(color: accent.withValues(alpha: 0.35), width: 1.5),
        ),
        child: ClipRRect(
          borderRadius: DuoRadius.borderSm,
          child: Container(
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: accent, width: 5)),
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: DuoSpacing.s4,
              vertical: DuoSpacing.s3,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(icon, size: DuoIconSize.md, color: accent),
                ),
                const SizedBox(width: DuoSpacing.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (title != null) ...[
                        Text(
                          title!,
                          style: DuoTypography.bodyBold.copyWith(color: textColor),
                        ),
                        const SizedBox(height: 2),
                      ],
                      Text(
                        message,
                        style: DuoTypography.body.copyWith(
                          fontSize: 14,
                          color: textColor,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onDismiss != null)
                  SizedBox(
                    width: DuoSpacing.minTouchTarget,
                    height: DuoSpacing.minTouchTarget,
                    child: IconButton(
                      onPressed: onDismiss,
                      tooltip: 'Dismiss alert',
                      icon: Icon(
                        LucideIcons.x,
                        size: DuoIconSize.sm,
                        color: textColor,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pill progress track with inset bottom lip.
class DuoProgressBar extends StatelessWidget {
  const DuoProgressBar({
    super.key,
    required this.value,
    this.color,
    this.height = 14,
    this.semanticLabel,
  });

  final double value;
  final Color? color;
  final double height;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final clamped = value.clamp(0.0, 1.0);
    final fillColor = color ?? colors.brandPrimary;
    final duration = DuoMotion.resolve(context, DuoMotion.standard);

    return Semantics(
      label: semanticLabel,
      value: '${(clamped * 100).round()}%',
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: colors.surfaceBorder,
          borderRadius: DuoRadius.borderPill,
          border: Border(
            bottom: BorderSide(
              color: colors.surfaceBorderStrong,
              width: 2,
            ),
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Align(
              alignment: Alignment.centerLeft,
              child: AnimatedContainer(
                duration: duration,
                curve: DuoMotion.easeStandard,
                width: constraints.maxWidth * clamped,
                height: height,
                decoration: BoxDecoration(
                  color: fillColor,
                  borderRadius: DuoRadius.borderPill,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// `CustomPainter` circular progress ring.
class DuoProgressRing extends StatelessWidget {
  const DuoProgressRing({
    super.key,
    required this.value,
    this.size = 64,
    this.strokeWidth = 7,
    this.color,
    this.child,
    this.semanticLabel,
  });

  final double value;
  final double size;
  final double strokeWidth;
  final Color? color;
  final Widget? child;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final clamped = value.clamp(0.0, 1.0);
    return Semantics(
      label: semanticLabel,
      value: '${(clamped * 100).round()}%',
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _ProgressRingPainter(
            progress: clamped,
            trackColor: colors.surfaceBorder,
            fillColor: color ?? colors.brandPrimary,
            strokeWidth: strokeWidth,
          ),
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  const _ProgressRingPainter({
    required this.progress,
    required this.trackColor,
    required this.fillColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color trackColor;
  final Color fillColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0) {
      final arcPaint = Paint()
        ..color = fillColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        arcPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

/// Spinning ring indicator that becomes static when `MediaQuery.disableAnimations` is true.
class DuoSpinner extends StatefulWidget {
  const DuoSpinner({
    super.key,
    this.size = 28,
    this.strokeWidth = 3.5,
    this.color,
    this.semanticLabel = 'Loading',
  });

  final double size;
  final double strokeWidth;
  final Color? color;
  final String semanticLabel;

  @override
  State<DuoSpinner> createState() => _DuoSpinnerState();
}

class _DuoSpinnerState extends State<DuoSpinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (DuoMotion.isDisabled(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final ringColor = widget.color ?? colors.brandPrimary;

    return Semantics(
      label: widget.semanticLabel,
      child: RotationTransition(
        turns: _controller,
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: CustomPaint(
            painter: _ProgressRingPainter(
              progress: 0.72,
              trackColor: colors.surfaceBorder,
              fillColor: ringColor,
              strokeWidth: widget.strokeWidth,
            ),
          ),
        ),
      ),
    );
  }
}

/// Skeleton card and line placeholders that respect `MediaQuery.disableAnimations`.
class DuoSkeleton extends StatefulWidget {
  const DuoSkeleton._({
    super.key,
    required this.width,
    required this.height,
    required this.borderRadius,
  });

  factory DuoSkeleton.line({
    Key? key,
    double width = double.infinity,
    double height = 14,
  }) {
    return DuoSkeleton._(
      key: key,
      width: width,
      height: height,
      borderRadius: DuoRadius.borderPill,
    );
  }

  factory DuoSkeleton.card({
    Key? key,
    double width = double.infinity,
    double height = 96,
  }) {
    return DuoSkeleton._(
      key: key,
      width: width,
      height: height,
      borderRadius: DuoRadius.borderMd,
    );
  }

  final double width;
  final double height;
  final BorderRadius borderRadius;

  @override
  State<DuoSkeleton> createState() => _DuoSkeletonState();
}

class _DuoSkeletonState extends State<DuoSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
      lowerBound: 0.45,
      upperBound: 1.0,
      value: 0.85,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (DuoMotion.isDisabled(context)) {
      _controller.stop();
      _controller.value = 0.85;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    return ExcludeSemantics(
      child: FadeTransition(
        opacity: _controller,
        child: Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: colors.surfaceBorder,
            borderRadius: widget.borderRadius,
          ),
        ),
      ),
    );
  }
}

enum DuoStateBlockVariant { empty, error }

/// Empty/error state block with flat geometric brand-palette illustration.
class DuoStateBlock extends StatelessWidget {
  const DuoStateBlock({
    super.key,
    required this.variant,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final DuoStateBlockVariant variant;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    return Semantics(
      container: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(DuoSpacing.s6),
        decoration: BoxDecoration(
          color: colors.surfaceRaised,
          borderRadius: DuoRadius.borderMd,
          border: Border.all(color: colors.surfaceBorder, width: 2),
          boxShadow: DuoElevation.content(colors),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 84,
              height: 84,
              child: CustomPaint(
                painter: _GeometricStatePainter(
                  variant: variant,
                  colors: colors,
                ),
              ),
            ),
            const SizedBox(height: DuoSpacing.s4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: DuoTypography.h2.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: DuoSpacing.s2),
            Text(
              message,
              textAlign: TextAlign.center,
              style: DuoTypography.body.copyWith(color: colors.textSecondary),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: DuoSpacing.s5),
              DuoButton(
                label: actionLabel!,
                onPressed: onAction,
                variant: variant == DuoStateBlockVariant.error
                    ? DuoButtonVariant.danger
                    : DuoButtonVariant.primary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GeometricStatePainter extends CustomPainter {
  const _GeometricStatePainter({
    required this.variant,
    required this.colors,
  });

  final DuoStateBlockVariant variant;
  final DuoColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final bgColor = variant == DuoStateBlockVariant.error
        ? colors.dangerPale
        : colors.brandPrimaryPale;
    final primary = variant == DuoStateBlockVariant.error
        ? colors.danger
        : colors.brandPrimary;
    final secondary = variant == DuoStateBlockVariant.error
        ? colors.warning
        : colors.info;

    canvas.drawCircle(
      center,
      size.width * 0.44,
      Paint()..color = bgColor,
    );

    if (variant == DuoStateBlockVariant.empty) {
      // Flat geometric layered card + accent dot
      final cardRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: 42, height: 32),
        const Radius.circular(8),
      );
      canvas.drawRRect(cardRect, Paint()..color = primary);
      canvas.drawCircle(
        Offset(center.dx + 18, center.dy - 14),
        8,
        Paint()..color = secondary,
      );
    } else {
      // Flat geometric triangle + exclamation bar
      final path = Path()
        ..moveTo(center.dx, center.dy - 22)
        ..lineTo(center.dx + 22, center.dy + 16)
        ..lineTo(center.dx - 22, center.dy + 16)
        ..close();
      canvas.drawPath(path, Paint()..color = primary);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(center.dx, center.dy + 2),
            width: 5,
            height: 14,
          ),
          const Radius.circular(3),
        ),
        Paint()..color = colors.textOnBrand,
      );
      canvas.drawCircle(
        Offset(center.dx + 20, center.dy - 16),
        6,
        Paint()..color = secondary,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GeometricStatePainter oldDelegate) =>
      oldDelegate.variant != variant || oldDelegate.colors != colors;
}

/// Friendly toast message and `DuoToast.show` helper.
class DuoToast extends StatelessWidget {
  const DuoToast({
    super.key,
    required this.message,
    this.variant = DuoAlertVariant.info,
  });

  final String message;
  final DuoAlertVariant variant;

  static void show(
    BuildContext context, {
    required String message,
    DuoAlertVariant variant = DuoAlertVariant.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        duration: duration,
        backgroundColor: Colors.transparent,
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        content: DuoToast(message: message, variant: variant),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final (accent, icon) = switch (variant) {
      DuoAlertVariant.success => (colors.success, LucideIcons.checkCircle2),
      DuoAlertVariant.info => (colors.info, LucideIcons.info),
      DuoAlertVariant.warning => (colors.warning, LucideIcons.alertTriangle),
      DuoAlertVariant.error => (colors.danger, LucideIcons.alertCircle),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DuoSpacing.s4,
        vertical: DuoSpacing.s3,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceOverlay,
        borderRadius: DuoRadius.borderMd,
        border: Border.all(color: colors.surfaceBorder, width: 2),
        boxShadow: DuoElevation.transient(colors),
      ),
      child: Row(
        children: [
          Icon(icon, size: DuoIconSize.md, color: accent),
          const SizedBox(width: DuoSpacing.s3),
          Expanded(
            child: Text(
              message,
              style: DuoTypography.bodyBold.copyWith(color: colors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
