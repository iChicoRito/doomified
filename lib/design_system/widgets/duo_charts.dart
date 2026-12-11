import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../tokens/duo_colors.dart';
import '../tokens/duo_motion.dart';
import '../tokens/duo_spacing.dart';
import '../tokens/duo_typography.dart';
import 'duo_display.dart';

class DuoChartLegendItem {
  const DuoChartLegendItem({required this.label, required this.color});

  final String label;
  final Color color;
}

/// Container card for animated data visualizations with uppercase header,
/// legend dots, and optional replay button.
class DuoChartCard extends StatelessWidget {
  const DuoChartCard({
    super.key,
    required this.title,
    required this.child,
    this.legend = const [],
    this.onReplay,
  });

  final String title;
  final Widget child;
  final List<DuoChartLegendItem> legend;
  final VoidCallback? onReplay;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    return DuoCard(
      padding: const EdgeInsets.all(DuoSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  style: DuoTypography.caption.copyWith(
                    fontSize: 11,
                    letterSpacing: 1.4,
                    color: colors.textSecondary,
                  ),
                ),
              ),
              ...legend.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(left: DuoSpacing.s3),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: item.color,
                          borderRadius: const BorderRadius.all(
                            Radius.circular(3),
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        item.label,
                        style: DuoTypography.body.copyWith(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (onReplay != null) ...[
                const SizedBox(width: DuoSpacing.s2),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onReplay,
                  child: Tooltip(
                    message: 'Replay chart animation',
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        LucideIcons.rotateCcw,
                        size: DuoIconSize.sm,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: DuoSpacing.s4),
          child,
        ],
      ),
    );
  }
}

class DuoBarSeriesPoint {
  const DuoBarSeriesPoint({
    required this.label,
    required this.primaryValue,
    this.secondaryValue = 0,
  });

  final String label;
  final double primaryValue;
  final double secondaryValue;
}

/// Bouncy vertical bar chart anchored to the bottom `chart-axis` (`0m`),
/// matching `.chart-bar.up` from `docs/source/doomscroll-design-system`.
class DuoAnimatedBarChart extends StatefulWidget {
  const DuoAnimatedBarChart({
    super.key,
    required this.points,
    required this.primaryColor,
    required this.secondaryColor,
    this.height = 160,
    this.emptyLabel = 'No activity recorded yet',
  });

  final List<DuoBarSeriesPoint> points;
  final Color primaryColor;
  final Color secondaryColor;
  final double height;
  final String emptyLabel;

  @override
  State<DuoAnimatedBarChart> createState() => DuoAnimatedBarChartState();
}

