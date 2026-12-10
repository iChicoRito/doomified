# Execution Plan: Commit Phase 4 & Implement Phase 5

Follow `CLAUDE.md`, `.claude/rules/`, and `implement-phase`.

## Step 1: Commit Phase 4 Changes
Stage Phase 4 files:
```powershell
git add lib/design_system/ test/design_system/ docs/implementation-plan/doomscroll-tracker/phase-4.md .agents/plan/2026-12-10-phase-4-design-system.md docs/source/doomscroll-design-system/
git add -u docs/source/doomscroll-design-system.html
git commit -m "feat(ui): implement phase 4 Duolingo-inspired Flutter design system"
git log -1 --stat
```

## Step 2: Phase 5 Pre-Code Setup
1. Save this plan verbatim to `.agents/plan/2026-12-10-phase-5-dashboard-launcher-settings.md`.
2. Update `docs/implementation-plan/doomscroll-tracker/phase-5.md`: set `**Status:** 🟡 In Progress` and add a dated status note (`2026-12-10`).

## Step 3: Native Android Launcher & Flutter Services
1. Create `android/app/src/main/kotlin/com/doomscroll/tracker/launcher/AppLauncher.kt`:
   - `AppLauncher(private val context: Context)`:
   - Supported apps list:
     - TikTok: canonical `com.zhiliaoapp.musically`, candidates `["com.zhiliaoapp.musically", "com.ss.android.ugc.trill"]`, displayName `"TikTok"`
     - Instagram: canonical `com.instagram.android`, candidates `["com.instagram.android"]`, displayName `"Instagram"`
     - Facebook: canonical `com.facebook.katana`, candidates `["com.facebook.katana"]`, displayName `"Facebook"`
   - `getInstalledApps(): List<Map<String, Any?>>`: for each app, check which candidate package is installed via `PackageManager.getLaunchIntentForPackage(pkg) != null` (or `getApplicationInfo`), render `getApplicationIcon(pkg)` onto a 96x96 `Bitmap` -> PNG `ByteArray`, and return `mapOf("packageName" to canonical, "resolvedPackageName" to resolved, "displayName" to displayName, "installed" to installed, "iconBytes" to pngBytes)`.
   - `launchApp(packageName: String): Map<String, Any?>`: resolve installed candidate matching `packageName`, get launch intent via `pm.getLaunchIntentForPackage(resolved)`. If null, return `mapOf("launched" to false, "error" to "App is not installed or cannot be launched")`. Otherwise call `uniffi.doomscroll_core.recordLaunchOrigin(resolved, true, SystemClock.elapsedRealtime())` (wrapped in `runCatching`), add `Intent.FLAG_ACTIVITY_NEW_TASK`, call `context.startActivity(intent)`, and return `mapOf("launched" to true, "error" to null)`.
2. Update `android/app/src/main/kotlin/com/doomscroll/tracker/MainActivity.kt`:
   - Instantiate `AppLauncher(applicationContext)`.
   - Handle `"getInstalledApps"`, `"launchApp"` (arg `"packageName"`), `"getDatabasePath"` (`File(applicationContext.filesDir, "doomscroll_tracker.db").absolutePath`), `"getDefaultBackupPath"` (`File(applicationContext.filesDir, "doomscroll_backup.json").absolutePath`).
3. Create `lib/services/native_bridge.dart`:
   - Data classes: `PermissionStatus`, `InstalledAppInfo` (`packageName`, `resolvedPackageName`, `displayName`, `installed`, `iconBytes: Uint8List?`), `LaunchResult` (`launched: bool`, `error: String?`).
   - Abstract interface `NativeBridge` + `MethodChannelNativeBridge` wrapping `MethodChannel('com.doomscroll.tracker/native')`, returning safe defaults on `MissingPluginException` / `PlatformException`.
4. Create `lib/services/rust_core_service.dart`:
   - Abstract interface `RustCoreService` exposing async methods matching Phase 3 FRB APIs (`ensureInitialized`, `getTrackingStatus`, `getAnalyticsSummary`, `getRecentSessions`, `getRealityCheck`, `getAppSettings`, `setTrackingEnabled`, `setAppTrackingEnabled`, `setClassifierThresholds`, `setThemePreference`, `exportBackupToFile`, `importBackupFromFile`, `resetAllTrackingData`).
   - `FrbRustCoreService` implementation that initializes `RustLib` + calls `initDatabase(dbPath, tzOffsetMinutes)` using `NativeBridge.getDatabasePath()` (falling back safely when running in tests without a native binary).

## Step 4: Riverpod Providers (`lib/providers/`)
1. `lib/providers/tracking_status_provider.dart`:
   - `nativeBridgeProvider` (`Provider<NativeBridge>`), `rustCoreServiceProvider` (`Provider<RustCoreService>`).
   - `TrackingOverviewState { TrackingStatusDto? tracking, PermissionStatus permissions, bool isLoading, String? error }` + `TrackingStatusNotifier extends Notifier<TrackingOverviewState>` (Riverpod 3 `NotifierProvider`) with `refresh()`.
