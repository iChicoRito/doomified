import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../tokens/duo_motion.dart';

enum DuoParticleVariant {
  burst,
  rise,
  embers,
  shockwave,
  sparkle,
  confetti,
  sparks,
  puffs,
  celSmoke,
  flameBurst,
  frostBurst,
}

enum DuoParticlePalette { green, blue, orange, red, purple, yellow }

/// Exact particle palettes from `docs/source/doomscroll-design-system/js/main.js`.
abstract final class DuoParticlePalettes {
  static const List<Color> green = [
    Color(0xFF58CC02),
    Color(0xFF89E219),
    Color(0xFFA8F060),
    Color(0xFFDBF8C5),
    Color(0xFF46A302),
  ];
  static const List<Color> blue = [
    Color(0xFF1CB0F6),
    Color(0xFF4FC3F7),
    Color(0xFF7DD8FF),
    Color(0xFFDDF4FF),
    Color(0xFF1899D6),
  ];
  static const List<Color> orange = [
    Color(0xFFFF9600),
    Color(0xFFFFB74D),
    Color(0xFFFFD54F),
    Color(0xFFFFE082),
    Color(0xFFCC7A00),
  ];
  static const List<Color> red = [
    Color(0xFFFF4B4B),
    Color(0xFFFF6B6B),
    Color(0xFFFF9E9E),
    Color(0xFFFFEBEB),
    Color(0xFFEA2B2B),
  ];
  static const List<Color> purple = [
    Color(0xFFCE82FF),
    Color(0xFFD9A6FF),
    Color(0xFFE8C5FF),
    Color(0xFFF3E8FF),
    Color(0xFFA568CC),
  ];
  static const List<Color> yellow = [
    Color(0xFFFFC800),
    Color(0xFFFFD54F),
    Color(0xFFFFE082),
    Color(0xFFFFF8E0),
    Color(0xFFD9A800),
  ];

  static List<Color> of(DuoParticlePalette palette) => switch (palette) {
        DuoParticlePalette.green => green,
        DuoParticlePalette.blue => blue,
        DuoParticlePalette.orange => orange,
        DuoParticlePalette.red => red,
        DuoParticlePalette.purple => purple,
        DuoParticlePalette.yellow => yellow,
      };
}

enum _ParticleType {
  circle,
  bubble,
  ember,
  flameEmber,
  ring,
  spark,
  star,
  confetti,
  puff,
  celSmoke,
}

class _Particle {
  _Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.gravity,
    required this.maxLife,
    required this.size,
    required this.color,
    required this.type,
    this.borderColor,
    this.rotation = 0,
    this.vr = 0,
    this.drag = 0.97,
    this.wobble = 0,
    this.wobbleSpeed = 0.08,
    this.flicker = 0,
    this.pulse = 0,
    this.ratio = 0.6,
  });

  double x;
  double y;
  double vx;
  double vy;
  double gravity;
  double life = 0;
  double maxLife;
  double size;
  Color color;
  Color? borderColor;
  _ParticleType type;
  double rotation;
  double vr;
  double drag;
  double wobble;
  double wobbleSpeed;
  double flicker;
  double pulse;
  double ratio;
}

/// Controller for spawning celebratory and tactile particle bursts across the viewport.
class DuoParticleController extends ChangeNotifier {
  final math.Random _rng = math.Random();
  final List<_Particle> _particles = [];
  bool _disabled = false;

  bool get hasParticles => _particles.isNotEmpty;

  void setDisabled(bool disabled) {
    _disabled = disabled;
    if (disabled && _particles.isNotEmpty) {
      _particles.clear();
      notifyListeners();
    }
  }

  double _rand(double a, double b) => _rng.nextDouble() * (b - a) + a;
  T _pick<T>(List<T> items) => items[_rng.nextInt(items.length)];

