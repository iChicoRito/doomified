import 'package:doomscroll_bindings/bindings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../design_system/design_system.dart';
import '../modals/setup_modal.dart';
import '../modals/tracking_warning_modal.dart';
import '../providers/dashboard_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/tracking_status_provider.dart';
import '../services/native_bridge.dart';
import '../widgets/formatters.dart';
import 'streak_screen.dart';

/// Gamified Play Arena that dynamically ranks platforms by highest videos/scrolls
/// watched (#1 Champion Spotlight + #2/#3 ranking rows) with live scoreboard.
class PlayScreen extends ConsumerWidget {
  const PlayScreen({super.key});

  Future<void> _refreshAll(WidgetRef ref) async {
    await Future.wait([
      ref.read(trackingStatusProvider.notifier).refresh(),
      ref.read(dashboardProvider.notifier).refresh(),
    ]);
  }

  Future<void> _launchApp(
    BuildContext context,
    WidgetRef ref,
    InstalledAppInfo app,
  ) async {
    final permissions = ref.read(trackingStatusProvider).permissions;
    final settings = ref.read(settingsProvider).settings;
    final issues = trackingIssues(
      permissions: permissions,
      settings: settings,
      appName: app.displayName,
    );
    if (issues.isNotEmpty) {
      final choice = await TrackingWarningModal.show(
        context,
        appName: app.displayName,
        issues: issues,
        needsSetup: !permissions.isReady,
      );
      if (!context.mounted || choice == null) return;
      switch (choice) {
        case TrackingWarningChoice.finishSetup:
          await SetupModal.show(context);
          return;
        case TrackingWarningChoice.turnOnTracking:
          final notifier = ref.read(settingsProvider.notifier);
          if (!settings.trackingEnabled) await notifier.setTrackingEnabled(true);
          for (final pref in settings.apps) {
            if (pref.displayName == app.displayName && !pref.trackingEnabled) {
              await notifier.setAppTrackingEnabled(pref.packageName, true);
            }
          }
        case TrackingWarningChoice.openAnyway:
          break;
      }
      if (!context.mounted) return;
    }

    final res =
        await ref.read(dashboardProvider.notifier).launchApp(app.packageName);
    if (!context.mounted) return;
    if (!res.launched) {
      DuoToast.show(
        context,
        message: res.error ?? 'Failed to open ${app.displayName}.',
        variant: DuoAlertVariant.error,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.duoColors;
    final dashboardState = ref.watch(dashboardProvider);
    final trackingState = ref.watch(trackingStatusProvider);
    final settingsState = ref.watch(settingsProvider);

    final apps = dashboardState.installedApps;
    final summary = dashboardState.summary;
    final perAppStats = summary?.perApp ?? const <AppBreakdownDto>[];
    final totalVideos = summary?.totalEstimatedTransitions ?? 0;
    final todayFeedMs = summary?.dayOverDay.todayFeedMs.toInt() ?? 0;
    final todayDoomMs = summary?.dayOverDay.todayDoomscrollMs.toInt() ?? 0;
    final streakDays = computeStreakDays(summary);

    final permsReady = trackingState.permissions.isReady;
    final trackingOn = settingsState.settings.trackingEnabled;
    final showPaused = permsReady && !trackingOn;

    AppBreakdownDto? statsFor(InstalledAppInfo app) {
      return perAppStats.cast<AppBreakdownDto?>().firstWhere(
            (s) => s?.packageName == app.packageName,
            orElse: () => null,
          );
    }

    // Dynamic leaderboard sort:
    // 1. Highest videos/scrolls watched (estimatedTransitions)
    // 2. Highest watch duration (feedMs)
    // 3. Installed apps before missing apps
    final rankedApps = [...apps]..sort((a, b) {
        final statA = statsFor(a);
        final statB = statsFor(b);
        final videosA = statA?.estimatedTransitions ?? 0;
        final videosB = statB?.estimatedTransitions ?? 0;
        if (videosA != videosB) return videosB.compareTo(videosA);

        final msA = statA?.feedMs.toInt() ?? 0;
        final msB = statB?.feedMs.toInt() ?? 0;
        if (msA != msB) return msB.compareTo(msA);

        if (a.installed != b.installed) return a.installed ? -1 : 1;
        return 0;
      });

    final championApp = rankedApps.isNotEmpty ? rankedApps.first : null;
    final challengerApps =
        rankedApps.length > 1 ? rankedApps.sublist(1) : <InstalledAppInfo>[];
    final championVideos =
        championApp != null ? (statsFor(championApp)?.estimatedTransitions ?? 0) : 0;

    final (doomLabel, doomProgress, doomColor) = _doomLevel(
      todayDoomMs: todayDoomMs,
      todayFeedMs: todayFeedMs,
      colors: colors,
    );

    final streakState = streakDays >= 7
        ? DuoStreakState.blazing
        : (streakDays > 0 ? DuoStreakState.active : DuoStreakState.inactive);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => _refreshAll(ref),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              DuoSpacing.s4,
              DuoSpacing.s4,
              DuoSpacing.s4,
              DuoSpacing.s8,
            ),
            children: [
              // 1. Arena Header
              DuoReveal(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SCROLL ARENA',
                            style: DuoTypography.caption.copyWith(
                              fontSize: 10.5,
                              letterSpacing: 1.5,
                              color: colors.brandPrimaryDeep,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Launch & Track',
                            style: DuoTypography.h1.copyWith(
                              fontSize: 26,
                              color: colors.textPrimary,
                            ),
                          ),
                          if (showPaused) ...[
                            const SizedBox(height: DuoSpacing.s1),
                            const DuoChip(
                              label: 'Paused',
                              variant: DuoChipVariant.neutral,
                              size: DuoChipSize.sm,
                              icon: LucideIcons.pause,
                            ),
                          ],
                        ],
                      ),
                    ),
                    DuoStreakPill(
                      count: streakDays,
                      state: streakState,
                      size: DuoStreakSize.sm,
                      onTap: () => openStreakScreen(context, summary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: DuoSpacing.s4),

              // 2. Balanced 3-Column Scoreboard + Doom Level Meter
              DuoReveal(
                delay: const Duration(milliseconds: 40),
                child: DuoCard(
                  padding: const EdgeInsets.all(DuoSpacing.s4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(
                              child: _ScoreStatColumn(
                                label: 'SWIPES',
                                value: '$totalVideos',
                                valueColor: colors.infoText,
                              ),
                            ),
                            Container(
                              width: 1.5,
                              margin: const EdgeInsets.symmetric(vertical: 2),
                              color: colors.surfaceBorder,
                            ),
                            Expanded(
                              child: _ScoreStatColumn(
                                label: 'WATCHED',
                                value: formatDurationMs(todayFeedMs),
                                valueColor: colors.textPrimary,
                              ),
                            ),
                            Container(
                              width: 1.5,
                              margin: const EdgeInsets.symmetric(vertical: 2),
                              color: colors.surfaceBorder,
                            ),
                            Expanded(
                              child: _ScoreStatColumn(
                                label: 'LEVEL',
                                value: doomLabel,
                                valueColor: doomColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: DuoSpacing.s3),
                      DuoProgressBar(
                        value: doomProgress,
                        color: doomColor,
                        height: 8,
                        showShimmer: doomProgress > 0,
                        semanticLabel: 'Doom level meter',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: DuoSpacing.s4),

              // 3. #1 Champion Spotlight
              if (championApp != null) ...[
                DuoReveal(
                  delay: const Duration(milliseconds: 80),
                  child: _ChampionArenaCard(
                    key: ValueKey(championApp.packageName),
                    app: championApp,
                    stat: statsFor(championApp),
                    totalVideos: totalVideos,
                    onLaunch: () => _launchApp(context, ref, championApp),
                  ),
                ),
                const SizedBox(height: DuoSpacing.s4),
              ],

              // 4. #2 & #3 Ranking rows
              if (challengerApps.isNotEmpty) ...[
                DuoReveal(
                  delay: const Duration(milliseconds: 120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: List.generate(challengerApps.length, (i) {
                      final app = challengerApps[i];
                      return Padding(
                        padding: EdgeInsets.only(
                          bottom: i == challengerApps.length - 1
                              ? 0
                              : DuoSpacing.s3,
                        ),
                        child: _ChallengerTile(
                          key: ValueKey(app.packageName),
                          rank: i + 2,
                          app: app,
                          stat: statsFor(app),
                          leaderVideos: championVideos,
                          onLaunch: () => _launchApp(context, ref, app),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  (String, double, Color) _doomLevel({
    required int todayDoomMs,
    required int todayFeedMs,
    required DuoColors colors,
  }) {
    if (todayDoomMs >= 45 * 60 * 1000) {
      return ('Doom Boss', 1.0, colors.danger);
    }
    if (todayDoomMs > 0) {
      return (
        'Binge Risk',
        (todayDoomMs / (45 * 60 * 1000)).clamp(0.35, 0.95),
        colors.danger,
      );
    }
    if (todayFeedMs > 0) {
      return (
        'Warming Up',
        (todayFeedMs / (30 * 60 * 1000)).clamp(0.15, 0.5),
        colors.warning,
      );
    }
    return ('Clean Slate', 0.08, colors.successText);
  }
}

class _ScoreStatColumn extends StatelessWidget {
  const _ScoreStatColumn({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: DuoTypography.caption.copyWith(
            fontSize: 10,
            letterSpacing: 1.1,
            color: colors.textTertiary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: DuoTypography.bodyBold.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: valueColor,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _ChampionArenaCard extends StatelessWidget {
  const _ChampionArenaCard({
    super.key,
    required this.app,
    required this.stat,
    required this.totalVideos,
    required this.onLaunch,
  });

  final InstalledAppInfo app;
  final AppBreakdownDto? stat;
  final int totalVideos;
  final VoidCallback onLaunch;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final accent = _accentForApp(app.displayName, colors);
    final feedMs = stat?.feedMs.toInt() ?? 0;
    final videos = stat?.estimatedTransitions ?? 0;
    final share =
        totalVideos > 0 ? (videos / totalVideos).clamp(0.0, 1.0) : 0.0;
    final sharePct = (share * 100).round();

    return Container(
      padding: const EdgeInsets.all(DuoSpacing.s4),
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        borderRadius: DuoRadius.borderMd,
        border: Border.all(
          color: colors.surfaceBorder,
          width: 2,
        ),
        boxShadow: DuoElevation.overlay(colors),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              DuoChip(
                label: videos > 0 ? '#1 MOST SCROLLED' : '#1 READY TO PLAY',
                variant: DuoChipVariant.warning,
                size: DuoChipSize.sm,
                icon: LucideIcons.crown,
              ),
              const Spacer(),
              if (totalVideos > 0)
                DuoChip(
                  label: '$sharePct% share',
                  variant: DuoChipVariant.info,
                  size: DuoChipSize.sm,
                ),
            ],
          ),
          const SizedBox(height: DuoSpacing.s3),
          Row(
            children: [
              _AppEmblem(app: app, size: 58, accent: accent),
              const SizedBox(width: DuoSpacing.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.displayName,
                      overflow: TextOverflow.ellipsis,
                      style: DuoTypography.h1.copyWith(
                        fontSize: 22,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      app.installed
                          ? '$videos videos · ${formatDurationMs(feedMs)}'
                          : 'Not installed on device',
                      style: DuoTypography.bodyBold.copyWith(
                        fontSize: 14,
                        color: colors.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: DuoSpacing.s3),
          DuoProgressBar(
            value: share,
            color: accent,
            height: 12,
            showShimmer: videos > 0,
            semanticLabel: '${app.displayName} scroll share',
          ),
          const SizedBox(height: DuoSpacing.s4),
          DuoButton(
            label: app.installed ? 'Play Now' : 'Not Installed',
            variant: app.installed
                ? DuoButtonVariant.primary
                : DuoButtonVariant.disabled,
            size: DuoButtonSize.lg,
            expand: true,
            isCelebration: app.installed,
            particleVariant: DuoParticleVariant.flameBurst,
            icon: app.installed ? LucideIcons.play : LucideIcons.ban,
            semanticLabel: 'Open ${app.displayName}',
            onPressed: app.installed ? onLaunch : null,
          ),
        ],
      ),
    );
  }
}

class _ChallengerTile extends StatelessWidget {
  const _ChallengerTile({
    super.key,
    required this.rank,
    required this.app,
    required this.stat,
    required this.leaderVideos,
    required this.onLaunch,
  });

  final int rank;
  final InstalledAppInfo app;
  final AppBreakdownDto? stat;
  final int leaderVideos;
  final VoidCallback onLaunch;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final accent = _accentForApp(app.displayName, colors);
    final feedMs = stat?.feedMs.toInt() ?? 0;
    final videos = stat?.estimatedTransitions ?? 0;
    final gap = (leaderVideos - videos).clamp(0, leaderVideos);

    final subtitle = !app.installed
        ? 'Not installed'
        : (leaderVideos > 0 && gap > 0
            ? '$gap behind #1'
            : formatDurationMs(feedMs));

    return Opacity(
      opacity: app.installed ? 1.0 : 0.65,
      child: Container(
        padding: const EdgeInsets.all(DuoSpacing.s3),
        decoration: BoxDecoration(
          color: colors.surfaceRaised,
          borderRadius: DuoRadius.borderMd,
          border: Border.all(color: colors.surfaceBorder, width: 2),
          boxShadow: DuoElevation.content(colors),
        ),
        child: Row(
          children: [
            _RankPill(rank: rank),
            const SizedBox(width: DuoSpacing.s3),
            _AppEmblem(app: app, size: 44, accent: accent),
            const SizedBox(width: DuoSpacing.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    app.displayName,
                    overflow: TextOverflow.ellipsis,
                    style: DuoTypography.bodyBold.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$videos videos · $subtitle',
                    overflow: TextOverflow.ellipsis,
                    style: DuoTypography.body.copyWith(
                      fontSize: 12.5,
                      color: colors.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: DuoSpacing.s2),
            DuoButton(
              label: 'Open',
              size: DuoButtonSize.sm,
              variant: app.installed
                  ? DuoButtonVariant.info
                  : DuoButtonVariant.disabled,
              icon: LucideIcons.externalLink,
              semanticLabel: 'Open ${app.displayName}',
              onPressed: app.installed ? onLaunch : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// Medal pill for ranks #2 (silver) and #3 (copper), styled like the gold #1 chip.
class _RankPill extends StatelessWidget {
  const _RankPill({required this.rank});

  final int rank;

  @override
  Widget build(BuildContext context) {
    final isDark = context.duoColors.isDark;
    final isSilver = rank == 2;
    final base = isSilver ? DuoPalette.silver400 : DuoPalette.copper400;
    final bg = isDark
        ? base.withValues(alpha: 0.16)
        : (isSilver ? DuoPalette.silver50 : DuoPalette.copper50);
    final fg = isDark
        ? (isSilver ? DuoPalette.silver200Dark : DuoPalette.copper200Dark)
        : (isSilver ? DuoPalette.silver700 : DuoPalette.copper700);
    final border = isDark
        ? base.withValues(alpha: 0.45)
        : (isSilver ? DuoPalette.silver200 : DuoPalette.copper200);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: DuoRadius.borderPill,
        border: Border.all(color: border, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.medal, size: 12, color: fg),
          const SizedBox(width: 6),
          Text(
            '#$rank',
            style: DuoTypography.caption.copyWith(
              fontSize: 11.5,
              color: fg,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _AppEmblem extends StatelessWidget {
  const _AppEmblem({
    required this.app,
    required this.size,
    required this.accent,
  });

  final InstalledAppInfo app;
  final double size;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    if (app.iconBytes != null && app.iconBytes!.isNotEmpty) {
      return ClipRRect(
        borderRadius: DuoRadius.borderSm,
        child: Image.memory(
          app.iconBytes!,
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      );
    }

    final icon = switch (app.displayName) {
      'TikTok' => LucideIcons.music2,
      'Instagram' => LucideIcons.instagram,
      _ => LucideIcons.video,
    };

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.14),
        borderRadius: DuoRadius.borderSm,
        border: Border.all(
          color: accent.withValues(alpha: 0.4),
          width: 2,
        ),
      ),
      child: Icon(
        icon,
        size: size * 0.48,
        color: app.installed ? accent : colors.textSecondary,
      ),
    );
  }
}

Color _accentForApp(String displayName, DuoColors colors) {
  return switch (displayName) {
    'TikTok' => colors.brandPrimary,
    'Instagram' => colors.premium,
    _ => colors.info,
  };
}
