[Next: Phase 2 →](./phase-2.md)

**Status:** ✅ Done

# Phase 1: Project Scaffold & Native Android PoC

**Goal:** Initialize the Flutter, Kotlin, and Rust workspace and build a minimal native Android event logger to inspect real TikTok, Instagram, and Facebook accessibility and usage signals on a physical device.

## Dependencies

- External prerequisites: Flutter SDK, Rust toolchain (`cargo` and Android NDK targets), Android SDK, and a physical Android test device with TikTok (`com.zhiliaoapp.musically`), Instagram (`com.instagram.android`), and Facebook (`com.facebook.katana`) installed.

## Tasks

- [x] Initialize the Flutter project (`pubspec.yaml`, `lib/`, `android/`) with `flutter_riverpod`, `fl_chart`, `flutter_animate`, `lucide_icons`, `flutter_rust_bridge`, and bundled Nunito font files (`assets/fonts/Nunito-{Regular,SemiBold,Bold,ExtraBold,Black}.ttf`).
- [x] Initialize the Rust library crate (`rust/Cargo.toml`, `rust/src/lib.rs`) with `rusqlite` (bundled SQLite), `serde`, `uniffi`, and `flutter_rust_bridge` configuration, plus the `bindings/` output directory.
- [x] Configure `android/app/src/main/AndroidManifest.xml` with narrow `<queries>` for `com.zhiliaoapp.musically`, `com.instagram.android`, and `com.facebook.katana`, `AccessibilityService` metadata (`res/xml/accessibility_service_config.xml`), `PACKAGE_USAGE_STATS`, cloud-backup exclusions (`android:allowBackup="false"`, `res/xml/data_extraction_rules.xml`, `res/xml/backup_rules.xml`), and explicitly omit `android.permission.INTERNET`.
- [x] Implement `android/app/src/main/kotlin/.../permissions/PermissionChecker.kt` to check Usage Access and `AccessibilityService` connection state and launch Android Usage Access / Accessibility settings intents (including restricted-settings guidance for sideloaded APKs).
- [x] Implement `android/app/src/main/kotlin/.../tracking/DoomscrollAccessibilityService.kt` filtering `TYPE_WINDOW_STATE_CHANGED`, `TYPE_WINDOW_CONTENT_CHANGED`, and `TYPE_VIEW_SCROLLED` to the three target package IDs and stripping all text/content payloads into a sanitized `NormalizedEvent` model.
- [x] Implement `android/app/src/main/kotlin/.../tracking/UsageStatsHelper.kt` to reconcile foreground app state via `UsageStatsManager` and screen on/off state via `PowerManager` and a screen broadcast receiver.
- [x] Add a debug-only `SignalInspector.kt` logger in `android/app/src/main/kotlin/.../tracking/` to capture sanitized package name, window class, view IDs, container structure, and scroll deltas/indices without storing user text or video content.
- [x] Run the PoC on a physical Android device across TikTok (For You / Following vs. inbox, search, profile), Instagram (Reels vs. DMs, Stories, regular feed), and Facebook (Reels vs. news feed, Marketplace, messages), and document usable and missing signals (plus device model, Android version, and app versions) in `docs/architecture/detection-signals.md`.
- [x] Update `CLAUDE.md` and `docs/guides/setup.md` with the real project structure, toolchain prerequisites, and build/test commands.

## Done when

- [x] `flutter analyze` and `cargo check --manifest-path rust/Cargo.toml` exit 0.
- [x] Debug APK installs on the physical Android device and logs sanitized events for TikTok, Instagram, and Facebook without capturing text or media content.
- [x] `docs/architecture/detection-signals.md` records concrete feed vs. non-feed signals, missing signals, and target device/app versions.
- [x] Merged `AndroidManifest.xml` contains no `android.permission.INTERNET` and enforces backup exclusions.

## Status Notes

- **2026-12-10:** Started Phase 1 execution on local toolchain (Flutter 3.41.9, Dart 3.11.5, Rust 1.98.1, OpenJDK 21, Android SDK 36.1, NDK 28.2.13676358) with physical device `Xiaomi 2506BPN68G` (Android 17 / API 37).
- **2026-12-10 (Tasks 1–7 verified):**
  - Flutter (`doomscroll_tracker`), `bindings/` (`doomscroll_bindings`), bundled static Nunito TTFs (400–900), and Rust `doomscroll_core` (`rusqlite` bundled, `serde`, `uniffi`, `flutter_rust_bridge =2.13.0`) scaffolded and passing `flutter analyze`, `flutter test`, `cargo check`, and `cargo test`.
  - Zero-`INTERNET` manifests (`main`, `debug`, `profile` + `tools:node="remove"`), backup exclusions (`allowBackup="false"`, `backup_rules.xml`, `data_extraction_rules.xml`), narrow `<queries>` (global `com.zhiliaoapp.musically` + regional `com.ss.android.ugc.trill`, `com.instagram.android`, `com.facebook.katana`), Kotlin PoC (`PermissionChecker`, `NormalizedEvent`, `EventSanitizer`, `UsageStatsHelper`, `SignalInspector`, `DoomscrollAccessibilityService`), and Kotlin JUnit tests (`.\gradlew.bat testDebugUnitTest`) all pass; debug APK built and merged debug/release manifests audited.
- **2026-12-10 (Tasks 8–9 & Done-when verified):**
  - Installed `app-debug.apk` onto `Xiaomi 2506BPN68G` (Android 17 / API 37, HyperOS `OS3.0` `CP2A.260605.016`) and captured 1,137 sanitized events across TikTok (`com.ss.android.ugc.trill` `48.0.4`, 232 events), Instagram (`com.instagram.android` `457.0.0.55.73`, 481 events), and Facebook (`com.facebook.katana` `589.0.0.103.55`, 424 events) with zero user text/media keys.
  - Documented findings in `docs/architecture/detection-signals.md` (linked in `docs/README.md`) and updated `CLAUDE.md` (94 lines, hook exit 0), `docs/guides/setup.md`, and `graphify-out/`.
  - Final checks all exited 0: `flutter analyze`, `flutter test`, `cargo check --manifest-path rust/Cargo.toml`, `cargo test --manifest-path rust/Cargo.toml`, `.\gradlew.bat testDebugUnitTest processReleaseManifest`, merged manifest audit (`INTERNET=False`, backup exclusions active), and `graphify update .`.

---

[Next: Phase 2 →](./phase-2.md)
