# Plan: Fill agents-md-kit Placeholders for Doomscroll Tracker

## Context & Repo State
- This repository is **greenfield / pre-implementation**: no Flutter (`lib/`, `pubspec.yaml`), Kotlin (`android/`), Rust (`rust/`, `Cargo.toml`), or `bindings/` code exists yet. Phase 1 (`docs/implementation-plan/doomscroll-tracker/phase-1.md`) is `🔲 Not Started`.
- Authoritative project sources already in the repo:
  - `docs/source/doomscroll-documentation.html` (proposed system design)
  - `docs/source/doomscroll-design-system.html` (Duolingo-inspired light + dark design system)
  - `docs/implementation-plan/doomscroll-tracker/phase-1.md` through `phase-6.md`
  - `.agents/plan/2026-12-10-doomscroll-tracker-phased-plan.md`
- Strict constraints:
  - Only write facts found in the repo; mark missing/unverified details as `TODO: <what is missing>`; write `Not used in this project.` where a layer does not exist (HTTP API / external services).
  - Keep existing sections and headings in every template file; replace every `[PLACEHOLDER]`.
  - Keep `CLAUDE.md` under 200 lines; do NOT copy `.claude/rules/` content into `CLAUDE.md`.
  - Keep `AGENTS.md` as the short pointer to `CLAUDE.md` (do not edit it).
  - Keep `## AI agent skills` and `## Graphify (optional)` in `docs/guides/setup.md`.
  - Do NOT edit `docs/architecture/decisions/0000-template.md`, `PROMPT.md`, or any code. Do NOT commit.
  - Do NOT create folder-level `<folder>/CLAUDE.md` or `<folder>/AGENTS.md` files (suggest them in the final report instead).
  - Use plain language per `.claude/rules/plain-language.md`.

## Ordered Steps

### Step 1: Save plan copy (per `.claude/rules/plan-before-bigger-tasks.md`)
- Create `D:\Personal Files\Projects\MobApps\doomscroll-tracker\.agents\plan\2026-12-10-fill-agents-md-kit.md` with this plan verbatim before editing any kit file.

### Step 2: Fill `CLAUDE.md` (must remain < 200 lines)
Edit `D:\Personal Files\Projects\MobApps\doomscroll-tracker\CLAUDE.md`, keeping all existing headings (`# Project`, `# Rules`, `# Docs`, `# Structure`, `# Commands`, `# Setup`, `# Where things go`, `# Keeping this file small`):
- `# Project`: "Doomscroll Tracker is a local-only Android app that tracks short-form video scrolling on TikTok, Instagram Reels, and Facebook Reels and lets users launch those apps from one dashboard. It uses Flutter + Dart for the UI, Kotlin for Android OS integration, and Rust + SQLite (Rusqlite) for tracking logic and storage. Status: pre-implementation (design docs and a 6-phase plan exist; Phase 1 scaffold has not started yet)."
- `# Structure`: List actual folders (`docs/`, `docs/source/`, `docs/implementation-plan/doomscroll-tracker/`, `.claude/rules/`, `.claude/skills/`, `.agents/skills/`, `.agents/plan/`, `graphify-out/`) and clearly label the planned source folders (`lib/`, `android/`, `rust/`, `bindings/` — `(planned, Phase 1)`).
- `# Commands`: Add the planned commands from `phase-1.md`–`phase-6.md` with a note that they run once Phase 1 creates `pubspec.yaml` and `rust/Cargo.toml`:
  - Check / Lint: `flutter analyze`, `cargo check --manifest-path rust/Cargo.toml`
  - Test: `flutter test`, `cargo test --manifest-path rust/Cargo.toml`
  - Build: `flutter build apk --release`
  - `TODO: add exact flutter_rust_bridge and UniFFI codegen commands after Phase 1-2 scaffold.`
- `# Setup`: Short summary pointing to `docs/guides/setup.md`: needs Flutter SDK, Rust toolchain (`cargo` + Android NDK targets), Android SDK, and a physical Android device with TikTok, Instagram, and Facebook installed. Note `TODO: record exact SDK/NDK versions after Phase 1 scaffold.`

