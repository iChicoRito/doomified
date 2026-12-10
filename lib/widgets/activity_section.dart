import 'dart:math' as math;

import 'package:doomscroll_bindings/bindings.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../design_system/design_system.dart';
import '../providers/dashboard_provider.dart';
import 'formatters.dart';

class ActivitySection extends StatelessWidget {
  const ActivitySection({
    super.key,
    required this.range,
    required this.summary,
    required this.onRangeChanged,
  });

  final DashboardRange range;
  final AnalyticsSummaryDto summary;
  final ValueChanged<DashboardRange> onRangeChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final totalFeedMs = summary.totalFeedMs.toInt();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Activity',
          style: DuoTypography.h2.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: DuoSpacing.s3),
        DuoSegmentedControl<DashboardRange>(
          segments: const {
            DashboardRange.day: 'Day',
            DashboardRange.week: 'Week',
            DashboardRange.month: 'Month',
          },
          selected: range,
          onChanged: onRangeChanged,
        ),
        const SizedBox(height: DuoSpacing.s4),
        DuoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'FEED VS. DOOMSCROLLING (MIN)',
                    style: DuoTypography.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  Row(
                    children: [
                      _LegendDot(color: colors.info, label: 'Feed'),
                      const SizedBox(width: DuoSpacing.s3),
                      _LegendDot(color: colors.danger, label: 'Doom'),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: DuoSpacing.s4),
              SizedBox(
                height: 180,
                child: _ActivityBarChart(
                  series: summary.dailySeries,
                  feedColor: colors.info,
                  doomColor: colors.danger,
                  gridColor: colors.surfaceBorder,
                  labelColor: colors.textSecondary,
                ),
              ),
              const SizedBox(height: DuoSpacing.s4),
              DuoDivider.solid(),
              const SizedBox(height: DuoSpacing.s4),
              Text(
                'PER-APP BREAKDOWN',
                style: DuoTypography.caption.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: DuoSpacing.s3),
              ...summary.perApp.map((app) {
                final appFeedMs = app.feedMs.toInt();
                final ratio = totalFeedMs > 0 ? appFeedMs / totalFeedMs : 0.0;
                final barColor = switch (app.displayName) {
                  'TikTok' => colors.brandPrimary,
                  'Instagram' => colors.premium,
                  _ => colors.info,
                };
                return Padding(
                  padding: const EdgeInsets.only(bottom: DuoSpacing.s3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            app.displayName,
                            style: DuoTypography.bodyBold.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                          Text(
                            '${formatDurationMs(appFeedMs)} (${formatDurationMs(app.doomscrollMs.toInt())} doom)',
                            style: DuoTypography.body.copyWith(
                              fontSize: 13,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: DuoSpacing.s1),
                      DuoProgressBar(
                        value: ratio,
                        color: barColor,
                        height: 12,
                        semanticLabel: '${app.displayName} share',
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: DuoTypography.body.copyWith(
            fontSize: 12,
            color: colors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _ActivityBarChart extends StatelessWidget {
  const _ActivityBarChart({
    required this.series,
    required this.feedColor,
    required this.doomColor,
    required this.gridColor,
    required this.labelColor,
  });

  final List<DailyTrendPointDto> series;
  final Color feedColor;
  final Color doomColor;
  final Color gridColor;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    if (series.isEmpty) {
      return Center(
        child: Text(
          'No activity recorded yet',
          style: DuoTypography.body.copyWith(color: labelColor),
        ),
      );
    }

    // Show up to the latest 7 buckets cleanly on mobile width.
    final visible = series.length > 7
        ? series.sublist(series.length - 7)
        : series;

    double maxMinutes = 0;
    for (final p in visible) {
      final f = p.feedMs.toInt() / 60000.0;
      final d = p.doomscrollMs.toInt() / 60000.0;
      maxMinutes = math.max(maxMinutes, math.max(f, d));
    }
    final maxY = maxMinutes > 0 ? (maxMinutes * 1.25).ceilToDouble() : 10.0;

    return BarChart(
      BarChartData(
        maxY: maxY,
        minY: 0,
        alignment: BarChartAlignment.spaceAround,
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxY / 2,
          getDrawingHorizontalLine: (_) => FlLine(
            color: gridColor,
            strokeWidth: 1,
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              interval: maxY / 2,
              getTitlesWidget: (val, _) => Text(
                '${val.round()}m',
                style: DuoTypography.body.copyWith(
                  fontSize: 11,
                  color: labelColor,
                ),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              getTitlesWidget: (val, _) {
                final idx = val.toInt();
                if (idx < 0 || idx >= visible.length) {
                  return const SizedBox.shrink();
                }
                final date = visible[idx].localDate;
                final shortLabel = date.length >= 10
                    ? date.substring(5)
                    : date;
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    shortLabel,
                    style: DuoTypography.body.copyWith(
                      fontSize: 10,
                      color: labelColor,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: List.generate(visible.length, (i) {
          final p = visible[i];
          final feedMin = p.feedMs.toInt() / 60000.0;
          final doomMin = p.doomscrollMs.toInt() / 60000.0;
          return BarChartGroupData(
            x: i,
            barsSpace: 4,
            barRods: [
              BarChartRodData(
                toY: feedMin,
                width: 10,
                color: feedColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
              ),
              BarChartRodData(
                toY: doomMin,
                width: 10,
                color: doomColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
              ),
            ],
          );
        }),
      ),
    );
  }
}
