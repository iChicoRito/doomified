import 'package:flutter/material.dart';

/// 10-step primitive hue scales (50-900) and WCAG AA light/dark neutrals
/// matching `docs/source/doomscroll-design-system/css/styles.css`.
abstract final class DuoPalette {
  // Green (Feather brand)
  static const Color green50 = Color(0xFFF0FBDF);
  static const Color green100 = Color(0xFFDBF8C5);
  static const Color green200 = Color(0xFFB5EF8C);
  static const Color green300 = Color(0xFF89E219);
  static const Color green400 = Color(0xFF6DCC0A);
  static const Color green500 = Color(0xFF58CC02);
  static const Color green600 = Color(0xFF4CA701);
  static const Color green700 = Color(0xFF3D8A00);
  static const Color green800 = Color(0xFF2E6700);
  static const Color green900 = Color(0xFF1F4700);

  // Blue (Macaw)
  static const Color blue50 = Color(0xFFEAF6FE);
  static const Color blue100 = Color(0xFFDDF4FF);
  static const Color blue200 = Color(0xFFB3E5FC);
  static const Color blue300 = Color(0xFF7DD8FF);
  static const Color blue400 = Color(0xFF4FC3F7);
  static const Color blue500 = Color(0xFF1CB0F6);
  static const Color blue600 = Color(0xFF1899D6);
  static const Color blue700 = Color(0xFF1279B3);
  static const Color blue800 = Color(0xFF0E5F8C);
  static const Color blue900 = Color(0xFF0A4666);

  // Orange (Fox)
  static const Color orange50 = Color(0xFFFFF3E0);
  static const Color orange100 = Color(0xFFFFE0B2);
  static const Color orange200 = Color(0xFFFFCC80);
  static const Color orange300 = Color(0xFFFFB74D);
  static const Color orange400 = Color(0xFFFFA726);
  static const Color orange500 = Color(0xFFFF9600);
  static const Color orange600 = Color(0xFFCC7A00);
  static const Color orange700 = Color(0xFFA35A00);
  static const Color orange800 = Color(0xFF7A4300);
  static const Color orange900 = Color(0xFF522E00);

  // Red (Cardinal)
  static const Color red50 = Color(0xFFFFEBEB);
  static const Color red100 = Color(0xFFFFD6D6);
  static const Color red200 = Color(0xFFFFABAB);
  static const Color red300 = Color(0xFFFF8080);
  static const Color red400 = Color(0xFFFF6B6B);
  static const Color red500 = Color(0xFFFF4B4B);
  static const Color red600 = Color(0xFFEA2B2B);
  static const Color red700 = Color(0xFFB22B2B);
  static const Color red800 = Color(0xFF8F1F1F);
  static const Color red900 = Color(0xFF6B1515);

  // Purple (Beetle)
  static const Color purple50 = Color(0xFFF3E8FF);
  static const Color purple100 = Color(0xFFE8C5FF);
  static const Color purple200 = Color(0xFFD9A6FF);
  static const Color purple300 = Color(0xFFC587FF);
  static const Color purple400 = Color(0xFFB96FFF);
  static const Color purple500 = Color(0xFFCE82FF);
  static const Color purple600 = Color(0xFFA568CC);
  static const Color purple700 = Color(0xFF7A3D99);
  static const Color purple800 = Color(0xFF5A2E72);
  static const Color purple900 = Color(0xFF3D1F4C);

  // Yellow (Bee)
  static const Color yellow50 = Color(0xFFFFF8E0);
  static const Color yellow100 = Color(0xFFFFEFC2);
  static const Color yellow200 = Color(0xFFFFE082);
  static const Color yellow300 = Color(0xFFFFD54F);
  static const Color yellow400 = Color(0xFFFFCE20);
  static const Color yellow500 = Color(0xFFFFC800);
  static const Color yellow600 = Color(0xFFD9A800);
  static const Color yellow700 = Color(0xFFA87A00);
  static const Color yellow800 = Color(0xFF7A5C00);
  static const Color yellow900 = Color(0xFF4D3A00);

  // Medals (gold uses the yellow scale above)
  static const Color silver200 = Color(0xFFC9D1D9);
  static const Color silver50 = Color(0xFFF1F4F7);
  static const Color silver400 = Color(0xFF9AA5B1);
  static const Color silver700 = Color(0xFF4B5563);
  static const Color silver200Dark = Color(0xFFD5DCE3);
  static const Color copper200 = Color(0xFFE8B89A);
  static const Color copper50 = Color(0xFFFBEDE4);
  static const Color copper400 = Color(0xFFC77B4A);
  static const Color copper700 = Color(0xFF8A4A22);
  static const Color copper200Dark = Color(0xFFF0B48E);

