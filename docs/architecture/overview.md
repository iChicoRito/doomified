# Architecture overview

Doomscroll Tracker is a local-only Android application that tracks short-form video scrolling on TikTok, Instagram Reels, and Facebook Reels and lets users open those installed apps from one dashboard. It measures activity without blocking apps, manipulating feeds, or requiring user accounts or network access. The codebase is currently pre-implementation (Phase 1–6 in `docs/implementation-plan/doomscroll-tracker/` are not started yet); this overview describes the planned architecture from `docs/source/doomscroll-documentation.html` and `docs/source/doomscroll-design-system.html`.

## Parts

| Part | Folder | Job |
|---|---|---|
| Mobile UI | `lib/` (planned) | Native Flutter + Dart dashboard, custom light/dark design system (`lib/design_system/`), Riverpod state, `fl_chart`, `flutter_animate`, `lucide_icons`. No WebView. |
| Native Android | `android/` (planned) | Kotlin `AccessibilityService`, `UsageStatsManager` and screen-state helper, permission checks, and `PackageManager` app launcher. |
| Core & Storage | `rust/` (planned) | Rust feed detectors, scroll-transition deduplication, session state machine, rule-based classifier, analytics, Reality Check, backup/restore, and single-writer SQLite via Rusqlite. |
| Interop bindings | `bindings/` (planned) | Generated `flutter_rust_bridge` (Dart ↔ Rust) and UniFFI (Kotlin ↔ Rust) bindings. |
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
   │ (permissions, app launcher)      │ (queries, settings, backup, reset)
   └─────────── Flutter UI (lib/ + Riverpod) ────────────────────────────┘
```

## External services

Not used in this project. Doomscroll Tracker runs offline on-device with no backend, cloud database, analytics SDK, crash reporting service, or `android.permission.INTERNET`.

| Service | Used for |
|---|---|
| None | Local-only Android app; no external services are used. |
