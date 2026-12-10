# Phase 2 Execution Plan: Rust Tracking Core & Native Interop

## Environment & Non-Negotiable Rules
- **Workspace:** `D:\Personal Files\Projects\MobApps\doomscroll-tracker`
- **Shell:** Windows PowerShell 5.1 (NEVER use `&&` or `||`; use `;` and check `$LASTEXITCODE`).
- **Toolchains:**
  - Flutter `3.41.9` / Dart `3.11.5` (`flutter_rust_bridge` Dart package resolved to `2.13.0` in `pubspec.lock`).
  - Rust `1.98.1` (`aarch64-linux-android`, `armv7-linux-androideabi`, `x86_64-linux-android`, `x86_64-pc-windows-msvc` all installed).
  - JDK 21: ALWAYS set `$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"` before running `.\gradlew.bat`.
  - Android NDK: `C:\Users\marka\AppData\Local\Android\Sdk\ndk\28.2.13676358\toolchains\llvm\prebuilt\windows-x86_64\bin` (`aarch64-linux-android26-clang.cmd`, `armv7a-linux-androideabi26-clang.cmd`, `x86_64-linux-android26-clang.cmd`, `llvm-ar.exe`).
  - Connected Physical Device: `LNEYJZZLGA6TN7TK` (`Xiaomi 2506BPN68G`, `arm64-v8a`, Android 17 / API 37, HyperOS `OS3.0`).
- **Scope & Project Rules:**
  - Implement ONLY `docs/implementation-plan/doomscroll-tracker/phase-2.md`. Do NOT touch Phase 3 SQLite tables/migrations or Phase 4–5 design system/dashboard files.
  - Save the plan first to a NEW file `.agents/plan/2026-12-10-phase-2-rust-tracking-core-interop.md` (do NOT overwrite the Phase 1 plan file).
  - Keep `CLAUDE.md` strictly under 200 lines (pipe JSON stdin when checking `.claude/hooks/check-claude-md.js`: `'{"tool_input":{"file_path":"CLAUDE.md"}}' | node .claude/hooks/check-claude-md.js`).
  - Maintain zero `android.permission.INTERNET` in merged `debug` and `release` `AndroidManifest.xml`.
  - NEVER run `git commit` unless explicitly asked.

---

## Ordered Execution Steps

### Step 0: Save Phase 2 Plan, Update `phase-2.md` Status & Install `flutter_rust_bridge_codegen` v2.13.0
1. Save this plan verbatim to `D:\Personal Files\Projects\MobApps\doomscroll-tracker\.agents\plan\2026-12-10-phase-2-rust-tracking-core-interop.md`.
2. Update `C:\Users\marka\.gemini\antigravity-cli\brain\5b034869-1b62-489e-8af6-a5402baac6b8\implementation_plan.md` (`UserFacing: true`, `RequestFeedback: false`) and `task.md` (`UserFacing: false`, `RequestFeedback: false`) for Phase 2, and track live progress with `update_steps`.
3. Update `docs/implementation-plan/doomscroll-tracker/phase-2.md` status from `🔲 Not Started` to `🟡 In Progress` and add a `## Status Notes` section at the bottom. Tick each checkbox in `phase-2.md` immediately after verifying it.
4. Download official prebuilt `flutter_rust_bridge_codegen` `v2.13.0` Windows x86_64 binary from `https://github.com/fzyzcjy/flutter_rust_bridge/releases/download/v2.13.0/flutter_rust_bridge_codegen-x86_64-pc-windows-msvc-v2.13.0.zip`, extract `flutter_rust_bridge_codegen.exe` into `C:\Users\marka\.cargo\bin\flutter_rust_bridge_codegen.exe`, delete temp zip, and verify `flutter_rust_bridge_codegen --version` outputs `2.13.0`.

---

