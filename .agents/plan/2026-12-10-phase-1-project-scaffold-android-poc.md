# Phase 1 Execution Plan: Project Scaffold & Native Android PoC

## Context & Verified Environment Facts
- **Workspace:** `D:\Personal Files\Projects\MobApps\doomscroll-tracker`
- **Shell:** Windows PowerShell 5.1 (NEVER use `&&` or `||`; use `;` and check `$LASTEXITCODE`; use PowerShell cmdlets instead of POSIX utilities).
- **Toolchains:**
  - Flutter `3.41.9` / Dart `3.11.5` (`C:\Users\marka\develop\flutter\bin\flutter.bat`)
  - Rust `1.98.1` (`rustc` / `cargo` / `rustup` in `C:\Users\marka\.cargo\bin`)
  - Java / JDK: `C:\Program Files\Android\Android Studio\jbr` (NOT on default PowerShell `PATH`! Always set `$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"` before running `sdkmanager.bat` or `.\gradlew.bat` directly).
  - Android SDK: `$env:ANDROID_HOME` = `C:\Users\marka\AppData\Local\Android\Sdk` (platforms `34..36.1`, build-tools `35..37`, NDK `28.2.13676358`, ADB at `$env:ANDROID_HOME\platform-tools\adb.exe`).
- **Connected Physical Android Device (Authorized via ADB):**
  - Serial: `LNEYJZZLGA6TN7TK`
  - Device: `Xiaomi 2506BPN68G`, Android `17` (API `37`)
  - Installed target apps verified via `pm list packages`:
    - TikTok (Regional Official Play Store ID): `com.ss.android.ugc.trill` (Note: also include global `com.zhiliaoapp.musically` in manifest `<queries>`, `accessibility_service_config.xml`, and `TargetPackages` so both global and regional official TikTok builds work seamlessly!)
    - Instagram: `com.instagram.android`
    - Facebook: `com.facebook.katana`
- **Non-negotiable Project Rules:**
  - Only implement `docs/implementation-plan/doomscroll-tracker/phase-1.md`. Do NOT touch other phase files or implement Phase 2–5 features.
  - NEVER run `git commit` unless explicitly asked by the user.
  - Keep `CLAUDE.md` strictly under 200 lines (verify with `node .claude/hooks/check-claude-md.js`).
  - Omit `android.permission.INTERNET` across `main`, `debug`, and `profile` manifests (enforced with `tools:node="remove"`), enforce cloud-backup and device-transfer exclusions (`android:allowBackup="false"`, `data_extraction_rules.xml`, `backup_rules.xml`), and never read or log any user text, captions, usernames, messages, or media content.

---

## Ordered Execution Steps

### Step 0: Save Plan Files, Initialize Task Checklist & Toolchain Targets
1. Save the approved plan verbatim to `D:\Personal Files\Projects\MobApps\doomscroll-tracker\.agents\plan\2026-12-10-phase-1-project-scaffold-android-poc.md` (required by `.claude/rules/plan-before-bigger-tasks.md` before any code edits).
2. Also write `C:\Users\marka\.gemini\antigravity-cli\brain\5b034869-1b62-489e-8af6-a5402baac6b8\implementation_plan.md` (`UserFacing: true`, `RequestFeedback: false`) and `C:\Users\marka\.gemini\antigravity-cli\brain\5b034869-1b62-489e-8af6-a5402baac6b8\task.md` (`UserFacing: false`, `RequestFeedback: false`), and maintain live progress via `update_steps`.
3. Update `docs/implementation-plan/doomscroll-tracker/phase-1.md` status from `🔲 Not Started` to `🟡 In Progress` and add a `## Status Notes` section at the bottom. Update each task's checkbox (`- [x]`) and status note right after verifying that task (`implement-phase` rule).
4. Install missing Rust Android targets and accept Android SDK licenses:
   - `rustup target add aarch64-linux-android armv7-linux-androideabi x86_64-linux-android`
   - Locate `sdkmanager.bat` under `$env:ANDROID_HOME\cmdline-tools` (or run `flutter doctor --android-licenses`) with `$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"` and pipe `"y"` lines to accept all pending Android SDK licenses. Confirm `flutter doctor` shows no Android license warning.

---

