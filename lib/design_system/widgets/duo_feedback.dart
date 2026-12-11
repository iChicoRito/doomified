import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../tokens/duo_colors.dart';
import '../tokens/duo_motion.dart';
import '../tokens/duo_spacing.dart';
import '../tokens/duo_typography.dart';
import 'duo_button.dart';

enum DuoAlertVariant { success, info, warning, error }

/// Structural 3D-lip semantic alert banner matching `.alert` in `styles.css`.
class DuoAlert extends StatefulWidget {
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
  State<DuoAlert> createState() => _DuoAlertState();
}

class _DuoAlertState extends State<DuoAlert>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  bool _dismissing = false;

  Future<void> _handleDismiss() async {
    if (_dismissing || widget.onDismiss == null) return;
    if (DuoMotion.isDisabled(context)) {
      widget.onDismiss!();
      return;
    }
    setState(() => _dismissing = true);
    await Future<void>.delayed(DuoMotion.standard);
    if (mounted) {
      widget.onDismiss?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final (accent, lip, bg, textColor, icon) = switch (widget.variant) {
      DuoAlertVariant.success => (
          colors.success,
          colors.successDeep,
          colors.successPale,
          colors.successText,
          LucideIcons.checkCircle2,
        ),
      DuoAlertVariant.info => (
          colors.info,
          colors.infoDeep,
          colors.infoPale,
          colors.infoText,
          LucideIcons.info,
        ),
      DuoAlertVariant.warning => (
          colors.warning,
          colors.warningDeep,
          colors.warningPale,
          colors.warningText,
          LucideIcons.alertTriangle,
        ),
      DuoAlertVariant.error => (
          colors.danger,
          colors.dangerDeep,
          colors.dangerPale,
          colors.dangerText,
          LucideIcons.alertCircle,
        ),
    };

    final micro = DuoMotion.resolve(context, DuoMotion.micro);
    final standard = DuoMotion.resolve(context, DuoMotion.standard);

    return Semantics(
      liveRegion: true,
      child: AnimatedOpacity(
        opacity: _dismissing ? 0.0 : 1.0,
        duration: standard,
        curve: DuoMotion.easeStandard,
        child: AnimatedSlide(
          offset: _dismissing ? const Offset(0.12, 0) : Offset.zero,
          duration: standard,
          curve: DuoMotion.easeStandard,
          child: AnimatedScale(
            scale: _dismissing ? 0.95 : 1.0,
            duration: standard,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (_) => setState(() => _pressed = true),
              onTapUp: (_) => setState(() => _pressed = false),
              onTapCancel: () => setState(() => _pressed = false),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: AnimatedContainer(
                  duration: micro,
                  curve: DuoMotion.easeStandard,
                  transform:
                      Matrix4.translationValues(0, _pressed ? 3.0 : 0.0, 0),
                  padding: const EdgeInsets.all(DuoSpacing.s4),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: DuoRadius.borderMd,
                    border: Border.all(color: accent, width: 2),
                    boxShadow: _pressed
                        ? null
                        : [
                            BoxShadow(
                              color: lip,
                              offset: const Offset(0, 3),
                              blurRadius: 0,
                            ),
                          ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Icon(icon, size: DuoIconSize.md, color: textColor),
                      ),
                      const SizedBox(width: DuoSpacing.s3),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (widget.title != null) ...[
                              Text(
                                widget.title!,
                                style: DuoTypography.bodyBold.copyWith(
                                  color: textColor,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 2),
                            ],
                            Text(
                              widget.message,
                              style: DuoTypography.body.copyWith(
                                fontSize: 14,
                                height: 1.4,
                                color: textColor.withValues(alpha: 0.92),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.onDismiss != null)
                        SizedBox(
                          width: 32,
                          height: 32,
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            onPressed: _handleDismiss,
                            tooltip: 'Dismiss alert',
                            icon: Icon(
                              LucideIcons.x,
                              size: 14,
                              color: textColor.withValues(alpha: 0.7),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pill progress track (`16px` default) with inset bottom lip and `progressShine` shimmer.
class DuoProgressBar extends StatefulWidget {
  const DuoProgressBar({
    super.key,
    required this.value,
    this.color,
    this.deepColor,
    this.height = 16,
    this.showShimmer = true,
    this.semanticLabel,
  });

  final double value;
  final Color? color;
  final Color? deepColor;
  final double height;
  final bool showShimmer;
  final String? semanticLabel;

  @override
  State<DuoProgressBar> createState() => _DuoProgressBarState();
}

class _DuoProgressBarState extends State<DuoProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shineController;

  @override
  void initState() {
    super.initState();
    _shineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncShine();
  }

  @override
  void didUpdateWidget(covariant DuoProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncShine();
  }

  void _syncShine() {
    final shouldAnimate = widget.showShimmer &&
        widget.value > 0 &&
        !DuoMotion.isDisabled(context);
    if (shouldAnimate && !_shineController.isAnimating) {
      _shineController.repeat();
    } else if (!shouldAnimate && _shineController.isAnimating) {
      _shineController.stop();
    }
  }

  @override
  void dispose() {
    _shineController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final clamped = widget.value.clamp(0.0, 1.0);
    final fillColor = widget.color ?? colors.brandPrimary;
    final lipColor = widget.deepColor ??
        (widget.color == null
            ? colors.brandPrimaryDeep
            : Color.lerp(fillColor, Colors.black, 0.2)!);
    final duration = DuoMotion.resolve(context, const Duration(milliseconds: 900));

    return Semantics(
      label: widget.semanticLabel,
      value: '${(clamped * 100).round()}%',
      child: Container(
        height: widget.height,
        decoration: BoxDecoration(
          color: colors.surfaceBorder,
          borderRadius: DuoRadius.borderPill,
        ),
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final targetWidth = constraints.maxWidth * clamped;
            return Align(
              alignment: Alignment.centerLeft,
              child: AnimatedContainer(
                duration: duration,
                curve: DuoMotion.easeStandard,
                width: targetWidth,
                height: widget.height,
                decoration: BoxDecoration(
                  color: fillColor,
                  borderRadius: DuoRadius.borderPill,
                  border: Border(
                    bottom: BorderSide(color: lipColor, width: 2),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: widget.showShimmer && !DuoMotion.isDisabled(context)
                    ? AnimatedBuilder(
                        animation: _shineController,
                        builder: (context, _) {
                          final x = -1.0 + _shineController.value * 2.0;
                          return FractionalTranslation(
                            translation: Offset(x, 0),
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.white.withValues(alpha: 0),
                                    Colors.white.withValues(alpha: 0.3),
                                    Colors.white.withValues(alpha: 0),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      )
                    : null,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Animated circular progress ring (`sm: 56`, `md: 84`, `lg: 120`).
class DuoProgressRing extends StatelessWidget {
  const DuoProgressRing({
    super.key,
    required this.value,
    this.size = 84,
    this.strokeWidth = 8,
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
    final duration = DuoMotion.resolve(
      context,
      const Duration(milliseconds: 1400),
    );

    return Semantics(
      label: semanticLabel,
      value: '${(clamped * 100).round()}%',
      child: SizedBox(
        width: size,
        height: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: clamped),
          duration: duration,
          curve: DuoMotion.easeStandard,
          builder: (context, animatedValue, _) {
            return CustomPaint(
              painter: _ProgressRingPainter(
                progress: animatedValue,
                trackColor: colors.surfaceBorder,
                fillColor: color ?? colors.brandPrimary,
                strokeWidth: strokeWidth,
              ),
              child: Center(child: child),
            );
          },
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
    this.size = 32,
    this.strokeWidth = 4,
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
      duration: const Duration(milliseconds: 800),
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

/// Shimmering skeleton placeholder (`line`, `card`, `avatar`) respecting `disableAnimations`.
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
      borderRadius: DuoRadius.borderSm,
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

  factory DuoSkeleton.avatar({
    Key? key,
    double size = 48,
  }) {
    return DuoSkeleton._(
      key: key,
      width: size,
      height: size,
      borderRadius: DuoRadius.borderPill,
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
      duration: const Duration(milliseconds: 1400),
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
    if (DuoMotion.isDisabled(context)) {
      return ExcludeSemantics(
        child: Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: colors.surfaceBorder,
            borderRadius: widget.borderRadius,
          ),
        ),
      );
    }

    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final shift = -1.0 + _controller.value * 2.0;
          return Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              borderRadius: widget.borderRadius,
              gradient: LinearGradient(
                begin: Alignment(shift - 1.0, 0),
                end: Alignment(shift + 1.0, 0),
                colors: [
                  colors.surfaceSunken,
                  colors.surfaceBorder,
                  colors.surfaceSunken,
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

enum DuoStateBlockVariant { empty, error, loading }

/// Empty/loading/error state block with flat geometric brand-palette illustration.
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
            if (variant == DuoStateBlockVariant.loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: DuoSpacing.s4),
                child: DuoSpinner(size: 48, strokeWidth: 5),
              )
            else
              SizedBox(
                width: 92,
                height: 92,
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
      final cardRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: 44, height: 34),
        const Radius.circular(8),
      );
      canvas.drawRRect(cardRect, Paint()..color = primary);
      canvas.drawCircle(
        Offset(center.dx + 18, center.dy - 14),
        8,
        Paint()..color = secondary,
      );
    } else {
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
