[← Previous: Phase 3](./phase-3.md) | [Next: Phase 5 →](./phase-5.md)

**Status:** ✅ Done

# Phase 4: Duolingo-Inspired Flutter Design System (Light + Dark)

**Goal:** Build the custom native Flutter light and dark themes and the reusable widgets Doomscroll Tracker uses in `lib/design_system/`, matching the semantic tokens, 10-step hue scales, Nunito typography, 4-tier motion and elevation, 3D tactile press physics, Lucide icons, and WCAG AA accessibility rules in `docs/source/doomscroll-design-system/`.

## Dependencies

- Phase 1 complete (Flutter scaffold, bundled Nunito font assets, `lucide_icons`, and `flutter_animate`).

## Tasks

- [x] Define 10-step primitive hue scales (50–900 for Green `#58CC02`/`#4CA701`, Blue `#1CB0F6`/`#1899D6`, Orange `#FF9600`/`#CC7A00`, Red `#FF4B4B`/`#EA2B2B`, Purple `#CE82FF`/`#A568CC`, Yellow `#FFC800`/`#D9A800`) and light/dark semantic color tokens as `ThemeExtension<DuoColors>` in `lib/design_system/tokens/duo_colors.dart` (role-based tokens: `brandPrimary`, `success`, `danger`, `warning`, `info`, `premium` with base/deep/pale/text variants; surfaces `base`/`raised`/`sunken`/`overlay`/`border`/`borderStrong`/`hover`; WCAG AA neutrals with light Wolf `#6B6B6B` and dark `#131F24`/`#1A2A31`/`#37464F`/`#52656D`/`#98B3C0`/`#F1F7FB`/`#D1DDE4`; components reference semantic tokens, never raw hex).
- [x] Define typography, spacing, radius, icon-size, elevation, and motion tokens in `lib/design_system/tokens/` (`duo_typography.dart`, `duo_spacing.dart`, `duo_motion.dart`) and `lib/design_system/duo_theme.dart` (`DuoTheme.light()` and `DuoTheme.dark()`, Nunito Display 32/900, H1 24/800, H2 20/800, Body 15/600, Caption 12/800 uppercase; strict 4dp spacing scale `4..48`; 3-tier radii `10dp` sm / `16dp` md / pill; 3-tier icon sizes `16`/`20`/`24dp`; 4-tier elevation `content`/`overlay`/`dialog`/`transient`; 4-tier motion `micro` 120ms / `standard` 220ms / `expressive` 380ms / `celebration` 700ms; 48dp minimum touch targets).
- [x] Build `DuoButton` and `DuoIconButton` in `lib/design_system/widgets/duo_button.dart` (4px solid bottom lip that translates down on tap, semantic variants `primary`/`success`/`danger`/`warning`/`info`/`premium`/`ghost`/`disabled`, `sm`/`md`/`lg` sizes, loading spinner & success-morph states, optional Lucide icon, micro motion on utility buttons with celebration motion reserved for milestones, respects `MediaQuery.disableAnimations`).
- [x] Build `DuoTextField` and `DuoSlider` in `lib/design_system/widgets/duo_inputs.dart` (uppercase label, helper/error states with shake feedback, blue focus border, optional leading icon; pill slider track with ringed blob thumb and value readout).
- [x] Build `DuoToggle`, `DuoCheckbox`, and `DuoRadio` in `lib/design_system/widgets/duo_selection.dart` (pill switch turning `brandPrimary` when on, rounded square checkbox with checked/indeterminate/disabled states, circular radio).
- [x] Build `DuoAlert`, `DuoProgressBar`, `DuoProgressRing`, `DuoSpinner`, `DuoSkeleton`, `DuoStateBlock` (empty/error states with flat geometric brand-palette illustration), and `DuoToast` in `lib/design_system/widgets/duo_feedback.dart` (5px left-border alerts for success/info/warning/error; pill progress track with inset bottom lip; `CustomPainter` progress ring; spinning ring; skeleton card/line placeholders; friendly toast).
- [x] Build `DuoCard`, `DuoMetricTile`, `DuoChip`, `DuoBadge`, `DuoListItem`, and `DuoDivider` in `lib/design_system/widgets/duo_display.dart` (2px border + tiered elevation in default/elevated/green/disabled variants; metric tiles with value and trend chip; colored semantic pill chips & count badges; icon-box list rows with chevron/toggle; solid/dashed/labeled dividers).
- [x] Build `DuoTabs`, `DuoSegmentedControl`, `DuoModal`, `DuoBottomSheet`, and `DuoTooltip` in `lib/design_system/widgets/duo_navigation.dart` and `duo_overlays.dart` (underline & pill tabs, Day/Week/Month segmented switch, card-style dialog, bottom sheet container, dark arrow tooltip).
- [x] Export all public tokens and widgets from `lib/design_system/design_system.dart` (omitting unused catalog items: textarea, custom select, accordion, dropdown, avatars, and streak/counter/heart gamification widgets).
- [x] Write Flutter widget tests in `test/design_system/` verifying light and dark rendering, button press/loading/disabled states, toggle/slider/checkbox interactions, empty/loading/error state blocks, >= 48dp touch targets, semantic labels, and `MediaQuery.disableAnimations`.

## Done when

- [x] `flutter test test/design_system/` passes all widget tests in both light and dark themes.
- [x] `flutter analyze` exits 0 with zero warnings in `lib/design_system/`.
- [x] Every interactive widget in `lib/design_system/` meets the 48dp minimum touch target and respects `MediaQuery.disableAnimations`.

## Status Notes

- **2026-12-10:** Completed Phase 4. Implemented `lib/design_system/` tokens (`duo_colors.dart`, `duo_typography.dart`, `duo_spacing.dart`, `duo_motion.dart`), `duo_theme.dart` (`DuoTheme.light()` / `DuoTheme.dark()`), all core widgets (`duo_button.dart`, `duo_inputs.dart`, `duo_selection.dart`, `duo_feedback.dart`, `duo_display.dart`, `duo_navigation.dart`, `duo_overlays.dart`), barrel export (`design_system.dart`), and widget tests (`test/design_system/design_system_test.dart`).
- **Verification:** `flutter analyze` exited 0 ("No issues found!"); `flutter test test/design_system/` passed 6/6 tests; `flutter test` passed 8/8 tests.

---

[← Previous: Phase 3](./phase-3.md) | [Next: Phase 5 →](./phase-5.md)
