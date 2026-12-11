import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../tokens/duo_colors.dart';
import '../tokens/duo_motion.dart';
import '../tokens/duo_spacing.dart';
import '../tokens/duo_typography.dart';
import 'duo_particles.dart';

enum DuoStreakState { active, blazing, frozen, inactive }

enum DuoStreakSize { sm, md, lg }

/// Interactive streak pill with multi-layer animated flame (`CustomPainter`),
/// pulsing heat aura, rising embers, ignition shockwave ring, count pop, and
/// tap particle bursts (`flameBurst`, `frostBurst`, `celSmoke`).
class DuoStreakPill extends StatefulWidget {
  const DuoStreakPill({
    super.key,
    required this.count,
    this.state = DuoStreakState.active,
    this.size = DuoStreakSize.md,
    this.tag,
    this.onTap,
  });

  final int count;
  final DuoStreakState state;
  final DuoStreakSize size;
  final String? tag;
  final VoidCallback? onTap;

  @override
  State<DuoStreakPill> createState() => _DuoStreakPillState();
}

class _DuoStreakPillState extends State<DuoStreakPill>
    with TickerProviderStateMixin {
  final GlobalKey _flameKey = GlobalKey();
  late final AnimationController _ambientController;
  late final AnimationController _igniteController;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
    _igniteController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAmbient();
  }

  @override
  void didUpdateWidget(covariant DuoStreakPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAmbient();
  }

  void _syncAmbient() {
    final shouldAnimate = widget.state != DuoStreakState.inactive &&
        !DuoMotion.isDisabled(context);
    if (shouldAnimate && !_ambientController.isAnimating) {
      _ambientController.repeat();
    } else if (!shouldAnimate && _ambientController.isAnimating) {
      _ambientController.stop();
    }
  }

  @override
  void dispose() {
    _ambientController.dispose();
    _igniteController.dispose();
    super.dispose();
  }

  void _handleTap() {
    final disabled = DuoMotion.isDisabled(context);
    if (!disabled) {
      _igniteController.forward(from: 0);
      final flameCtx = _flameKey.currentContext ?? context;
      if (widget.state == DuoStreakState.inactive) {
        DuoParticles.spawnFromContext(
          flameCtx,
          variant: DuoParticleVariant.celSmoke,
          colors: const [Color(0xFFE5E5E5)],
          celStrokeColor: const Color(0xFF8A9AA3),
          intensity: 0.85,
        );
      } else if (widget.state == DuoStreakState.frozen) {
        DuoParticles.spawnFromContext(
          flameCtx,
          variant: DuoParticleVariant.frostBurst,
          colors: const [
            Color(0xFF1CB0F6),
            Color(0xFF4FC3F7),
            Color(0xFF7DD8FF),
            Color(0xFFDDF4FF),
            Colors.white,
          ],
        );
      } else {
        final intensity = switch (widget.size) {
          DuoStreakSize.lg => 1.45,
          DuoStreakSize.sm => 0.85,
          DuoStreakSize.md =>
            widget.state == DuoStreakState.blazing ? 1.25 : 1.05,
        };
        final palette = widget.state == DuoStreakState.blazing
            ? const [
                Color(0xFFFF3D00),
                Color(0xFFFF6D00),
                Color(0xFFFF9600),
                Color(0xFFFFC800),
                Color(0xFFFFF282),
              ]
            : const [
                Color(0xFFFF6D00),
                Color(0xFFFF9600),
                Color(0xFFFFC800),
                Color(0xFFFFE066),
                Color(0xFFFFF5CC),
              ];
        DuoParticles.spawnFromContext(
          flameCtx,
          variant: DuoParticleVariant.flameBurst,
          colors: palette,
          intensity: intensity,
        );
      }
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final (bg, border, lip, fg) = switch (widget.state) {
      DuoStreakState.active => (
          colors.warningPale,
          colors.warning,
          colors.isDark ? const Color(0xFF8F6400) : colors.warningDeep,
          colors.warningText,
        ),
      DuoStreakState.blazing => (
          colors.isDark ? const Color(0xFF3B1E0D) : DuoPalette.orange50,
          DuoPalette.orange500,
          colors.isDark ? const Color(0xFF8F4200) : DuoPalette.orange600,
          colors.isDark ? DuoPalette.orange300 : DuoPalette.orange800,
        ),
      DuoStreakState.frozen => (
          colors.infoPale,
          colors.info,
          colors.infoDeep,
          colors.infoText,
        ),
      DuoStreakState.inactive => (
          colors.surfaceSunken,
          colors.surfaceBorder,
          colors.surfaceBorder,
          colors.textSecondary,
        ),
    };

    final (padding, fontSize, gap, flameW, flameH) = switch (widget.size) {
      DuoStreakSize.sm => (
          const EdgeInsets.fromLTRB(10, 5, 12, 5),
          14.0,
          5.0,
          18.0,
          20.0,
        ),
      DuoStreakSize.md => (
          const EdgeInsets.fromLTRB(14, 8, 18, 8),
          16.0,
          8.0,
          24.0,
          28.0,
        ),
      DuoStreakSize.lg => (
          const EdgeInsets.fromLTRB(18, 12, 24, 12),
          22.0,
          10.0,
          34.0,
          38.0,
        ),
    };

    return Semantics(
      button: true,
      label: '${widget.count} day streak',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: _handleTap,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: AnimatedContainer(
            duration: DuoMotion.resolve(context, DuoMotion.micro),
            curve: DuoMotion.easeExpressive,
            transform: Matrix4.translationValues(0, _pressed ? 3.0 : 0.0, 0),
            padding: padding,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: DuoRadius.borderPill,
              border: Border.all(color: border, width: 2),
              boxShadow: _pressed
                  ? null
                  : [
                      BoxShadow(
                        color: lip,
                        offset: const Offset(0, 3),
                        blurRadius: 0,
                      ),
                      if (widget.state == DuoStreakState.blazing)
                        BoxShadow(
                          color: const Color(0xFFFF6E00).withValues(alpha: 0.22),
                          blurRadius: 18,
                        ),
                    ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  key: _flameKey,
                  width: flameW,
                  height: flameH,
                  child: AnimatedBuilder(
                    animation: Listenable.merge([
                      _ambientController,
                      _igniteController,
                    ]),
                    builder: (context, _) {
                      return CustomPaint(
                        painter: _StreakFlamePainter(
                          state: widget.state,
                          isDark: colors.isDark,
                          ambientT: _ambientController.value,
                          igniteT: _igniteController.value,
                          isIgniting: _igniteController.isAnimating,
                        ),
                      );
                    },
                  ),
                ),
                SizedBox(width: gap),
                AnimatedBuilder(
                  animation: _igniteController,
                  builder: (context, child) {
                    double sx = 1.0;
                    double sy = 1.0;
                    double dy = 0.0;
                    if (_igniteController.isAnimating &&
                        widget.state != DuoStreakState.inactive) {
                      final t = _igniteController.value;
                      if (t < 0.25) {
                        final k = t / 0.25;
                        sx = 1 + 0.32 * k;
                        sy = 1 - 0.16 * k;
                        dy = 1 * k;
                      } else if (t < 0.58) {
                        final k = (t - 0.25) / 0.33;
                        sx = 1.32 - 0.38 * k;
                        sy = 0.84 + 0.34 * k;
                        dy = 1 - 5 * k;
                      } else {
                        final k = (t - 0.58) / 0.42;
                        sx = 0.94 + 0.06 * k;
                        sy = 1.18 - 0.18 * k;
                        dy = -4 * (1 - k);
                      }
                    }
                    return Transform.translate(
                      offset: Offset(0, dy),
                      child: Transform.scale(
                        scaleX: sx,
                        scaleY: sy,
                        child: child,
                      ),
                    );
                  },
                  child: Text(
                    '${widget.count}',
                    style: TextStyle(
                      fontFamily: DuoTypography.fontFamily,
                      fontWeight: FontWeight.w900,
                      fontSize: fontSize,
                      height: 1,
                      color: fg,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                if (widget.tag != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: widget.state == DuoStreakState.frozen
                          ? colors.info.withValues(alpha: 0.18)
                          : DuoPalette.orange500.withValues(alpha: 0.16),
                      borderRadius: DuoRadius.borderPill,
                    ),
                    child: Text(
                      widget.tag!.toUpperCase(),
                      style: TextStyle(
                        fontFamily: DuoTypography.fontFamily,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                        color: fg,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StreakFlamePainter extends CustomPainter {
  const _StreakFlamePainter({
    required this.state,
    required this.isDark,
    required this.ambientT,
    required this.igniteT,
    required this.isIgniting,
  });

  final DuoStreakState state;
  final bool isDark;
  final double ambientT;
  final double igniteT;
  final bool isIgniting;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final secs = ambientT * 12.0;

    final (outerColor, midColor, coreColor, auraColor) = switch (state) {
      DuoStreakState.active => (
          const Color(0xFFFF9600),
          const Color(0xFFFFC800),
          const Color(0xFFFFF5CC),
          const Color(0xFFFF8C00),
        ),
      DuoStreakState.blazing => (
          const Color(0xFFFF4F00),
          const Color(0xFFFF9600),
          const Color(0xFFFFF282),
          const Color(0xFFFF5000),
        ),
      DuoStreakState.frozen => (
          const Color(0xFF1CB0F6),
          const Color(0xFF7DD8FF),
          Colors.white,
          const Color(0xFF1CB0F6),
        ),
      DuoStreakState.inactive => (
          isDark ? const Color(0xFF607682) : const Color(0xFFB8C1C6),
          isDark ? const Color(0xFF465B66) : const Color(0xFFD4DCE0),
          isDark ? const Color(0xFF2E404A) : const Color(0xFFEFF3F5),
          Colors.transparent,
        ),
    };

    // Dual pulsing heat aura
    if (state != DuoStreakState.inactive) {
      final glowPulse = 0.86 + 0.30 * (0.5 + 0.5 * math.sin(secs * 4.6));
      canvas.drawCircle(
        Offset(w * 0.5, h * 0.62),
        w * 0.65 * glowPulse,
        Paint()
          ..color = auraColor.withValues(alpha: isDark ? 0.42 : 0.28)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }

    // Ignition shockwave ring
    if (isIgniting && state != DuoStreakState.inactive) {
      final ringScale = 0.45 + 1.7 * igniteT;
      final ringAlpha = (1.0 - igniteT).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(w * 0.5, h * 0.55),
        w * 0.45 * ringScale,
        Paint()
          ..color = outerColor.withValues(alpha: ringAlpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * (1 - igniteT) + 0.5,
      );
    }

    // Flame transform (flicker or inactive wiggle)
    canvas.save();
    canvas.translate(w * 0.5, h * 0.92);
    if (isIgniting) {
      if (state == DuoStreakState.inactive) {
        final wiggle = math.sin(igniteT * math.pi * 4) * 0.16 * (1 - igniteT);
        canvas.rotate(wiggle);
      } else {
        final flareY = 1.0 + 0.34 * math.sin(igniteT * math.pi);
        final flareX = 1.0 - 0.1 * math.sin(igniteT * math.pi);
        canvas.scale(flareX, flareY);
      }
    } else if (state == DuoStreakState.frozen) {
      final breath = 1.0 + 0.03 * math.sin(secs * 2.0);
      canvas.scale(breath, breath);
    } else if (state != DuoStreakState.inactive) {
      final speed = state == DuoStreakState.blazing ? 4.4 : 3.4;
      final sx = 1.0 + 0.05 * math.sin(secs * speed);
      final sy = 1.0 + 0.07 * math.cos(secs * speed * 1.15);
      final rot = 0.04 * math.sin(secs * speed * 0.85);
      canvas.rotate(rot);
      canvas.scale(sx, sy);
    }
    canvas.translate(-w * 0.5, -h * 0.92);

    // Outer flame silhouette
    final outerPath = Path()
      ..moveTo(w * 0.50, h * 0.06)
      ..cubicTo(w * 0.68, h * 0.28, w * 0.90, h * 0.44, w * 0.88, h * 0.68)
      ..cubicTo(w * 0.87, h * 0.86, w * 0.72, h * 0.96, w * 0.50, h * 0.96)
      ..cubicTo(w * 0.28, h * 0.96, w * 0.13, h * 0.86, w * 0.12, h * 0.68)
      ..cubicTo(w * 0.10, h * 0.46, w * 0.30, h * 0.32, w * 0.40, h * 0.20)
      ..cubicTo(w * 0.44, h * 0.14, w * 0.47, h * 0.10, w * 0.50, h * 0.06)
      ..close();
    canvas.drawPath(outerPath, Paint()..color = outerColor);

    // Mid flame
    final midPath = Path()
      ..moveTo(w * 0.50, h * 0.28)
      ..cubicTo(w * 0.64, h * 0.44, w * 0.76, h * 0.56, w * 0.74, h * 0.72)
      ..cubicTo(w * 0.72, h * 0.86, w * 0.62, h * 0.93, w * 0.50, h * 0.93)
      ..cubicTo(w * 0.38, h * 0.93, w * 0.28, h * 0.86, w * 0.26, h * 0.72)
      ..cubicTo(w * 0.24, h * 0.56, w * 0.36, h * 0.44, w * 0.50, h * 0.28)
      ..close();
    canvas.drawPath(midPath, Paint()..color = midColor);

    // Core flame
    final corePath = Path()
      ..moveTo(w * 0.50, h * 0.52)
      ..cubicTo(w * 0.60, h * 0.64, w * 0.64, h * 0.74, w * 0.62, h * 0.82)
      ..cubicTo(w * 0.60, h * 0.89, w * 0.55, h * 0.92, w * 0.50, h * 0.92)
      ..cubicTo(w * 0.45, h * 0.92, w * 0.40, h * 0.89, w * 0.38, h * 0.82)
      ..cubicTo(w * 0.36, h * 0.74, w * 0.40, h * 0.64, w * 0.50, h * 0.52)
      ..close();
    canvas.drawPath(corePath, Paint()..color = coreColor);

    // Gleam highlight
    if (state != DuoStreakState.inactive) {
      canvas.drawCircle(
        Offset(w * 0.46, h * 0.74),
        w * 0.06,
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StreakFlamePainter oldDelegate) =>
      oldDelegate.ambientT != ambientT ||
      oldDelegate.igniteT != igniteT ||
      oldDelegate.isIgniting != isIgniting ||
      oldDelegate.state != state ||
      oldDelegate.isDark != isDark;
}

enum DuoCounterVariant { info, premium, danger }

/// Pill counter matching `.counter` in `styles.css`.
class DuoCounter extends StatelessWidget {
  const DuoCounter({
    super.key,
    required this.value,
    required this.icon,
    this.variant = DuoCounterVariant.info,
  });

  final String value;
  final IconData icon;
  final DuoCounterVariant variant;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final (bg, border, fg) = switch (variant) {
      DuoCounterVariant.info => (colors.infoPale, colors.info, colors.infoText),
      DuoCounterVariant.premium => (
          colors.premiumPale,
          colors.premium,
          colors.premiumText,
        ),
      DuoCounterVariant.danger => (
          colors.dangerPale,
          colors.danger,
          colors.dangerText,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: DuoSpacing.s3,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: DuoRadius.borderPill,
        border: Border.all(color: border, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: DuoIconSize.sm, color: fg),
          const SizedBox(width: DuoSpacing.s2),
          Text(
            value,
            style: TextStyle(
              fontFamily: DuoTypography.fontFamily,
              fontWeight: FontWeight.w900,
              fontSize: 15,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// Row of full/empty heart icons matching `.hearts` in `styles.css`.
class DuoHearts extends StatelessWidget {
  const DuoHearts({
    super.key,
    required this.current,
    this.total = 5,
  });

  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(total, (i) {
        final full = i < current;
        return Padding(
          padding: EdgeInsets.only(right: i == total - 1 ? 0 : 6),
          child: Icon(
            LucideIcons.heart,
            size: 26,
            color: full
                ? (colors.isDark ? colors.dangerText : colors.danger)
                : colors.textTertiary.withValues(alpha: 0.5),
          ),
        );
      }),
    );
  }
}