### Step 1: Flutter Project, `.gitignore`, `bindings/` Pub Workspace & Bundled Nunito Fonts (Phase 1 Task 1)
1. Read `.gitignore` first so its existing 5 lines (`.claude/settings.local.json`, `CLAUDE.local.md`, `*.kit-new`) are preserved.
2. Run `flutter create --platforms=android --org com.doomscroll --project-name doomscroll_tracker .`
3. Align Android/Kotlin namespace & directories to `com.doomscroll.tracker`:
   - Move `MainActivity.kt` to `android/app/src/main/kotlin/com/doomscroll/tracker/MainActivity.kt` with `package com.doomscroll.tracker` and delete any generated `doomscroll_tracker` subfolder under `kotlin/com/doomscroll/`.
   - Merge `.gitignore` to keep the 5 original lines plus standard Flutter/Dart (`.dart_tool/`, `build/`, `.flutter-plugins*`), Android/Gradle (`android/.gradle/`, `android/local.properties`, `*.apk`, `*.aab`), and Rust (`rust/target/`) ignore entries.
4. Create `bindings/` Dart Pub Workspace member:
   - `bindings/pubspec.yaml` (`name: doomscroll_bindings`, `version: 0.1.0`, `publish_to: "none"`, `resolution: workspace`, `environment: { sdk: ^3.11.0 }`).
   - `bindings/lib/bindings.dart` (`const String bindingsScaffoldVersion = '0.1.0';`)
   - `bindings/kotlin/.gitkeep`
5. Fetch static OFL Nunito `.ttf` font weights into `assets/fonts/`:
   - Files: `Nunito-Regular.ttf` (400), `Nunito-SemiBold.ttf` (600), `Nunito-Bold.ttf` (700), `Nunito-ExtraBold.ttf` (800), `Nunito-Black.ttf` (900).
   - Fetch `https://fonts.googleapis.com/css2?family=Nunito:wght@400;600;700;800;900` with a classic TrueType User-Agent (`Mozilla/5.0 (Linux; U; Android 2.2; en-us) AppleWebKit/533.1 (KHTML, like Gecko) Version/4.0 Mobile Safari/533.1`) to parse the static `https://fonts.gstatic.com/s/nunito/...ttf` URLs for weights 400, 600, 700, 800, 900 (or fall back to `@fontsource/nunito` / Google Fonts static endpoints if needed) and download each binary.
   - Verify all 5 files exist, are `> 20000` bytes, and start with TrueType magic bytes `0x00, 0x01, 0x00, 0x00`.
6. Update root `pubspec.yaml`:
   - Configure `workspace: [bindings]`.
   - Add dependencies: `flutter_riverpod`, `fl_chart`, `flutter_animate`, `lucide_icons`, `flutter_rust_bridge`, and `doomscroll_bindings: { path: bindings }`.
   - Register the `Nunito` font family under `flutter: fonts:` mapping weights `400`, `600`, `700`, `800`, `900` to the 5 bundled `.ttf` assets.
   - Run `flutter pub get` and inspect `pubspec.lock` to record the exact resolved `flutter_rust_bridge` version string.
7. Build the minimal Phase 1 PoC Permission Harness UI (`lib/main.dart`) with TDD:
   - First write `test/widget_test.dart` asserting `ProviderScope(child: const DoomscrollPoCApp())` renders `Doomscroll Tracker`, `Usage Access`, `Accessibility Service`, and settings action buttons (`>= 48dp` height) cleanly when the native `MethodChannel` has no host handler.
   - Implement `lib/main.dart` with `ProviderScope`, `Nunito` default `fontFamily`, `WidgetsBindingObserver` refreshing permission status on `AppLifecycleState.resumed`, and `MethodChannel('com.doomscroll.tracker/native')` methods:
     - `getPermissionStatus` -> `{ usageAccessGranted: bool, accessibilityEnabled: bool, accessibilityConnected: bool, restrictedSettingsHint: bool }`
     - `openUsageAccessSettings`, `openAccessibilitySettings`, `openAppInfoSettings`
   - Include a clear note on screen for Xiaomi HyperOS / Android 13+ restricted settings.
   - Verify `flutter analyze` exits 0 and `flutter test` passes, then tick Task 1 in `phase-1.md`.

---

### Step 2: Rust Library Crate & FFI Configuration (Phase 1 Task 2)
1. Create `rust/Cargo.toml`:
   - `name = "doomscroll_core"`, `version = "0.1.0"`, `edition = "2021"`
   - `[lib]` `crate-type = ["cdylib", "staticlib", "rlib"]` (`rlib` ensures Phase 2–3 `rust/tests/` integration tests link cleanly; `cdylib`/`staticlib` support Android FFI).
   - `[dependencies]`:
     - `flutter_rust_bridge = "=<exact version from pubspec.lock>"`
     - `rusqlite = { version = "0.32", features = ["bundled"] }`
     - `serde = { version = "1.0", features = ["derive"] }`
     - `serde_json = "1.0"`
     - `uniffi = { version = "0.28" }`
