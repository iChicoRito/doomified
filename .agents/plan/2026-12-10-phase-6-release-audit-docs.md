# Execution Plan: Commit Phase 5 & Execute Phase 6

Follow `CLAUDE.md`, `.claude/rules/`, and `implement-phase`.

## Step 1: Commit Phase 5 Changes
Stage all Phase 5 files and commit with the exact approved message (no Co-Authored-By or AI author lines):
```powershell
git add android/app/src/main/kotlin/com/doomscroll/tracker/MainActivity.kt android/app/src/main/kotlin/com/doomscroll/tracker/launcher/ lib/main.dart lib/modals/ lib/providers/ lib/screens/ lib/services/ lib/sheets/ lib/widgets/ lib/design_system/widgets/duo_overlays.dart test/widget_test.dart test/features/ docs/implementation-plan/doomscroll-tracker/phase-5.md .agents/plan/2026-12-10-phase-5-dashboard-launcher-settings.md
git commit -m "feat(app): implement phase 5 dashboard, launcher, settings, and setup"
git log -1 --stat
```

## Step 2: Phase 6 Pre-Code Setup
1. Save this plan verbatim to `.agents/plan/2026-12-10-phase-6-release-audit-docs.md`.
2. Update `docs/implementation-plan/doomscroll-tracker/phase-6.md`: set `**Status:** 🟡 In Progress` and add a dated status note (`2026-12-10`).

## Step 3: Build Release APK & Audit Privacy / Storage
1. Run `flutter build apk --release` and confirm exit code 0 and that `build/app/outputs/flutter-apk/app-release.apk` exists (record its size in MB).
2. Inspect `build/app/intermediates/merged_manifests/release/processReleaseManifest/AndroidManifest.xml` (using PowerShell `Select-String` or `read_file`) to confirm:
   - Zero occurrences of `android.permission.INTERNET`
   - `android:allowBackup="false"`
   - `android:dataExtractionRules="@xml/data_extraction_rules"` and `android:fullBackupContent="@xml/backup_rules"`
   - Narrow `<queries>` limited to TikTok, Instagram, Facebook, and `PROCESS_TEXT`
3. Verify `android/app/src/main/res/xml/backup_rules.xml` and `android/app/src/main/res/xml/data_extraction_rules.xml` exclude databases/sharedprefs.
4. Audit `pubspec.yaml`, `rust/Cargo.toml`, and `android/app/build.gradle.kts` to confirm zero analytics, crash-reporting, or network SDKs.

## Step 4: Run All Automated Test Suites
1. `cargo test --manifest-path rust/Cargo.toml`
2. `flutter analyze`
3. `flutter test`
4. `$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"; Push-Location android; .\gradlew.bat testDebugUnitTest; Pop-Location`

## Step 5: Check ADB Device Availability
Run `$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"; & $adb devices -l`:
- If a device is attached, sideload `build/app/outputs/flutter-apk/app-release.apk` (`& $adb install -r build/app/outputs/flutter-apk/app-release.apk`) and verify install exit code 0.
- If no device is attached, record clearly in `docs/guides/testing.md` and `phase-6.md` that physical-device acceptance tests and sideload verification are pending a connected device (do NOT tick device-only checkboxes!).

## Step 6: Finalize Documentation
1. Update `README.md`: replace the default Flutter template with clear, plain-English project docs (overview, local-only privacy guarantees, architecture summary, prerequisites, build/test commands, sideloading & Android 13+ restricted-settings setup, known limitations).
2. Update `docs/architecture/overview.md` and `docs/architecture/data-flow.md`: remove outdated "pre-implementation / planned" wording and accurately reflect the implemented Phases 1–5 architecture (Flutter + Riverpod + `DuoTheme`, Kotlin `AccessibilityService`/`AppLauncher`/`RustEventDispatcher`, Rust `doomscroll_core` + Rusqlite WAL).
3. Update `docs/guides/testing.md`: document all automated test suites (Rust 16, Flutter 13, Kotlin JUnit), the release APK size and Storage/Privacy audit results, and the Phase 6 physical-device acceptance test matrix (clearly marking verified vs. pending-device items).
4. Update `CLAUDE.md` line 3 status summary to reflect Phases 1–5 complete and Phase 6 release APK & privacy audit verified (keep `CLAUDE.md` strictly under 200 lines).

## Step 7: Update Graphify & Phase 6 Checkboxes
1. Run `graphify update .` (if on PATH).
2. Update `docs/implementation-plan/doomscroll-tracker/phase-6.md`:
   - Tick ONLY the tasks and "Done when" items actually verified (Storage & Privacy audit, automated suites, docs finalized, release APK build if device not connected keep sideload/device checks unchecked and status `🟡 In Progress`; only set `✅ Done` if device was connected and all checks passed).
   - Add a dated status note with exact command results, APK path/size, and what remains (physical device connection for manual acceptance matrix).
3. Do NOT commit Phase 6 changes. Report clearly what was committed (Phase 5), what was verified in Phase 6, and what requires a connected Android device.

## Re-plan if:
- `flutter build apk --release` fails due to R8/ProGuard, NDK, or signing issues.
- The merged release `AndroidManifest.xml` unexpectedly contains `android.permission.INTERNET`.
