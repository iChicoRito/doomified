import 'package:doomscroll_bindings/bindings.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../design_system/design_system.dart';
import '../services/native_bridge.dart';
import 'formatters.dart';

class AppLauncherSection extends StatelessWidget {
  const AppLauncherSection({
    super.key,
    required this.apps,
    required this.perAppStats,
    required this.onLaunch,
  });

  final List<InstalledAppInfo> apps;
  final List<AppBreakdownDto> perAppStats;
  final Future<void> Function(InstalledAppInfo app) onLaunch;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Choose your poison',
          style: DuoTypography.h2.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: DuoSpacing.s3),
        ...apps.map((app) {
          final stat = perAppStats.cast<AppBreakdownDto?>().firstWhere(
                (s) => s?.packageName == app.packageName,
                orElse: () => null,
              );
          final feedMs = stat?.feedMs.toInt() ?? 0;
          final videos = stat?.estimatedTransitions ?? 0;

          return Padding(
            padding: const EdgeInsets.only(bottom: DuoSpacing.s3),
            child: DuoCard(
              variant:
                  app.installed ? DuoCardVariant.standard : DuoCardVariant.disabled,
              child: Row(
                children: [
                  _AppIconBox(app: app),
                  const SizedBox(width: DuoSpacing.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          app.displayName,
                          style: DuoTypography.bodyBold.copyWith(
                            color: app.installed
                                ? colors.textPrimary
                                : colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          app.installed
                              ? '${formatDurationMs(feedMs)} · $videos videos'
                              : 'Not installed on device',
                          style: DuoTypography.body.copyWith(
                            fontSize: 13,
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: DuoSpacing.s3),
                  DuoButton(
                    label: 'Open',
                    size: DuoButtonSize.sm,
                    variant: app.installed
                        ? DuoButtonVariant.primary
                        : DuoButtonVariant.disabled,
                    icon: LucideIcons.externalLink,
                    semanticLabel: 'Open ${app.displayName}',
                    onPressed: app.installed ? () => onLaunch(app) : null,
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _AppIconBox extends StatelessWidget {
  const _AppIconBox({required this.app});

  final InstalledAppInfo app;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    if (app.iconBytes != null && app.iconBytes!.isNotEmpty) {
      return ClipRRect(
        borderRadius: DuoRadius.borderSm,
        child: Image.memory(
          app.iconBytes!,
          width: 44,
          height: 44,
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
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: colors.surfaceSunken,
        borderRadius: DuoRadius.borderSm,
        border: Border.all(color: colors.surfaceBorder, width: 1.5),
      ),
      child: Icon(icon, size: DuoIconSize.lg, color: colors.textSecondary),
    );
  }
}