  void spawn({
    required Offset origin,
    required DuoParticleVariant variant,
    List<Color>? colors,
    DuoParticlePalette palette = DuoParticlePalette.green,
    double intensity = 1.0,
    Color? celStrokeColor,
  }) {
    if (_disabled) return;
    final paletteColors = colors ?? DuoParticlePalettes.of(palette);
    final x = origin.dx;
    final y = origin.dy;

    switch (variant) {
      case DuoParticleVariant.burst:
        final count = (28 * intensity).round();
        for (int i = 0; i < count; i++) {
          final angle = (math.pi * 2 * i) / count + _rand(-0.3, 0.3);
          final speed = _rand(2.5, 7) * intensity;
          _particles.add(_Particle(
            x: x,
            y: y,
            vx: math.cos(angle) * speed,
            vy: math.sin(angle) * speed,
            gravity: 0.18,
            maxLife: _rand(45, 80),
            size: _rand(3, 7),
            color: _pick(paletteColors),
            type: _ParticleType.circle,
          ));
        }
      case DuoParticleVariant.rise:
        final count = (18 * intensity).round();
        for (int i = 0; i < count; i++) {
          _particles.add(_Particle(
            x: x + _rand(-40, 40),
            y: y + _rand(-6, 6),
            vx: _rand(-1.2, 1.2),
            vy: _rand(-4, -1.5) * intensity,
            gravity: -0.02,
            maxLife: _rand(60, 110),
            size: _rand(3, 9),
            color: _pick(paletteColors),
            type: _ParticleType.bubble,
            drag: 0.99,
            wobble: _rand(0, math.pi * 2),
          ));
        }
      case DuoParticleVariant.embers:
        final count = (22 * intensity).round();
        for (int i = 0; i < count; i++) {
          _particles.add(_Particle(
            x: x + _rand(-30, 30),
            y: y + _rand(-4, 4),
            vx: _rand(-1.5, 1.5),
            vy: _rand(-3.5, -1) * intensity,
            gravity: -0.06,
            maxLife: _rand(50, 95),
            size: _rand(2, 6),
            color: _pick(paletteColors),
            type: _ParticleType.ember,
            drag: 0.98,
            flicker: _rand(0, math.pi * 2),
          ));
        }
        _particles.add(_Particle(
          x: x,
          y: y,
          vx: 0,
          vy: 0,
          gravity: 0,
          maxLife: 30,
          size: 8,
          color: _pick(paletteColors),
          type: _ParticleType.ring,
          drag: 1,
        ));
      case DuoParticleVariant.shockwave:
        for (int r = 0; r < 3; r++) {
          _particles.add(_Particle(
            x: x,
            y: y,
            vx: 0,
            vy: 0,
            gravity: 0,
            maxLife: 35.0 + r * 8,
            size: 6.0 + r * 4,
            color: _pick(paletteColors),
            type: _ParticleType.ring,
            drag: 1,
          ));
        }
        final count = (20 * intensity).round();
        for (int i = 0; i < count; i++) {
          final angle = (math.pi * 2 * i) / count;
          final speed = _rand(4, 9) * intensity;
          _particles.add(_Particle(
            x: x,
            y: y,
            vx: math.cos(angle) * speed,
            vy: math.sin(angle) * speed,
            gravity: 0.05,
            maxLife: _rand(35, 55),
            size: _rand(2, 5),
            color: _pick(paletteColors),
            type: _ParticleType.spark,
            rotation: angle,
            vr: _rand(-0.2, 0.2),
            drag: 0.94,
          ));
        }
      case DuoParticleVariant.sparkle:
        final count = (16 * intensity).round();
        for (int i = 0; i < count; i++) {
          final angle = _rand(0, math.pi * 2);
          final dist = _rand(20, 80);
          _particles.add(_Particle(
            x: x + math.cos(angle) * dist,
            y: y + math.sin(angle) * dist,
            vx: _rand(-0.5, 0.5),
            vy: _rand(-0.5, 0.5),
            gravity: 0,
            maxLife: _rand(50, 90),
            size: _rand(6, 14),
            color: _pick(paletteColors),
            type: _ParticleType.star,
            rotation: _rand(0, math.pi * 2),
            vr: _rand(-0.15, 0.15),
            drag: 0.99,
            pulse: _rand(0, math.pi * 2),
          ));
        }
      case DuoParticleVariant.confetti:
        final count = (40 * intensity).round();
        for (int i = 0; i < count; i++) {
          _particles.add(_Particle(
            x: x + _rand(-80, 80),
            y: y + _rand(-20, 20),
            vx: _rand(-3, 3),
            vy: _rand(-8, -2),
            gravity: 0.15,
            maxLife: _rand(80, 140),
            size: _rand(4, 8),
            color: _pick(paletteColors),
            type: _ParticleType.confetti,
            rotation: _rand(0, math.pi * 2),
            vr: _rand(-0.3, 0.3),
            drag: 0.98,
            ratio: _rand(0.4, 0.8),
          ));
        }
      case DuoParticleVariant.sparks:
        final count = (14 * intensity).round();
        for (int i = 0; i < count; i++) {
          final angle = _rand(-math.pi, 0);
          final speed = _rand(5, 12) * intensity;
          _particles.add(_Particle(
            x: x,
            y: y,
            vx: math.cos(angle) * speed,
            vy: math.sin(angle) * speed,
            gravity: 0.5,
            maxLife: _rand(15, 30),
            size: _rand(1.5, 3),
            color: _pick(paletteColors),
            type: _ParticleType.spark,
            rotation: angle,
            vr: _rand(-0.2, 0.2),
            drag: 0.94,
          ));
        }
      case DuoParticleVariant.puffs:
        final count = (8 * intensity).round();
        for (int i = 0; i < count; i++) {
          _particles.add(_Particle(
            x: x + _rand(-10, 10),
            y: y + _rand(-4, 4),
            vx: _rand(-1.5, 1.5),
            vy: _rand(-2, 0),
            gravity: -0.05,
            maxLife: _rand(30, 50),
            size: _rand(4, 8),
            color: _pick(paletteColors),
            type: _ParticleType.puff,
            drag: 0.96,
          ));
        }
      case DuoParticleVariant.celSmoke:
        final count = (6 * intensity).round();
        final fill = paletteColors.first;
        final stroke = celStrokeColor ?? const Color(0xFF58A700);
        for (int i = 0; i < count; i++) {
          final angle = _rand(0, math.pi * 2);
          final dist = _rand(4, 10);
          _particles.add(_Particle(
            x: x + math.cos(angle) * dist,
            y: y + math.sin(angle) * dist,
            vx: math.cos(angle) * _rand(1, 3),
            vy: math.sin(angle) * _rand(1, 3) - 1,
            gravity: -0.02,
            maxLife: _rand(25, 35),
            size: _rand(4, 6),
            color: fill,
            borderColor: stroke,
            type: _ParticleType.celSmoke,
            rotation: _rand(0, math.pi * 2),
            vr: _rand(-0.05, 0.05),
            drag: 0.88,
          ));
        }
      case DuoParticleVariant.flameBurst:
        final emberCount = (16 * intensity).round();
        for (int i = 0; i < emberCount; i++) {
          final spread = _rand(-math.pi * 0.85, -math.pi * 0.15);
          final speed = _rand(1.8, 5.2) * intensity;
          _particles.add(_Particle(
            x: x + _rand(-8, 8),
            y: y + _rand(-6, 4),
            vx: math.cos(spread) * speed,
            vy: math.sin(spread) * speed - _rand(0.6, 1.8),
            gravity: -0.055,
            maxLife: _rand(34, 62),
            size: _rand(2.2, 4.8) * math.min(1.2, 0.75 + intensity * 0.25),
            color: _pick(paletteColors),
            type: _ParticleType.flameEmber,
            drag: 0.96,
            wobble: _rand(0, math.pi * 2),
            wobbleSpeed: _rand(0.14, 0.26),
            flicker: _rand(0, math.pi * 2),
          ));
        }
        final sparkCount = (8 * intensity).round();
        const sparkPalette = [
          Color(0xFFFFF8E0),
          Color(0xFFFFE066),
          Color(0xFFFFC800),
          Color(0xFFFF9600),
        ];
        for (int i = 0; i < sparkCount; i++) {
          final angle = _rand(-math.pi * 0.92, -math.pi * 0.08);
          final speed = _rand(4.5, 8.5) * intensity;
          _particles.add(_Particle(
            x: x,
            y: y - 2,
            vx: math.cos(angle) * speed,
            vy: math.sin(angle) * speed,
            gravity: 0.22,
            maxLife: _rand(18, 32),
            size: _rand(1.4, 2.6),
            color: _pick(sparkPalette),
            type: _ParticleType.spark,
            rotation: angle,
            vr: _rand(-0.15, 0.15),
            drag: 0.93,
          ));
        }
      case DuoParticleVariant.frostBurst:
        final count = (12 * intensity).round();
        for (int i = 0; i < count; i++) {
          final angle = (math.pi * 2 * i) / count + _rand(-0.25, 0.25);
          final speed = _rand(1.6, 4.2) * intensity;
          _particles.add(_Particle(
            x: x + _rand(-4, 4),
            y: y + _rand(-4, 4),
            vx: math.cos(angle) * speed,
            vy: math.sin(angle) * speed - 0.8,
            gravity: -0.02,
            maxLife: _rand(36, 60),
            size: _rand(3.5, 7.5),
            color: _pick(paletteColors),
            type: _ParticleType.star,
            rotation: _rand(0, math.pi * 2),
            vr: _rand(-0.12, 0.12),
            drag: 0.95,
            pulse: _rand(0, math.pi * 2),
          ));
        }
    }

    notifyListeners();
  }