### Step 1: Core Domain Types (`events.rs`) & Rule-Based Classifier (`classifier.rs`) (Phase 2 Tasks 1 & 5)
1. **TDD Red:** Create `rust/tests/core_tests.rs` with unit tests for:
   - `AppId::from_package_name` mapping both `com.zhiliaoapp.musically` and `com.ss.android.ugc.trill` to `AppId::TikTok`, `com.instagram.android` to `AppId::Instagram`, `com.facebook.katana` to `AppId::Facebook`, and returning `None` for other packages.
   - `classify_session`:
     - Non-feed -> `Classification::Normal`
     - Feed `< 15 min` or `< 20` transitions -> `Classification::Casual` (including `14m59s` + `30` transitions, and `30m` + `19` transitions)
     - Feed `>= 15 min` (`900_000 ms`) AND `>= 20` transitions -> `Classification::Doomscrolling`
     - Feed `>= 60 min` (`3_600_000 ms`) AND `>= 20` transitions -> `Classification::Extreme`
     - Feed `>= 60 min` with `10` transitions -> `Classification::Casual` (doomscroll transition criterion not met!)
     - Custom thresholds (e.g., `5 min` / `10` transitions / `20 min` extreme)
     - `estimated_transitions == None` (missing transition signals) -> `Classification::Casual` with `is_uncertain == true`.
2. **TDD Green:** Implement:
   - `rust/src/events.rs`: `AppId`, `EventType` (`WindowStateChanged`, `WindowContentChanged`, `ViewScrolled`, `ScreenOff`, `ForegroundChanged`, `ServiceDisconnected`), `LaunchOrigin` (`Direct`, `DashboardLauncher`), `Confidence` (`High`, `Medium`, `Uncertain`), `Classification` (`Normal`, `Casual`, `Doomscrolling`, `Extreme`), `ContainerNodeSummary`, `NormalizedEvent`. Derive `Clone, Debug, PartialEq, Eq, Serialize, Deserialize`.
   - `rust/src/classifier.rs`: `ClassifierThresholds` (`Default` = `900_000` ms, `20` transitions, `3_600_000` ms), `ClassificationOutcome { classification, is_uncertain }`, `classify_session(...)`.
   - Export modules in `rust/src/lib.rs` and confirm `cargo test --manifest-path rust/Cargo.toml` passes.

---

### Step 2: Versioned Feed Detectors (`detectors/{mod,tiktok,instagram,facebook}.rs`) & Scroll Deduplication (`detectors/transitions.rs`) (Phase 2 Tasks 2 & 3)
1. **TDD Red:** Expand `rust/tests/core_tests.rs` with real Phase 1 signal fixtures from `docs/architecture/detection-signals.md`:
   - **Launcher transition exit:** `visible_view_ids` consisting solely of `com.miui.home:id/*` resolves to `DetectedSurface::NonFeed(ExclusionReason::OutsideApp)`.
   - **TikTok (`tiktok.rs`, rule `"tiktok-v1"`, baseline `48.0.4`):**
     - For You / Following (`MainActivity`, `:id/ose` selected, `:id/viewpager` / `:id/video_player_progress` / `:id/long_press_layout`) -> `ShortVideoFeed` (`Confidence::High`; structural fallback without `:id/ose` when `ViewPager` + `:id/viewpager` / `:id/video_player_progress` present -> `Confidence::Medium`).
     - Exclusions: Comments (`:id/ucx` or `:id/tv_reply_comment_title`), Inbox (`:id/osf` selected), Search (`TikTokHostActivity` or `:id/qbp`), Profile (`:id/osg` selected or `GridView` `:id/igs`).
     - Missing signals (empty `visible_view_ids` and no class/source clues) -> `DetectedSurface::Unknown` with `Confidence::Uncertain`.
   - **Instagram (`instagram.rs`, rule `"instagram-v1"`, baseline `457.0.0.55.73`):**
     - Reels (`:id/clips_viewer_view_pager` or `:id/clips_tab` selected + `clips_*` views) -> `ShortVideoFeed` (`Confidence::High`).
     - Exclusions: Stories (`:id/reel_viewer_root` / `reel_viewer_header` MUST be excluded as `Stories` even when `swipeable_tab_view_pager` is present!), DMs (`:id/direct_tab` selected), regular Home feed (`:id/feed_tab` selected or `row_feed_photo_imageview`), Search (`:id/search_tab` selected), Profile (`:id/profile_tab` selected), Comments (`ViewScrolled` on `android:id/list` with `|dY| > 0`).
     - Missing signals -> `Confidence::Uncertain`.
   - **Facebook (`facebook.rs`, rule `"facebook-v1"`, baseline `589.0.0.103.55`):**
     - 1-item full-card vertical snap `ViewScrolled` (`RecyclerView`, `source_view_id == None`, `0 <= to_index - from_index <= 1`, `item_count <= 15`, `|dY| >= 600` or rapid settle pair) -> `ShortVideoFeed` (`Confidence::Medium`).
     - Exclusions: News Feed (`source_view_id == Some("android:id/list")` or multi-item span `to_index - from_index >= 2`), Comments/Marketplace lists (`visible_view_ids == ["android:id/content"]` or `item_count > 15` with multi-row span).
     - Static `FbMainTabActivity` with only `["android:id/list"]` and unlabelled `ActionBar$Tab` when no Reels session is active -> `DetectedSurface::Unknown` with `Confidence::Uncertain`.
   - **Transition deduplication (`transitions.rs`):**
     - TikTok 2-event snap+settle (`dY=2367` then `dY=194` 2s later; rapid flick pairs `2423+138`, `2458+103`, `2079+482` 15–35ms apart) -> counts exact 1 transition per video swipe (`SNAP_THRESHOLD_PX = 1400`, trailing settle `< 900 px` within `450 ms` absorbed).
     - TikTok horizontal tab swipe (`HorizontalScrollView`, `dX=356, dY=0`) -> `0` transitions.
     - Instagram 2-event settle bursts (`idx=1->1 dY=1517` + `idx=1->1 dY=869`, then `idx=2->2 dY=1649` + `idx=2->2 dY=737`) -> counts exact 1 transition per distinct settled `to_index`; background `android:id/list` (`idx=0->6/24`) while on `clips_tab` -> `0` transitions.
     - Facebook 2-event settle bursts (`idx=1->2 dY=1477` + `idx=2->2 dY=949`, then `idx=2->3 dY=1439` + `idx=3->3 dY=986`) -> counts exact 1 transition per distinct `to_index`.
     - Comment `RecyclerView` scrolls -> `0` transitions.