2. `lib/providers/dashboard_provider.dart`:
   - `enum DashboardRange { day, week, month }` with `apiValue` (`"day"`, `"week"`, `"month"`).
   - `DashboardState { DashboardRange range, AnalyticsSummaryDto? summary, List<SessionSummaryDto> recentSessions, List<RealityCheckDto> realityChecks, List<InstalledAppInfo> installedApps, bool isLoading, String? error }`.
   - `DashboardNotifier extends Notifier<DashboardState>` (`NotifierProvider`) with `refresh()`, `selectRange(DashboardRange)`, and `launchApp(String packageName) -> Future<LaunchResult>`.
3. `lib/providers/settings_provider.dart`:
   - `SettingsState { AppSettingsDto settings, bool isLoading, bool isBusy, String? feedbackMessage, bool feedbackIsError }`.
   - `SettingsNotifier extends Notifier<SettingsState>` (`NotifierProvider`) with `load()`, `setTrackingEnabled(bool)`, `setAppTrackingEnabled(String, bool)`, `setThresholds(ClassifierThresholdsDto)`, `setThemePreference(String)`, `exportBackup()`, `importBackup()`, `resetAllData()`.
4. `lib/providers/theme_provider.dart`:
   - `themeModeProvider`: `Provider<ThemeMode>` deriving `ThemeMode.light`, `ThemeMode.dark`, or `ThemeMode.system` from `settingsProvider.settings.themePreference`.

## Step 5: Dashboard Widgets & Screen (`lib/widgets/` & `lib/screens/`)
All widgets MUST use `lib/design_system/design_system.dart` (`DuoCard`, `DuoButton`, `DuoIconButton`, `DuoChip`, `DuoBadge`, `DuoMetricTile`, `DuoProgressBar`, `DuoSegmentedControl`, `DuoAlert`, `DuoListItem`, `DuoStateBlock`, `DuoSkeleton`, `DuoToast`, `context.duoColors`, `DuoTypography`, `DuoSpacing`), never raw hex!

1. `lib/widgets/dashboard_header.dart`:
   - Displays "Doomscroll Tracker", live status `DuoChip` (`Tracking` / `Paused` / `Setup needed`), local-only `DuoChip` (`On-device only` with `LucideIcons.shieldCheck`), Refresh `DuoIconButton`, and Settings `DuoIconButton`.
2. `lib/widgets/hero_stat_card.dart`:
   - `DuoCard` displaying today's **Short-Video Feed Time** prominently (`DuoTypography.display`), an explicitly labeled **Classified Doomscrolling** readout row, a yesterday comparison `DuoChip` (`+X% vs yesterday` / `-X% vs yesterday` / `Same as yesterday` / `No yesterday data`), and a `DuoAlert(variant: DuoAlertVariant.warning)` uncertain-classification notice when `summary.hasUncertainSessions` is true.
3. `lib/widgets/quick_stats_grid.dart`:
   - 2x2 grid of `DuoMetricTile`s: **Estimated Videos**, **Sessions**, **Longest Session**, **Lifetime Damage**.
4. `lib/widgets/app_launcher_section.dart`:
   - Section title "Choose your poison" + 3 cards (TikTok, Instagram, Facebook) showing real installed icon (`Image.memory(app.iconBytes!)` or Lucide fallback icon), today's feed time + estimated video count from `summary.perApp`, and a 3D `DuoButton(label: 'Open', ...)` (disabled with `DuoButtonVariant.disabled` if `!app.installed`). On failed launch, calls `DuoToast.show(context, message: result.error ?? 'Unable to open app', variant: DuoAlertVariant.error)`.
5. `lib/widgets/activity_section.dart`:
   - `DuoSegmentedControl<DashboardRange>` (`Day`, `Week`, `Month`), native `fl_chart` `BarChart` comparing `feedMs` (in minutes, `colors.info`) and `doomscrollMs` (in minutes, `colors.danger`) across `summary.dailySeries`, plus per-app breakdown rows with `DuoProgressBar`.
6. `lib/widgets/recent_sessions_section.dart`:
   - Recent sessions list showing app name, formatted local time, duration, classification `DuoChip` (`Normal`/`Casual`/`Doomscrolling`/`Extreme`), uncertain tag when `isClassificationUncertain`, and estimated transitions (`"N videos"` or `"Counts unavailable"`). Empty state via `DuoStateBlock(variant: DuoStateBlockVariant.empty, ...)` when empty.
7. `lib/widgets/reality_check_card.dart`:
   - `DuoCard` listing local rule-based `RealityCheckDto` items (title, metric `DuoChip`, description).
8. `lib/screens/dashboard_screen.dart`:
   - Composes all sections inside `Scaffold` + `SafeArea` + `RefreshIndicator` + `ListView`. Shows `DuoSkeleton` while loading initial data, `DuoStateBlock(variant: DuoStateBlockVariant.error, actionLabel: 'Retry', ...)` on error, and opens `SettingsSheet` or `SetupModal`.

