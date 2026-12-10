# Plan: Create Phased Implementation Plan for Doomscroll Tracker

## Summary of User Decisions
- **Folder layout:** One unified plan at `docs/implementation-plan/doomscroll-tracker/` (`phase-1.md` through `phase-6.md`, no README/index).
- **Design system scope (Ponytail / YAGNI):** Only the ~16 components Doomscroll Tracker actually uses from `docs/source/doomscroll-design-system.html` (skipping unused catalog items: breadcrumbs, textarea, select, avatars, and streak/gem/heart gamification widgets, in line with `doomscroll-documentation.html`'s rule not to award streaks or pressure users to scroll more).
- **Theme mode:** Light + Dark mode from day one using both token sets in `docs/source/doomscroll-design-system.html`.
- **Codebase state:** Greenfield repo (no Flutter, Kotlin, or Rust source code exists yet), so all phase tasks start unchecked (`- [ ]`) and every phase status is `🔲 Not Started`.

## Steps

### Step 1: Save plan copy (per `.claude/rules/plan-before-bigger-tasks.md`)
- Create `.agents/plan/2026-12-10-doomscroll-tracker-phased-plan.md` containing this plan verbatim before writing the phase files.

### Step 2: Create `docs/implementation-plan/doomscroll-tracker/phase-1.md` through `phase-6.md`
Follow the exact template from `C:\Users\marka\.gemini\config\skills\phased-implementation-plan\SKILL.md`:
- Top and bottom navigation lines (identical):
  - `phase-1.md`: `[Next: Phase 2 →](./phase-2.md)`
  - `phase-2.md` .. `phase-5.md`: `[← Previous: Phase N-1](./phase-N-1.md) | [Next: Phase N+1 →](./phase-N+1.md)`
  - `phase-6.md`: `[← Previous: Phase 5](./phase-5.md)`
- `**Status:** 🔲 Not Started`
- `# Phase N: <Short title>`
- `**Goal:** <1-2 sentences>`
- `## Dependencies`
- `## Tasks` (concrete `- [ ]` items naming exact files, modules, tokens, tables, package IDs, and thresholds)
- `## Done when` (concrete, testable `- [ ]` acceptance criteria)
- `---` before bottom navigation line.

Write these 6 phase files:

1. **`phase-1.md` — Project Scaffold & Native Android PoC**
   - **Goal:** Initialize the Flutter, Kotlin, and Rust workspace and build a minimal native Android event logger to inspect real TikTok, Instagram, and Facebook accessibility and usage signals on a physical device.
   - **Dependencies:** External prerequisites: Flutter SDK, Rust toolchain (`cargo`, Android NDK targets), Android SDK, and a physical Android test device with TikTok (`com.zhiliaoapp.musically`), Instagram (`com.instagram.android`), and Facebook (`com.facebook.katana`) installed.
   - **Tasks (9):**
     1. Initialize Flutter project (`pubspec.yaml`, `lib/`, `android/`) with `flutter_riverpod`, `fl_chart`, `flutter_animate`, `lucide_icons`, `flutter_rust_bridge`, and bundled Nunito font files (`assets/fonts/Nunito-{Regular,SemiBold,Bold,ExtraBold,Black}.ttf`).
     2. Initialize Rust library crate (`rust/Cargo.toml`, `rust/src/lib.rs`) with `rusqlite` (bundled SQLite), `serde`, `uniffi`, and `flutter_rust_bridge` configuration, plus `bindings/` output directory.
     3. Configure `android/app/src/main/AndroidManifest.xml` with narrow `<queries>` for `com.zhiliaoapp.musically`, `com.instagram.android`, and `com.facebook.katana`, `AccessibilityService` metadata (`res/xml/accessibility_service_config.xml`), `PACKAGE_USAGE_STATS`, Android backup exclusions (`android:allowBackup="false"`, `res/xml/data_extraction_rules.xml`, `res/xml/backup_rules.xml`), and explicitly omit `android.permission.INTERNET`.
     4. Implement `android/app/src/main/kotlin/.../permissions/PermissionChecker.kt` to check Usage Access, AccessibilityService connection state, and launch Android Usage Access / Accessibility settings intents (with restricted-settings guidance for sideloaded APKs).
     5. Implement `android/app/src/main/kotlin/.../tracking/DoomscrollAccessibilityService.kt` filtering `TYPE_WINDOW_STATE_CHANGED`, `TYPE_WINDOW_CONTENT_CHANGED`, and `TYPE_VIEW_SCROLLED` to the three target package IDs and stripping all text/content payloads into a sanitized `NormalizedEvent` model.
     6. Implement `android/app/src/main/kotlin/.../tracking/UsageStatsHelper.kt` to reconcile foreground app state via `UsageStatsManager` and screen on/off state via `PowerManager` / screen broadcast receiver.
     7. Add a debug-only `SignalInspector.kt` logger in `android/app/src/main/kotlin/.../tracking/` to capture sanitized package name, window class, view IDs, container structure, and scroll deltas/indices without storing user text or video content.
     8. Run the PoC on a physical Android device across TikTok (For You / Following vs inbox, search, profile), Instagram (Reels vs DMs, Stories, regular feed), and Facebook (Reels vs news feed, Marketplace, messages), and document usable and missing signals (plus device model, Android version, and app versions) in `docs/architecture/detection-signals.md`.
     9. Update `CLAUDE.md` and `docs/guides/setup.md` with the real project structure and build/test commands.
   - **Done when:**
     - `flutter analyze` and `cargo check --manifest-path rust/Cargo.toml` exit 0.
     - Debug APK installs on the physical Android device and logs sanitized events for all three apps without capturing text/media content.
     - `docs/architecture/detection-signals.md` records concrete feed vs. non-feed signals, missing signals, and target device/app versions.
     - Merged `AndroidManifest.xml` contains no `INTERNET` permission and has backup exclusions configured.

2. **`phase-2.md` — Rust Tracking Core & Native Interop**
   - **Goal:** Implement feed detection, transition deduplication, session lifecycle management, and doomscroll classification in Rust with unit tests, and connect Kotlin (UniFFI) and Flutter (`flutter_rust_bridge`) bindings.
   - **Dependencies:** Phase 1 complete (Rust crate scaffold and device-verified signals in `docs/architecture/detection-signals.md`).
   - **Tasks (9):**
     1. Define core domain types in `rust/src/events.rs` (`AppId`, `NormalizedEvent`, `EventType`, `LaunchOrigin`, `Confidence`, `Classification`).
     2. Implement versioned feed detectors in `rust/src/detectors/` (`mod.rs`, `tiktok.rs`, `instagram.rs`, `facebook.rs`) using the documented Phase 1 signals, explicitly excluding DMs, comments, search, profiles, Stories, and regular feeds, and returning `Confidence::Uncertain` when signals are missing.
     3. Implement scroll-transition deduplication in `rust/src/detectors/transitions.rs` using timestamps and scroll deltas/indices so repeated accessibility events and comment scrolls are not counted as video transitions.
     4. Implement the session state machine in `rust/src/sessions.rs`: start on feed recognition, accumulate monotonic active time and estimated transitions, end/pause on app switch, non-feed screen, screen off, or service disconnect, and close interrupted sessions at the last reliable observation without inventing time.
     5. Implement rule-based classifier in `rust/src/classifier.rs` with configurable thresholds: `Normal` (non-feed), `Casual` (feed below threshold), `Doomscrolling` (>= 15 min AND >= 20 estimated transitions), `Extreme` (>= 60 min AND doomscroll criteria met), and uncertain flag when transition counts are unavailable.
     6. Write Rust unit tests in `rust/tests/core_tests.rs` covering all three detectors, non-feed exclusions, deduplication, session lifecycle edge cases (app switch, screen lock, midnight, clock change, unexpected exit), and classification rules.
     7. Expose the event-ingestion interface via UniFFI in `rust/src/bridge_kotlin.rs` and wire `DoomscrollAccessibilityService.kt` to push sanitized events off the main thread via a bounded queue directly into Rust (no Flutter/Dart runtime needed for tracking).
     8. Expose initial read/status APIs via `flutter_rust_bridge` in `rust/src/api.rs` and generate Dart bindings into `bindings/`.
     9. Verify Kotlin-to-Rust event ingestion with a synthetic event stream test confirming non-blocking execution and accurate session output.
   - **Done when:**
     - `cargo test --manifest-path rust/Cargo.toml` passes all detector, deduplication, session, and classifier tests.
     - Kotlin `DoomscrollAccessibilityService` sends sanitized events through UniFFI into Rust while the Flutter UI is closed.
     - `bindings/` compiles cleanly with `flutter analyze`.

3. **`phase-3.md` — Local SQLite Persistence, Analytics & Backup**
   - **Goal:** Store sessions, sanitized scroll events, daily stats, and settings in a single-writer local SQLite database via Rusqlite, with crash-safe checkpointing, analytics queries, local backup/restore, and confirmed reset.
   - **Dependencies:** Phase 2 complete (Rust domain types, session manager, classifier, and FFI bridges).
   - **Tasks (10):**
     1. Implement SQLite connection manager (WAL mode, foreign keys on, serialized single writer) and versioned migrations in `rust/src/database/migrations.rs` for `applications`, `sessions`, `scroll_events`, `daily_stats`, `achievements`, and `settings`, with indexes on session times and app IDs.
     2. Seed default `applications` (TikTok, Instagram, Facebook) and default `settings` (15 min / 20 transitions / 60 min extreme thresholds, tracking enabled, theme preference) in `rust/src/database/seed.rs`.
     3. Implement atomic session persistence, periodic durable checkpointing, and startup recovery in `rust/src/database/session_store.rs` so interrupted sessions close at the last reliable observation without double counting and `scroll_events` stores only minimal metadata (no content payloads).
     4. Implement local-day boundary splitting and rebuildable `daily_stats` aggregation + analytics queries in `rust/src/analytics.rs` (daily, weekly, monthly, lifetime feed time, classified doomscroll time, per-app breakdown, session count, longest/average session, transition rate, day-over-day comparison, recent sessions).
     5. Implement local rule-based Reality Check comparisons in `rust/src/reality_check.rs` (humorous time comparisons from local totals; no AI, no network).
     6. Implement versioned local export and validated import in `rust/src/database/backup.rs` (JSON or consistent SQLite snapshot; validate schema and types before committing atomically; reject invalid files cleanly).
     7. Implement confirmed destructive reset in `rust/src/database/reset.rs` clearing `sessions`, `scroll_events`, `daily_stats`, and `achievements` consistently.
     8. Expose all analytics, settings, backup/restore, and reset functions in `rust/src/api.rs` and regenerate `bindings/`.
     9. Write Rust integration tests in `rust/tests/database_tests.rs` covering schema migrations, midnight session splitting, crash recovery without double counting, analytics queries, valid/invalid backup restore, and full reset.
     10. Update `docs/database/schema.md` with the implemented tables, columns, indexes, and migration rules.
   - **Done when:**
     - `cargo test --manifest-path rust/Cargo.toml` passes all persistence, migration, aggregation, backup/restore, and reset tests.
     - Rebuilding `daily_stats` from `sessions` produces identical totals, including for sessions crossing local midnight.
     - Invalid backup files fail validation without modifying existing database rows.
     - `bindings/` regenerates and passes `flutter analyze`.

4. **`phase-4.md` — Duolingo-Inspired Flutter Design System (Light + Dark)**
   - **Goal:** Build the custom native Flutter light and dark themes and the ~16 reusable widgets Doomscroll Tracker uses in `lib/design_system/`, matching the visual tokens, Nunito typography, 3D tactile press physics, Lucide icons, and accessibility rules in `docs/source/doomscroll-design-system.html`.
   - **Dependencies:** Phase 1 complete (Flutter scaffold, Nunito font assets, `lucide_icons`, `flutter_animate`).
   - **Tasks (10):**
     1. Define light and dark color tokens as a `ThemeExtension<DuoColors>` in `lib/design_system/tokens/duo_colors.dart` (Light: Feather Green `#58CC02`/`#58A700`/`#89E219`/`#DBF8C5`, Blue `#1CB0F6`, Orange `#FF9600`, Red `#FF4B4B`, Purple `#CE82FF`, Yellow `#FFC800`, neutrals `#FFFFFF`..`#3C3C3C`; Dark: `#131F24`, `#1A2A31`, `#37464F`, `#52656D`, `#8FA9B7`, `#F1F7FB`, `#D1DDE4`, dark pale surfaces, and bright accent text tokens).
     2. Define typography and spacing/radius tokens in `lib/design_system/tokens/duo_typography.dart`, `duo_spacing.dart`, and `lib/design_system/duo_theme.dart` (`DuoTheme.light()` and `DuoTheme.dark()`, Nunito Display 32/900, H1 24/800, H2 20/800, Body 15/600, Caption 12/800 uppercase; 12dp button / 16dp card / pill radii; 48dp minimum touch targets).
     3. Build `DuoButton` and `DuoIconButton` in `lib/design_system/widgets/duo_button.dart` (4px solid bottom lip that translates down on tap, 6 color variants + ghost + disabled, sm/md/lg sizes, optional Lucide icon, respects `MediaQuery.disableAnimations`).
     4. Build `DuoTextField` and `DuoSlider` in `lib/design_system/widgets/duo_inputs.dart` (uppercase label, helper/error states, blue focus border, optional leading icon; pill slider track with ringed thumb and value readout).
     5. Build `DuoToggle`, `DuoCheckbox`, and `DuoRadio` in `lib/design_system/widgets/duo_selection.dart` (pill switch turning `#58CC02` when on, rounded square checkbox with checked/indeterminate/disabled states, circular radio).
     6. Build `DuoAlert`, `DuoProgressBar`, `DuoProgressRing`, `DuoSpinner`, and `DuoToast` in `lib/design_system/widgets/duo_feedback.dart` (5px left-border alerts for success/info/warning/error; pill progress track with inset bottom lip; `CustomPainter` progress ring; spinning ring; friendly toast).
     7. Build `DuoCard`, `DuoChip`, `DuoBadge`, `DuoListItem`, and `DuoDivider` in `lib/design_system/widgets/duo_display.dart` (2px border + hard 2px/4px bottom edge in default/elevated/green/disabled variants; colored pill chips & count badges; icon-box list rows with chevron/toggle; solid/dashed/labeled dividers).
     8. Build `DuoTabs`, `DuoSegmentedControl`, `DuoModal`, `DuoBottomSheet`, and `DuoTooltip` in `lib/design_system/widgets/duo_navigation.dart` and `duo_overlays.dart` (underline & pill tabs, Day/Week/Month segmented switch, card-style dialog, bottom sheet container, dark arrow tooltip).
     9. Export all public tokens and widgets from `lib/design_system/design_system.dart` (explicitly omitting unused catalog widgets: breadcrumbs, textarea, select, avatars, and streak/gem/heart gamification components).
     10. Write Flutter widget tests in `test/design_system/` verifying light and dark rendering, button press/disabled states, toggle/slider/checkbox interactions, >= 48dp touch targets, semantic labels, and `disableAnimations: true`.
   - **Done when:**
     - `flutter test test/design_system/` passes all widget tests in both light and dark themes.
     - `flutter analyze` exits 0 with zero warnings in `lib/design_system/`.
     - Every interactive widget in `lib/design_system/` meets the 48dp minimum touch target and respects `MediaQuery.disableAnimations`.

5. **`phase-5.md` — App Shell, Dashboard, Launcher, Settings & Setup**
   - **Goal:** Build the complete Doomscroll Tracker user interface in Flutter with Riverpod, connecting the Phase 4 design system, `fl_chart`, Kotlin app launcher/permission channels, and Phase 3 Rust analytics and settings APIs.
   - **Dependencies:** Phase 3 complete (Rust SQLite, analytics, Reality Check, backup/restore, reset via `flutter_rust_bridge`); Phase 4 complete (`lib/design_system/` widgets and light/dark themes).
   - **Tasks (10):**
     1. Implement `android/app/src/main/kotlin/.../launcher/AppLauncher.kt` (`PackageManager.getLaunchIntentForPackage()`, real app icon PNG bytes, installed status, null-intent error handling, launcher-origin marker sent to Rust, optional verified Reels deep link) and Flutter `MethodChannel` client in `lib/services/native_bridge.dart`.
     2. Create Riverpod providers in `lib/providers/` (`tracking_status_provider.dart`, `dashboard_provider.dart`, `settings_provider.dart`, `theme_provider.dart`) wrapping `flutter_rust_bridge` queries, settings mutations, and Kotlin permission/launcher calls.
     3. Build Dashboard Header (`lib/widgets/dashboard_header.dart`), Hero Stat Card (`lib/widgets/hero_stat_card.dart`), and Quick Stats Grid (`lib/widgets/quick_stats_grid.dart`) showing app name, live tracking status, local-only indicator, today's short-video time vs. explicitly labeled classified doomscroll time, yesterday comparison, uncertain-classification notice when counts are unavailable, estimated videos, session count, longest session, and lifetime damage.
     4. Build "Choose your poison" section (`lib/widgets/app_launcher_section.dart`) with TikTok, Instagram, and Facebook cards displaying real installed icons, today's time, estimated video counts, 3D Open button (disabled if app not installed), and error toast on failed launch.
     5. Build Activity section (`lib/widgets/activity_section.dart`) with Day / Week / Month `DuoSegmentedControl`, per-app breakdown bars, and a native `fl_chart` chart comparing feed time and doomscroll time.
     6. Build Recent Sessions (`lib/widgets/recent_sessions_section.dart`) and Reality Check (`lib/widgets/reality_check_card.dart`) sections displaying app, timestamp, duration, classification chip, available estimates, and local humorous comparisons.
     7. Assemble `lib/screens/dashboard_screen.dart` composing all dashboard sections with clean empty states and pull-to-refresh / resume refresh.
     8. Build the Settings bottom sheet (`lib/sheets/settings_sheet.dart`): master tracking toggle, per-app toggles, duration & video-transition threshold sliders, light/dark theme toggle, live permission/service status rows with Android settings shortcuts, local backup export & restore with validation feedback, and confirmed destructive reset modal.
     9. Build the First-Time Setup modal (`lib/modals/setup_modal.dart`, modal overlay rather than an extra navigation route): local-only privacy explanation, guided Usage Access & Accessibility buttons, sideloaded restricted-settings note, and automatic grant verification on app resume; wire root `lib/main.dart` with `ProviderScope`, theme mode, and lifecycle observer.
     10. Write Flutter widget and provider tests in `test/features/` covering dashboard states (empty, populated, uncertain classification, dark mode), Day/Week/Month switching, launcher disabled/failure handling, settings persistence, reset confirmation, and setup modal verification.
   - **Done when:**
     - `flutter test` passes all design system and feature widget/provider tests.
     - `flutter analyze` exits 0.
     - Launching TikTok, Instagram, or Facebook from the dashboard opens the installed app (or shows disabled/error state when absent) and direct home-screen launches are also tracked.
     - Settings changes (tracking toggle, per-app toggles, thresholds, light/dark theme), export/restore, and confirmed reset persist across app restarts.

6. **`phase-6.md` — Device Validation, Privacy Audit & Release APK**
   - **Goal:** Verify the complete app on a physical Android device against the acceptance test matrix, confirm offline/local-only privacy guarantees, measure battery and memory behavior, and produce the installable release APK and final docs.
   - **Dependencies:** Phase 5 complete (integrated Flutter + Kotlin + Rust app passing all automated tests).
   - **Tasks (7):**
     1. Run Feed Detection and Session acceptance tests on a physical Android device (TikTok For You/Following, Instagram Reels, Facebook Reels vs DMs, comments, profiles, regular feeds; app switches, screen lock, midnight rollover, clock change, unexpected process exit) and record false-positive/false-negative observations.
     2. Run Background and Launcher acceptance tests on a physical Android device (UI closed, removed from recents, reboot + unlock, permission revoked, force-stop, OEM battery restrictions, airplane/no-network mode, installed vs missing apps, direct vs tracker launch).
     3. Run Storage and Privacy audit: inspect the merged release `AndroidManifest.xml` to confirm zero `android.permission.INTERNET` and active backup exclusions, test valid and invalid backup imports, test confirmed reset, and confirm no analytics or network SDKs are bundled.
     4. Run UI and Performance validation on a physical Android device: light and dark themes, phone and small-tablet layouts, reduced-motion setting, TalkBack accessibility navigation, touch responsiveness, and battery/memory impact during an extended scrolling session.
     5. Fix any issues or detector rule refinements found during device testing and re-run `cargo test --manifest-path rust/Cargo.toml`, `flutter test`, and affected device checks.
     6. Build the release APK (`flutter build apk --release`) and verify clean sideload installation and first-time setup on the target device.
     7. Document device test results, battery assessment, and known limitations in `docs/guides/testing.md`, and finalize `README.md`, `docs/architecture/overview.md`, and `docs/architecture/data-flow.md`.
   - **Done when:**
     - Release APK builds (`flutter build apk --release` exits 0) and installs cleanly on the physical Android device.
     - Merged release manifest contains zero `INTERNET` permission and enforces cloud-backup exclusion.
     - All automated suites (`cargo test --manifest-path rust/Cargo.toml`, `flutter test`, `flutter analyze`) pass.
     - `docs/guides/testing.md` and `README.md` record the completed acceptance matrix results, setup/permission steps, and known limitations.

### Step 3: Run the plan checker
- Run:
  `python "C:\Users\marka\.gemini\config\skills\phased-implementation-plan\scripts\check_plan.py" docs/implementation-plan/doomscroll-tracker`
- Expected output: every `phase-N.md: ok` and `All checks passed.` with exit code 0. Fix any issues if reported and re-run.

### Step 4: Brief final report
Report concisely in plain language:
- Plan folder path with clickable links to `phase-1.md`..`phase-6.md` and `.agents/plan/2026-12-10-doomscroll-tracker-phased-plan.md`.
- Phase titles in order.
- Note that no tasks were marked `[x]` because the repo is greenfield.
- List the Superpowers and Ponytail skills used (`brainstorming`, `writing-plans`, `ponytail`).
- Include Ponytail's 1-2 line footer noting what was intentionally skipped/deferred (unused design system catalog widgets and optional Table 9 extras like Brainrot Score, Heatmap, Wrapped, Scroll Distance) and the main risk (third-party Android view IDs/OEM accessibility limits must be verified on a real device in Phase 1 before locking in Phase 2 detector rules).

## Re-plan if:
- `check_plan.py` fails with an error that requires changing the phase structure or adding/removing phases.
- `docs/implementation-plan/doomscroll-tracker/` already exists with prior progress that wasn't visible during planning.
