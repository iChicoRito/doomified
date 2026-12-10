[← Previous: Phase 2](./phase-2.md) | [Next: Phase 4 →](./phase-4.md)

**Status:** 🔲 Not Started

# Phase 3: Local SQLite Persistence, Analytics & Backup

**Goal:** Store sessions, sanitized scroll events, daily stats, and settings in a single-writer local SQLite database via Rusqlite, with crash-safe checkpointing, analytics queries, local backup/restore, and confirmed reset.

## Dependencies

- Phase 2 complete (Rust domain types, session state machine, classifier, and FFI bridges).

## Tasks

- [ ] Implement the SQLite connection manager (WAL mode, foreign keys enabled, serialized single writer) and versioned migrations in `rust/src/database/migrations.rs` for `applications`, `sessions`, `scroll_events`, `daily_stats`, `achievements`, and `settings`, with indexes on session times and app IDs.
- [ ] Seed default `applications` (TikTok, Instagram, Facebook) and default `settings` (15 min / 20 transitions / 60 min extreme thresholds, tracking enabled, theme preference) in `rust/src/database/seed.rs`.
- [ ] Implement atomic session persistence, periodic durable checkpointing, and startup recovery in `rust/src/database/session_store.rs` so interrupted sessions close at the last reliable observation without double counting and `scroll_events` stores only minimal metadata (no content payloads).
- [ ] Implement local-day boundary splitting and rebuildable `daily_stats` aggregation plus analytics queries in `rust/src/analytics.rs` (daily, weekly, monthly, lifetime feed time, classified doomscroll time, per-app breakdown, session count, longest/average session, transition rate, day-over-day comparison, recent sessions).
- [ ] Implement local rule-based Reality Check comparisons in `rust/src/reality_check.rs` (humorous time comparisons from local totals; no AI, no network).
- [ ] Implement versioned local export and validated import in `rust/src/database/backup.rs` (JSON or consistent SQLite snapshot; validate schema version and types before committing atomically; reject invalid files cleanly).
- [ ] Implement confirmed destructive reset in `rust/src/database/reset.rs` clearing `sessions`, `scroll_events`, `daily_stats`, and `achievements` consistently while preserving app definitions.
- [ ] Expose all analytics, settings, backup/restore, and reset functions in `rust/src/api.rs` and regenerate `bindings/`.
- [ ] Write Rust integration tests in `rust/tests/database_tests.rs` covering migrations, midnight session splitting, crash recovery without double counting, analytics queries, valid/invalid backup restore, and full reset.
- [ ] Update `docs/database/schema.md` with the implemented tables, columns, indexes, and migration rules.

## Done when

- [ ] `cargo test --manifest-path rust/Cargo.toml` passes all persistence, migration, aggregation, backup/restore, and reset tests.
- [ ] Rebuilding `daily_stats` from `sessions` produces identical totals, including for sessions crossing local midnight.
- [ ] Invalid backup files fail validation without modifying existing database rows.
- [ ] Regenerated `bindings/` compiles cleanly and `flutter analyze` exits 0.

---

[← Previous: Phase 2](./phase-2.md) | [Next: Phase 4 →](./phase-4.md)
