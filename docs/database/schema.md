# Database schema

- Database: SQLite (bundled via Rusqlite `0.32` in Rust; local-only on-device, `PRAGMA journal_mode = WAL`, `PRAGMA synchronous = NORMAL`, `PRAGMA busy_timeout = 5000`, `PRAGMA foreign_keys = ON`, serialized single writer via `Mutex<Connection>` in `rust/src/database/mod.rs`).
- Schema version: `1` (`PRAGMA user_version = 1` + `schema_migrations` table).
- Migrations: Versioned migrations in `rust/src/database/migrations.rs`, run inside atomic transactions on `Database::open` / `Database::open_in_memory`.
- Seed defaults: Idempotent `INSERT OR IGNORE` seeding in `rust/src/database/seed.rs`.

## Tables

### `schema_migrations`
Tracks applied migration versions.
- `version INTEGER PRIMARY KEY`
- `applied_at INTEGER NOT NULL` (UTC epoch ms)

### `applications`
Supported target apps and per-app tracking toggles (seeded with IDs `1`, `2`, `3`).
- `id INTEGER PRIMARY KEY` (`1` = TikTok, `2` = Instagram, `3` = Facebook)
- `package_name TEXT NOT NULL UNIQUE` (`com.zhiliaoapp.musically`, `com.instagram.android`, `com.facebook.katana`)
- `display_name TEXT NOT NULL` (`TikTok`, `Instagram`, `Facebook`)
- `tracking_enabled INTEGER NOT NULL DEFAULT 1 CHECK (tracking_enabled IN (0, 1))`

### `sessions`
Recorded short-video feed sessions.
- `id INTEGER PRIMARY KEY AUTOINCREMENT`
- `app_id INTEGER NOT NULL REFERENCES applications(id) ON DELETE RESTRICT`
- `package_name TEXT NOT NULL`
- `app_version TEXT` (nullable)
- `start_at INTEGER NOT NULL` (UTC epoch ms)
- `end_at INTEGER` (nullable; UTC epoch ms)
- `start_elapsed_ms INTEGER NOT NULL` (monotonic elapsed realtime ms)
- `last_reliable_elapsed_ms INTEGER NOT NULL` (monotonic elapsed realtime ms)
- `last_reliable_wall_ms INTEGER NOT NULL` (UTC epoch ms)
- `active_ms INTEGER NOT NULL DEFAULT 0 CHECK (active_ms >= 0)`
- `estimated_transitions INTEGER` (nullable; `NULL` when confidence is uncertain)
- `classification TEXT NOT NULL` (`Normal`, `Casual`, `Doomscrolling`, `Extreme`)
- `is_classification_uncertain INTEGER NOT NULL DEFAULT 0 CHECK (is_classification_uncertain IN (0, 1))`
- `confidence TEXT NOT NULL` (`High`, `Medium`, `Uncertain`)
- `launch_origin TEXT NOT NULL DEFAULT 'Direct'` (`Direct`, `DashboardLauncher`)
- `status TEXT NOT NULL` (`Active`, `PausedNonFeed`, `Closed`)
- `end_reason TEXT` (nullable: `AppSwitch`, `NonFeedScreen`, `ScreenOff`, `ServiceDisconnect`, `InterruptedRecovery`)

### `scroll_events`
Minimal sanitized scroll metadata with zero content payloads (no accessibility text, node trees, messages, or media).
- `id INTEGER PRIMARY KEY AUTOINCREMENT`
- `session_id INTEGER NOT NULL REFERENCES sessions(id) ON DELETE CASCADE`
- `event_at INTEGER NOT NULL` (UTC epoch ms)
- `normalized_event_type TEXT NOT NULL` (`WINDOW_STATE_CHANGED`, `WINDOW_CONTENT_CHANGED`, `VIEW_SCROLLED`, `SCREEN_OFF`, `FOREGROUND_CHANGED`, `SERVICE_DISCONNECTED`)
- `transition_delta INTEGER NOT NULL DEFAULT 0 CHECK (transition_delta >= 0)`

