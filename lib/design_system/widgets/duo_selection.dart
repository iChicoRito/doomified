import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../tokens/duo_colors.dart';
import '../tokens/duo_motion.dart';
import '../tokens/duo_spacing.dart';
import '../tokens/duo_typography.dart';

/// Pill switch turning `brandPrimary` when on, with >= 48dp touch target.
class DuoToggle extends StatelessWidget {
  const DuoToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.semanticLabel,
    this.enabled = true,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? label;
  final String? semanticLabel;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final active = enabled && onChanged != null;
    final duration = DuoMotion.resolve(context, DuoMotion.standard);

    final trackColor = !active
        ? colors.surfaceBorder
        : (value ? colors.brandPrimary : colors.surfaceBorderStrong);

    final switchControl = AnimatedContainer(
      duration: duration,
      curve: DuoMotion.easeStandard,
      width: 52,
      height: 30,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: DuoRadius.borderPill,
      ),
      child: AnimatedAlign(
        duration: duration,
        curve: DuoMotion.easeExpressive,
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: colors.surfaceRaised,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                offset: const Offset(0, 2),
                blurRadius: 2,
              ),
            ],
          ),
        ),
      ),
    );

    return Semantics(
      toggled: value,
      enabled: active,
      label: semanticLabel ?? label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: active ? () => onChanged!(!value) : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: DuoSpacing.minTouchTarget,
            minWidth: DuoSpacing.minTouchTarget,
          ),
          child: label == null
              ? Center(widthFactor: 1.0, child: switchControl)
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        label!,
                        style: DuoTypography.bodyBold.copyWith(
                          color: active
                              ? colors.textPrimary
                              : colors.textTertiary,
                        ),
                      ),
                    ),
                    const SizedBox(width: DuoSpacing.s3),
                    switchControl,
                  ],
                ),
        ),
      ),
    );
  }
}

/// Rounded square checkbox supporting checked, unchecked, indeterminate, and disabled states.
class DuoCheckbox extends StatelessWidget {
  const DuoCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.tristate = false,
    this.label,
    this.semanticLabel,
    this.enabled = true,
  });

  final bool? value;
  final ValueChanged<bool?>? onChanged;
  final bool tristate;
  final String? label;
  final String? semanticLabel;
  final bool enabled;

  void _handleTap() {
    if (!enabled || onChanged == null) return;
    if (tristate) {
      if (value == false) {
        onChanged!(true);
      } else if (value == true) {
        onChanged!(null);
      } else {
        onChanged!(false);
      }
    } else {
      onChanged!(!(value ?? false));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final active = enabled && onChanged != null;
    final isFilled = value == true || value == null;
    final duration = DuoMotion.resolve(context, DuoMotion.micro);

    final boxColor = !active
        ? (isFilled ? colors.surfaceBorder : colors.surfaceSunken)
        : (isFilled ? colors.brandPrimary : colors.surfaceBase);
    final borderColor = !active
        ? colors.surfaceBorder
        : (isFilled ? colors.brandPrimaryDeep : colors.surfaceBorderStrong);

    final box = AnimatedContainer(
      duration: duration,
      curve: DuoMotion.easeStandard,
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: boxColor,
        borderRadius: const BorderRadius.all(Radius.circular(7)),
        border: Border.all(color: borderColor, width: 2),
      ),
      child: value == true
          ? Icon(LucideIcons.check, size: 16, color: colors.textOnBrand)
          : (value == null
              ? Icon(LucideIcons.minus, size: 16, color: colors.textOnBrand)
              : null),
    );

    return Semantics(
      checked: value == true,
      mixed: value == null,
      enabled: active,
      label: semanticLabel ?? label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: active ? _handleTap : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: DuoSpacing.minTouchTarget,
            minWidth: DuoSpacing.minTouchTarget,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: DuoSpacing.minTouchTarget,
                height: DuoSpacing.minTouchTarget,
                child: Center(child: box),
              ),
              if (label != null) ...[
                const SizedBox(width: DuoSpacing.s1),
                Flexible(
                  child: Text(
                    label!,
                    style: DuoTypography.body.copyWith(
                      color: active ? colors.textPrimary : colors.textTertiary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Circular radio control with >= 48dp touch target.
class DuoRadio<T> extends StatelessWidget {
  const DuoRadio({
    super.key,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    this.label,
    this.semanticLabel,
    this.enabled = true,
  });

  final T value;
  final T? groupValue;
  final ValueChanged<T>? onChanged;
  final String? label;
  final String? semanticLabel;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final selected = value == groupValue;
    final active = enabled && onChanged != null;
    final duration = DuoMotion.resolve(context, DuoMotion.micro);

    final ringColor = !active
        ? colors.surfaceBorder
        : (selected ? colors.brandPrimary : colors.surfaceBorderStrong);

    final circle = AnimatedContainer(
      duration: duration,
      curve: DuoMotion.easeStandard,
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colors.surfaceBase,
        border: Border.all(color: ringColor, width: 2.5),
      ),
      child: selected
          ? Center(
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active ? colors.brandPrimary : colors.textTertiary,
                ),
              ),
            )
          : null,
    );

    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: selected,
      enabled: active,
      label: semanticLabel ?? label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: active ? () => onChanged!(value) : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: DuoSpacing.minTouchTarget,
            minWidth: DuoSpacing.minTouchTarget,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: DuoSpacing.minTouchTarget,
                height: DuoSpacing.minTouchTarget,
                child: Center(child: circle),
              ),
              if (label != null) ...[
                const SizedBox(width: DuoSpacing.s1),
                Flexible(
                  child: Text(
                    label!,
                    style: DuoTypography.body.copyWith(
                      color: active ? colors.textPrimary : colors.textTertiary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
