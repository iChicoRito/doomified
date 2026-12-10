# Execution Plan: Commit Phase 3 & Implement Phase 4 Design System

Follow `CLAUDE.md`, `.claude/rules/`, and `implement-phase`.

## Step 1: Commit Phase 3 Changes (Phase 3 files ONLY)
Stage ONLY these Phase 3 paths (do NOT stage `docs/source/doomscroll-design-system*` or `docs/implementation-plan/doomscroll-tracker/phase-4.md`):
- `android/app/src/main/kotlin/com/doomscroll/tracker/bridge/RustEventDispatcher.kt`
- `bindings/kotlin/uniffi/doomscroll_core/doomscroll_core.kt`
- `bindings/lib/api.dart`
- `bindings/lib/frb_generated.dart`
- `bindings/lib/frb_generated.io.dart`
- `bindings/lib/frb_generated.web.dart`
- `docs/database/schema.md`
- `docs/implementation-plan/doomscroll-tracker/phase-3.md`
- `.agents/plan/2026-12-10-phase-3-persistence-analytics-backup.md`
- `rust/src/analytics.rs`
- `rust/src/api.rs`
- `rust/src/bridge_kotlin.rs`
- `rust/src/database/`
- `rust/src/engine.rs`
- `rust/src/frb_generated.rs`
- `rust/src/lib.rs`
- `rust/src/reality_check.rs`
- `rust/src/sessions.rs`
- `rust/tests/database_tests.rs`
- `test/rust_bridge_test.dart`

Commit with the exact approved message (no Co-Authored-By or AI author lines):
```powershell
git commit -m "feat(rust): implement phase 3 SQLite persistence, analytics, and backup"
```
Verify `git log -1 --stat` shows only Phase 3 files.

## Step 2: Phase 4 Pre-Code Setup
1. Save the approved plan verbatim to `.agents/plan/2026-12-10-phase-4-design-system.md`.
2. Update `docs/implementation-plan/doomscroll-tracker/phase-4.md`: set `**Status:** 🟡 In Progress` and add a dated status note (`2026-12-10`).

## Step 3: Tokens & Themes (`lib/design_system/tokens/` & `lib/design_system/duo_theme.dart`)
1. `lib/design_system/tokens/duo_colors.dart`:
   - `DuoPalette` with exact 10-step hue scales (`50..900`) from `docs/source/doomscroll-design-system/css/styles.css`:
     - Green: `50:#F0FBDF, 100:#DBF8C5, 200:#B5EF8C, 300:#89E219, 400:#6DCC0A, 500:#58CC02, 600:#4CA701, 700:#3D8A00, 800:#2E6700, 900:#1F4700`
     - Blue: `50:#EAF6FE, 100:#DDF4FF, 200:#B3E5FC, 300:#7DD8FF, 400:#4FC3F7, 500:#1CB0F6, 600:#1899D6, 700:#1279B3, 800:#0E5F8C, 900:#0A4666`
     - Orange: `50:#FFF3E0, 100:#FFE0B2, 200:#FFCC80, 300:#FFB74D, 400:#FFA726, 500:#FF9600, 600:#CC7A00, 700:#A35A00, 800:#7A4300, 900:#522E00`
     - Red: `50:#FFEBEB, 100:#FFD6D6, 200:#FFABAB, 300:#FF8080, 400:#FF6B6B, 500:#FF4B4B, 600:#EA2B2B, 700:#B22B2B, 800:#8F1F1F, 900:#6B1515`
     - Purple: `50:#F3E8FF, 100:#E8C5FF, 200:#D9A6FF, 300:#C587FF, 400:#B96FFF, 500:#CE82FF, 600:#A568CC, 700:#7A3D99, 800:#5A2E72, 900:#3D1F4C`
     - Yellow: `50:#FFF8E0, 100:#FFEFC2, 200:#FFE082, 300:#FFD54F, 400:#FFCE20, 500:#FFC800, 600:#D9A800, 700:#A87A00, 800:#7A5C00, 900:#4D3A00`
     - Light neutrals: `white:#FFFFFF, snow:#F7F7F7, swan:#E5E5E5, hare:#AFAFAF, wolf:#6B6B6B, eel:#3C3C3C, eelSoft:#4B4B4B, borderStrongLight:#D4D4D4`
     - Dark neutrals: `darkBase:#131F24, darkSunken:#1A2A31, darkBorder:#37464F, darkHare:#52656D, darkWolf:#98B3C0, darkEel:#F1F7FB, darkEelSoft:#D1DDE4, darkBorderStrong:#4E606B, darkElevationLip:#2E3D47`
     - Dark pale surfaces: `darkGreenPale:#1B3520, darkBluePale:#0F2E3F, darkOrangePale:#3D2812, darkRedPale:#3D1F24, darkPurplePale:#2E2040, darkYellowPale:#3A3010`
   - `DuoColors extends ThemeExtension<DuoColors>` with:
     - `brandPrimary`, `brandPrimaryDeep`, `brandPrimaryPale`
     - `success`, `successDeep`, `successPale`, `successText`
     - `danger`, `dangerDeep`, `dangerPale`, `dangerText`
     - `warning`, `warningDeep`, `warningPale`, `warningText`
     - `info`, `infoDeep`, `infoPale`, `infoText`
     - `premium`, `premiumDeep`, `premiumPale`, `premiumText`
     - `surfaceBase`, `surfaceRaised`, `surfaceSunken`, `surfaceOverlay`, `surfaceBorder`, `surfaceBorderStrong`, `surfaceHover`
     - `textPrimary`, `textSecondary`, `textTertiary`, `textOnBrand`, `textInverse`
     - `elevationLip`, `isDark`
     - Static `DuoColors.light` and `DuoColors.dark`, `copyWith`, `lerp`.
   - `extension DuoColorsContext on BuildContext { DuoColors get duoColors => ... }` (falling back cleanly to `DuoColors.light` / `DuoColors.dark` by `Theme.of(this).brightness`).
