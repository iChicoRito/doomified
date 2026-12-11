# Architecture overview

Doomified is a local-only Android application that tracks short-form video scrolling on TikTok, Instagram Reels, and Facebook Reels and lets users open those installed apps from one dashboard. It measures activity without blocking apps, manipulating feeds, or requiring user accounts or network access.

## Parts

| Part | Folder | Job |
|---|---|---|
| Mobile UI | `lib/` | Native Flutter + Dart dashboard, custom light/dark design system (`lib/design_system/`), Riverpod state (`lib/providers/`), `fl_chart`, `flutter_animate`, `lucide_icons`. No WebView. |
| Native Android | `android/` | Kotlin `DoomscrollAccessibilityService`, `EventSanitizer`, `UsageStatsHelper`, `PermissionChecker`, `AppLauncher`, off-main-thread `RustEventDispatcher`, and `TrackingNotification` (silent ongoing "Doomified is running" status, updated from Rust snapshots; needs `POST_NOTIFICATIONS` on Android 13+). |
| Core & Storage | `rust/` | Rust `doomscroll_core` crate: feed detectors, scroll-transition deduplication, session state machine, rule-based classifier, analytics, Reality Check, backup/restore, confirmed reset, and single-writer SQLite via Rusqlite (WAL). |
| Interop bindings | `bindings/` | Generated `flutter_rust_bridge` (`bindings/lib/`) and UniFFI (`bindings/kotlin/`) bindings. |
| Docs & plans | `docs/` | Source design specs (`docs/source/`), 6-phase plan (`docs/implementation-plan/doomscroll-tracker/`), and project docs. |

## How the parts connect

Kotlin owns Android OS integration, Rust owns domain logic and SQLite writes, and Flutter owns presentation. Background tracking flows directly from Kotlin into Rust without starting the Flutter/Dart runtime, while the Flutter UI queries Rust and triggers native Android actions through narrow interfaces:

```text
Android OS (AccessibilityService, UsageStatsManager, PowerManager)
   │
   ▼  sanitized NormalizedEvent (off main thread, bounded queue)
Kotlin (android/) ── UniFFI ──► Rust Core (rust/) ── Rusqlite (WAL) ──► Local SQLite
   ▲                                  ▲
   │ MethodChannel                    │ flutter_rust_bridge (bindings/)
   │ (permissions, app launcher)      │ (analytics, settings, backup, reset)
   └─────────── Flutter UI (lib/ + Riverpod) ────────────────────────────┘
```

## External services

Not used in this project. Doomified runs offline on-device with no backend, cloud database, analytics SDK, crash reporting service, or `android.permission.INTERNET`.

| Service | Used for |
|---|---|
| None | Local-only Android app; no external services are used. |
