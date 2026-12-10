# Data flow

How one typical request moves through the system (planned flow from `docs/source/doomscroll-documentation.html` and Phases 1–5; code is not implemented yet).

### Background tracking flow (Flutter UI may be closed)

1. Android emits `TYPE_WINDOW_STATE_CHANGED`, `TYPE_WINDOW_CONTENT_CHANGED`, or `TYPE_VIEW_SCROLLED` for TikTok (`com.zhiliaoapp.musically`), Instagram (`com.instagram.android`), or Facebook (`com.facebook.katana`).
2. `DoomscrollAccessibilityService` in Kotlin strips all text, video, and message content payloads and builds a sanitized `NormalizedEvent` (reconciled with `UsageStatsHelper` foreground/screen state).
3. Kotlin pushes the `NormalizedEvent` off the main thread through a bounded queue over UniFFI into the Rust core.
4. Rust runs the versioned feed detector (excluding DMs, comments, search, profiles, Stories, and regular feeds), deduplicates scroll transitions, updates the active session state machine, and applies the rule-based classifier (`Normal`, `Casual`, `Doomscrolling`, `Extreme`, or uncertain when transition counts are unavailable).
5. Rust checkpoints session state and sanitized metadata to the local SQLite database (WAL mode, single writer).

### Dashboard read & app launch flow

6. When the user opens the app, Riverpod providers in Flutter query Rust over `flutter_rust_bridge` for today's stats, Day/Week/Month aggregates, recent sessions, Reality Check comparisons, and settings.
7. Tapping **Open** on an app card calls Kotlin over a `MethodChannel`, which checks installation and launches the target app via `PackageManager.getLaunchIntentForPackage()` while recording an optional launcher-origin marker.