### Step 3: Fill `docs/architecture/overview.md` and `docs/architecture/data-flow.md`
1. Edit `D:\Personal Files\Projects\MobApps\doomscroll-tracker\docs\architecture\overview.md` keeping `# Architecture overview`, `## Parts`, `## How the parts connect`, `## External services`:
   - Intro: Explain Doomscroll Tracker (local-only Android short-form video tracker and launcher for TikTok, Instagram Reels, and Facebook Reels; measures behavior without blocking apps or requiring accounts/internet). Note this is the planned architecture (Phase 1–6 not started; source spec in `docs/source/doomscroll-documentation.html`).
   - `## Parts` table:
     - `Mobile UI` | `lib/` (planned) | Native Flutter + Dart dashboard, custom light/dark design system (`lib/design_system/`), Riverpod state, `fl_chart`, `flutter_animate`, `lucide_icons`. No WebView.
     - `Native Android` | `android/` (planned) | Kotlin `AccessibilityService`, `UsageStatsManager` / screen-state helper, permission checks, and `PackageManager` app launcher.
     - `Core & Storage` | `rust/` (planned) | Rust feed detectors, scroll-transition deduplication, session state machine, rule-based classifier, analytics, Reality Check, backup/restore, and single-writer SQLite via Rusqlite.
     - `Interop bindings` | `bindings/` (planned) | Generated `flutter_rust_bridge` (Dart ↔ Rust) and UniFFI (Kotlin ↔ Rust) bindings.
     - `Docs & plans` | `docs/` | Source design specs (`docs/source/`), 6-phase plan (`docs/implementation-plan/doomscroll-tracker/`), and project docs.
   - `## How the parts connect`: Plain-language summary + simple ASCII flow showing Kotlin owns OS integration, Rust owns domain logic and SQLite writes, and Flutter owns presentation. Emphasize that background tracking goes Kotlin → UniFFI → Rust → SQLite without needing the Flutter/Dart runtime; UI reads/writes go Flutter (Riverpod) ↔ `flutter_rust_bridge` ↔ Rust, and permissions/launching go Flutter ↔ Kotlin `MethodChannel`.
   - `## External services`: `Not used in this project.` (Local-only Android app; no backend, cloud database, analytics SDK, or `android.permission.INTERNET`.)

2. Edit `D:\Personal Files\Projects\MobApps\doomscroll-tracker\docs\architecture\data-flow.md` keeping `# Data flow`:
   - Clearly note this is the planned flow (Phase 1–5 not started).
   - Provide numbered steps for **Background tracking flow** (1–5: Android accessibility/usage event on target package → Kotlin strips all text/media into `NormalizedEvent` → pushed off main thread via UniFFI bounded queue to Rust → Rust feed detector, transition deduplicator, session state machine, and rule-based classifier update active session → Rust checkpoints to local SQLite in WAL mode; Flutter UI need not be open) and **Dashboard read & app launch flow** (6–8: User opens Flutter dashboard → Riverpod queries Rust over `flutter_rust_bridge` for SQLite stats/sessions/Reality Check → tapping Open invokes Kotlin `MethodChannel` and `PackageManager.getLaunchIntentForPackage()`, recording an optional launcher-origin marker).

### Step 4: Fill `docs/api/README.md` and `docs/api/openapi.yaml`
1. Edit `D:\Personal Files\Projects\MobApps\doomscroll-tracker\docs\api\README.md` keeping `# API conventions`:
   - State `Not used in this project.`
   - Add one plain-language line explaining Doomscroll Tracker is a local-only Android app with no HTTP API, no backend, and no `INTERNET` permission (internal cross-layer calls use `flutter_rust_bridge`, UniFFI, and Android `MethodChannel`).
   - Remove all `[PLACEHOLDER]` text.
2. Edit `D:\Personal Files\Projects\MobApps\doomscroll-tracker\docs\api\openapi.yaml`:
   - Replace `[PROJECT NAME]` with `Doomscroll Tracker` (`title: "Doomscroll Tracker API"`), keep `paths: {}`, and add a top comment `# Not used in this project: local-only Android app with no HTTP API or backend.`

