[← Previous: Phase 5](./phase-5.md)

**Status:** 🔲 Not Started

# Phase 6: Device Validation, Privacy Audit & Release APK

**Goal:** Verify the complete app on a physical Android device against the acceptance test matrix, confirm offline/local-only privacy guarantees, measure battery and memory behavior, and produce the installable release APK and final docs.

## Dependencies

- Phase 5 complete (integrated Flutter + Kotlin + Rust app passing all automated tests).

## Tasks

- [ ] Run Feed Detection and Session acceptance tests on a physical Android device (TikTok For You/Following, Instagram Reels, Facebook Reels vs. DMs, comments, profiles, regular feeds; app switches, screen lock, midnight rollover, clock change, unexpected process exit) and record false-positive/false-negative observations.
- [ ] Run Background and Launcher acceptance tests on a physical Android device (UI closed, removed from recents, reboot + unlock, permission revoked, force-stop, OEM battery restrictions, airplane/no-network mode, installed vs. missing apps, direct vs. tracker launch).
- [ ] Run Storage and Privacy audit: inspect the merged release `AndroidManifest.xml` to confirm zero `android.permission.INTERNET` and active backup exclusions, test valid and invalid backup imports, test confirmed reset, and confirm no analytics or network SDKs are bundled.
- [ ] Run UI and Performance validation on a physical Android device: light and dark themes, phone and small-tablet layouts, reduced-motion setting, TalkBack accessibility navigation, touch responsiveness, and battery/memory impact during an extended scrolling session.
- [ ] Fix any issues or detector rule refinements found during device testing and re-run `cargo test --manifest-path rust/Cargo.toml`, `flutter test`, and affected device checks.
- [ ] Build the release APK (`flutter build apk --release`) and verify clean sideload installation and first-time setup on the target device.
- [ ] Document device test results, battery assessment, and known limitations in `docs/guides/testing.md`, and finalize `README.md`, `docs/architecture/overview.md`, and `docs/architecture/data-flow.md`.

## Done when

- [ ] Release APK builds (`flutter build apk --release` exits 0) and installs cleanly on the physical Android device.
- [ ] Merged release manifest contains zero `android.permission.INTERNET` and enforces cloud-backup exclusion.
- [ ] All automated suites (`cargo test --manifest-path rust/Cargo.toml`, `flutter test`, `flutter analyze`) pass.
- [ ] `docs/guides/testing.md` and `README.md` record the completed acceptance matrix results, setup/permission steps, and known limitations.

---

[← Previous: Phase 5](./phase-5.md)