2. **TDD Green:** Implement `rust/src/detectors/{mod,tiktok,instagram,facebook,transitions}.rs` and confirm `cargo test --manifest-path rust/Cargo.toml` passes.

---

### Step 3: Session State Machine (`sessions.rs`) & Shared Tracking Engine (`engine.rs`) (Phase 2 Tasks 4 & 6)
1. **TDD Red:** Add session lifecycle edge-case tests to `rust/tests/core_tests.rs`:
   - Starts session only on `ShortVideoFeed` recognition (not on DMs/Home feed or `Confidence::Uncertain` static Facebook screen).
   - Accumulates monotonic `active_ms` from `elapsed_realtime_ms` and deduplicated `estimated_transitions`.
   - App switch (`TikTok` -> `Instagram`) closes TikTok session at the switch timestamp and starts Instagram session.
   - Non-feed screen inside same app (e.g., opening Comments for 10s then returning to Reels) pauses active time (`0 ms` added during Comments, `0` comment transitions added) and resumes cleanly; staying on non-feed screen longer than `intra_app_pause_timeout_ms` (`30_000 ms`) closes the session at `paused_at_elapsed_ms` (`last_reliable_elapsed_ms`) without inventing extra active time.
   - Screen off (`is_screen_interactive == false` or `on_screen_off`) and service disconnect (`on_service_disconnected`) immediately close the session.
   - Midnight rollover (`23:50` wall clock -> `00:10` wall clock, `20 min` monotonic elapsed, `25` transitions) remains one continuous `Doomscrolling` session.
   - System clock jump (`wall_clock_epoch_ms` jumping backward 2 hours or forward 5 hours mid-session) does not alter `active_ms` or classification.
   - Unexpected exit / unmonitored silent gap (`> max_silent_gap_ms = 300_000 ms` or `close_interrupted()`) closes the prior session at `last_reliable_elapsed_ms` without inventing missing time across the gap.
2. **TDD Green:** Implement `rust/src/sessions.rs` and `rust/src/engine.rs` (`TrackingEngine` + `global_engine() -> &'static Mutex<TrackingEngine>`).
3. Run `cargo test --manifest-path rust/Cargo.toml` and confirm all unit and integration tests pass. Tick Tasks 1–6 and `Done when` #1 in `docs/implementation-plan/doomscroll-tracker/phase-2.md`.

---

