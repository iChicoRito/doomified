[← Previous: Phase 3](./phase-3.md) | [Next: Phase 5 →](./phase-5.md)

**Status:** 🔲 Not Started

# Phase 4: Duolingo-Inspired Flutter Design System (Light + Dark)

**Goal:** Build the custom native Flutter light and dark themes and the ~16 reusable widgets Doomscroll Tracker uses in `lib/design_system/`, matching the visual tokens, Nunito typography, 3D tactile press physics, Lucide icons, and accessibility rules in `docs/source/doomscroll-design-system.html`.

## Dependencies

- Phase 1 complete (Flutter scaffold, bundled Nunito font assets, `lucide_icons`, and `flutter_animate`).

## Tasks

- [ ] Define light and dark color tokens as a `ThemeExtension<DuoColors>` in `lib/design_system/tokens/duo_colors.dart` (Light: Feather Green `#58CC02`/`#58A700`/`#89E219`/`#DBF8C5`, Blue `#1CB0F6`, Orange `#FF9600`, Red `#FF4B4B`, Purple `#CE82FF`, Yellow `#FFC800`, neutrals `#FFFFFF`..`#3C3C3C`; Dark: `#131F24`, `#1A2A31`, `#37464F`, `#52656D`, `#8FA9B7`, `#F1F7FB`, `#D1DDE4`, dark pale surfaces, and bright accent text tokens).
- [ ] Define typography, spacing, and radius tokens in `lib/design_system/tokens/duo_typography.dart`, `duo_spacing.dart`, and `lib/design_system/duo_theme.dart` (`DuoTheme.light()` and `DuoTheme.dark()`, Nunito Display 32/900, H1 24/800, H2 20/800, Body 15/600, Caption 12/800 uppercase; 12dp button / 16dp card / pill radii; 48dp minimum touch targets).
- [ ] Build `DuoButton` and `DuoIconButton` in `lib/design_system/widgets/duo_button.dart` (4px solid bottom lip that translates down on tap, 6 color variants + ghost + disabled, sm/md/lg sizes, optional Lucide icon, respects `MediaQuery.disableAnimations`).
- [ ] Build `DuoTextField` and `DuoSlider` in `lib/design_system/widgets/duo_inputs.dart` (uppercase label, helper/error states, blue focus border, optional leading icon; pill slider track with ringed thumb and value readout).
- [ ] Build `DuoToggle`, `DuoCheckbox`, and `DuoRadio` in `lib/design_system/widgets/duo_selection.dart` (pill switch turning `#58CC02` when on, rounded square checkbox with checked/indeterminate/disabled states, circular radio).
- [ ] Build `DuoAlert`, `DuoProgressBar`, `DuoProgressRing`, `DuoSpinner`, and `DuoToast` in `lib/design_system/widgets/duo_feedback.dart` (5px left-border alerts for success/info/warning/error; pill progress track with inset bottom lip; `CustomPainter` progress ring; spinning ring; friendly toast).
- [ ] Build `DuoCard`, `DuoChip`, `DuoBadge`, `DuoListItem`, and `DuoDivider` in `lib/design_system/widgets/duo_display.dart` (2px border + hard 2px/4px bottom edge in default/elevated/green/disabled variants; colored pill chips & count badges; icon-box list rows with chevron/toggle; solid/dashed/labeled dividers).
- [ ] Build `DuoTabs`, `DuoSegmentedControl`, `DuoModal`, `DuoBottomSheet`, and `DuoTooltip` in `lib/design_system/widgets/duo_navigation.dart` and `duo_overlays.dart` (underline & pill tabs, Day/Week/Month segmented switch, card-style dialog, bottom sheet container, dark arrow tooltip).
- [ ] Export all public tokens and widgets from `lib/design_system/design_system.dart` (omitting unused catalog items: breadcrumbs, textarea, select, avatars, and streak/gem/heart gamification widgets).
- [ ] Write Flutter widget tests in `test/design_system/` verifying light and dark rendering, button press/disabled states, toggle/slider/checkbox interactions, >= 48dp touch targets, semantic labels, and `MediaQuery.disableAnimations`.

## Done when

- [ ] `flutter test test/design_system/` passes all widget tests in both light and dark themes.
- [ ] `flutter analyze` exits 0 with zero warnings in `lib/design_system/`.
- [ ] Every interactive widget in `lib/design_system/` meets the 48dp minimum touch target and respects `MediaQuery.disableAnimations`.

---

[← Previous: Phase 3](./phase-3.md) | [Next: Phase 5 →](./phase-5.md)
