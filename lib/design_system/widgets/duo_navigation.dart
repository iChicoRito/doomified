import 'package:flutter/material.dart';

import '../tokens/duo_colors.dart';
import '../tokens/duo_motion.dart';
import '../tokens/duo_spacing.dart';
import '../tokens/duo_typography.dart';
import 'duo_particles.dart';

enum DuoTabsVariant { underline, pill }

/// Underline or pill tab bar with true sliding indicator (`380ms easeExpressive`).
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
    final expressive = DuoMotion.resolve(context, DuoMotion.expressive);
    final micro = DuoMotion.resolve(context, DuoMotion.micro);
    final count = tabs.isEmpty ? 1 : tabs.length;

    if (variant == DuoTabsVariant.pill) {
      return Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: colors.surfaceSunken,
          borderRadius: DuoRadius.borderPill,
          border: Border.all(color: colors.surfaceBorder, width: 2),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final itemW = constraints.maxWidth / count;
            return Stack(
              children: [
                AnimatedPositioned(
                  duration: expressive,
                  curve: DuoMotion.easeExpressive,
                  left: itemW * selectedIndex,
                  top: 0,
                  bottom: 0,
                  width: itemW,
                  child: Container(
                    decoration: BoxDecoration(
                      color: colors.isDark
                          ? colors.surfaceBorder
                          : colors.surfaceBase,
                      borderRadius: DuoRadius.borderPill,
                      boxShadow: DuoElevation.content(colors),
                    ),
                  ),
                ),
                Row(
                  children: List.generate(tabs.length, (index) {
                    final selected = index == selectedIndex;
                    return Expanded(
                      child: Semantics(
                        selected: selected,
                        button: true,
                        label: tabs[index],
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onChanged(index),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: DuoSpacing.minTouchTarget,
                            ),
                            child: Center(
                              child: AnimatedDefaultTextStyle(
                                duration: micro,
                                style: DuoTypography.caption.copyWith(
                                  color: selected
                                      ? colors.textPrimary
                                      : colors.textSecondary,
                                ),
                                child: Text(
                                  tabs[index].toUpperCase(),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            );
          },
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: colors.surfaceBorder, width: 2),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemW = constraints.maxWidth / count;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Row(
                children: List.generate(tabs.length, (index) {
                  final selected = index == selectedIndex;
                  return Expanded(
                    child: Semantics(
                      selected: selected,
                      button: true,
                      label: tabs[index],
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onChanged(index),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: DuoSpacing.minTouchTarget,
                          ),
                          child: Center(
                            child: AnimatedDefaultTextStyle(
                              duration: micro,
                              style: DuoTypography.caption.copyWith(
                                color: selected
                                    ? (colors.isDark
                                        ? colors.successText
                                        : colors.brandPrimaryDeep)
                                    : colors.textSecondary,
                              ),
                              child: Text(
                                tabs[index].toUpperCase(),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              AnimatedPositioned(
                duration: expressive,
                curve: DuoMotion.easeExpressive,
                left: itemW * selectedIndex,
                bottom: -2,
                width: itemW,
                height: 3,
                child: Container(
                  decoration: BoxDecoration(
                    color: colors.brandPrimary,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(3),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Day / Week / Month segmented control with sliding elevated indicator pill.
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
    final expressive = DuoMotion.resolve(context, DuoMotion.expressive);
    final micro = DuoMotion.resolve(context, DuoMotion.micro);
    final entries = segments.entries.toList();
    final selectedIndex =
        entries.indexWhere((e) => e.key == selected).clamp(0, entries.length - 1);

    return Container(
      padding: const EdgeInsets.all(DuoSpacing.s1),
      decoration: BoxDecoration(
        color: colors.surfaceSunken,
        borderRadius: DuoRadius.borderSm,
        border: Border.all(color: colors.surfaceBorder, width: 2),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final count = entries.isEmpty ? 1 : entries.length;
          const gap = 4.0;
          final totalGaps = gap * (count - 1);
          final segWidth = (constraints.maxWidth - totalGaps) / count;
          final indicatorLeft = selectedIndex * (segWidth + gap);

          return Stack(
            children: [
              AnimatedPositioned(
                duration: expressive,
                curve: DuoMotion.easeExpressive,
                left: indicatorLeft,
                top: 0,
                bottom: 0,
                width: segWidth,
                child: Container(
                  decoration: BoxDecoration(
                    color: colors.isDark
                        ? colors.surfaceBorder
                        : colors.surfaceRaised,
                    borderRadius: const BorderRadius.all(Radius.circular(8)),
                    boxShadow: DuoElevation.content(colors),
                  ),
                ),
              ),
              Row(
                children: List.generate(entries.length, (i) {
                  final entry = entries[i];
                  final isSelected = entry.key == selected;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: i == entries.length - 1 ? 0 : gap,
                      ),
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
                            child: Center(
                              child: AnimatedDefaultTextStyle(
                                duration: micro,
                                style: DuoTypography.caption.copyWith(
                                  color: isSelected
                                      ? colors.textPrimary
                                      : colors.textSecondary,
                                ),
                                child: Text(
                                  entry.value.toUpperCase(),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }
}

class DuoBottomNavItem {
  const DuoBottomNavItem({
    required this.label,
    required this.icon,
    this.isHighlighted = false,
  });

  final String label;
  final IconData icon;
  final bool isHighlighted;
}

/// Modern 3-button-ready bottom navigation bar with icons above labels,
/// pill active indicator, and an optional protruding circular 3D center button.
class DuoBottomNavBar extends StatelessWidget {
  const DuoBottomNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final List<DuoBottomNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        border: Border(
          top: BorderSide(color: colors.surfaceBorder, width: 2),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: colors.isDark ? 0.28 : 0.04),
            offset: const Offset(0, -4),
            blurRadius: 16,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: DuoSpacing.s3,
            vertical: DuoSpacing.s1,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(items.length, (i) {
              final item = items[i];
              final selected = i == currentIndex;
              return Expanded(
                child: _BottomNavButton(
                  item: item,
                  selected: selected,
                  onTap: () => onTap(i),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _BottomNavButton extends StatefulWidget {
  const _BottomNavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final DuoBottomNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_BottomNavButton> createState() => _BottomNavButtonState();
}

class _BottomNavButtonState extends State<_BottomNavButton> {
  bool _pressed = false;

  void _handleTap() {
    if (widget.item.isHighlighted && !DuoMotion.isDisabled(context)) {
      DuoParticles.spawnFromContext(
        context,
        variant: DuoParticleVariant.burst,
        palette: DuoParticlePalette.green,
        intensity: 0.75,
      );
    }
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final expressive = DuoMotion.resolve(context, DuoMotion.expressive);
    final micro = DuoMotion.resolve(context, DuoMotion.micro);
    final activeColor =
        colors.isDark ? colors.successText : colors.brandPrimaryDeep;

    if (widget.item.isHighlighted) {
      return Semantics(
        selected: widget.selected,
        button: true,
        label: widget.item.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          onTap: _handleTap,
          child: SizedBox(
            height: 60,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                Positioned(
                  top: -26,
                  child: AnimatedScale(
                    scale: widget.selected ? 1.06 : 1.0,
                    duration: expressive,
                    curve: DuoMotion.easeExpressive,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: AnimatedContainer(
                        duration: micro,
                        curve: DuoMotion.easeExpressive,
                        width: 64,
                        height: 64,
                        transform: Matrix4.translationValues(
                          0,
                          _pressed ? 4.0 : 0.0,
                          0,
                        ),
                        decoration: BoxDecoration(
                          color: colors.brandPrimary,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: colors.surfaceRaised,
                            width: 3,
                          ),
                          boxShadow: [
                            if (!_pressed)
                              BoxShadow(
                                color: colors.brandPrimaryDeep,
                                offset: const Offset(0, 4),
                                blurRadius: 0,
                              ),
                            if (widget.selected)
                              BoxShadow(
                                color:
                                    colors.brandPrimary.withValues(alpha: 0.32),
                                blurRadius: 14,
                                spreadRadius: 1,
                              ),
                          ],
                        ),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.only(left: 2),
                            child: Icon(
                              widget.item.icon,
                              size: 28,
                              color: colors.textOnBrand,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    widget.item.label,
                    overflow: TextOverflow.ellipsis,
                    style: DuoTypography.caption.copyWith(
                      fontSize: 11,
                      letterSpacing: 0.3,
                      fontWeight:
                          widget.selected ? FontWeight.w900 : FontWeight.w800,
                      color: activeColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Semantics(
      selected: widget.selected,
      button: true,
      label: widget.item.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: _handleTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: 56,
            minWidth: DuoSpacing.minTouchTarget,
          ),
          child: AnimatedScale(
            scale: _pressed ? 0.94 : 1.0,
            duration: micro,
            curve: DuoMotion.easeExpressive,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: expressive,
                  curve: DuoMotion.easeExpressive,
                  width: widget.selected ? 56 : 40,
                  height: 32,
                  decoration: BoxDecoration(
                    color: widget.selected
                        ? colors.brandPrimaryPale
                        : Colors.transparent,
                    borderRadius: DuoRadius.borderPill,
                  ),
                  child: Center(
                    child: AnimatedScale(
                      scale: widget.selected ? 1.12 : 1.0,
                      duration: expressive,
                      curve: DuoMotion.easeExpressive,
                      child: Icon(
                        widget.item.icon,
                        size: DuoIconSize.md,
                        color:
                            widget.selected ? activeColor : colors.textSecondary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedDefaultTextStyle(
                  duration: micro,
                  style: DuoTypography.caption.copyWith(
                    fontSize: 11,
                    letterSpacing: 0.3,
                    fontWeight:
                        widget.selected ? FontWeight.w900 : FontWeight.w700,
                    color:
                        widget.selected ? activeColor : colors.textSecondary,
                  ),
                  child: Text(
                    widget.item.label,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