## Step 6: Settings Bottom Sheet, First-Time Setup Modal & App Shell
1. `lib/sheets/settings_sheet.dart`:
   - Shown via `DuoBottomSheet.show(context, title: 'Settings', child: const SettingsSheet())`.
   - Sections:
     - Master tracking `DuoToggle`
     - Per-app `DuoToggle`s (TikTok, Instagram, Facebook)
     - Classification threshold `DuoSlider`s: Doomscroll duration (5–60 min), Doomscroll transitions (5–100), Extreme duration (30–180 min)
     - Theme preference `DuoSegmentedControl<String>` (`system`: System, `light`: Light, `dark`: Dark)
     - Live permission/service status `DuoListItem`s (Usage Access, Accessibility Service, App Info) tapping through to Android settings via `NativeBridge`
     - Local Backup: `DuoButton` Export Backup & Restore Backup with validation feedback (`DuoAlert` / `DuoToast`)
     - Danger Zone: `DuoButton(variant: DuoButtonVariant.danger, label: 'Reset All Data')` opening a `DuoModal` confirmation dialog before calling `resetAllData()`.
2. `lib/modals/setup_modal.dart`:
   - Modal overlay (displayed via `DuoModal.show`, NOT a separate route) explaining local-only on-device tracking (no internet, no content capture), live status badges for Usage Access & Accessibility Service, guided buttons (`Open Usage Access Settings`, `Open Accessibility Settings`, `Open App Info` for sideloaded restricted settings), and a "Check Status" / auto-verify on app resume behavior that closes automatically or shows "All Set!" once both permissions are granted.
3. `lib/main.dart`:
   - `main()` runs `ProviderScope(child: DoomscrollApp())`.
   - `DoomscrollApp` (`ConsumerStatefulWidget` with `WidgetsBindingObserver`):
     - Watches `themeModeProvider`.
     - Initializes Rust DB + loads settings, tracking status, and dashboard on startup.
     - On `AppLifecycleState.resumed`, refreshes `trackingStatusProvider` and `dashboardProvider` (automatically verifying granted permissions).
     - Uses `MaterialApp(title: 'Doomscroll Tracker', theme: DuoTheme.light(), darkTheme: DuoTheme.dark(), themeMode: themeMode, home: const DashboardScreen())`.

## Step 7: Tests, Verification & Phase 5 Status Update
1. Create `test/features/dashboard_test.dart`:
   - Test empty dashboard state, populated state with feed vs. doomscroll time, uncertain-classification notice visibility, dark mode rendering, Day/Week/Month segmented switching, and launcher disabled button + failed launch error toast.
2. Create `test/features/settings_and_setup_test.dart`:
   - Test master toggle, per-app toggles, threshold sliders, theme switching, backup export/import success & validation error feedback, reset confirmation modal flow (cancel vs. confirm), and setup modal permission states + settings shortcuts.
3. Update `test/widget_test.dart` so it tests `DoomscrollApp` with fake providers cleanly.
4. Run verification:
   - `flutter analyze` (must exit 0 with zero warnings)
   - `flutter test` (must pass all design system, feature, root, and FRB tests)
   - `$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"; Push-Location android; .\gradlew.bat testDebugUnitTest; Pop-Location`
   - `graphify update .`
5. Tick verified checkboxes in `docs/implementation-plan/doomscroll-tracker/phase-5.md`, set `**Status:** ✅ Done`, and add a dated status note. Do NOT commit Phase 5 changes.

## Pitfalls to Watch
- Flutter Riverpod 3.x (`flutter_riverpod: ^3.0.0`): use `Notifier` / `NotifierProvider` (not deprecated `StateNotifierProvider` or `StateProvider`).
- `fl_chart` `BarChart`: handle empty `dailySeries` or all-zero values gracefully (`maxY = maxValue > 0 ? maxValue * 1.2 : 10.0`) so `fl_chart` never throws a division-by-zero assertion.
- `BigInt` fields on FRB DTOs (`totalFeedMs`, `totalDoomscrollMs`, `activeMs`, etc.): convert via `.toInt()` cleanly when formatting durations.
- Keep `SettingsSheet` scrollable (`SingleChildScrollView` constrained to `MediaQuery.sizeOf(context).height * 0.85`) so it never overflows on smaller screens or in widget tests.
- PowerShell 5.1: use `;` and check `$LASTEXITCODE`, never `&&`.

## Re-plan if:
- Riverpod 3.3.2 API differs unexpectedly from `Notifier` / `NotifierProvider`.
- `fl_chart` 1.1.1 API has breaking differences in `BarChartData` / `BarChartGroupData`.
- Kotlin `AppLauncher.kt` fails to compile with UniFFI `recordLaunchOrigin` or Android SDK 36.