2. Create `flutter_rust_bridge.yaml` at repo root (`rust_input: crate::api`, `rust_root: rust/`, `dart_output: bindings/lib/`).
3. Create `rust/src/lib.rs`, `rust/src/api.rs`, and `rust/src/bridge_kotlin.rs` (`uniffi::setup_scaffolding!()`, `#[uniffi::export] pub fn kotlin_bridge_ready() -> bool { true }`, `pub fn core_scaffold_status() -> String`), plus unit tests in `rust/src/lib.rs` testing `rusqlite::Connection::open_in_memory()` (`SELECT sqlite_version()`), `serde_json` round-trip serialization, and `kotlin_bridge_ready()`.
4. Run `cargo check --manifest-path rust/Cargo.toml` and `cargo test --manifest-path rust/Cargo.toml` (both must exit 0), then tick Task 2 in `phase-1.md`.

---

### Step 3: Zero-`INTERNET` Android Manifest, Accessibility Config & Backup Exclusions (Phase 1 Task 3)
1. Update `android/app/build.gradle.kts` (or `build.gradle`):
   - `namespace = "com.doomscroll.tracker"`, `applicationId = "com.doomscroll.tracker"`, `minSdk = 26`.
   - Add `../../bindings/kotlin` to `main` Kotlin source directories.
   - Add `testImplementation("junit:junit:4.13.2")` under `dependencies`.
2. Strip `<uses-permission android:name="android.permission.INTERNET"/>` from `android/app/src/debug/AndroidManifest.xml` and `android/app/src/profile/AndroidManifest.xml`.
3. Update `android/app/src/main/AndroidManifest.xml`:
   - Add `xmlns:tools="http://schemas.android.com/tools"`.
   - `<uses-permission android:name="android.permission.INTERNET" tools:node="remove" />`
   - `<uses-permission android:name="android.permission.PACKAGE_USAGE_STATS" tools:ignore="ProtectedPermissions" />`
   - Narrow `<queries>` for:
     - `com.zhiliaoapp.musically`
     - `com.ss.android.ugc.trill`
     - `com.instagram.android`
     - `com.facebook.katana`
   - On `<application>`:
     - `android:label="Doomscroll Tracker"`
     - `android:allowBackup="false"`
     - `android:dataExtractionRules="@xml/data_extraction_rules"`
     - `android:fullBackupContent="@xml/backup_rules"`
   - Declare `<service android:name=".tracking.DoomscrollAccessibilityService" android:permission="android.permission.BIND_ACCESSIBILITY_SERVICE" android:exported="false">` with `android.accessibilityservice.AccessibilityService` intent-filter and `@xml/accessibility_service_config` metadata.
4. Create XML resources:
   - `android/app/src/main/res/values/strings.xml` (`app_name` and local-only `accessibility_service_description`).
   - `android/app/src/main/res/xml/accessibility_service_config.xml`:
     - `android:accessibilityEventTypes="typeWindowStateChanged|typeWindowContentChanged|typeViewScrolled"`
     - `android:packageNames="com.zhiliaoapp.musically,com.ss.android.ugc.trill,com.instagram.android,com.facebook.katana"`
     - `android:accessibilityFeedbackType="feedbackGeneric"`
     - `android:notificationTimeout="100"`
     - `android:accessibilityFlags="flagReportViewIds|flagRetrieveInteractiveWindows"`
     - `android:canRetrieveWindowContent="true"`
     - `android:description="@string/accessibility_service_description"`
   - `android/app/src/main/res/xml/backup_rules.xml`: exclude `database`, `sharedpref`, and `file` domains.
   - `android/app/src/main/res/xml/data_extraction_rules.xml`: exclude `database`, `sharedpref`, and `file` domains under both `<cloud-backup>` and `<device-transfer>`.

---

### Step 4: Kotlin Permissions, Sanitized Event Pipeline, UsageStatsHelper & SignalInspector (Phase 1 Tasks 4–7)
**Pitfall to avoid in JVM Unit Tests:** Android's `testDebugUnitTest` uses stubbed `android.jar`, where calling `android.util.Log.d` or `org.json.JSONObject` directly throws `Method ... not mocked`. Keep pure formatting/sanitization/foreground-cache logic decoupled from `android.jar` static calls (use a small pure-Kotlin JSON writer and an injectable `logSink: (String, String) -> Unit = { tag, msg -> Log.d(tag, msg) }`).