  // Light neutrals (WCAG AA)
  static const Color white = Color(0xFFFFFFFF);
  static const Color snow = Color(0xFFF7F7F7);
  static const Color swan = Color(0xFFE5E5E5);
  static const Color hare = Color(0xFFAFAFAF);
  static const Color wolf = Color(0xFF6B6B6B);
  static const Color eel = Color(0xFF3C3C3C);
  static const Color eelSoft = Color(0xFF4B4B4B);
  static const Color borderStrongLight = Color(0xFFD4D4D4);

  // Dark neutrals (WCAG AA)
  static const Color darkBase = Color(0xFF131F24);
  static const Color darkSunken = Color(0xFF1A2A31);
  static const Color darkBorder = Color(0xFF37464F);
  static const Color darkHare = Color(0xFF52656D);
  static const Color darkWolf = Color(0xFF98B3C0);
  static const Color darkEel = Color(0xFFF1F7FB);
  static const Color darkEelSoft = Color(0xFFD1DDE4);
  static const Color darkBorderStrong = Color(0xFF4E606B);
  static const Color darkElevationLip = Color(0xFF2E3D47);

  // Dark pale semantic backgrounds
  static const Color darkGreenPale = Color(0xFF1B3520);
  static const Color darkBluePale = Color(0xFF0F2E3F);
  static const Color darkOrangePale = Color(0xFF3D2812);
  static const Color darkRedPale = Color(0xFF3D1F24);
  static const Color darkPurplePale = Color(0xFF2E2040);
  static const Color darkYellowPale = Color(0xFF3A3010);
}

/// Role-based semantic color tokens for Doomscroll Tracker.
@immutable
class DuoColors extends ThemeExtension<DuoColors> {
  const DuoColors({
    required this.brandPrimary,
    required this.brandPrimaryDeep,
    required this.brandPrimaryPale,
    required this.success,
    required this.successDeep,
    required this.successPale,
    required this.successText,
    required this.danger,
    required this.dangerDeep,
    required this.dangerPale,
    required this.dangerText,
    required this.warning,
    required this.warningDeep,
    required this.warningPale,
    required this.warningText,
    required this.info,
    required this.infoDeep,
    required this.infoPale,
    required this.infoText,
    required this.premium,
    required this.premiumDeep,
    required this.premiumPale,
    required this.premiumText,
    required this.surfaceBase,
    required this.surfaceRaised,
    required this.surfaceSunken,
    required this.surfaceOverlay,
    required this.surfaceBorder,
    required this.surfaceBorderStrong,
    required this.surfaceHover,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.textOnBrand,
    required this.textInverse,
    required this.elevationLip,
    required this.isDark,
  });

  final Color brandPrimary;
  final Color brandPrimaryDeep;
  final Color brandPrimaryPale;

  final Color success;
  final Color successDeep;
  final Color successPale;
  final Color successText;

  final Color danger;
  final Color dangerDeep;
  final Color dangerPale;
  final Color dangerText;

  final Color warning;
  final Color warningDeep;
  final Color warningPale;
  final Color warningText;

  final Color info;
  final Color infoDeep;
  final Color infoPale;
  final Color infoText;

  final Color premium;
  final Color premiumDeep;
  final Color premiumPale;
  final Color premiumText;

  final Color surfaceBase;
  final Color surfaceRaised;
  final Color surfaceSunken;
  final Color surfaceOverlay;
  final Color surfaceBorder;
  final Color surfaceBorderStrong;
  final Color surfaceHover;

  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color textOnBrand;
  final Color textInverse;

  final Color elevationLip;
  final bool isDark;

