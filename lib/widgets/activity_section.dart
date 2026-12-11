import 'package:doomscroll_bindings/bindings.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../design_system/design_system.dart';
import '../providers/dashboard_provider.dart';
import 'formatters.dart';

class ActivitySection extends StatefulWidget {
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
  State<ActivitySection> createState() => _ActivitySectionState();
}

class _ActivitySectionState extends State<ActivitySection> {
  final GlobalKey<DuoAnimatedBarChartState> _barKey = GlobalKey();
  final GlobalKey<DuoAnimatedLineChartState> _lineKey = GlobalKey();
  final GlobalKey<DuoAnimatedDonutChartState> _donutKey = GlobalKey();

  void _replayAll() {
    _barKey.currentState?.replay();
    _lineKey.currentState?.replay();
    _donutKey.currentState?.replay();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final totalFeedMs = widget.summary.totalFeedMs.toInt();

    final series = widget.summary.dailySeries;
    final visible =
        series.length > 7 ? series.sublist(series.length - 7) : series;

    final barPoints = visible.map((p) {
      final date = p.localDate;
      final shortLabel = date.length >= 10 ? date.substring(5) : date;
      return DuoBarSeriesPoint(
        label: shortLabel,
        primaryValue: p.feedMs.toInt() / 60000.0,
        secondaryValue: p.doomscrollMs.toInt() / 60000.0,
      );
    }).toList();

    final linePoints = visible.map((p) {
      final date = p.localDate;
      final shortLabel = date.length >= 10 ? date.substring(5) : date;
      return DuoLineSeriesPoint(
        label: shortLabel,
        value: p.feedMs.toInt() / 60000.0,
      );
    }).toList();

    Color colorForApp(String name) => switch (name) {
          'TikTok' => colors.brandPrimary,
          'Instagram' => colors.premium,
          _ => colors.info,
        };

    final donutSegments = widget.summary.perApp
        .where((a) => a.feedMs > BigInt.zero && totalFeedMs > 0)
        .map(
          (a) => DuoDonutSegment(
            fraction: a.feedMs.toInt() / totalFeedMs,
            color: colorForApp(a.displayName),
          ),
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Activity',
              style: DuoTypography.h2.copyWith(color: colors.textPrimary),
            ),
            DuoButton(
              label: 'Replay',
              size: DuoButtonSize.sm,
              variant: DuoButtonVariant.ghost,
              icon: LucideIcons.rotateCcw,
              onPressed: _replayAll,
            ),
          ],
        ),
        const SizedBox(height: DuoSpacing.s2),
        DuoSegmentedControl<DashboardRange>(
          segments: const {
            DashboardRange.day: 'Day',
            DashboardRange.week: 'Week',
            DashboardRange.month: 'Month',
          },
          selected: widget.range,
          onChanged: widget.onRangeChanged,
        ),
        const SizedBox(height: DuoSpacing.s3),

        DuoChartCard(
          title: 'Daily scroll time',
          legend: [
            DuoChartLegendItem(label: 'Scrolling', color: colors.info),
            DuoChartLegendItem(label: 'Doomscrolling', color: colors.danger),
          ],
          child: DuoAnimatedBarChart(
            key: _barKey,
            height: 150,
            points: barPoints,
            primaryColor: colors.info,
            secondaryColor: colors.danger,
          ),
        ),
        const SizedBox(height: DuoSpacing.s3),

        DuoChartCard(
          title: 'Your scroll trend',
          legend: [
            DuoChartLegendItem(label: 'Minutes', color: colors.brandPrimary),
          ],
          child: DuoAnimatedLineChart(
            key: _lineKey,
            height: 120,
            points: linePoints,
            lineColor: colors.brandPrimary,
          ),
        ),

        if (widget.summary.perApp.isNotEmpty) ...[
          const SizedBox(height: DuoSpacing.s3),

          DuoChartCard(
            title: 'Time by app',
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (donutSegments.isNotEmpty) ...[
                  DuoAnimatedDonutChart(
                    key: _donutKey,
                    size: 92,
                    strokeWidth: 12,
                    segments: donutSegments,
                    centerLabel: Text(
                      formatDurationMs(totalFeedMs),
                      style: DuoTypography.caption.copyWith(
                        fontSize: 11,
                        letterSpacing: 0,
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: DuoSpacing.s4),
                ],
                Expanded(
                  child: Column(
                    children: widget.summary.perApp.map((app) {
                      final appFeedMs = app.feedMs.toInt();
                      final ratio =
                          totalFeedMs > 0 ? appFeedMs / totalFeedMs : 0.0;
                      final barColor = colorForApp(app.displayName);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: DuoSpacing.s2),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  app.displayName,
                                  style: DuoTypography.bodyBold.copyWith(
                                    fontSize: 13.5,
                                    color: colors.textPrimary,
                                  ),
                                ),
                                Text(
                                  formatDurationMs(appFeedMs),
                                  style: DuoTypography.body.copyWith(
                                    fontSize: 12.5,
                                    color: colors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            DuoProgressBar(
                              value: ratio,
                              color: barColor,
                              height: 10,
                              semanticLabel: '${app.displayName} share',
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