class DuoAnimatedBarChartState extends State<DuoAnimatedBarChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    replay();
  }

  @override
  void didUpdateWidget(covariant DuoAnimatedBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points != widget.points) {
      replay();
    }
  }

  void replay() {
    if (DuoMotion.isDisabled(context)) {
      _controller.value = 1.0;
    } else {
      _controller.forward(from: 0);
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
    if (widget.points.isEmpty) {
      return SizedBox(
        height: widget.height,
        child: Center(
          child: Text(
            widget.emptyLabel,
            style: DuoTypography.body.copyWith(color: colors.textSecondary),
          ),
        ),
      );
    }

    double maxVal = 0;
    for (final p in widget.points) {
      maxVal = math.max(maxVal, math.max(p.primaryValue, p.secondaryValue));
    }
    final maxY = maxVal > 0 ? (maxVal * 1.2).ceilToDouble() : 10.0;

    return SizedBox(
      height: widget.height,
      child: Column(
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 34,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${maxY.round()}m',
                        style: DuoTypography.body.copyWith(
                          fontSize: 10.5,
                          color: colors.textTertiary,
                        ),
                      ),
                      Text(
                        '${(maxY / 2).round()}m',
                        style: DuoTypography.body.copyWith(
                          fontSize: 10.5,
                          color: colors.textTertiary,
                        ),
                      ),
                      Text(
                        '0m',
                        style: DuoTypography.body.copyWith(
                          fontSize: 10.5,
                          color: colors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: DuoSpacing.s2),
                Expanded(
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      return CustomPaint(
                        painter: _AnchoredBarChartPainter(
                          points: widget.points,
                          maxY: maxY,
                          progress: _controller.value,
                          disableAnimations: DuoMotion.isDisabled(context),
                          primaryColor: widget.primaryColor,
                          secondaryColor: widget.secondaryColor,
                          axisColor: colors.surfaceBorder,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 42),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: widget.points
                  .map(
                    (p) => Expanded(
                      child: Text(
                        p.label,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: DuoTypography.body.copyWith(
                          fontSize: 10,
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnchoredBarChartPainter extends CustomPainter {
  const _AnchoredBarChartPainter({
    required this.points,
    required this.maxY,
    required this.progress,
    required this.disableAnimations,
    required this.primaryColor,
    required this.secondaryColor,
    required this.axisColor,
  });

  final List<DuoBarSeriesPoint> points;
  final double maxY;
  final double progress;
  final bool disableAnimations;
  final Color primaryColor;
  final Color secondaryColor;
  final Color axisColor;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = axisColor.withValues(alpha: 0.6)
      ..strokeWidth = 1;
    canvas.drawLine(Offset.zero, Offset(size.width, 0), gridPaint);
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      gridPaint,
    );

    final baselineY = size.height - 1;
    final axisPaint = Paint()
      ..color = axisColor
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    final n = points.length;
    final slotWidth = size.width / n;
    const barWidth = 12.0;
    const barGap = 4.0;
    final primaryPaint = Paint()..color = primaryColor;
    final secondaryPaint = Paint()..color = secondaryColor;

    for (int i = 0; i < n; i++) {
      final p = points[i];
      final delay = (i * 0.08).clamp(0.0, 0.45);
      final raw = ((progress - delay) / (1.0 - delay)).clamp(0.0, 1.0);
      final scale = disableAnimations
          ? 1.0
          : DuoMotion.easeExpressive.transform(raw).clamp(0.0, 1.15);

      final centerX = slotWidth * (i + 0.5);
      final h1 =
          ((p.primaryValue / maxY).clamp(0.0, 1.0) * (baselineY - 4) * scale)
              .clamp(0.0, baselineY);
      final h2 =
          ((p.secondaryValue / maxY).clamp(0.0, 1.0) * (baselineY - 4) * scale)
              .clamp(0.0, baselineY);

      if (h1 > 0.5) {
        final left1 = centerX - barWidth - barGap / 2;
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(left1, baselineY - h1, barWidth, h1),
            topLeft: const Radius.circular(6),
            topRight: const Radius.circular(6),
          ),
          primaryPaint,
        );
      }
      if (h2 > 0.5) {
        final left2 = centerX + barGap / 2;
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(left2, baselineY - h2, barWidth, h2),
            topLeft: const Radius.circular(6),
            topRight: const Radius.circular(6),
          ),
          secondaryPaint,
        );
      }
    }

    canvas.drawLine(Offset(0, baselineY), Offset(size.width, baselineY), axisPaint);
  }

  @override
  bool shouldRepaint(covariant _AnchoredBarChartPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.points != points ||
      oldDelegate.maxY != maxY;
}

class DuoLineSeriesPoint {
  const DuoLineSeriesPoint({required this.label, required this.value});

  final String label;
  final double value;
}

/// Smooth cubic Bezier line chart with progressive path drawing (`1400ms`)
/// and staggered popping data dots, matching `Smooth Line` in `index.html`.
class DuoAnimatedLineChart extends StatefulWidget {
  const DuoAnimatedLineChart({
    super.key,
    required this.points,
    this.lineColor,
    this.height = 130,
    this.emptyLabel = 'No trend data yet',
  });

  final List<DuoLineSeriesPoint> points;
  final Color? lineColor;
  final double height;
  final String emptyLabel;

  @override
  State<DuoAnimatedLineChart> createState() => DuoAnimatedLineChartState();
}

class DuoAnimatedLineChartState extends State<DuoAnimatedLineChart>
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
    replay();
  }

  @override
  void didUpdateWidget(covariant DuoAnimatedLineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points != widget.points) {
      replay();
    }
  }

  void replay() {
    if (DuoMotion.isDisabled(context)) {
      _controller.value = 1.0;
    } else {
      _controller.forward(from: 0);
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
    if (widget.points.isEmpty) {
      return SizedBox(
        height: widget.height,
        child: Center(
          child: Text(
            widget.emptyLabel,
            style: DuoTypography.body.copyWith(color: colors.textSecondary),
          ),
        ),
      );
    }

    final stroke = widget.lineColor ?? colors.brandPrimary;

    return SizedBox(
      height: widget.height,
      child: Column(
        children: [
          Expanded(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return SizedBox.expand(
                  child: CustomPaint(
                    painter: _SmoothLinePainter(
                      points: widget.points,
                      progress: _controller.value,
                      disableAnimations: DuoMotion.isDisabled(context),
                      lineColor: stroke,
                      bgLineColor: colors.surfaceSunken,
                      dotFillColor: colors.surfaceBase,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: widget.points
                .map(
                  (p) => Text(
                    p.label,
                    style: DuoTypography.body.copyWith(
                      fontSize: 10,
                      color: colors.textSecondary,
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _SmoothLinePainter extends CustomPainter {
  const _SmoothLinePainter({
    required this.points,
    required this.progress,
    required this.disableAnimations,
    required this.lineColor,
    required this.bgLineColor,
    required this.dotFillColor,
  });

  final List<DuoLineSeriesPoint> points;
  final double progress;
  final bool disableAnimations;
  final Color lineColor;
  final Color bgLineColor;
  final Color dotFillColor;

  @override
  void paint(Canvas canvas, Size size) {
    const padX = 12.0;
    const padY = 12.0;
    final w = math.max(1.0, size.width - padX * 2);
    final h = math.max(1.0, size.height - padY * 2);

    double maxVal = 0;
    for (final p in points) {
      maxVal = math.max(maxVal, p.value);
    }
    final maxY = maxVal > 0 ? maxVal * 1.15 : 10.0;

    final coords = <Offset>[];
    if (points.length == 1) {
      final y = padY + h * (1 - (points.first.value / maxY).clamp(0.0, 1.0));
      coords.add(Offset(padX, y));
      coords.add(Offset(padX + w, y));
    } else {
      for (int i = 0; i < points.length; i++) {
        final x = padX + (w * i / (points.length - 1));
        final y = padY + h * (1 - (points[i].value / maxY).clamp(0.0, 1.0));
        coords.add(Offset(x, y));
      }
    }

    final path = Path()..moveTo(coords.first.dx, coords.first.dy);
    for (int i = 0; i < coords.length - 1; i++) {
      final p0 = coords[i];
      final p1 = coords[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    // Background guide curve
    canvas.drawPath(
      path,
      Paint()
        ..color = bgLineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Progressive foreground draw
    final lineT = disableAnimations
        ? 1.0
        : DuoMotion.easeStandard.transform(progress.clamp(0.0, 1.0));
    final fgPaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (final metric in path.computeMetrics()) {
      final drawn = metric.extractPath(0, metric.length * lineT);
      canvas.drawPath(drawn, fgPaint);
    }

    // Staggered popping dots
    final dotFill = Paint()..color = dotFillColor;
    final dotStroke = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    final dotCoords = points.length == 1 ? [coords.first] : coords;
    for (int i = 0; i < dotCoords.length; i++) {
      final start = 0.15 + (i / math.max(1, dotCoords.length)) * 0.45;
      final raw = ((progress - start) / 0.4).clamp(0.0, 1.0);
      final scale = disableAnimations
          ? 1.0
          : DuoMotion.easeExpressive.transform(raw).clamp(0.0, 1.25);
      if (scale <= 0.01) continue;
      final r = 4.5 * scale;
      canvas.drawCircle(dotCoords[i], r, dotFill);
      canvas.drawCircle(dotCoords[i], r, dotStroke);
    }
  }

  @override
  bool shouldRepaint(covariant _SmoothLinePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.points != points;
}

class DuoDonutSegment {
  const DuoDonutSegment({required this.fraction, required this.color});

  final double fraction;
  final Color color;
}

/// Animated radial donut chart (`1.2s easeExpressive` sweep) with replay support.
class DuoAnimatedDonutChart extends StatefulWidget {
  const DuoAnimatedDonutChart({
    super.key,
    required this.segments,
    this.size = 110,
    this.strokeWidth = 14,
    this.centerLabel,
  });

  final List<DuoDonutSegment> segments;
  final double size;
  final double strokeWidth;
  final Widget? centerLabel;

  @override
  State<DuoAnimatedDonutChart> createState() => DuoAnimatedDonutChartState();
}

class DuoAnimatedDonutChartState extends State<DuoAnimatedDonutChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    replay();
  }

  @override
  void didUpdateWidget(covariant DuoAnimatedDonutChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.segments != widget.segments) {
      replay();
    }
  }

  void replay() {
    if (DuoMotion.isDisabled(context)) {
      _controller.value = 1.0;
    } else {
      _controller.forward(from: 0);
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

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final progress = DuoMotion.isDisabled(context)
              ? 1.0
              : DuoMotion.easeExpressive
                  .transform(_controller.value)
                  .clamp(0.0, 1.0);
          return CustomPaint(
            painter: _DonutPainter(
              segments: widget.segments,
              progress: progress,
              trackColor: colors.surfaceSunken,
              strokeWidth: widget.strokeWidth,
            ),
            child: Center(child: widget.centerLabel),
          );
        },
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({
    required this.segments,
    required this.progress,
    required this.trackColor,
    required this.strokeWidth,
  });

  final List<DuoDonutSegment> segments;
  final double progress;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    double startAngle = -math.pi / 2;
    for (final seg in segments) {
      final sweep = 2 * math.pi * seg.fraction.clamp(0.0, 1.0) * progress;
      if (sweep > 0.01) {
        canvas.drawArc(
          rect,
          startAngle,
          sweep,
          false,
          Paint()
            ..color = seg.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeWidth
            ..strokeCap = StrokeCap.round,
        );
      }
      startAngle += 2 * math.pi * seg.fraction.clamp(0.0, 1.0);
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.segments != segments;
}

/// 5-level green intensity heatmap grid with staggered cell pop-in.
class DuoHeatmap extends StatelessWidget {
  const DuoHeatmap({
    super.key,
    required this.levels,
    this.columns = 7,
  });

  /// Intensity levels `0..4` for each cell.
  final List<int> levels;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final duration = DuoMotion.resolve(
      context,
      const Duration(milliseconds: 600),
    );

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
      ),
      itemCount: levels.length,
      itemBuilder: (context, index) {
        final level = levels[index].clamp(0, 4);
        final cellColor = switch (level) {
          1 => DuoPalette.green200,
          2 => DuoPalette.green300,
          3 => DuoPalette.green500,
          4 => DuoPalette.green700,
          _ => colors.surfaceSunken,
        };
        return TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: 1),
          duration: duration,
          curve: DuoMotion.easeExpressive,
          builder: (context, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: Container(
            decoration: BoxDecoration(
              color: cellColor,
              borderRadius: const BorderRadius.all(Radius.circular(6)),
            ),
          ),
        );
      },
    );
  }
}
