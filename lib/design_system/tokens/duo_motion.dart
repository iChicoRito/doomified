import 'package:flutter/material.dart';

/// 4-tier motion durations & curves with `MediaQuery.disableAnimations` support.
abstract final class DuoMotion {
  static const Duration micro = Duration(milliseconds: 120);
  static const Duration standard = Duration(milliseconds: 220);
  static const Duration expressive = Duration(milliseconds: 380);
  static const Duration celebration = Duration(milliseconds: 700);

  static const Curve easeMicro = Cubic(0.4, 0.0, 0.2, 1.0);
  static const Curve easeStandard = Cubic(0.16, 1.0, 0.3, 1.0);
  static const Curve easeExpressive = Cubic(0.34, 1.56, 0.64, 1.0);
  static const Curve easeCelebration = Cubic(0.68, -0.55, 0.27, 1.55);

  /// Returns `Duration.zero` when reduced motion / `disableAnimations` is active.
  static Duration resolve(BuildContext context, Duration duration) {
    return MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
  }

  static bool isDisabled(BuildContext context) {
    return MediaQuery.disableAnimationsOf(context);
  }
}