2. `lib/design_system/tokens/duo_typography.dart`:
   - `DuoTypography` with `fontFamily = 'Nunito'`, `display` (32/900, height 1.15, letterSpacing -0.8), `h1` (24/800, height 1.2, letterSpacing -0.4), `h2` (20/800, height 1.25, letterSpacing -0.2), `body` (15/600, height 1.5), `bodyBold` (15/700, height 1.5), `caption` (12/800, letterSpacing 1.2), `button` (14/800, letterSpacing 0.7), `buttonSm` (12/800, letterSpacing 0.7), `buttonLg` (15/800, letterSpacing 0.7).
3. `lib/design_system/tokens/duo_spacing.dart`:
   - `DuoSpacing`: `s1=4, s2=8, s3=12, s4=16, s5=20, s6=24, s8=32, s10=40, s12=48`, `minTouchTarget=48`.
   - `DuoRadius`: `sm=10, md=16, pill=9999` + `BorderRadius` constants.
   - `DuoIconSize`: `sm=16, md=20, lg=24`.
   - `DuoElevation`: static methods `content(DuoColors)`, `overlay(DuoColors)`, `dialog(DuoColors)`, `transient(DuoColors)` returning `List<BoxShadow>` matching the 4-tier shadows in `styles.css`.
4. `lib/design_system/tokens/duo_motion.dart`:
   - `DuoMotion`: `micro=120ms`, `standard=220ms`, `expressive=380ms`, `celebration=700ms`; `easeMicro=Cubic(0.4,0,0.2,1)`, `easeStandard=Cubic(0.16,1,0.3,1)`, `easeExpressive=Cubic(0.34,1.56,0.64,1)`, `easeCelebration=Cubic(0.68,-0.55,0.27,1.55)`; `resolve(BuildContext, Duration)` returning `Duration.zero` when `MediaQuery.disableAnimationsOf(context)` is true.
5. `lib/design_system/duo_theme.dart`:
   - `DuoTheme.light()` and `DuoTheme.dark()` returning `ThemeData` (Material 3, `fontFamily: 'Nunito'`, `scaffoldBackgroundColor: colors.surfaceSunken`, `ColorScheme`, `extensions: [colors]`).

## Step 4: Widgets (`lib/design_system/widgets/`)
Every widget MUST reference `context.duoColors` (never raw hex), enforce `>= 48dp` minimum touch targets on interactive controls, expose clear `Semantics`, and respect `MediaQuery.disableAnimationsOf(context)`.

