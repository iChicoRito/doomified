# Plan: Doomified rebrand + UI/UX updates (prompts/prompt-02.md)

## Context
`prompts/prompt-02.md` asks to rebrand the app to "Doomified" and clean up the UI: simpler top bars, no "Recent" list, plain-language chart titles, medal colors on the ranked Play cards, a redesigned Reality Check card, the mascot on onboarding, and an About section in Settings.

Decisions from the user:
- Mascot: `flutter_svg` + Flutter motion (one cropped pose per onboarding page, gentle float with `flutter_animate`).
- Version: read from the build via `package_info_plus`.
- Package ID: my choice, must contain "doomified" → `com.doomified.app`.
- Status chips: remove from both the Dashboard and the Play headers.

First step before any code change: copy this plan word for word to `.claude/plan/2026-12-11-doomified-rebrand.md` (rule: plan-before-bigger-tasks).

## 1. Rebrand + package rename
- `android/app/build.gradle.kts`: `namespace` and `applicationId` → `com.doomified.app`.
- Move `android/app/src/main/kotlin/com/doomscroll/tracker/**` and `android/app/src/test/kotlin/com/doomscroll/tracker/**` to `.../com/doomified/app/**` (`git mv`), then update every `package`/`import com.doomscroll.tracker...` line.
- Method channel name `com.doomscroll.tracker/native` → `com.doomified.app/native` in `MainActivity.kt` and `lib/services/native_bridge.dart` (must match).
- `android/app/src/main/res/values/strings.xml` `app_name` → `Doomified` (also the Accessibility service label).
- `lib/main.dart` `title:` → `Doomified`.
- Docs: `README.md`, `docs/guides/setup.md` (and any doc naming the app/package, found by grep) → "Doomified", `com.doomified.app`; note that upgrading from the old build installs a separate app (old data is not carried over; uninstall old app, re-grant permissions).
- Not renamed (internal, big churn, no user impact): Rust crate `doomscroll_core`, Dart package `doomscroll_tracker`, `doomscroll_bindings`, class names like `DoomscrollAccessibilityService`.

## 2. Top bars
- `lib/widgets/dashboard_header.dart`: delete refresh `DuoIconButton`, and the "Setup needed" / "Tracking active" chips. Keep only the "Tracking paused" chip (shown when permissions ready and tracking off). Drop now-unused params `onRefresh`, `onOpenSetup`; update the call in `lib/screens/dashboard_screen.dart`. Pull-to-refresh and the "Complete Setup" alert stay.
- `lib/screens/play_screen.dart` header: same rule (only "Tracking paused" chip remains).

## 3. Dashboard cleanup + copy
- `dashboard_screen.dart`: remove the `RecentSessionsSection` block and import; delete `lib/widgets/recent_sessions_section.dart` (no other users). Provider fields stay untouched.
- `lib/widgets/hero_stat_card.dart`: `TODAY'S SHORT-VIDEO FEED TIME` → `Time scrolling today`; chip `Classified Doomscrolling: X` → `X of doomscrolling`.
- `lib/widgets/activity_section.dart` card titles/legends:
  - `Bouncy Bars · Feed vs Doom (min)` → `Daily scroll time (minutes)`, legends `Feed`→`Scrolling`, `Doom`→`Doomscrolling`
  - `Smooth Line · Scroll Trend` → `Your scroll trend`
  - `Donut · Per-App Share` → `Time by app`
  - Drop the "Bouncy/Smooth/Donut" code comments too.

## 4. Ranked card colors (Play screen)
- Add `medalSilver*` and `medalCopper*` constants (base, pale, deep/text) to `DuoPalette` in `lib/design_system/tokens/` (next to the existing yellow scale used for gold).
- In `_ChallengerTile` replace the neutral `DuoBadge('#$rank')` with a small private `_RankPill` in `play_screen.dart` styled like the gold `DuoChip` on card #1 (pale fill, 2px border, deep text, `LucideIcons.medal` icon): #2 silver, #3 copper. Check contrast of text on pale fill (≥4.5:1) with `validate_contrast` or manual ratio.

## 5. Reality Check card redesign (`lib/widgets/reality_check_card.dart`)
Use the `impeccable` skill for this step. Same inputs (`items`, `userName`), new layout:
- Section header: title `{name}'s reality check` + one-line muted subtitle ("What your scroll time could have been").
- Headline item (first): tinted panel with the big `metricLabel` (display style, warning-deep color), `title` bold, `description` secondary.
- Other items: compact rows — icon tile, title + description, metric right-aligned in bold; thin dividers between rows.
- Empty state: mascot-free short message + icon, same copy.
- Keep `DuoCard`, tokens, and dark-mode colors from `context.duoColors`.

## 6. Onboarding mascot
- `pubspec.yaml`: add `flutter_svg` (check current version/API with Context7), register `assets/mascots/animated-doomified-mascot.svg`.
- New small widget `lib/widgets/doomified_mascot.dart`: loads the SVG string once (`rootBundle.loadString`, cached in a static future), replaces `viewBox="0 0 2000 2000"` with the crop box of one pose cell (grid ≈ 468px cells, verify offsets from the pose `translate(...)` values), removes the white background `<rect>`, renders with `SvgPicture.string`. Wraps it in a looping float (`flutter_animate` moveY + slight scale, reverse repeat); no motion when `MediaQuery.disableAnimations` is true.
- `lib/screens/onboarding_screen.dart`: step 1 replaces `_WelcomeIllustrationPainter` with pose `01-welcome`; step 2 adds pose `08-proud`; step 3 adds pose `14-detective`; same size (~170) and centered above the heading so it lines up with the text. Delete the unused painter.
- CSS animation inside the SVG will not play (flutter_svg limitation, accepted).

## 7. Settings About section (`lib/screens/settings_screen.dart`)
- `pubspec.yaml`: add `package_info_plus`.
- New `DuoCard` at the bottom (after Local Backup), same pattern as other cards: caption `ABOUT`, rows `Version` → `1.0.0 (1)` from `PackageInfo.fromPlatform()` via `FutureBuilder` (shows `—` while loading/on error), `Developer` → `Mark Adrianne Salunga`.

## Tests to update
- `test/features/settings_and_setup_test.dart:160` expects `Tracking active` → assert the setup sheet closed and the dashboard shows no "Setup needed"/alert instead. Add `PackageInfo.setMockInitialValues(...)` and assert About shows version + developer name.
- `test/features/dashboard_test.dart`: update Reality Check title text; add checks that "Recent" and refresh button are gone and new chart titles show.
- `test/features/onboarding_test.dart`: mascot widget present (asset loads in tests via `rootBundle`).
- Play screen rank pills: assert `#2`/`#3` render if an existing test covers Play.

## Verification
- `flutter analyze`, `flutter test`.
- Kotlin: `$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"; Push-Location android; .\gradlew.bat testDebugUnitTest; Pop-Location` (package move).
- `flutter build apk --debug` to prove the rename builds.
- Visual check of mascot crop + Reality Check card: temporary golden test writing PNGs to the scratchpad, viewed with Read, then deleted.
- `graphify update .` after code changes.
- Not possible here: on-device check (install, accessibility label shows "Doomified", tracking still works under the new package ID) — user should run on the Xiaomi device.
