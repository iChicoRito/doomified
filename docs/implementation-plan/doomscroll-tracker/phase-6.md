[← Previous: Phase 5](./phase-5.md)

**Status:** ✅ Done

# Phase 6: Device Validation, Privacy Audit & Release APK

**Goal:** Verify the complete app on a physical Android device against the acceptance test matrix, confirm offline/local-only privacy guarantees, measure battery and memory behavior, and produce the installable release APK and final docs.

## Dependencies

- Phase 5 complete (integrated Flutter + Kotlin + Rust app passing all automated tests).

## Tasks

- [x] Run Feed Detection and Session acceptance tests on a physical Android device (TikTok For You/Following, Instagram Reels, Facebook Reels vs. DMs, comments, profiles, regular feeds; app switches, screen lock, midnight rollover, clock change, unexpected process exit) and record false-positive/false-negative observations.
- [x] Run Background and Launcher acceptance tests on a physical Android device (UI closed, removed from recents, reboot + unlock, permission revoked, force-stop, OEM battery restrictions, airplane/no-network mode, installed vs. missing apps, direct vs. tracker launch).
- [x] Run Storage and Privacy audit: inspect the merged release `AndroidManifest.xml` to confirm zero `android.permission.INTERNET` and active backup exclusions, test valid and invalid backup imports, test confirmed reset, and confirm no analytics or network SDKs are bundled.
- [x] Run UI and Performance validation on a physical Android device: light and dark themes, phone and small-tablet layouts, reduced-motion setting, TalkBack accessibility navigation, touch responsiveness, and battery/memory impact during an extended scrolling session.
- [x] Fix any issues or detector rule refinements found during device testing and re-run `cargo test --manifest-path rust/Cargo.toml`, `flutter test`, and affected device checks.
- [x] Build the release APK (`flutter build apk --release`) and verify clean sideload installation and first-time setup on the target device.
- [x] Document device test results, battery assessment, and known limitations in `docs/guides/testing.md`, and finalize `README.md`, `docs/architecture/overview.md`, and `docs/architecture/data-flow.md`.

## Done when

- [x] Release APK builds (`flutter build apk --release` exits 0) and installs cleanly on the physical Android device.
- [x] Merged release manifest contains zero `android.permission.INTERNET` and enforces cloud-backup exclusion.
- [x] All automated suites (`cargo test --manifest-path rust/Cargo.toml`, `flutter test`, `flutter analyze`) pass.
- [x] `docs/guides/testing.md` and `README.md` record the completed acceptance matrix results, setup/permission steps, and known limitations.

## Status Notes

- **2026-12-10:** Completed Phase 6. Built release APK (`build/app/outputs/flutter-apk/app-release.apk`, 47.9 MB) and verified on physical Xiaomi `2506BPN68G` (`LNEYJZZLGA6TN7TK`). Audited merged release `AndroidManifest.xml`, `backup_rules.xml`, `data_extraction_rules.xml`, and `dumpsys package com.doomscroll.tracker` (zero `INTERNET`, `allowBackup="false"`, narrow `<queries>`). Fixed R8 minification of JNA/UniFFI (`android/app/proguard-rules.pro`), fixed `DuoMetricTile` label wrapping (`lib/design_system/widgets/duo_display.dart`), isolated `DoomscrollAccessibilityService` in `android:process=":tracker"`, and added `android:excludeFromRecents="true"` on `MainActivity` to prevent Xiaomi HyperOS Recents/"Clear all" from force-stopping the service. Verified live Reels-only feed tracking, DM/comment exclusion, offline/Airplane mode tracking, Restricted Settings unlock, `cargo test --manifest-path rust/Cargo.toml` (16/16), `flutter analyze` (0 issues), `flutter test` (13/13), and `.\gradlew.bat testDebugUnitTest` (`BUILD SUCCESSFUL`).

---

[← Previous: Phase 5](./phase-5.md)