1. `lib/design_system/widgets/duo_button.dart`:
   - `enum DuoButtonVariant { primary, success, danger, warning, info, premium, ghost, disabled }`
   - `enum DuoButtonSize { sm, md, lg }`
   - `DuoButton`: 4px solid bottom lip (`lipHeight = 4.0`) that translates down `4.0` on press (`GestureDetector` + `AnimatedContainer`/`AnimatedSlide`), supports `label`, `onPressed`, `variant`, `size`, `icon`, `trailingIcon`, `isLoading`, `isSuccess`, `isCelebration`, `expand`, `semanticLabel`. Even for `sm`, wrap in `ConstrainedBox(constraints: BoxConstraints(minHeight: DuoSpacing.minTouchTarget, minWidth: DuoSpacing.minTouchTarget))` so touch target is always `>= 48dp`.
   - `DuoIconButton`: 48x48 (or 56x56 for `lg`) square tactile 3D icon button with 4px bottom lip, variants, `tooltip` / `semanticLabel`, `isLoading`, `disabled`.
2. `lib/design_system/widgets/duo_inputs.dart`:
   - `DuoTextField`: uppercase caption `label`, `controller`, `hintText`, `helperText`, `errorText`, `leadingIcon`, `enabled`, `obscureText`, `keyboardType`, `onChanged`, `onSubmitted`. Blue (`info`) 2px focus border, `danger` 2px error border with horizontal shake animation when `errorText` transitions from null/changed (skipped if `disableAnimations`), `>= 48dp` height.
   - `DuoSlider`: `value`, `min`, `max`, `divisions`, `label`, `valueFormatter`, `onChanged`, `enabled`. Pill track (`brandPrimary` active, `surfaceBorder` inactive) with custom ringed blob thumb (`SliderComponentShape`), uppercase label + formatted value readout, `>= 48dp` height, `Semantics`.
3. `lib/design_system/widgets/duo_selection.dart`:
   - `DuoToggle`: pill switch turning `brandPrimary` when on, `surfaceBorder` when off, white/raised circular knob sliding smoothly (`DuoMotion.resolve`), `>= 48x48dp` hit area, optional `label`, `Semantics(toggled: value, enabled: enabled)`.
   - `DuoCheckbox`: rounded square (`DuoRadius.sm`) with 2px border, supports `bool? value` (`true` check, `false` empty, `null` indeterminate dash), `tristate`, `onChanged`, `label`, `>= 48dp` hit area, `Semantics(checked: value == true, mixed: value == null)`.
   - `DuoRadio<T>`: circular radio with 2px border and inner dot when `value == groupValue`, `onChanged`, `label`, `>= 48dp` hit area, `Semantics(inMutuallyExclusiveGroup: true, selected: selected)`.
4. `lib/design_system/widgets/duo_feedback.dart`:
   - `enum DuoAlertVariant { success, info, warning, error }` -> `DuoAlert` with 5px left border, pale semantic fill, Lucide icon, optional title, message, optional `onDismiss` (48dp touch target).
   - `DuoProgressBar`: pill track with inset bottom lip (`2px` border/lip) and animated fill (`DuoMotion.resolve`), optional `color`, `height`.
   - `DuoProgressRing`: `CustomPainter` ring with background track, rounded stroke cap progress arc, `size`, `strokeWidth`, optional `child`.
   - `DuoSpinner`: spinning ring (`AnimationController` when animations enabled, static 270° arc when `disableAnimations`).
   - `DuoSkeleton`: `DuoSkeleton.line(...)` and `DuoSkeleton.card(...)` with gentle opacity pulse (static when `disableAnimations`).
   - `DuoStateBlock`: `DuoStateBlockVariant { empty, error }` with flat geometric brand-palette `CustomPainter` illustration, `title`, `message`, optional `actionLabel` + `onAction` (`DuoButton`).
   - `DuoToast`: styled toast widget + `static void show(BuildContext context, {required String message, DuoAlertVariant variant = DuoAlertVariant.info, Duration duration = const Duration(seconds: 3)})` using `ScaffoldMessenger`.
5. `lib/design_system/widgets/duo_display.dart`:
   - `enum DuoCardVariant { standard, elevated, green, disabled }` -> `DuoCard` with 2px border, `DuoRadius.md`, tiered elevation (`DuoElevation.content` or `overlay`), padding, optional `onTap`.
   - `DuoMetricTile`: `label`, `value`, optional `trendLabel` + `trendVariant` (`DuoChip`), optional `icon`.
   - `enum DuoChipVariant { primary, success, danger, warning, info, premium, neutral }` -> `DuoChip` pill with pale fill, semantic text, optional `icon`.
   - `DuoBadge`: compact semantic pill showing count/short label.
   - `DuoListItem`: `title`, optional `subtitle`, optional `leadingIcon` in tinted icon box, optional `trailing` or `showChevron`, `onTap`, `>= 48dp` min height.
   - `DuoDivider`: `DuoDivider.solid()`, `DuoDivider.dashed()` (`CustomPainter`), `DuoDivider.labeled(String label)`.