### Step 4: UniFFI Bridge (`bridge_kotlin.rs`), Android NDK `.so` Build, Bounded Kotlin Queue & Synthetic Stream Test (Phase 2 Tasks 7 & 9)
1. **Configure UniFFI CLI & Kotlin FFI exports:**
   - Update `rust/Cargo.toml`: set `uniffi = { version = "0.28", features = ["cli"] }` and add:
     ```toml
     [[bin]]
     name = "uniffi-bindgen"
     path = "src/bin/uniffi_bindgen.rs"
     ```
   - Create `rust/src/bin/uniffi_bindgen.rs`: `fn main() { uniffi::uniffi_bindgen_main() }`.
   - Implement `rust/src/bridge_kotlin.rs` exposing UniFFI-compatible records (`KotlinNodeSummary`, `KotlinNormalizedEvent`, `KotlinSessionSummary`, `KotlinTrackingSnapshot`) and `#[uniffi::export]` functions (`kotlin_bridge_ready`, `ingest_normalized_event`, `notify_screen_state`, `notify_foreground_app`, `notify_service_disconnected`, `record_launch_origin`, `get_tracking_snapshot`, `reset_tracking_state`) backed by `crate::engine::global_engine()`.
   - Run `cargo build --manifest-path rust/Cargo.toml` (produces `rust\target\debug\doomscroll_core.dll`) and generate Kotlin bindings:
     `cargo run --manifest-path rust/Cargo.toml --bin uniffi-bindgen -- generate --library rust/target/debug/doomscroll_core.dll --language kotlin --out-dir bindings/kotlin --no-format`
2. **Configure Android NDK cross-compilation & Gradle JNA integration:**
   - Create `rust/.cargo/config.toml` pointing `[target.aarch64-linux-android]`, `[target.armv7-linux-androideabi]`, and `[target.x86_64-linux-android]` linkers + `[env]` `CC_*` and `AR_*` to `C:/Users/marka/AppData/Local/Android/Sdk/ndk/28.2.13676358/toolchains/llvm/prebuilt/windows-x86_64/bin/{aarch64-linux-android26-clang.cmd, armv7a-linux-androideabi26-clang.cmd, x86_64-linux-android26-clang.cmd, llvm-ar.exe}`.
   - Verify Android NDK compilation:
     `cargo build --manifest-path rust/Cargo.toml --target aarch64-linux-android --release`
     and copy `rust\target\aarch64-linux-android\release\libdoomscroll_core.so` to `android\app\src\main\jniLibs\arm64-v8a\libdoomscroll_core.so`.
   - Add `android/app/src/main/jniLibs/` to `.gitignore`.
   - Update `android/app/build.gradle.kts`:
     - Add `testImplementation("net.java.dev.jna:jna:5.14.0@jar")` (put BEFORE `implementation` or configure unitTest classpath so Windows `jnidispatch.dll` inside `jna-5.14.0.jar` is used in JVM JUnit tests) and `implementation("net.java.dev.jna:jna:5.14.0@aar")` (bundles `libjnidispatch.so` for Android APK).
     - Configure `testOptions { unitTests.all { it.systemProperty("jna.library.path", file("../../rust/target/debug").absolutePath) } }`.
     - Register a `copyRustArm64So` / `buildRustArm64` Gradle task hooked into `preBuild` (building `--lib --target aarch64-linux-android --release` and copying `libdoomscroll_core.so` into `src/main/jniLibs/arm64-v8a/`).
3. **Implement Kotlin bounded-queue dispatcher & wire `DoomscrollAccessibilityService`:**
   - Add `appVersion: String? = null` to Kotlin `NormalizedEvent` (resolved from `PackageManager` cache).
   - Create `android/app/src/main/kotlin/com/doomscroll/tracker/bridge/RustEventDispatcher.kt`:
     - Bounded `ArrayBlockingQueue<Command>(256)` + single background daemon worker thread (`"doomscroll-rust-ingest"`).
     - Non-blocking `enqueueEvent(event: NormalizedEvent)`, `enqueueScreenState(isInteractive: Boolean, elapsedMs: Long, wallMs: Long)`, `enqueueForegroundApp(pkg: String?, elapsedMs: Long, wallMs: Long)`, `enqueueServiceDisconnected(elapsedMs: Long, wallMs: Long)`.
     - Lightweight 2-second foreground reconciliation check on a scheduled single-thread timer **active only when `lastSnapshotHasActiveSession == true`** so switching from Reels to an unmonitored app (e.g., Chrome or Home launcher) promptly notifies Rust via `notifyForegroundApp(...)` without widening `accessibility_service_config.xml`!
     - `flushForTest(timeoutMs: Long = 5_000L): Boolean` using a `CountDownLatch` `Flush` command on the queue so tests wait deterministically without sleeping.
     - In debug builds (`isDebuggable`), mirror the latest `KotlinTrackingSnapshot` summary JSON to `File(context.cacheDir, "rust_tracking_snapshot.json")` so background UI-closed tracking on physical hardware can be inspected directly via `adb shell run-as`.
   - Wire `UsageStatsHelper` screen-off broadcast and `DoomscrollAccessibilityService` (`onAccessibilityEvent`, `onUnbind`, `onDestroy`) to `RustEventDispatcher` (no Flutter engine required!).