### Step 5: Fill `docs/database/schema.md`
Edit `D:\Personal Files\Projects\MobApps\doomscroll-tracker\docs\database\schema.md` keeping `# Database schema`, `## Tables`, `## Rules`:
- `- Database:` SQLite (bundled via Rusqlite in Rust; local-only on-device, WAL mode, foreign keys enabled, serialized single writer). Planned in Phase 3 (not implemented yet).
- `- Migrations:` Planned in `rust/src/database/migrations.rs` (versioned migrations run by Rust). `TODO: document exact schema version and migration commands once Phase 3 is implemented.`
- `## Tables`: Fill with the 6 proposed tables from `docs/source/doomscroll-documentation.html` (Table 6) and `phase-3.md`:
  - `applications` (`id`, `package_name`, `display_name`, `tracking_enabled`) — Supported apps (TikTok, Instagram, Facebook) and per-app tracking toggle | Referenced by `sessions.app_id`, `daily_stats.app_id`
  - `sessions` (`id`, `app_id`, `start_at`, `end_at`, `active_ms`, `estimated_transitions` nullable, `classification`, `launch_origin`, `status`/`confidence`) — Recorded short-video feed sessions | Belongs to `applications`; parent of `scroll_events`
  - `scroll_events` (`id`, `session_id`, `event_at`, `normalized_event_type`, `transition_delta`) — Minimal sanitized scroll metadata (no content payloads) | Belongs to `sessions`
  - `daily_stats` (`local_date`, `app_id`, `feed_ms`, `doomscroll_ms`, `session_count`, `estimated_transitions`) — Derived per-day/per-app aggregates, rebuildable from `sessions` | Belongs to `applications`
  - `achievements` (`key`, `earned_at`) — Optional derived milestones | Standalone
  - `settings` (`key`, `value`) — Configurable thresholds (15 min / 20 transitions / 60 min extreme), tracking toggle, theme preference | Standalone
- `## Rules`:
  - Serialize all writes through Rust (single writer), with WAL mode, foreign keys enabled, atomic transactions, and indexes on session times and app IDs.
  - Never store raw accessibility trees, screen text, messages, screenshots, or video content in `scroll_events` or any other table.
  - Use monotonic elapsed time for session durations; split sessions across local-day boundaries when computing `daily_stats`; keep `daily_stats` rebuildable from `sessions`.
  - Checkpoint ongoing sessions and close interrupted sessions at the last reliable observation on recovery without double counting.
  - Exclude database files from Android cloud backups (`android:allowBackup="false"`, `data_extraction_rules.xml`, `backup_rules.xml`).
  - Never edit a migration after it has shipped; add a new versioned migration instead.
  - `TODO: update exact column types, constraints, and index names after Phase 3 implementation.`

### Step 6: Fill `docs/guides/setup.md`, `docs/guides/testing.md`, and `docs/guides/deploy.md`
1. Edit `D:\Personal Files\Projects\MobApps\doomscroll-tracker\docs\guides\setup.md`:
   - Replace `[STEP 1]` / `[STEP 2]` under `# Setup` with:
     1. Install prerequisites: Flutter SDK, Rust toolchain (`cargo` + Android NDK targets), Android SDK, and a physical Android test device with TikTok (`com.zhiliaoapp.musically`), Instagram (`com.instagram.android`), and Facebook (`com.facebook.katana`) installed.
     2. Note that the repo is currently pre-implementation (Phase 1 has not been scaffolded yet). `TODO: add exact Flutter, Rust, and Android SDK/NDK versions plus pub get, FFI codegen, and flutter run commands once Phase 1 creates pubspec.yaml and rust/Cargo.toml.`
     3. On the physical Android device (once the APK is built): grant Usage Access and Accessibility Service in Android Settings; for sideloaded APKs, approve "Allow restricted settings" in App Info if Android requires it.
   - **Preserve `## AI agent skills` and `## Graphify (optional): a knowledge graph of the code` verbatim.**

2. Edit `D:\Personal Files\Projects\MobApps\doomscroll-tracker\docs\guides\testing.md` keeping `# Testing`:
   - Note that no test suites exist yet (Phase 1–6 not started), then list the planned checks:
     1. Rust unit and integration tests (Phase 2–3): `cargo test --manifest-path rust/Cargo.toml` (`rust/tests/core_tests.rs`, `rust/tests/database_tests.rs`).
     2. Flutter static analysis and widget/provider tests (Phase 1, 4–5): `flutter analyze` and `flutter test` (`test/design_system/`, `test/features/`).
     3. Physical Android device acceptance matrix (Phase 6): feed detection vs. non-feed exclusions, session lifecycle edge cases (app switch, screen lock, midnight, clock change, unexpected exit), background/OEM behavior, launcher behavior, privacy audit (no `INTERNET` permission, backup exclusions), and UI/accessibility/reduced-motion/battery checks.
     4. `TODO: record target physical device model, Android version, social app versions, and Phase 1/Phase 6 device test results.`