  static const DuoColors light = DuoColors(
    brandPrimary: DuoPalette.green500,
    brandPrimaryDeep: DuoPalette.green600,
    brandPrimaryPale: DuoPalette.green100,
    success: DuoPalette.green500,
    successDeep: DuoPalette.green600,
    successPale: DuoPalette.green100,
    successText: DuoPalette.green800,
    danger: DuoPalette.red500,
    dangerDeep: DuoPalette.red600,
    dangerPale: DuoPalette.red50,
    dangerText: DuoPalette.red700,
    warning: DuoPalette.yellow500,
    warningDeep: DuoPalette.yellow600,
    warningPale: DuoPalette.yellow50,
    warningText: DuoPalette.yellow800,
    info: DuoPalette.blue500,
    infoDeep: DuoPalette.blue600,
    infoPale: DuoPalette.blue100,
    infoText: DuoPalette.blue800,
    premium: DuoPalette.purple500,
    premiumDeep: DuoPalette.purple600,
    premiumPale: DuoPalette.purple50,
    premiumText: DuoPalette.purple800,
    surfaceBase: DuoPalette.white,
    surfaceRaised: DuoPalette.white,
    surfaceSunken: DuoPalette.snow,
    surfaceOverlay: DuoPalette.white,
    surfaceBorder: DuoPalette.swan,
    surfaceBorderStrong: DuoPalette.borderStrongLight,
    surfaceHover: DuoPalette.snow,
    textPrimary: DuoPalette.eel,
    textSecondary: DuoPalette.wolf,
    textTertiary: DuoPalette.hare,
    textOnBrand: DuoPalette.white,
    textInverse: DuoPalette.white,
    elevationLip: DuoPalette.swan,
    isDark: false,
  );

  static const DuoColors dark = DuoColors(
    brandPrimary: DuoPalette.green500,
    brandPrimaryDeep: DuoPalette.green600,
    brandPrimaryPale: DuoPalette.darkGreenPale,
    success: DuoPalette.green500,
    successDeep: DuoPalette.green600,
    successPale: DuoPalette.darkGreenPale,
    successText: DuoPalette.green300,
    danger: DuoPalette.red500,
    dangerDeep: DuoPalette.red600,
    dangerPale: DuoPalette.darkRedPale,
    dangerText: DuoPalette.red400,
    warning: DuoPalette.yellow500,
    warningDeep: DuoPalette.yellow600,
    warningPale: DuoPalette.darkYellowPale,
    warningText: DuoPalette.yellow300,
    info: DuoPalette.blue500,
    infoDeep: DuoPalette.blue600,
    infoPale: DuoPalette.darkBluePale,
    infoText: DuoPalette.blue400,
    premium: DuoPalette.purple500,
    premiumDeep: DuoPalette.purple600,
    premiumPale: DuoPalette.darkPurplePale,
    premiumText: DuoPalette.purple200,
    surfaceBase: DuoPalette.darkBase,
    surfaceRaised: DuoPalette.darkBase,
    surfaceSunken: DuoPalette.darkSunken,
    surfaceOverlay: DuoPalette.darkBase,
    surfaceBorder: DuoPalette.darkBorder,
    surfaceBorderStrong: DuoPalette.darkBorderStrong,
    surfaceHover: DuoPalette.darkSunken,
    textPrimary: DuoPalette.darkEel,
    textSecondary: DuoPalette.darkWolf,
    textTertiary: DuoPalette.darkHare,
    textOnBrand: DuoPalette.white,
    textInverse: DuoPalette.darkBase,
    elevationLip: DuoPalette.darkElevationLip,
    isDark: true,
  );