6. `lib/design_system/widgets/duo_navigation.dart`:
   - `enum DuoTabsVariant { underline, pill }` -> `DuoTabs` (`tabs: List<String>`, `selectedIndex`, `onChanged`, `variant`, each tab `>= 48dp` height, `Semantics(selected: ...)`).
   - `DuoSegmentedControl<T>`: `segments: Map<T, String>`, `selected: T`, `onChanged`, rounded sunken container with sliding raised pill selection, each segment `>= 48dp` height.
7. `lib/design_system/widgets/duo_overlays.dart`:
   - `DuoModal`: card-style dialog with 2px border, `DuoRadius.md`, `DuoElevation.dialog`, title, content, actions, plus `static Future<T?> show<T>(...)`.
   - `DuoBottomSheet`: rounded top sheet (`DuoRadius.md`), drag handle, optional title, child, plus `static Future<T?> show<T>(...)`.
   - `DuoTooltip`: dark arrow tooltip wrapping `Tooltip` with semantic styling (`textPrimary` / `surfaceRaised` high-contrast dark surface).
8. `lib/design_system/design_system.dart`:
   - Export all public tokens, `DuoTheme`, and widgets. Do NOT include unused catalog items (textarea, custom select, accordion, dropdown, avatars, streak/counter/heart widgets).

## Step 5: Widget Tests (`test/design_system/`)
Write thorough widget tests in `test/design_system/design_system_test.dart`:
- Light and dark theme rendering for tokens (`DuoTheme.light()`, `DuoTheme.dark()`) and widgets.
- `DuoButton` & `DuoIconButton`: tap callback, 3D press state, loading spinner, success check, disabled blocks tap, `>= 48dp` size (including `sm` size!), semantic label.
- `DuoTextField` & `DuoSlider`: text entry, error message display, slider drag/change callback & value readout.
- `DuoToggle`, `DuoCheckbox` (checked, unchecked, indeterminate, disabled), `DuoRadio`: state changes, `>= 48dp` hit areas, semantics.
- `DuoAlert`, `DuoProgressBar`, `DuoProgressRing`, `DuoSpinner`, `DuoSkeleton`, `DuoStateBlock` (empty & error), `DuoToast.show`.
- `DuoCard`, `DuoMetricTile`, `DuoChip`, `DuoBadge`, `DuoListItem`, `DuoDivider` (solid, dashed, labeled).
- `DuoTabs` (underline & pill), `DuoSegmentedControl` (Day/Week/Month), `DuoModal.show`, `DuoBottomSheet.show`, `DuoTooltip`.
- `MediaQuery(data: MediaQueryData(disableAnimations: true))` verifying `DuoMotion.resolve` returns `Duration.zero` and animated widgets (`DuoButton`, `DuoSpinner`, `DuoSkeleton`, `DuoTextField`, `DuoToggle`) render and interact cleanly without pending animation errors.

## Step 6: Verification & Phase 4 Status Update
1. Run `flutter test test/design_system/` — must pass 100%.
2. Run `flutter test` — must pass all tests.
3. Run `flutter analyze` — must exit 0 with zero warnings/errors.
4. Run `graphify update .` (if on PATH).
5. Tick all verified checkboxes in `docs/implementation-plan/doomscroll-tracker/phase-4.md`, set `**Status:** ✅ Done`, and add a dated status note with verification results.
6. Do NOT commit Phase 4 changes (only Phase 3 was approved for commit). Report clearly what was committed (Phase 3) and that Phase 4 changes are uncommitted.

## Pitfalls to Watch
- Flutter 3.41+ deprecation: use `.withValues(alpha: ...)` instead of `.withOpacity(...)` so `flutter analyze` exits with zero warnings!
- Ensure `DuoButtonSize.sm` still has a `>= 48dp` touch target (wrap visual 38dp pill inside a 48dp `ConstrainedBox`/`Material`/`GestureDetector` hit area).
- Use `Color.lerp` cleanly in `DuoColors.lerp`.
- PowerShell 5.1: no `&&`, use `;` and check `$LASTEXITCODE`.

## Re-plan if:
- `git commit` for Phase 3 fails due to hooks or unexpected untracked/modified files.
- `flutter analyze` or `flutter test` hits an unexpected Flutter 3.41 / `lucide_icons` API mismatch that cannot be resolved cleanly.
