[← Previous: Phase 1](./phase-1.md) | [Next: Phase 3 →](./phase-3.md)

**Status:** ✅ Done

# Phase 2: Rust Tracking Core & Native Interop

**Goal:** Implement feed detection, transition deduplication, session lifecycle management, and doomscroll classification in Rust with unit tests, and connect Kotlin (UniFFI) and Flutter (`flutter_rust_bridge`) bindings.

## Dependencies

- Phase 1 complete (Rust crate scaffold, Kotlin `DoomscrollAccessibilityService`, and device-verified signals documented in `docs/architecture/detection-signals.md`).

## Tasks

- [x] Define core domain types in `rust/src/events.rs` (`AppId`, `NormalizedEvent`, `EventType`, `LaunchOrigin`, `Confidence`, `Classification`).
- [x] Implement versioned feed detectors in `rust/src/detectors/` (`mod.rs`, `tiktok.rs`, `instagram.rs`, `facebook.rs`) using the Phase 1 signals, explicitly excluding DMs, comments, search, profiles, Stories, and regular feeds, and returning `Confidence::Uncertain` when required signals are missing.
- [x] Implement scroll-transition deduplication in `rust/src/detectors/transitions.rs` using timestamps and scroll deltas/indices so repeated accessibility events and comment scrolls are not counted as video transitions.
- [x] Implement the session state machine in `rust/src/sessions.rs`: start on feed recognition, accumulate monotonic active time and estimated transitions, end/pause on app switch, non-feed screen, screen off, or service disconnect, and close interrupted sessions at the last reliable observation without inventing missing time.
- [x] Implement the rule-based classifier in `rust/src/classifier.rs` with configurable thresholds: `Normal` (non-feed), `Casual` (feed below threshold), `Doomscrolling` (>= 15 min AND >= 20 estimated transitions), `Extreme` (>= 60 min AND doomscroll criteria met), and an uncertain flag when transition counts are unavailable.
- [x] Write Rust unit tests in `rust/tests/core_tests.rs` covering all three detectors, non-feed exclusions, deduplication, session lifecycle edge cases (app switch, screen lock, midnight, clock change, unexpected exit), and classification rules.
- [x] Expose the event-ingestion interface via UniFFI in `rust/src/bridge_kotlin.rs` and wire `DoomscrollAccessibilityService.kt` to push sanitized events off the main thread via a bounded queue directly into Rust (without requiring the Flutter/Dart runtime).
- [x] Expose initial read and status APIs via `flutter_rust_bridge` in `rust/src/api.rs` and generate Dart bindings into `bindings/`.
- [x] Verify Kotlin-to-Rust event ingestion with a synthetic event stream test confirming non-blocking execution and expected session output.

## Done when

- [x] `cargo test --manifest-path rust/Cargo.toml` passes all detector, deduplication, session, and classifier unit tests.
- [x] Kotlin `DoomscrollAccessibilityService` sends sanitized events through UniFFI into Rust while the Flutter UI is closed.
- [x] Generated `bindings/` compiles cleanly and `flutter analyze` exits 0.

## Status Notes

- **2026-12-10:** Completed Phase 2. Implemented Rust tracking core (`events.rs`, `detectors/*`, `sessions.rs`, `classifier.rs`, `engine.rs`), UniFFI Kotlin bindings (`bridge_kotlin.rs` -> `bindings/kotlin/`) + bounded off-main-thread `RustEventDispatcher`, and `flutter_rust_bridge` v2.13.0 Dart bindings (`api.rs` -> `bindings/lib/`). Verified zero-`INTERNET` merged manifests and live background tracking on Xiaomi `2506BPN68G` (`LNEYJZZLGA6TN7TK`, Android 17 / API 37) with Flutter UI closed (`cache/rust_tracking_snapshot.json`: `1106` events ingested, `4` completed sessions, `47924` ms feed time, `16` estimated transitions).

---

[← Previous: Phase 1](./phase-1.md) | [Next: Phase 3 →](./phase-3.md)