1. **Write Kotlin JUnit tests FIRST** (`android/app/src/test/kotlin/com/doomscroll/tracker/tracking/`):
   - `EventSanitizerTest.kt`:
     - Allows only `com.zhiliaoapp.musically`, `com.ss.android.ugc.trill`, `com.instagram.android`, and `com.facebook.katana`; rejects `com.android.systemui`, `com.facebook.orca`, keyboards, and `null`.
     - Maps only `TYPE_WINDOW_STATE_CHANGED`, `TYPE_WINDOW_CONTENT_CHANGED`, and `TYPE_VIEW_SCROLLED`; drops all other event types.
     - `sanitizeIdentifier()` preserves valid class/resource identifiers (e.g., `androidx.viewpager2.widget.ViewPager2`, `com.instagram.android:id/clips_viewer_view_pager`) and returns `null` for strings with spaces, newlines, emojis, or arbitrary user text.
     - Structural node hierarchy builder enforces `MAX_DEPTH = 8` and `MAX_NODES = 64`.
   - `UsageStatsHelperTest.kt`:
     - Retains last known `ACTIVITY_RESUMED` foreground package across a 45-second passive video watch gap when no new `UsageEvents` arrive.
     - Updates foreground package immediately when another package emits a newer `ACTIVITY_RESUMED`, and clears/marks inactive when screen turns off.
   - `SignalInspectorTest.kt`:
     - Emits zero log lines when `isDebuggable == false`.
     - Emits valid single-line JSON with tag `DoomscrollSignal` when `isDebuggable == true`, throttles identical consecutive `WINDOW_CONTENT_CHANGED` events within 150ms, never throttles `VIEW_SCROLLED` or `WINDOW_STATE_CHANGED`, and outputs only structural keys (never text/content fields).
2. **Implement Kotlin production files** under `android/app/src/main/kotlin/com/doomscroll/tracker/`:
   - `permissions/PermissionChecker.kt`:
     - `hasUsageAccess()`: `AppOpsManager` check for `OPSTR_GET_USAGE_STATS` (`unsafeCheckOpNoThrow` on API 29+, fallback `Process.myUid()`).
     - `isAccessibilityServiceEnabled()`: checks `AccessibilityManager.getEnabledAccessibilityServiceList(AccessibilityServiceInfo.FEEDBACK_ALL_MASK)` and `Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES` for `ComponentName(context, DoomscrollAccessibilityService::class.java)`.
     - `isAccessibilityServiceConnected()`: reads `DoomscrollAccessibilityService.isConnected.get()`.
     - `needsRestrictedSettingsGuidance()`: returns `Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU && !isAccessibilityServiceEnabled()`.
     - `openUsageAccessSettings()`, `openAccessibilitySettings()`, `openAppInfoSettings()` with `FLAG_ACTIVITY_NEW_TASK` and safe fallback if package-specific URI intent fails.
   - `tracking/NormalizedEvent.kt` & `tracking/EventSanitizer.kt`:
     - `TargetPackages` (`TIKTOK_PACKAGES = setOf("com.zhiliaoapp.musically", "com.ss.android.ugc.trill")`, `INSTAGRAM_PACKAGE = "com.instagram.android"`, `FACEBOOK_PACKAGE = "com.facebook.katana"`, `ALLOWLIST`).
     - `NormalizedEvent` containing only structural/numeric metadata (`packageName`, `appLabel`, `eventType`, `elapsedRealtimeMs`, `wallClockEpochMs`, `windowClassName`, `sourceClassName`, `sourceViewId`, `isScrollable`, `scrollDeltaX`, `scrollDeltaY`, `scrollX`, `scrollY`, `maxScrollX`, `maxScrollY`, `fromIndex`, `toIndex`, `itemCount`, `visibleViewIds`, `containerHierarchy`, `foregroundPackage`, `isForegroundConfirmed`, `isScreenInteractive`).
     - NEVER call `.text`, `.contentDescription`, `.beforeText`, `.hintText`, `.paneTitle`, `.tooltipText`, `.stateDescription`, or `.parcelableData` on `AccessibilityEvent` or `AccessibilityNodeInfo`!
   - `tracking/UsageStatsHelper.kt`:
     - Queries `UsageStatsManager.queryEvents` with a 750ms cache and retains the last observed resumed foreground package across quiet watch periods (initial lookup window 60s on first call, incremental lookback thereafter).
     - Tracks `PowerManager.isInteractive` and registers/unregisters a dynamic `BroadcastReceiver` for `ACTION_SCREEN_ON`, `ACTION_SCREEN_OFF`, and `ACTION_USER_PRESENT` (using `Context.RECEIVER_NOT_EXPORTED` on API 33+).
   - `tracking/SignalInspector.kt`:
     - Checks `(context.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0`; complete no-op when false.
     - Caches target package `versionName` via `PackageManager.getPackageInfo`.
     - Logs single-line sanitized JSON to tag `DoomscrollSignal`.
   - `tracking/DoomscrollAccessibilityService.kt`:
     - Maintains `companion object { val isConnected = AtomicBoolean(false) }`.
     - Initializes `UsageStatsHelper` and `SignalInspector` in `onServiceConnected()`, sets `isConnected.set(true)`, processes events through `EventSanitizer` + `SignalInspector`, and cleans up receiver + `isConnected.set(false)` in `onUnbind()` / `onDestroy()`.
   - `MainActivity.kt`:
     - Wires `MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.doomscroll.tracker/native")` to `PermissionChecker`.