4. **Write & run `KotlinRustBridgeTest.kt` (Phase 2 Task 9):**
   - Create `android/app/src/test/kotlin/com/doomscroll/tracker/bridge/KotlinRustBridgeTest.kt`.
   - Reset Rust state (`resetTrackingState()`), push a synthetic 300-event stream (Instagram Reels 2-event swipe bursts across 22 Reels over 18 simulated monotonic minutes + interleaved comment `android:id/list` scrolls + app switch to Chrome + TikTok 3-minute casual session + screen off) through `RustEventDispatcher`.
   - Assert caller-thread `enqueueEvent` loop for 300 events completes non-blockingly (`< 100 ms`), call `dispatcher.flushForTest()`, and assert `getTrackingSnapshot()` reports `2` completed sessions: Instagram classified as `DOOMSCROLLING` (`22` transitions, `18 min` active) and TikTok classified as `CASUAL`, with `0` transitions counted from comment scrolls!
   - Run `$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"; Push-Location android; .\gradlew.bat testDebugUnitTest; Pop-Location` -> must PASS.
   - Tick Tasks 7 & 9 in `phase-2.md`.

---

### Step 5: `flutter_rust_bridge` APIs (`api.rs`), Dart Bindings (`bindings/`), Live Device UI-Closed Verification & Docs (Phase 2 Task 8 & Done-When)
1. **Expose `flutter_rust_bridge` APIs & generate Dart bindings:**
   - Keep `rust/src/api.rs` clean of UniFFI attributes and expose FRB-friendly DTOs and synchronous/async functions reading `crate::engine::global_engine()`:
     - `TrackingStatusDto` (`tracking_enabled`, `events_ingested`, `active_session: Option<SessionSummaryDto>`, `completed_sessions_count`, `total_feed_ms`, `total_doomscroll_ms`, `total_estimated_transitions`)
     - `SessionSummaryDto` (`id`, `app_name`, `package_name`, `active_ms`, `estimated_transitions: Option<u32>`, `classification`, `is_classification_uncertain`, `confidence`, `is_active`)
     - `ClassifierThresholdsDto` (`doomscroll_min_ms`, `doomscroll_min_transitions`, `extreme_min_ms`)
     - `pub fn core_scaffold_status() -> String`
     - `pub fn get_tracking_status() -> TrackingStatusDto`
     - `pub fn get_recent_sessions(limit: u32) -> Vec<SessionSummaryDto>`
     - `pub fn get_classifier_thresholds() -> ClassifierThresholdsDto`
     - `pub fn set_classifier_thresholds(thresholds: ClassifierThresholdsDto)`
     - `pub fn set_tracking_enabled(enabled: bool)`
   - Update `bindings/pubspec.yaml` to add `dependencies: { flutter_rust_bridge: ^2.13.0, meta: ^1.16.0 }` and run `flutter pub get`.
   - Run `flutter_rust_bridge_codegen generate` (configured via `flutter_rust_bridge.yaml` to output Dart code into `bindings/lib/`).
   - Update `bindings/lib/bindings.dart` to export `api.dart` and `frb_generated.dart` (preserving `bindingsScaffoldVersion`).