  void step(double dtFrames) {
    if (_particles.isEmpty) return;
    final scale = dtFrames.clamp(0.5, 2.5);
    for (int i = _particles.length - 1; i >= 0; i--) {
      final p = _particles[i];
      p.life += scale;
      if (p.life >= p.maxLife) {
        _particles.removeAt(i);
        continue;
      }
      if (p.type == _ParticleType.ring) {
        p.size += 3.0 * scale;
      } else {
        p.vy += p.gravity * scale;
        final dragPow = math.pow(p.drag, scale).toDouble();
        p.vx *= dragPow;
        p.vy *= dragPow;
        p.x += p.vx * scale;
        p.y += p.vy * scale;
        p.rotation += p.vr * scale;
        switch (p.type) {
          case _ParticleType.bubble:
            p.wobble += 0.08 * scale;
            p.x += math.sin(p.wobble) * 0.6 * scale;
          case _ParticleType.ember:
            p.flicker += 0.25 * scale;
          case _ParticleType.flameEmber:
            p.wobble += p.wobbleSpeed * scale;
            p.flicker += 0.32 * scale;
            p.x += math.sin(p.wobble) * 0.75 * scale;
          case _ParticleType.puff:
            p.size += 0.3 * scale;
          case _ParticleType.star:
            p.pulse += 0.15 * scale;
          case _ParticleType.circle:
          case _ParticleType.ring:
          case _ParticleType.spark:
          case _ParticleType.confetti:
          case _ParticleType.celSmoke:
            break;
        }
      }
    }
  }
}

