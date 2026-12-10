# 0002. Layered Flutter, Kotlin, and Rust architecture

- Status: accepted
- Date: 2026-12-10

## Context

Tracking must keep running in the background when the user closes the dashboard UI or launches TikTok, Instagram, or Facebook directly from their home screen, while the UI still needs smooth native charts, theming, and responsive state.

## Decision

Split responsibilities across three layers:
- Kotlin (`android/`) owns Android OS integration (permissions, `AccessibilityService`, `UsageStatsManager`, screen state, and `PackageManager` app launching).
- Rust (`rust/`) owns feed detection, scroll-transition deduplication, session state management, classification, analytics, Reality Check, and single-writer SQLite persistence.
- Flutter (`lib/`) owns native presentation (no WebView) with Riverpod state management.

Connect Kotlin to Rust via UniFFI for background event ingestion without requiring the Flutter/Dart runtime, and connect Flutter to Rust via `flutter_rust_bridge`.

## Consequences

- Easier: Background tracking stays lightweight and independent of the Flutter UI lifecycle; domain logic and SQLite rules are unit-testable in pure Rust.
- Harder: Build and setup require coordinating three toolchains (Flutter, Android/Kotlin, and Rust with Android NDK targets) plus two FFI binding generators.
