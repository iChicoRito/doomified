# Data flow

How typical tracking and dashboard requests move through the implemented system.

### Background tracking flow (Flutter UI may be closed)

1. Android emits `TYPE_WINDOW_STATE_CHANGED`, `TYPE_WINDOW_CONTENT_CHANGED`, or `TYPE_VIEW_SCROLLED` for TikTok (`com.zhiliaoapp.musically` / `com.ss.android.ugc.trill`), Instagram (`com.instagram.android`), or Facebook (`com.facebook.katana`).
2. `DoomscrollAccessibilityService` and `EventSanitizer` in Kotlin strip all text, video, and message content payloads and build a sanitized `NormalizedEvent` (reconciled with `UsageStatsHelper` foreground/screen state).
3. `RustEventDispatcher` pushes the `NormalizedEvent` off the main thread through a bounded queue (`ArrayBlockingQueue`, capacity 256) over UniFFI into `rust/src/bridge_kotlin.rs` (initializing the shared SQLite DB at `<filesDir>/doomscroll_tracker.db` on startup).
4. Rust runs the versioned feed detector (excluding DMs, comments, search, profiles, Stories, and regular feeds), deduplicates scroll transitions, updates the active session state machine, and applies the rule-based classifier (`Normal`, `Casual`, `Doomscrolling`, `Extreme`, or uncertain when transition counts are unavailable).
5. `TrackingEngine` checkpoints active session state periodically (15s default, plus on start/state change/transition), records minimal `scroll_events` metadata, and atomically persists closed sessions and local-day-split `daily_stats` to SQLite (WAL mode, single writer).

### Dashboard read & app launch flow

6. On startup and app resume, Riverpod providers in Flutter (`lib/providers/`) initialize SQLite via `flutter_rust_bridge` (`initDatabase`) and query `getAnalyticsSummary`, `getRecentSessions`, `getRealityCheck`, and `getAppSettings`.
7. Tapping **Open** on an app card calls Kotlin `AppLauncher` over `MethodChannel('com.doomscroll.tracker/native')`, which checks installation, records a `DashboardLauncher` origin marker in Rust via UniFFI (`recordLaunchOrigin`), and launches the target app via `PackageManager.getLaunchIntentForPackage()`.