### `daily_stats`
Derived per-local-day / per-app aggregates, rebuildable from `sessions` via `analytics::rebuild_daily_stats`.
- `local_date TEXT NOT NULL` (`YYYY-MM-DD` in user's local timezone)
- `app_id INTEGER NOT NULL REFERENCES applications(id) ON DELETE RESTRICT`
- `feed_ms INTEGER NOT NULL DEFAULT 0 CHECK (feed_ms >= 0)`
- `doomscroll_ms INTEGER NOT NULL DEFAULT 0 CHECK (doomscroll_ms >= 0)`
- `session_count INTEGER NOT NULL DEFAULT 0 CHECK (session_count >= 0)`
- `estimated_transitions INTEGER NOT NULL DEFAULT 0 CHECK (estimated_transitions >= 0)`
- `PRIMARY KEY (local_date, app_id)`

### `achievements`
Optional derived milestones.
- `key TEXT PRIMARY KEY`
- `earned_at INTEGER NOT NULL` (UTC epoch ms)

### `settings`
User-configurable preferences and thresholds (key/value strings).
- `key TEXT PRIMARY KEY`
- `value TEXT NOT NULL`
- Seeded keys:
  - `doomscroll_min_duration_ms` = `900000` (15 min)
  - `doomscroll_min_transitions` = `20`
  - `extreme_min_duration_ms` = `3600000` (60 min)
  - `tracking_enabled` = `true`
  - `theme_preference` = `system` (`system` | `light` | `dark`)
  - `user_name` = `Scroller`
  - `onboarding_completed` = `false`
- Keys written later (not seeded):
  - `streak_celebrated_day` = local day `YYYY-MM-DD` the daily streak page was last shown (`get_streak_celebrated_day` / `set_streak_celebrated_day`). Backup import keeps it as-is.

## Indexes

- `idx_sessions_start_at` on `sessions(start_at)`
- `idx_sessions_end_at` on `sessions(end_at)`
- `idx_sessions_app_id_start_at` on `sessions(app_id, start_at)`
- `idx_sessions_status` on `sessions(status)`
- `idx_scroll_events_session_id` on `scroll_events(session_id)`
- `idx_scroll_events_event_at` on `scroll_events(event_at)`
- `idx_daily_stats_app_id_date` on `daily_stats(app_id, local_date)`

## Rules & Lifecycle

- Serialize all writes through Rust (`Database::with_conn`), with WAL mode, foreign keys enabled, and atomic transactions.
- Never store raw accessibility trees, screen text, messages, screenshots, or video content in `scroll_events` or any other table.
- Use monotonic elapsed time for session durations; split sessions across local-day midnight boundaries proportionally with exact-sum remainder allocation when computing `daily_stats`; keep `daily_stats` rebuildable from `sessions`.
- Checkpoint ongoing sessions periodically (default 15s, plus on start, state change, and counted transitions) and close interrupted (`status != 'Closed'`) records at `last_reliable_wall_ms` with `end_reason = 'InterruptedRecovery'` on startup without double counting.
- **Backup (`rust/src/database/backup.rs`):** Versioned JSON (`app = "doomscroll_tracker"`, `schema_version = 1`) validated completely (JSON syntax, version, enums, foreign keys, non-negative bounds, settings invariants) *before* opening a write transaction. Invalid files fail without modifying existing rows.
- **Confirmed Reset (`rust/src/database/reset.rs`):** Requires `confirm = true`; atomically deletes `scroll_events`, `sessions`, `daily_stats`, and `achievements` while preserving `applications` and `settings`.
- Exclude database files from Android cloud backups (`android:allowBackup="false"`, `data_extraction_rules.xml`, `backup_rules.xml`).
- Never edit a migration that has already shipped; add a new versioned migration instead.