3. **Verify builds, tests, and merged manifests:**
   - Run `$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"; Push-Location android; .\gradlew.bat testDebugUnitTest; Pop-Location` -> must PASS.
   - Run `flutter build apk --debug` -> must succeed and produce `build\app\outputs\flutter-apk\app-debug.apk`.
   - Run `$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"; Push-Location android; .\gradlew.bat processReleaseManifest; Pop-Location`.
   - Audit merged debug AND release `AndroidManifest.xml` files under `build\app\intermediates\merged_manifests\`:
     - Confirm ZERO occurrences of `android.permission.INTERNET`.
     - Confirm `android:allowBackup="false"`, `android:dataExtractionRules`, and `android:fullBackupContent` are present.
   - Tick Tasks 3, 4, 5, 6, and 7 in `phase-1.md` with verification notes.

---

### Step 5: Live Physical Device PoC Execution on `Xiaomi 2506BPN68G` & Documentation (Phase 1 Tasks 8–9)
1. Query and record exact device metadata & installed social app versions via `$env:ANDROID_HOME\platform-tools\adb.exe -s LNEYJZZLGA6TN7TK`:
   - Manufacturer, model, Android version, SDK level, HyperOS/MIUI build prop (`ro.mi.os.version.name` / `ro.build.display.id`).
   - `dumpsys package com.ss.android.ugc.trill`, `dumpsys package com.instagram.android`, `dumpsys package com.facebook.katana` -> extract `versionName` and `versionCode`.
2. Install and launch the debug APK on `LNEYJZZLGA6TN7TK`:
   - `adb -s LNEYJZZLGA6TN7TK install -r build\app\outputs\flutter-apk\app-debug.apk`
   - `adb -s LNEYJZZLGA6TN7TK logcat -c` (also enlarge logcat ring buffer via `adb -s LNEYJZZLGA6TN7TK logcat -G 16M` so no `DoomscrollSignal` events roll off during the 3-app walkthrough!).
   - `adb -s LNEYJZZLGA6TN7TK shell am start -n com.doomscroll.tracker/.MainActivity`
3. Use `ask_question` to guide the user through the one-pass on-device walkthrough:
   - First, in **Doomscroll Tracker** on the Xiaomi phone:
     1. Tap **Open Usage Access Settings** -> enable Usage Access for **Doomscroll Tracker** (accept Xiaomi's 10-second warning prompt if shown).
     2. Tap **Open Accessibility Settings** (under *Downloaded apps* -> **Doomscroll Tracker**) -> enable it (if greyed out as a restricted setting, tap **Open App Info** first -> *Allow restricted settings*).
   - Next, perform the signal walkthrough across all 3 apps:
     1. **TikTok (`com.ss.android.ugc.trill`)**: Swipe 4–5 videos on **For You / Following**, open the **Comments** sheet on a video, then visit **Inbox**, **Search**, and **Profile**.
     2. **Instagram (`com.instagram.android`)**: Open the **Reels** tab and swipe 4–5 Reels, open **Comments**, then visit **Home (regular feed)**, **Stories**, and **DMs**.
     3. **Facebook (`com.facebook.katana`)**: Open **Reels** and swipe 4–5 Reels, open **Comments**, then visit **News Feed**, **Marketplace**, and **Messages**.
   - Offer options in `ask_question`:
     - `(Recommended) Done — I granted permissions and completed the TikTok, Instagram, and Facebook walkthrough`
     - `Need help enabling permissions on my Xiaomi phone`
4. Dump and inspect the captured sanitized events:
   - Run `adb -s LNEYJZZLGA6TN7TK logcat -d -v time -s DoomscrollSignal:D` and save raw sanitized capture to scratch (`C:\Users\marka\.gemini\antigravity-cli\brain\5b034869-1b62-489e-8af6-a5402baac6b8\scratch\doomscroll_signals.log`) for analysis.
   - Verify:
     - Events were captured for all 3 apps (`com.ss.android.ugc.trill`, `com.instagram.android`, `com.facebook.katana`). (If any app is missing or Accessibility wasn't connected yet, tell the user which app was missed and do one quick targeted capture via `ask_question`).
     - Zero user text, captions, usernames, or message contents exist anywhere in the captured output.
5. Write `docs/architecture/detection-signals.md` and add a link in `docs/README.md`:
   - Record target device (`Xiaomi 2506BPN68G`, Android 17 / API 37, OS build), social app package IDs (noting regional `com.ss.android.ugc.trill` vs global `com.zhiliaoapp.musically`) and exact `versionName`s.
   - Document concrete observed signals for each app:
     - **Feed indicators** (`windowClassName`, `visibleViewIds`, `sourceViewId`, pager/recycler container hierarchy).
     - **Non-feed exclusion indicators** (Inbox/DMs/Messages, Search, Profile, Stories, regular feeds, Marketplace, Comments sheets).
     - **Scroll transition signals** (`TYPE_VIEW_SCROLLED` `fromIndex`/`toIndex`/`itemCount`, `scrollDeltaY`, `scrollY`/`maxScrollY`, duplicate burst patterns).
     - **Missing / obfuscated signals & `Confidence::Uncertain` guidance for Phase 2** (e.g., obfuscated resource IDs or Litho/Compose views where view IDs are absent or indices reset).
6. Update `CLAUDE.md` and `docs/guides/setup.md` (Phase 1 Task 9):
   - Update `CLAUDE.md` with actual scaffolded folder statuses, exact commands (`flutter analyze`, `flutter test`, `cargo check --manifest-path rust/Cargo.toml`, `cargo test --manifest-path rust/Cargo.toml`, `.\gradlew.bat testDebugUnitTest`), exact toolchain versions (Flutter 3.41.9, Dart 3.11.5, Rust 1.98.1, Android SDK 36.1 / NDK 28.2.13676358, JDK 21), and note both `com.zhiliaoapp.musically` and regional `com.ss.android.ugc.trill` for TikTok.
   - Run `node .claude/hooks/check-claude-md.js` to confirm `CLAUDE.md` is well under 200 lines.
   - Update `docs/guides/setup.md` removing pre-implementation TODOs and documenting real setup, build, manifest-audit, and Xiaomi/Android 13+ permission steps.
   - Run `graphify update .` to refresh `graphify-out/` with the new Flutter, Kotlin, and Rust files.
7. Run full final verification suite:
   - `flutter analyze` (exit 0)
   - `flutter test` (exit 0)
   - `cargo check --manifest-path rust/Cargo.toml` (exit 0)
   - `cargo test --manifest-path rust/Cargo.toml` (exit 0)
   - `$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"; Push-Location android; .\gradlew.bat testDebugUnitTest; Pop-Location` (exit 0)
   - Re-verify merged manifests contain no `android.permission.INTERNET` and enforce backup exclusions.
8. Finalize `docs/implementation-plan/doomscroll-tracker/phase-1.md` (tick all verified Tasks and `Done when` items, set `**Status:** ✅ Done`) and create `C:\Users\marka\.gemini\antigravity-cli\brain\5b034869-1b62-489e-8af6-a5402baac6b8\walkthrough.md` (`UserFacing: true`, `RequestFeedback: false`). Remind the user that nothing has been committed per `.claude/rules/git.md`.

---

## Re-plan if
- `flutter create` or Gradle fails due to an unexpected Android Gradle Plugin / Kotlin version mismatch with SDK 36.1 or JDK 21 that cannot be resolved via standard `android/settings.gradle(.kts)` / `build.gradle(.kts)` configuration.
- Xiaomi HyperOS blocks `AccessibilityService` events completely even after Usage Access, Restricted Settings, and Accessibility Service are enabled by the user.
