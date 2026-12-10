# Project

Doomscroll Tracker is a local-only Android app that tracks short-form video scrolling on TikTok, Instagram Reels, and Facebook Reels and lets users launch those apps from one dashboard. It uses Flutter + Dart for the UI, Kotlin for Android OS integration, and Rust + SQLite (Rusqlite) for tracking logic and storage. Status: All 6 phases complete (Rust core, SQLite WAL persistence & analytics, `DuoTheme` design system, dashboard/launcher/settings/setup UI, and release APK + device/privacy verification).

This is the main instruction file for all AI agents. Claude Code loads it automatically. Codex and other agents reach it through `AGENTS.md`.

# Rules

Follow every file in `.claude/rules/`. Claude Code loads them automatically. Other agents: read them at the start of each task:

- `.claude/rules/plan-before-bigger-tasks.md`
- `.claude/rules/keep-it-simple.md`
- `.claude/rules/skills-and-plugins.md`
- `.claude/rules/git.md`
- `.claude/rules/check-work.md`
- `.claude/rules/plain-language.md`
- `.claude/rules/graphify.md`

# Docs

Read the doc a task needs before changing that area. Full map: `docs/README.md`.

- Architecture: `docs/architecture/overview.md`
- Data flow: `docs/architecture/data-flow.md`
- Decisions (ADRs): `docs/architecture/decisions/`. Do not undo a decision without a new ADR.
- API: `docs/api/README.md`, spec `docs/api/openapi.yaml` (source of truth)
- Database: `docs/database/schema.md`
- Guides: `docs/guides/` (setup, testing, deploy)
- Glossary: `docs/glossary.md`

When code changes behavior, update the matching doc in the same change.

# Structure

```text
lib/               # Flutter UI (Phase 1 PoC + Phase 2 Rust status card; full dashboard in Phases 4–5)
android/           # Kotlin AccessibilityService, UsageStatsHelper, PermissionChecker, SignalInspector, RustEventDispatcher
rust/              # Rust crate doomscroll_core (tracking engine, detectors, sessions, classifier, FRB & UniFFI bridges)
bindings/          # Generated Dart FRB (bindings/lib/) & Kotlin UniFFI (bindings/kotlin/) FFI bindings
assets/fonts/      # Bundled static Nunito TTF fonts (Regular, SemiBold, Bold, ExtraBold, Black)
docs/              # Architecture, detection signals, API, database, guides, source specs, phased plan
.claude/rules/     # Rules all agents follow (one topic per file)
.claude/skills/    # Project-only skills for Claude Code only
.agents/skills/    # Project-only skills, shared by all agents
.agents/plan/      # Saved plans for multi-step tasks
graphify-out/      # Codebase knowledge graph output
```

# Commands

```bash
# Check / Lint
flutter analyze                                # Analyze Dart, tests, and bindings workspace
cargo check --manifest-path rust/Cargo.toml    # Check Rust core compilation

# Test
flutter test                                   # Run Flutter widget and provider tests
cargo test --manifest-path rust/Cargo.toml     # Run Rust unit and integration tests
# Kotlin unit tests (PowerShell; set JAVA_HOME if java is not on PATH):
# $env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"; Push-Location android; .\gradlew.bat testDebugUnitTest; Pop-Location

# Build & Codegen
flutter_rust_bridge_codegen generate           # Regenerate Dart/Rust FRB bindings into bindings/lib/
# UniFFI Kotlin codegen (run after host build):
# Push-Location rust; cargo run --bin uniffi-bindgen -- generate --library target/debug/doomscroll_core.dll --language kotlin --out-dir ../bindings/kotlin; Pop-Location
flutter build apk --debug                      # Build local debug APK (no INTERNET permission; auto-builds arm64 Rust .so)
flutter build apk --release                    # Build installable release Android APK
```

# Setup

Requires Flutter `3.41.9` (Dart `3.11.5`), Rust `1.98.1` (`aarch64-linux-android`, `armv7-linux-androideabi`, `x86_64-linux-android`), OpenJDK `21`, Android SDK `36.1.0` (`minSdk 26`, NDK `28.2.13676358`), and a physical Android device (verified on Xiaomi `2506BPN68G`, Android `17` / API `37`) with TikTok (`com.zhiliaoapp.musically` or regional `com.ss.android.ugc.trill`), Instagram (`com.instagram.android`), and Facebook (`com.facebook.katana`). See `docs/guides/setup.md`.

# Where things go

This file is an index, not a manual. Keep only what agents need in every session.

| Content | Location |
|---|---|
| Project summary, structure, main commands | This file |
| Rules (how to work) | `.claude/rules/<topic>.md`, listed above |
| Skills (reusable workflows) | Global; which to use: `.claude/rules/skills-and-plugins.md`. Project-only skills: `.agents/skills/<name>/` (all agents) or `.claude/skills/<name>/` (Claude only) |
| Notes for one folder only | `<folder>/CLAUDE.md`, plus `<folder>/AGENTS.md` pointing to it |
| Architecture, API, database, guides, decisions | `docs/`, listed in `docs/README.md` |
| Claude Code hooks and settings | `.claude/settings.json` |
| Pointer for Codex and other agents | `AGENTS.md` (do not put content there) |

# Keeping this file small

- Hard limit: 200 lines for `AGENTS.md` and `CLAUDE.md`. Claude Code checks this after every edit (`.claude/hooks/check-claude-md.js`).
- Before adding a line, ask: does every agent need this in every session? If not, put it in the table's other locations.
- New rule: add a file to `.claude/rules/` and list it under Rules.
- New folder with its own conventions: add a `CLAUDE.md` inside that folder, and an `AGENTS.md` pointing to it.
- Link to details instead of copying them.
- Delete lines that are outdated or no longer true.
