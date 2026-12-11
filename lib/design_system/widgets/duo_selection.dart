import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../tokens/duo_colors.dart';
import '../tokens/duo_motion.dart';
import '../tokens/duo_spacing.dart';
import '../tokens/duo_typography.dart';
import 'duo_particles.dart';

/// Pill switch (54x32) turning `brandPrimary` when on, widening knob on press,
/// and spawning sakuga cel-shaded smoke particles on toggle.
class DuoToggle extends StatefulWidget {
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
  State<DuoToggle> createState() => _DuoToggleState();
}

class _DuoToggleState extends State<DuoToggle>
    with SingleTickerProviderStateMixin {
  final GlobalKey _switchKey = GlobalKey();
  late final AnimationController _bounceController;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void dispose() {
    _bounceController.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (!widget.enabled || widget.onChanged == null) return;
    final wasOn = widget.value;
    if (!DuoMotion.isDisabled(context)) {
      _bounceController.forward(from: 0);
      final switchContext = _switchKey.currentContext;
      if (switchContext != null) {
        final box = switchContext.findRenderObject() as RenderBox?;
        if (box != null && box.hasSize) {
          final knobX = wasOn ? box.size.width - 16.0 : 16.0;
          final centerY = box.size.height / 2;
          DuoParticles.spawnFromContext(
            switchContext,
            variant: DuoParticleVariant.celSmoke,
            colors: wasOn
                ? const [Color(0xFFE5E5E5)]
                : const [Color(0xFF89E219)],
            celStrokeColor:
                wasOn ? const Color(0xFF777777) : const Color(0xFF58A700),
            localOffset: Offset(knobX, centerY),
          );
        }
      }
    }
    widget.onChanged!(!wasOn);
  }

  (double, double, double) _resolveBounce(double t) {
    if (t == 0 || t == 1) return (1.0, 1.0, 1.0);
    // Knob squash & stretch + track pop
    if (t < 0.30) {
      final k = t / 0.30;
      return (1.0 + 0.28 * k, 1.0 - 0.20 * k, 1.0 + 0.06 * k);
    }
    if (t < 0.65) {
      final k = (t - 0.30) / 0.35;
      return (1.28 - 0.40 * k, 0.80 + 0.34 * k, 1.06 - 0.08 * k);
    }
    if (t < 0.85) {
      final k = (t - 0.65) / 0.20;
      return (0.88 + 0.18 * k, 1.14 - 0.18 * k, 0.98 + 0.03 * k);
    }
    final k = (t - 0.85) / 0.15;
    return (1.06 - 0.06 * k, 0.96 + 0.04 * k, 1.01 - 0.01 * k);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final active = widget.enabled && widget.onChanged != null;
    final duration = DuoMotion.resolve(context, DuoMotion.standard);
    final micro = DuoMotion.resolve(context, DuoMotion.micro);

    final trackColor = !active
        ? colors.surfaceBorder
        : (widget.value ? colors.brandPrimary : colors.surfaceBorderStrong);

    final knobWidth = (_pressed && active) ? 32.0 : 26.0;

    final switchControl = AnimatedBuilder(
      animation: _bounceController,
      builder: (context, _) {
        final (kx, ky, trackScale) = DuoMotion.isDisabled(context)
            ? (1.0, 1.0, 1.0)
            : _resolveBounce(_bounceController.value);
        return Transform.scale(
          scale: trackScale,
          child: AnimatedContainer(
            key: _switchKey,
            duration: duration,
            curve: DuoMotion.easeMicro,
            width: 54,
            height: 32,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: trackColor,
              borderRadius: DuoRadius.borderPill,
            ),
            child: AnimatedAlign(
              duration: duration,
              curve: DuoMotion.easeExpressive,
              alignment:
                  widget.value ? Alignment.centerRight : Alignment.centerLeft,
              child: Transform.scale(
                scaleX: kx,
                scaleY: ky,
                child: AnimatedContainer(
                  duration: micro,
                  curve: DuoMotion.easeStandard,
                  width: knobWidth,
                  height: 26,
                  decoration: BoxDecoration(
                    color: colors.surfaceRaised,
                    borderRadius: DuoRadius.borderPill,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        offset: const Offset(0, 2),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    return Semantics(
      toggled: widget.value,
      enabled: active,
      label: widget.semanticLabel ?? widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: active ? (_) => setState(() => _pressed = true) : null,
        onTapUp: active ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: active ? () => setState(() => _pressed = false) : null,
        onTap: active ? _handleTap : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: DuoSpacing.minTouchTarget,
            minWidth: DuoSpacing.minTouchTarget,
          ),
          child: widget.label == null
              ? Center(widthFactor: 1.0, child: switchControl)
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        widget.label!,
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

/// Rounded square checkbox with `checkPop` overshoot animation.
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
    final micro = DuoMotion.resolve(context, DuoMotion.micro);
    final standard = DuoMotion.resolve(context, DuoMotion.standard);

    final boxColor = !active
        ? (isFilled ? colors.surfaceBorder : colors.surfaceSunken)
        : (isFilled ? colors.brandPrimary : colors.surfaceBase);
    final borderColor = !active
        ? colors.surfaceBorder
        : (isFilled ? colors.brandPrimaryDeep : colors.surfaceBorderStrong);

    final box = AnimatedContainer(
      duration: micro,
      curve: DuoMotion.easeStandard,
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: boxColor,
        borderRadius: const BorderRadius.all(Radius.circular(6)),
        border: Border.all(color: borderColor, width: 2),
      ),
      child: Center(
        child: AnimatedScale(
          scale: isFilled ? 1.0 : 0.0,
          duration: standard,
          curve: DuoMotion.easeExpressive,
          child: value == true
              ? Icon(LucideIcons.check, size: 16, color: colors.textOnBrand)
              : (value == null
                  ? Icon(LucideIcons.minus, size: 16, color: colors.textOnBrand)
                  : const SizedBox.shrink()),
        ),
      ),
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

/// Circular radio control with `radioPop` overshoot animation.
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
    final micro = DuoMotion.resolve(context, DuoMotion.micro);
    final standard = DuoMotion.resolve(context, DuoMotion.standard);

    final ringColor = !active
        ? colors.surfaceBorder
        : (selected ? colors.brandPrimary : colors.surfaceBorderStrong);

    final circle = AnimatedContainer(
      duration: micro,
      curve: DuoMotion.easeStandard,
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colors.surfaceBase,
        border: Border.all(
          color: ringColor,
          width: selected ? 3.0 : 2.0,
        ),
      ),
      child: Center(
        child: AnimatedScale(
          scale: selected ? 1.0 : 0.0,
          duration: standard,
          curve: DuoMotion.easeExpressive,
          child: Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? colors.brandPrimary : colors.textTertiary,
            ),
          ),
        ),
      ),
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