/// Inherited lookup for spawning particles from any widget in the tree.
class DuoParticles extends InheritedWidget {
  const DuoParticles({
    super.key,
    required this.controller,
    required super.child,
  });

  final DuoParticleController controller;

  static DuoParticleController? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<DuoParticles>()?.controller;
  }

  /// Spawns a particle burst from [widgetContext]'s global center if an overlay is mounted.
  static void spawnFromContext(
    BuildContext widgetContext, {
    required DuoParticleVariant variant,
    List<Color>? colors,
    DuoParticlePalette palette = DuoParticlePalette.green,
    double intensity = 1.0,
    Color? celStrokeColor,
    Offset? localOffset,
  }) {
    final controller = maybeOf(widgetContext);
    if (controller == null) return;
    final renderBox = widgetContext.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return;
    final center = localOffset ?? renderBox.size.center(Offset.zero);
    final globalOrigin = renderBox.localToGlobal(center);
    controller.spawn(
      origin: globalOrigin,
      variant: variant,
      colors: colors,
      palette: palette,
      intensity: intensity,
      celStrokeColor: celStrokeColor,
    );
  }

  @override
  bool updateShouldNotify(covariant DuoParticles oldWidget) =>
      oldWidget.controller != controller;
}

/// Full-screen non-blocking particle canvas overlay matching `#particleCanvas`.
class DuoParticleOverlay extends StatefulWidget {
  const DuoParticleOverlay({super.key, required this.child});

  final Widget child;

  @override
  State<DuoParticleOverlay> createState() => _DuoParticleOverlayState();
}

