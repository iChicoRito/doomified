import 'package:doomscroll_bindings/bindings.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../design_system/design_system.dart';

class RealityCheckCard extends StatelessWidget {
  const RealityCheckCard({
    super.key,
    required this.items,
  });

  final List<RealityCheckDto> items;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Reality Check',
          style: DuoTypography.h2.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: DuoSpacing.s3),
        DuoCard(
          child: items.isEmpty
              ? Text(
                  'Comparisons appear once feed time is recorded.',
                  style: DuoTypography.body.copyWith(
                    color: colors.textSecondary,
                  ),
                )
              : Column(
                  children: List.generate(items.length, (idx) {
                    final item = items[idx];
                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: idx == items.length - 1 ? 0 : DuoSpacing.s3,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: colors.warningPale,
                              borderRadius: DuoRadius.borderSm,
                            ),
                            child: Icon(
                              LucideIcons.sparkles,
                              size: DuoIconSize.sm,
                              color: colors.warningDeep,
                            ),
                          ),
                          const SizedBox(width: DuoSpacing.s3),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.title,
                                        style: DuoTypography.bodyBold.copyWith(
                                          color: colors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    DuoChip(
                                      label: item.metricLabel,
                                      variant: DuoChipVariant.warning,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.description,
                                  style: DuoTypography.body.copyWith(
                                    fontSize: 13,
                                    color: colors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
        ),
      ],
    );
  }
}
