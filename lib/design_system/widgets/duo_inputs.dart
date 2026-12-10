import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tokens/duo_colors.dart';
import '../tokens/duo_motion.dart';
import '../tokens/duo_spacing.dart';
import '../tokens/duo_typography.dart';

/// Text input with uppercase label, helper/error state with shake feedback,
/// blue focus border, and optional leading icon.
class DuoTextField extends StatefulWidget {
  const DuoTextField({
    super.key,
    required this.label,
    this.controller,
    this.hintText,
    this.helperText,
    this.errorText,
    this.leadingIcon,
    this.enabled = true,
    this.obscureText = false,
    this.keyboardType,
    this.onChanged,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController? controller;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final IconData? leadingIcon;
  final bool enabled;
  final bool obscureText;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<DuoTextField> createState() => _DuoTextFieldState();
}

class _DuoTextFieldState extends State<DuoTextField>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shakeController;
  final FocusNode _focusNode = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: DuoMotion.expressive,
    );
    _focusNode.addListener(() {
      if (mounted) {
        setState(() => _focused = _focusNode.hasFocus);
      }
    });
  }

  @override
  void didUpdateWidget(covariant DuoTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    final hasNewError = widget.errorText != null &&
        widget.errorText!.isNotEmpty &&
        widget.errorText != oldWidget.errorText;
    if (hasNewError && !DuoMotion.isDisabled(context)) {
      _shakeController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _shakeController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    final borderColor = hasError
        ? colors.danger
        : (_focused ? colors.info : colors.surfaceBorder);

    return AnimatedBuilder(
      animation: _shakeController,
      builder: (context, child) {
        final t = _shakeController.value;
        final dx = t == 0 ? 0.0 : math.sin(t * math.pi * 4) * (1 - t) * 8;
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.label.toUpperCase(),
            style: DuoTypography.caption.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: DuoSpacing.s2),
          Container(
            constraints: const BoxConstraints(
              minHeight: DuoSpacing.minTouchTarget,
            ),
            decoration: BoxDecoration(
              color: widget.enabled ? colors.surfaceBase : colors.surfaceSunken,
              borderRadius: DuoRadius.borderSm,
              border: Border.all(color: borderColor, width: 2),
            ),
            child: Row(
              children: [
                if (widget.leadingIcon != null) ...[
                  const SizedBox(width: DuoSpacing.s3),
                  Icon(
                    widget.leadingIcon,
                    size: DuoIconSize.md,
                    color: hasError
                        ? colors.danger
                        : (_focused ? colors.info : colors.textSecondary),
                  ),
                ],
                Expanded(
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _focusNode,
                    enabled: widget.enabled,
                    obscureText: widget.obscureText,
                    keyboardType: widget.keyboardType,
                    onChanged: widget.onChanged,
                    onSubmitted: widget.onSubmitted,
                    style: DuoTypography.body.copyWith(color: colors.textPrimary),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: DuoSpacing.s3,
                        vertical: DuoSpacing.s3,
                      ),
                      hintText: widget.hintText,
                      hintStyle: DuoTypography.body.copyWith(
                        color: colors.textTertiary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (hasError) ...[
            const SizedBox(height: DuoSpacing.s1),
            Text(
              widget.errorText!,
              style: DuoTypography.body.copyWith(
                fontSize: 13,
                color: colors.dangerText,
              ),
            ),
          ] else if (widget.helperText != null) ...[
            const SizedBox(height: DuoSpacing.s1),
            Text(
              widget.helperText!,
              style: DuoTypography.body.copyWith(
                fontSize: 13,
                color: colors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Pill slider track with ringed blob thumb and formatted value readout.
class DuoSlider extends StatelessWidget {
  const DuoSlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.divisions,
    this.label,
    this.valueFormatter,
    this.enabled = true,
  });

  final double value;
  final double min;
  final double max;
  final ValueChanged<double>? onChanged;
  final int? divisions;
  final String? label;
  final String Function(double)? valueFormatter;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final active = enabled && onChanged != null;
    final formatted = valueFormatter != null
        ? valueFormatter!(value)
        : value.round().toString();

    return Semantics(
      slider: true,
      enabled: active,
      label: label,
      value: formatted,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (label != null) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  label!.toUpperCase(),
                  style: DuoTypography.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                Text(
                  formatted,
                  style: DuoTypography.bodyBold.copyWith(
                    color: active ? colors.brandPrimaryDeep : colors.textTertiary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: DuoSpacing.s1),
          ],
          SizedBox(
            height: DuoSpacing.minTouchTarget,
            child: SliderTheme(
              data: SliderThemeData(
                trackHeight: 10,
                activeTrackColor:
                    active ? colors.brandPrimary : colors.surfaceBorder,
                inactiveTrackColor: colors.surfaceBorder,
                thumbColor: colors.surfaceRaised,
                overlayColor: colors.brandPrimary.withValues(alpha: 0.16),
                thumbShape: _DuoRingThumbShape(
                  ringColor:
                      active ? colors.brandPrimary : colors.textTertiary,
                  fillColor: colors.surfaceRaised,
                ),
                trackShape: const RoundedRectSliderTrackShape(),
              ),
              child: Slider(
                value: value.clamp(min, max),
                min: min,
                max: max,
                divisions: divisions,
                onChanged: active ? onChanged : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DuoRingThumbShape extends SliderComponentShape {
  const _DuoRingThumbShape({
    required this.ringColor,
    required this.fillColor,
  });

  final Color ringColor;
  final Color fillColor;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(24, 24);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    final fillPaint = Paint()..color = fillColor;
    final ringPaint = Paint()
      ..color = ringColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;

    canvas.drawCircle(center, 11, fillPaint);
    canvas.drawCircle(center, 10, ringPaint);
  }
}