class _DuoParticleOverlayState extends State<DuoParticleOverlay>
    with SingleTickerProviderStateMixin {
  final DuoParticleController _controller = DuoParticleController();
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _controller.addListener(_onControllerChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.setDisabled(DuoMotion.isDisabled(context));
  }

  void _onControllerChanged() {
    if (_controller.hasParticles && !_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    } else if (!_controller.hasParticles && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _onTick(Duration elapsed) {
    final dtMs = _lastElapsed == Duration.zero
        ? 16.67
        : (elapsed - _lastElapsed).inMicroseconds / 1000.0;
    _lastElapsed = elapsed;
    _controller.step(dtMs / 16.67);
    if (mounted) {
      setState(() {});
    }
    if (!_controller.hasParticles && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _ticker.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DuoParticles(
      controller: _controller,
      child: Stack(
        children: [
          widget.child,
          if (_controller.hasParticles)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _ParticlePainter(_controller._particles),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ParticlePainter extends CustomPainter {
  const _ParticlePainter(this.particles);

  final List<_Particle> particles;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final progress = (p.life / p.maxLife).clamp(0.0, 1.0);
      double alpha = 1.0;

      switch (p.type) {
        case _ParticleType.ring:
          alpha = 1.0 - progress;
        case _ParticleType.bubble:
          alpha = 1.0 - progress;
        case _ParticleType.ember:
          alpha = (1.0 - progress) * (0.6 + math.sin(p.flicker) * 0.4);
        case _ParticleType.flameEmber:
          alpha = (1.0 - math.pow(progress, 1.6)) *
              (0.72 + math.sin(p.flicker) * 0.28);
        case _ParticleType.puff:
          alpha = (1.0 - progress) * 0.7;
        case _ParticleType.celSmoke:
          alpha = 1.0;
        case _ParticleType.star:
          alpha = (1.0 - progress) * (0.5 + math.sin(p.pulse) * 0.5);
        case _ParticleType.confetti:
          alpha = 1.0 - math.pow(progress, 3).toDouble();
        case _ParticleType.circle:
        case _ParticleType.spark:
          alpha = 1.0 - math.pow(progress, 2).toDouble();
      }

      final clampedAlpha = alpha.clamp(0.0, 1.0);
      final paint = Paint()..color = p.color.withValues(alpha: clampedAlpha);

      switch (p.type) {
        case _ParticleType.ring:
          canvas.drawCircle(
            Offset(p.x, p.y),
            p.size,
            Paint()
              ..color = p.color.withValues(alpha: clampedAlpha)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3 * (1 - progress) + 1,
          );
        case _ParticleType.star:
          _drawStar(canvas, p.x, p.y, p.size, p.rotation, paint);
        case _ParticleType.confetti:
          canvas.save();
          canvas.translate(p.x, p.y);
          canvas.rotate(p.rotation);
          canvas.drawRect(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.size,
              height: p.size * p.ratio,
            ),
            paint,
          );
          canvas.restore();
        case _ParticleType.spark:
          canvas.save();
          canvas.translate(p.x, p.y);
          canvas.rotate(p.rotation);
          canvas.drawRect(
            Rect.fromLTWH(-p.size * 2, -p.size / 2, p.size * 3, p.size),
            paint,
          );
          canvas.restore();
        case _ParticleType.flameEmber:
          final radius = math.max(0.5, p.size * (1 - progress * 0.65));
          canvas.drawCircle(
            Offset(p.x, p.y),
            radius * 2.1,
            Paint()..color = p.color.withValues(alpha: clampedAlpha * 0.35),
          );
          canvas.drawCircle(Offset(p.x, p.y), radius, paint);
          canvas.drawCircle(
            Offset(p.x, p.y),
            radius * 0.45,
            Paint()
              ..color = const Color(0xFFFFFBE6).withValues(alpha: clampedAlpha),
          );
        case _ParticleType.celSmoke:
          final scale = progress < 0.8
              ? 0.8 + (progress * 0.625)
              : (1 - progress) / 0.2 * 1.3;
          final b = p.size * scale;
          const t = 2.5;
          canvas.save();
          canvas.translate(p.x, p.y);
          canvas.rotate(p.rotation);
          final outlinePaint = Paint()
            ..color = p.borderColor ?? const Color(0xFF58A700);
          _drawCloudLobes(canvas, b, t, outlinePaint);
          _drawCloudLobes(canvas, b, 0, Paint()..color = p.color);
          if (b > 2) {
            canvas.drawCircle(
              Offset(-b * 0.6, -b * 0.5),
              b * 0.25,
              Paint()..color = Colors.white.withValues(alpha: 0.7),
            );
          }
          canvas.restore();
        case _ParticleType.circle:
        case _ParticleType.bubble:
        case _ParticleType.ember:
        case _ParticleType.puff:
          canvas.drawCircle(Offset(p.x, p.y), p.size, paint);
      }
    }
  }

  void _drawCloudLobes(Canvas canvas, double b, double pad, Paint paint) {
    canvas.drawCircle(Offset.zero, b + pad, paint);
    canvas.drawCircle(Offset(-b * 0.6, -b * 0.4), b * 0.6 + pad, paint);
    canvas.drawCircle(Offset(b * 0.5, -b * 0.5), b * 0.7 + pad, paint);
    canvas.drawCircle(Offset(b * 0.6, b * 0.3), b * 0.5 + pad, paint);
    canvas.drawCircle(Offset(-b * 0.5, b * 0.5), b * 0.55 + pad, paint);
  }

  void _drawStar(
    Canvas canvas,
    double cx,
    double cy,
    double r,
    double rot,
    Paint paint,
  ) {
    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(rot);
    final path = Path();
    for (int i = 0; i < 8; i++) {
      final a = (math.pi * i) / 4 - math.pi / 2;
      final rad = i.isEven ? r : r * 0.4;
      final pt = Offset(math.cos(a) * rad, math.sin(a) * rad);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter oldDelegate) => true;
}
