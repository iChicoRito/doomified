# Database schema

- Database: SQLite (bundled via Rusqlite in Rust; local-only on-device, WAL mode, foreign keys enabled, serialized single writer). Planned in Phase 3 (not implemented yet).
- Migrations: Planned in `rust/src/database/migrations.rs` (versioned migrations run by Rust). TODO: document exact schema version and migration commands once Phase 3 is implemented.

## Tables

| Table | Purpose | Key relations |
|---|---|---|
| `applications` | Supported target apps (TikTok, Instagram, Facebook) and per-app `tracking_enabled` flag (`id`, `package_name`, `display_name`, `tracking_enabled`) | Referenced by `sessions.app_id`, `daily_stats.app_id` |
| `sessions` | Recorded short-video feed sessions (`id`, `app_id`, `start_at`, `end_at`, `active_ms`, `estimated_transitions` nullable, `classification`, `launch_origin`, `status` / `confidence`) | Belongs to `applications`; parent of `scroll_events` |
| `scroll_events` | Minimal sanitized scroll metadata with no content payloads (`id`, `session_id`, `event_at`, `normalized_event_type`, `transition_delta`) | Belongs to `sessions` |
| `daily_stats` | Derived per-day/per-app aggregates rebuildable from `sessions` (`local_date`, `app_id`, `feed_ms`, `doomscroll_ms`, `session_count`, `estimated_transitions`) | Belongs to `applications` |
| `achievements` | Optional derived milestones (`key`, `earned_at`) | Standalone |
| `settings` | User-configurable thresholds (15 min / 20 transitions / 60 min extreme), tracking toggle, and theme preference (`key`, `value`) | Standalone |

## Rules

- Serialize all writes through Rust (single writer), with WAL mode, foreign keys enabled, atomic transactions, and indexes on session times and app IDs.
- Never store raw accessibility trees, screen text, messages, screenshots, or video content in `scroll_events` or any other table.
- Use monotonic elapsed time for session durations; split sessions across local-day boundaries when computing `daily_stats`; keep `daily_stats` rebuildable from `sessions`.
- Checkpoint ongoing sessions periodically and close interrupted records at the last reliable observation on recovery without double counting.
- Exclude database files from Android cloud backups (`android:allowBackup="false"`, `data_extraction_rules.xml`, `backup_rules.xml`).
- Never edit a migration that has already shipped; add a new versioned migration instead.
- TODO: update exact column types, constraints, and index names after Phase 3 implementation.
