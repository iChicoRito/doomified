[← Previous: Phase 4](./phase-4.md) | [Next: Phase 6 →](./phase-6.md)

**Status:** ✅ Done

# Phase 5: App Shell, Dashboard, Launcher, Settings & Setup

**Goal:** Build the complete Doomscroll Tracker user interface in Flutter with Riverpod, connecting the Phase 4 design system, `fl_chart`, Kotlin app launcher/permission channels, and Phase 3 Rust analytics and settings APIs.

## Dependencies

- Phase 3 complete (Rust SQLite persistence, analytics, Reality Check, backup/restore, and reset exposed via `flutter_rust_bridge`).
- Phase 4 complete (`lib/design_system/` widgets and light/dark themes).

## Tasks

- [x] Implement `android/app/src/main/kotlin/.../launcher/AppLauncher.kt` (`PackageManager.getLaunchIntentForPackage()`, real app icon PNG bytes, installed status, null-intent error handling, launcher-origin marker sent to Rust, optional verified Reels deep link) and Flutter `MethodChannel` client in `lib/services/native_bridge.dart`.
- [x] Create Riverpod providers in `lib/providers/` (`tracking_status_provider.dart`, `dashboard_provider.dart`, `settings_provider.dart`, `theme_provider.dart`) wrapping `flutter_rust_bridge` queries, settings mutations, and Kotlin permission/launcher calls.
- [x] Build Dashboard Header (`lib/widgets/dashboard_header.dart`), Hero Stat Card (`lib/widgets/hero_stat_card.dart`), and Quick Stats Grid (`lib/widgets/quick_stats_grid.dart`) showing app name, live tracking status, local-only indicator, today's short-video time vs. explicitly labeled classified doomscroll time, yesterday comparison, uncertain-classification notice when counts are unavailable, estimated videos, session count, longest session, and lifetime damage.
- [x] Build the "Choose your poison" section (`lib/widgets/app_launcher_section.dart`) with TikTok, Instagram, and Facebook cards displaying real installed icons, today's time, estimated video counts, 3D Open button (disabled if app is not installed), and error toast on failed launch.
- [x] Build the Activity section (`lib/widgets/activity_section.dart`) with Day / Week / Month `DuoSegmentedControl`, per-app breakdown bars, and a native `fl_chart` chart comparing feed time and doomscroll time.
- [x] Build Recent Sessions (`lib/widgets/recent_sessions_section.dart`) and Reality Check (`lib/widgets/reality_check_card.dart`) sections displaying app, timestamp, duration, classification chip, available estimates, and local humorous comparisons.
- [x] Assemble `lib/screens/dashboard_screen.dart` composing all dashboard sections with clear empty states and pull-to-refresh / app-resume refresh.
- [x] Build the Settings bottom sheet (`lib/sheets/settings_sheet.dart`): master tracking toggle, per-app toggles, duration & video-transition threshold sliders, light/dark theme toggle, live permission/service status rows with Android settings shortcuts, local backup export & restore with validation feedback, and confirmed destructive reset modal.
- [x] Build the First-Time Setup modal (`lib/modals/setup_modal.dart`, modal overlay rather than an extra navigation route) with local-only explanation, guided Usage Access & Accessibility buttons, sideloaded restricted-settings note, and automatic grant verification on app resume; wire root `lib/main.dart` with `ProviderScope`, theme mode, and lifecycle observer.
- [x] Write Flutter widget and provider tests in `test/features/` covering dashboard states (empty, populated, uncertain classification, dark mode), Day/Week/Month switching, launcher disabled/failure handling, settings persistence, reset confirmation, and setup modal verification.

## Done when

- [x] `flutter test` passes all design system and feature widget/provider tests.
- [x] `flutter analyze` exits 0.
- [x] Launching TikTok, Instagram, or Facebook from the dashboard opens the installed app (or shows disabled/error state when missing), and direct home-screen launches are also tracked.
- [x] Settings changes (tracking toggle, per-app toggles, thresholds, light/dark theme), export/restore, and confirmed reset persist across app restarts.

## Status Notes

- **2026-12-10:** Completed Phase 5. Implemented `AppLauncher.kt`, `MainActivity.kt` launcher/path handlers, `lib/services/{native_bridge.dart, rust_core_service.dart}`, Riverpod providers in `lib/providers/`, dashboard widgets in `lib/widgets/`, `lib/screens/dashboard_screen.dart`, `lib/sheets/settings_sheet.dart`, `lib/modals/setup_modal.dart`, `lib/main.dart`, and feature tests in `test/features/`.
- **Verification:** `flutter analyze` exited 0 (`No issues found!`); `flutter test` passed 13/13 tests (`design_system_test.dart`, `dashboard_test.dart`, `settings_and_setup_test.dart`, `rust_bridge_test.dart`, `widget_test.dart`); `.\gradlew.bat testDebugUnitTest` succeeded (`BUILD SUCCESSFUL`).

---

[← Previous: Phase 4](./phase-4.md) | [Next: Phase 6 →](./phase-6.md)