3. Edit `D:\Personal Files\Projects\MobApps\doomscroll-tracker\docs\guides\deploy.md` keeping `# Deploy`:
   - Note this is a personal-use Android APK installed by local sideloading (no Play Store release, no server deployment). Planned steps (once Phase 1–6 are built):
     1. Run all automated checks: `cargo test --manifest-path rust/Cargo.toml`, `flutter test`, `flutter analyze`.
     2. Build the release APK: `flutter build apk --release`.
     3. Audit the merged release `AndroidManifest.xml` to confirm `android.permission.INTERNET` is absent and cloud-backup exclusions (`android:allowBackup="false"`, `data_extraction_rules.xml`, `backup_rules.xml`) are present.
     4. Sideload the APK onto the Android device, enable "Allow restricted settings" in App Info if prompted by Android, and complete the first-time Usage Access and Accessibility setup.
     5. `TODO: document release signing / keystore steps if release signing is configured in Phase 6.`

### Step 7: Fill `docs/glossary.md`
Edit `D:\Personal Files\Projects\MobApps\doomscroll-tracker\docs\glossary.md` keeping `# Glossary` and the 2-column table (`| Word | Meaning |`), replacing `[WORD]`/`[MEANING IN THIS PROJECT]` with real project terms:
- `NormalizedEvent`
- `Short-form video feed`
- `Estimated transition`
- `Session`
- `Classification` (`Normal`, `Casual`, `Doomscrolling`, `Extreme`)
- `Uncertain confidence`
- `Reality Check`
- `Launch origin`
- `Restricted settings`
- `DuoTheme / DuoColors`

### Step 8: Add ADRs for settled architectural decisions (per Rule 5)
Do NOT edit `docs/architecture/decisions/0000-template.md`. Create 3 new ADR files following `0000-template.md`'s exact format (`Status: accepted`, `Date: 2026-12-10`, `## Context`, `## Decision`, `## Consequences`):
- `docs/architecture/decisions/0001-local-only-no-internet.md` — Local-only Android app with SQLite (Rusqlite), no backend/accounts/cloud sync, no `android.permission.INTERNET`, and Android cloud-backup exclusions.
- `docs/architecture/decisions/0002-layered-flutter-kotlin-rust.md` — Layered Flutter + Riverpod UI (no WebView), Kotlin OS layer, and Rust core + single-writer SQLite via UniFFI and `flutter_rust_bridge` so background tracking does not require the Flutter/Dart runtime.
- `docs/architecture/decisions/0003-custom-native-design-system-light-dark.md` — Custom native Flutter design system (`lib/design_system/`) with light + dark themes from day one, scoped to the ~16 used components (omitting unused catalog items and streak/gem/heart gamification widgets so the app never pressures users to scroll more).
- Update `docs/architecture/decisions/README.md` table to list `0001`, `0002`, and `0003` with status `accepted` and clickable relative links.

### Step 9: Verify all edits
Run PowerShell verification commands:
1. Check `CLAUDE.md` and `AGENTS.md` line counts (both must be `<= 200`; `AGENTS.md` untouched).
2. Search all modified files for leftover `[` placeholder markers (e.g., `\[[A-Z0-9 _/.,-]+\]` excluding markdown checkboxes/links) to ensure zero `[PLACEHOLDER]` strings remain.
3. Confirm `docs/architecture/decisions/0000-template.md` and `PROMPT.md` were not modified, and `docs/guides/setup.md` still contains `## AI agent skills` and `## Graphify (optional)`.
4. Confirm `CLAUDE.md` passes `.claude/hooks/check-claude-md.js` line-count rule (`<= 200`).

### Step 10: Report to the user
Give a concise report covering:
- What files were filled (with clickable `file://` links) and which ADRs were added.
- What was merged (note: no prior custom `CLAUDE.md`, `AGENTS.md`, `CLAUDE.local.md`, or `README.md` existed; facts were drawn from `docs/source/` and `docs/implementation-plan/doomscroll-tracker/`).
- Every `TODO:` left for the user.
- Suggested future folder-level `CLAUDE.md` + `AGENTS.md` files once Phase 1 scaffolds `lib/`, `android/`, and `rust/` (asking before creating any).

## Re-plan if:
- Any existing `CLAUDE.local.md`, `README.md`, or source code folder (`lib/`, `android/`, `rust/`) is discovered that was not present during planning.
- `CLAUDE.md` exceeds 200 lines after filling and cannot be trimmed without losing required sections.
- Any verification check shows a broken template heading or missing `AI agent skills` section in `docs/guides/setup.md`.
