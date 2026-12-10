import 'package:flutter/material.dart';

import '../tokens/duo_colors.dart';
import '../tokens/duo_motion.dart';
import '../tokens/duo_spacing.dart';
import '../tokens/duo_typography.dart';

enum DuoTabsVariant { underline, pill }

/// Underline or pill tab bar with >= 48dp touch targets.
class DuoTabs extends StatelessWidget {
  const DuoTabs({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onChanged,
    this.variant = DuoTabsVariant.underline,
  });

  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final DuoTabsVariant variant;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final duration = DuoMotion.resolve(context, DuoMotion.micro);

    return Row(
      children: List.generate(tabs.length, (index) {
        final selected = index == selectedIndex;
        final label = tabs[index];

        return Expanded(
          child: Semantics(
            selected: selected,
            button: true,
            label: label,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(index),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: DuoSpacing.minTouchTarget,
                ),
                child: AnimatedContainer(
                  duration: duration,
                  curve: DuoMotion.easeStandard,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: DuoSpacing.s3),
                  decoration: variant == DuoTabsVariant.underline
                      ? BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: selected
                                  ? colors.brandPrimary
                                  : colors.surfaceBorder,
                              width: selected ? 3 : 2,
                            ),
                          ),
                        )
                      : BoxDecoration(
                          color: selected
                              ? colors.brandPrimaryPale
                              : Colors.transparent,
                          borderRadius: DuoRadius.borderPill,
                        ),
                  child: Text(
                    label.toUpperCase(),
                    overflow: TextOverflow.ellipsis,
                    style: DuoTypography.caption.copyWith(
                      color: selected
                          ? (variant == DuoTabsVariant.pill
                              ? colors.successText
                              : colors.brandPrimaryDeep)
                          : colors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

/// Day / Week / Month segmented control with >= 48dp segment touch targets.
class DuoSegmentedControl<T> extends StatelessWidget {
  const DuoSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  final Map<T, String> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final duration = DuoMotion.resolve(context, DuoMotion.micro);

    return Container(
      padding: const EdgeInsets.all(DuoSpacing.s1),
      decoration: BoxDecoration(
        color: colors.surfaceSunken,
        borderRadius: DuoRadius.borderMd,
        border: Border.all(color: colors.surfaceBorder, width: 2),
      ),
      child: Row(
        children: segments.entries.map((entry) {
          final isSelected = entry.key == selected;
          return Expanded(
            child: Semantics(
              selected: isSelected,
              button: true,
              label: entry.value,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(entry.key),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: DuoSpacing.minTouchTarget,
                  ),
                  child: AnimatedContainer(
                    duration: duration,
                    curve: DuoMotion.easeStandard,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: DuoSpacing.s3,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colors.surfaceRaised
                          : Colors.transparent,
                      borderRadius: DuoRadius.borderSm,
                      border: isSelected
                          ? Border.all(color: colors.surfaceBorder, width: 1.5)
                          : null,
                      boxShadow:
                          isSelected ? DuoElevation.content(colors) : null,
                    ),
                    child: Text(
                      entry.value.toUpperCase(),
                      overflow: TextOverflow.ellipsis,
                      style: DuoTypography.caption.copyWith(
                        color: isSelected
                            ? colors.textPrimary
                            : colors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