  @override
  DuoColors copyWith({
    Color? brandPrimary,
    Color? brandPrimaryDeep,
    Color? brandPrimaryPale,
    Color? success,
    Color? successDeep,
    Color? successPale,
    Color? successText,
    Color? danger,
    Color? dangerDeep,
    Color? dangerPale,
    Color? dangerText,
    Color? warning,
    Color? warningDeep,
    Color? warningPale,
    Color? warningText,
    Color? info,
    Color? infoDeep,
    Color? infoPale,
    Color? infoText,
    Color? premium,
    Color? premiumDeep,
    Color? premiumPale,
    Color? premiumText,
    Color? surfaceBase,
    Color? surfaceRaised,
    Color? surfaceSunken,
    Color? surfaceOverlay,
    Color? surfaceBorder,
    Color? surfaceBorderStrong,
    Color? surfaceHover,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? textOnBrand,
    Color? textInverse,
    Color? elevationLip,
    bool? isDark,
  }) {
    return DuoColors(
      brandPrimary: brandPrimary ?? this.brandPrimary,
      brandPrimaryDeep: brandPrimaryDeep ?? this.brandPrimaryDeep,
      brandPrimaryPale: brandPrimaryPale ?? this.brandPrimaryPale,
      success: success ?? this.success,
      successDeep: successDeep ?? this.successDeep,
      successPale: successPale ?? this.successPale,
      successText: successText ?? this.successText,
      danger: danger ?? this.danger,
      dangerDeep: dangerDeep ?? this.dangerDeep,
      dangerPale: dangerPale ?? this.dangerPale,
      dangerText: dangerText ?? this.dangerText,
      warning: warning ?? this.warning,
      warningDeep: warningDeep ?? this.warningDeep,
      warningPale: warningPale ?? this.warningPale,
      warningText: warningText ?? this.warningText,
      info: info ?? this.info,
      infoDeep: infoDeep ?? this.infoDeep,
      infoPale: infoPale ?? this.infoPale,
      infoText: infoText ?? this.infoText,
      premium: premium ?? this.premium,
      premiumDeep: premiumDeep ?? this.premiumDeep,
      premiumPale: premiumPale ?? this.premiumPale,
      premiumText: premiumText ?? this.premiumText,
      surfaceBase: surfaceBase ?? this.surfaceBase,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      surfaceSunken: surfaceSunken ?? this.surfaceSunken,
      surfaceOverlay: surfaceOverlay ?? this.surfaceOverlay,
      surfaceBorder: surfaceBorder ?? this.surfaceBorder,
      surfaceBorderStrong: surfaceBorderStrong ?? this.surfaceBorderStrong,
      surfaceHover: surfaceHover ?? this.surfaceHover,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      textOnBrand: textOnBrand ?? this.textOnBrand,
      textInverse: textInverse ?? this.textInverse,
      elevationLip: elevationLip ?? this.elevationLip,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  DuoColors lerp(ThemeExtension<DuoColors>? other, double t) {
    if (other is! DuoColors) return this;
    return DuoColors(
      brandPrimary: Color.lerp(brandPrimary, other.brandPrimary, t)!,
      brandPrimaryDeep: Color.lerp(brandPrimaryDeep, other.brandPrimaryDeep, t)!,
      brandPrimaryPale: Color.lerp(brandPrimaryPale, other.brandPrimaryPale, t)!,
      success: Color.lerp(success, other.success, t)!,
      successDeep: Color.lerp(successDeep, other.successDeep, t)!,
      successPale: Color.lerp(successPale, other.successPale, t)!,
      successText: Color.lerp(successText, other.successText, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerDeep: Color.lerp(dangerDeep, other.dangerDeep, t)!,
      dangerPale: Color.lerp(dangerPale, other.dangerPale, t)!,
      dangerText: Color.lerp(dangerText, other.dangerText, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningDeep: Color.lerp(warningDeep, other.warningDeep, t)!,
      warningPale: Color.lerp(warningPale, other.warningPale, t)!,
      warningText: Color.lerp(warningText, other.warningText, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoDeep: Color.lerp(infoDeep, other.infoDeep, t)!,
      infoPale: Color.lerp(infoPale, other.infoPale, t)!,
      infoText: Color.lerp(infoText, other.infoText, t)!,
      premium: Color.lerp(premium, other.premium, t)!,
      premiumDeep: Color.lerp(premiumDeep, other.premiumDeep, t)!,
      premiumPale: Color.lerp(premiumPale, other.premiumPale, t)!,
      premiumText: Color.lerp(premiumText, other.premiumText, t)!,
      surfaceBase: Color.lerp(surfaceBase, other.surfaceBase, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
      surfaceSunken: Color.lerp(surfaceSunken, other.surfaceSunken, t)!,
      surfaceOverlay: Color.lerp(surfaceOverlay, other.surfaceOverlay, t)!,
      surfaceBorder: Color.lerp(surfaceBorder, other.surfaceBorder, t)!,
      surfaceBorderStrong:
          Color.lerp(surfaceBorderStrong, other.surfaceBorderStrong, t)!,
      surfaceHover: Color.lerp(surfaceHover, other.surfaceHover, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      textOnBrand: Color.lerp(textOnBrand, other.textOnBrand, t)!,
      textInverse: Color.lerp(textInverse, other.textInverse, t)!,
      elevationLip: Color.lerp(elevationLip, other.elevationLip, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

extension DuoColorsContext on BuildContext {
  DuoColors get duoColors {
    final theme = Theme.of(this);
    return theme.extension<DuoColors>() ??
        (theme.brightness == Brightness.dark ? DuoColors.dark : DuoColors.light);
  }
}
