# Doomified

Doomified is a **local-only Android app** that tracks short-form video scrolling on **TikTok**, **Instagram Reels**, and **Facebook Reels** and lets you launch those installed apps from one dashboard. It measures activity without blocking apps, manipulating feeds, or requiring user accounts or network access.

## Privacy & Local-Only Guarantees

- **Zero network access:** `android.permission.INTERNET` is explicitly removed (`tools:node="remove"`) in the Android manifest and verified absent from the merged release manifest.
- **No content capture:** `DoomscrollAccessibilityService` strips all text, video, and message payloads before sending sanitized `NormalizedEvent` metadata to Rust.
- **On-device storage only:** All sessions, sanitized scroll events, daily stats, and settings live in a local SQLite database (`doomscroll_tracker.db`, WAL mode, single writer in Rust) excluded from Android cloud backups (`android:allowBackup="false"`, `backup_rules.xml`, `data_extraction_rules.xml`).

## Architecture

| Layer | Folder | Responsibility |
|---|---|---|
| **Mobile UI** | `lib/` | Flutter + Dart app shell, Riverpod state, `DuoTheme` light/dark design system (`lib/design_system/`), `fl_chart`, dashboard, launcher cards, settings sheet, and first-time setup modal. |
| **Native Android** | `android/` | Kotlin `DoomscrollAccessibilityService`, `EventSanitizer`, `UsageStatsHelper`, `PermissionChecker`, `AppLauncher`, and bounded off-main-thread `RustEventDispatcher`. |
| **Core & Storage** | `rust/` | Rust `doomscroll_core` crate: versioned feed detectors, scroll-transition deduplication, session state machine, rule-based classifier, Rusqlite WAL persistence, local-day analytics, Reality Check, versioned JSON backup/restore, and confirmed reset. |
| **Interop Bindings** | `bindings/` | Generated `flutter_rust_bridge` v2.13.0 Dart bindings (`bindings/lib/`) and UniFFI Kotlin bindings (`bindings/kotlin/`). |

See [docs/architecture/overview.md](docs/architecture/overview.md), [docs/architecture/data-flow.md](docs/architecture/data-flow.md), and [docs/database/schema.md](docs/database/schema.md).

## Prerequisites

- Flutter `3.41.9` (Dart `3.11.5`)
- Rust `1.98.1` with Android targets (`aarch64-linux-android`, `armv7-linux-androideabi`, `x86_64-linux-android`)
- OpenJDK `21`, Android SDK `36.1.0` (`minSdk 26`, NDK `28.2.13676358`)
- See [docs/guides/setup.md](docs/guides/setup.md) for full environment setup.

## Build & Test Commands

```powershell
# Rust unit & integration tests (core detectors, sessions, classifier, SQLite, analytics, backup, reset)
cargo test --manifest-path rust/Cargo.toml

# Flutter static analysis & widget/provider/bridge tests
flutter analyze
flutter test

# Kotlin JUnit + UniFFI tests
$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"
Push-Location android; .\gradlew.bat testDebugUnitTest; Pop-Location

# Release APK (bundles arm64-v8a libdoomscroll_core.so)
flutter build apk --release
```

## Sideloading & First-Time Setup (Android 13+)

1. Install `build/app/outputs/flutter-apk/app-release.apk` onto your Android device (`adb install -r build/app/outputs/flutter-apk/app-release.apk`).
   - Upgrading from a build named Doomscroll Tracker (`com.doomscroll.tracker`)? The app ID is now `com.doomified.app`, so Android installs it as a separate app. Old tracking data stays in the old app; uninstall it and grant permissions again.
2. Open **Doomified** and tap **Complete Setup** to grant:
   - **Usage Access** (used to reconcile the foreground app).
   - **Accessibility Service** (enabled under *Downloaded apps*).
3. **Sideloaded APK Restricted Settings (Android 13+ / HyperOS):** If Accessibility is greyed out, open **App Info** (via the button in Setup or Settings) -> tap the 3-dot menu (or scroll down) -> **Allow restricted settings**, then return to Accessibility settings and enable **Doomified**.

## Known Limitations

- **UI-structure dependence:** Short-video feed detection relies on Android accessibility view IDs and container structure for TikTok, Instagram, and Facebook; future app updates may change view IDs and trigger `Confidence::Uncertain` until detector rules are updated.
- **OEM background killing (Xiaomi HyperOS / MIUI):** Swiping an app card out of Recents on HyperOS force-stops the app package and disconnects Accessibility Services. To prevent accidental swipe-kills, `MainActivity` sets `android:excludeFromRecents="true"` (open **Doomified** from your home screen/app drawer) and `DoomscrollAccessibilityService` runs in `:tracker`. Setting **Battery → No restrictions** in App Info is also recommended; any interrupted session is recovered at its last reliable observation on next startup without double counting.
- **Release signing:** The current `release` build type signs with the debug key (`signingConfigs.getByName("debug")`) for local sideloading; configure a release keystore in `android/app/build.gradle.kts` if distributing externally.