2. **Connect Flutter PoC Screen & Run Dart Analyzer / Tests:**
   - Update `lib/main.dart` so on startup/resume it safely attempts `RustLib.init()` (catching FFI load errors gracefully in headless widget tests where `doomscroll_core` native library is not loaded unless initialized) and displays a **Rust Tracking Core (Phase 2)** card showing live `eventsIngested`, active/recent sessions, deduplicated Reel transitions, and classification!
   - Update/verify `test/widget_test.dart`, run `flutter analyze` (must exit 0 with zero warnings across both root and `bindings/`) and `flutter test` (must pass).
   - Tick Task 8 and `Done when` #3 in `phase-2.md`.
3. **Build Debug APK, Audit Merged Manifests & Verify UI-Closed Tracking on `Xiaomi 2506BPN68G`:**
   - Run `flutter build apk --debug` and `$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"; Push-Location android; .\gradlew.bat processReleaseManifest; Pop-Location`.
   - Audit merged debug and release `AndroidManifest.xml` files under `build\app\intermediates\merged_manifests\` to confirm JNA `@aar` introduced ZERO `android.permission.INTERNET` and backup exclusions remain active.
   - Install `build\app\outputs\flutter-apk\app-debug.apk` onto `LNEYJZZLGA6TN7TK` (`adb -s LNEYJZZLGA6TN7TK install -r ...`).
   - Check `dumpsys accessibility | grep -i -E 'Enabled services|Bound services|Crashed services'`. (If `adb install -r` caused HyperOS to require a toggle or if already bound: verify `DoomscrollAccessibilityService` is in `Bound services`; if `Crashed services` lists it, open `MainActivity` and ask the user via `ask_question` to toggle Accessibility OFF->ON once while keeping the app in Recents).
   - **Verify UI-closed tracking (`Done when` #2):**
     - Ensure `MainActivity` is NOT in the foreground (send `adb -s LNEYJZZLGA6TN7TK shell input keyevent KEYCODE_HOME`, or finish activity without `SwipeUpClean`!).
     - Launch Instagram briefly via `adb -s LNEYJZZLGA6TN7TK shell monkey -p com.instagram.android -c android.intent.category.LAUNCHER 1` (or ask user to swipe 2–3 Reels with Doomscroll Tracker closed/backgrounded) and read `adb -s LNEYJZZLGA6TN7TK shell run-as com.doomscroll.tracker cat cache/rust_tracking_snapshot.json` to prove `DoomscrollAccessibilityService` pushed sanitized events through UniFFI into Rust `libdoomscroll_core.so` while Flutter UI was closed!
4. **Update Docs, Knowledge Graph & Walkthrough:**
   - Update `CLAUDE.md` (< 200 lines; verify with `'{"tool_input":{"file_path":"CLAUDE.md"}}' | node .claude/hooks/check-claude-md.js`), `docs/guides/setup.md`, and `docs/guides/testing.md` with exact `uniffi-bindgen` and `flutter_rust_bridge_codegen` commands and Phase 2 test suites.
   - Run `graphify update .`.
   - Re-run final verification checks (`cargo test --manifest-path rust/Cargo.toml`, `flutter analyze`, `flutter test`, `.\gradlew.bat testDebugUnitTest`).
   - Mark all tasks and `Done when` items `[x]` and `**Status:** ✅ Done` in `docs/implementation-plan/doomscroll-tracker/phase-2.md`, update `task.md` and `update_steps` (all `done`), and update `C:\Users\marka\.gemini\antigravity-cli\brain\5b034869-1b62-489e-8af6-a5402baac6b8\walkthrough.md` (`UserFacing: true`, `RequestFeedback: false`). Do NOT commit.

---

## Re-plan if
- `flutter_rust_bridge_codegen` v2.13.0 and `uniffi` v0.28 have a symbol or Cargo dependency conflict inside the single `doomscroll_core` crate that cannot be resolved cleanly via module separation (`api.rs` vs `bridge_kotlin.rs`).
- JNA `5.14.0@aar` fails to load `libjnidispatch.so` or `libdoomscroll_core.so` on Android 17 (`API 37`, 16 KB page-size alignment requirement on modern Android 15+ devices! Note: NDK `28.2.13676358` defaults to 16 KB ELF segment alignment automatically, whereas if JNA `5.14.0` has a 4 KB `libjnidispatch.so` alignment rejection on Android 17, upgrade `net.java.dev.jna:jna` to `5.17.0@aar` / latest Maven Central JNA with 16 KB page alignment!).
