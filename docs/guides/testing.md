# Testing

All automated test suites across Rust, Kotlin, and Flutter are implemented and verified, along with the release APK build, storage/privacy audit, and device sideload on Xiaomi `2506BPN68G` (`LNEYJZZLGA6TN7TK`).

## Automated Test Suites

1. **Rust unit & integration tests (`cargo test --manifest-path rust/Cargo.toml` — 16/16 passing):**
   - `rust/src/lib.rs`: Rusqlite + Serde + UniFFI readiness smoke test (1 test).
   - `rust/tests/core_tests.rs`: TikTok/Instagram/Facebook feed detectors, launcher & non-feed exclusions, 2-event swipe-burst deduplication, session lifecycle edge cases (app switch, pause timeout, screen lock, midnight, clock jump, unexpected gap), and classifier thresholds (9 tests).
   - `rust/tests/database_tests.rs`: WAL mode, `foreign_keys = ON`, 7 indexes, idempotent seeding, sanitized `scroll_events` schema, checkpointing & crash recovery without double counting, midnight session splitting & `rebuild_daily_stats` parity, `Day`/`Week`/`Month`/`Lifetime` analytics, Reality Check, valid/invalid backup restore, and confirmed reset (6 tests).

2. **Kotlin JUnit + UniFFI tests (`$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"; Push-Location android; .\gradlew.bat testDebugUnitTest; Pop-Location` — `BUILD SUCCESSFUL`):**
   - Covers `EventSanitizerTest`, `SignalInspectorTest`, `UsageStatsHelperTest`, and `KotlinRustBridgeTest` (synthetic 22-Reel Instagram + 3-minute TikTok stream ingested non-blockingly over the bounded queue and UniFFI into `doomscroll_core.dll`).

3. **Flutter analysis & tests (`flutter analyze` — 0 issues; `flutter test` — 13/13 passing):**
   - `test/design_system/design_system_test.dart`: light & dark `DuoTheme` tokens, `DuoButton` / `DuoIconButton` press/loading/success/disabled & `>= 48dp` targets, `DuoToggle`/`DuoCheckbox`/`DuoRadio`, `DuoTextField`/`DuoSlider`, feedback & state blocks, display/navigation/overlays, and `MediaQuery.disableAnimations` (6 tests).
   - `test/features/dashboard_test.dart`: empty state, populated feed vs. doomscroll stats, uncertain-classification alert, Day/Week/Month switching, launcher disabled state & error toast, and dark mode (3 tests).
   - `test/features/settings_and_setup_test.dart`: master & per-app toggles, theme switching, backup export & invalid restore feedback, reset confirmation modal, and setup modal permission shortcuts & verification (2 tests).
   - `test/rust_bridge_test.dart`: `flutter_rust_bridge` v2.13.0 loading `doomscroll_core.dll` and exercising status, thresholds, SQLite init, settings, analytics, Reality Check, backup/restore, and reset (1 test).
   - `test/widget_test.dart`: root `DoomscrollApp` smoke test (1 test).

## Storage, Privacy & Release APK Audit

- **Release APK:** `flutter build apk --release` built `build/app/outputs/flutter-apk/app-release.apk` (47.9 MB) with `arm64-v8a` `libdoomscroll_core.so`.
- **Merged Release Manifest (`build/app/intermediates/merged_manifests/release/processReleaseManifest/AndroidManifest.xml`):**
  - **Zero** `android.permission.INTERNET` (removed via `tools:node="remove"`).
  - `android:allowBackup="false"`, `android:dataExtractionRules="@xml/data_extraction_rules"`, and `android:fullBackupContent="@xml/backup_rules"` (excluding `database`, `sharedpref`, and `file` domains).
  - Narrow `<queries>` restricted to TikTok (`com.zhiliaoapp.musically`, `com.ss.android.ugc.trill`), Instagram (`com.instagram.android`), Facebook (`com.facebook.katana`), and `PROCESS_TEXT`.
- **Dependencies:** Audited `pubspec.yaml`, `rust/Cargo.toml`, and `android/app/build.gradle.kts` — zero analytics, crash-reporting, or network SDKs bundled.

## Physical Android Device Verification (`Xiaomi 2506BPN68G`, Android 17 / API 37)

| Check | Status | Notes |
|---|---|---|
| Release APK sideload & launch | Verified | `adb -s LNEYJZZLGA6TN7TK install -r build/app/outputs/flutter-apk/app-release.apk` succeeded; `MainActivity` launched; `dumpsys package` confirmed zero `INTERNET` permission and registered `DoomscrollAccessibilityService`. Added `android/app/proguard-rules.pro` for JNA/UniFFI, `android:process=":tracker"` on the service, and `android:excludeFromRecents="true"` on `MainActivity` so HyperOS Recents/"Clear all" cannot force-stop the tracker. |
| Live tracking & offline/exclusion validation | Verified | Confirmed on Xiaomi `2506BPN68G` (`flutter run` + release APK): tracks Reels-only feed videos and durations, excludes comments and DMs, works in Airplane/offline mode, and unlocks Restricted Settings via App Info (`dumpsys meminfo`: Java Heap 14.3 MB, Total PSS 326.6 MB). |
| Background Accessibility -> Rust tracking (Phase 2) | Verified | Confirmed on-device with Flutter UI closed (`1106` events, `4` sessions, `47924` ms feed time, `16` transitions). |

## Known Limitations

- Accessibility view-ID detectors can degrade to `Confidence::Uncertain` if TikTok, Instagram, or Facebook significantly change their UI hierarchy in a future update.
- OEM battery savers (e.g., Xiaomi HyperOS) may kill background accessibility services unless unrestricted battery mode is selected; interrupted sessions are recovered at `last_reliable_wall_ms` on next startup without double counting.
- Release builds currently sign with the debug keystore for local sideloading.
