# Phase 3 Execution Plan: Local SQLite Persistence, Analytics & Backup

Follow all rules in `CLAUDE.md`, `.claude/rules/`, and `implement-phase` (`docs/implementation-plan/doomscroll-tracker/phase-3.md` is the sole source of truth; do NOT commit; do NOT touch other phase files).

## Step 0: Pre-Code Setup
1. Save the approved plan verbatim to `.agents/plan/2026-12-10-phase-3-persistence-analytics-backup.md` (create `.agents/plan/` if needed).
2. Update `docs/implementation-plan/doomscroll-tracker/phase-3.md`: set `**Status:** 🟡 In Progress` and add a dated status note (`2026-12-10`).

## Step 1: Database Manager, Migrations & Seeding (`rust/src/database/`)
1. Create `rust/src/database/mod.rs`:
   - `DbError` enum (`Sqlite(rusqlite::Error)`, `Json(serde_json::Error)`, `Io(std::io::Error)`, `Validation(String)`, `ConfirmationRequired`, `NotInitialized`) implementing `Display`, `std::error::Error`, and `From` impls.
   - `Database` struct with `conn: Mutex<Connection>`, `path: Option<PathBuf>`.
   - `Database::open(path: impl AsRef<Path>) -> Result<Self, DbError>`: create parent dirs if non-empty, open SQLite connection, run `configure_connection` (`PRAGMA journal_mode = WAL; PRAGMA foreign_keys = ON; PRAGMA busy_timeout = 5000; PRAGMA synchronous = NORMAL;`), run `migrations::run_migrations`, run `seed::seed_defaults`.
   - `Database::open_in_memory() -> Result<Self, DbError>`: open in-memory connection, enable `PRAGMA foreign_keys = ON;`, run migrations and seeds.
   - `with_conn<F, T>(&self, f: F) -> Result<T, DbError>` (locking `self.conn` with poison recovery) and `path(&self) -> Option<&Path>`.
   - Re-export `backup`, `migrations`, `reset`, `seed`, `session_store`.
2. Create `rust/src/database/migrations.rs`:
   - `pub const CURRENT_SCHEMA_VERSION: u32 = 1;`
   - `run_migrations(conn: &mut Connection) -> Result<(), DbError>`:
     - Ensure `schema_migrations(version INTEGER PRIMARY KEY, applied_at INTEGER NOT NULL)` exists.
     - Read current version from `COALESCE(MAX(version), 0) FROM schema_migrations`.
     - If `< 1`, run Migration v1 inside a transaction:
       - `applications(id INTEGER PRIMARY KEY, package_name TEXT NOT NULL UNIQUE, display_name TEXT NOT NULL, tracking_enabled INTEGER NOT NULL DEFAULT 1 CHECK (tracking_enabled IN (0, 1)))`
       - `sessions(id INTEGER PRIMARY KEY AUTOINCREMENT, app_id INTEGER NOT NULL REFERENCES applications(id) ON DELETE RESTRICT, package_name TEXT NOT NULL, app_version TEXT, start_at INTEGER NOT NULL, end_at INTEGER, start_elapsed_ms INTEGER NOT NULL, last_reliable_elapsed_ms INTEGER NOT NULL, last_reliable_wall_ms INTEGER NOT NULL, active_ms INTEGER NOT NULL DEFAULT 0 CHECK (active_ms >= 0), estimated_transitions INTEGER, classification TEXT NOT NULL, is_classification_uncertain INTEGER NOT NULL DEFAULT 0 CHECK (is_classification_uncertain IN (0, 1)), confidence TEXT NOT NULL, launch_origin TEXT NOT NULL DEFAULT 'Direct', status TEXT NOT NULL, end_reason TEXT)`
       - `scroll_events(id INTEGER PRIMARY KEY AUTOINCREMENT, session_id INTEGER NOT NULL REFERENCES sessions(id) ON DELETE CASCADE, event_at INTEGER NOT NULL, normalized_event_type TEXT NOT NULL, transition_delta INTEGER NOT NULL DEFAULT 0 CHECK (transition_delta >= 0))`
       - `daily_stats(local_date TEXT NOT NULL, app_id INTEGER NOT NULL REFERENCES applications(id) ON DELETE RESTRICT, feed_ms INTEGER NOT NULL DEFAULT 0 CHECK (feed_ms >= 0), doomscroll_ms INTEGER NOT NULL DEFAULT 0 CHECK (doomscroll_ms >= 0), session_count INTEGER NOT NULL DEFAULT 0 CHECK (session_count >= 0), estimated_transitions INTEGER NOT NULL DEFAULT 0 CHECK (estimated_transitions >= 0), PRIMARY KEY (local_date, app_id))`
       - `achievements(key TEXT PRIMARY KEY, earned_at INTEGER NOT NULL)`
       - `settings(key TEXT PRIMARY KEY, value TEXT NOT NULL)`
       - Indexes:
         - `idx_sessions_start_at ON sessions(start_at)`
         - `idx_sessions_end_at ON sessions(end_at)`
         - `idx_sessions_app_id_start_at ON sessions(app_id, start_at)`
         - `idx_sessions_status ON sessions(status)`
         - `idx_scroll_events_session_id ON scroll_events(session_id)`
         - `idx_scroll_events_event_at ON scroll_events(event_at)`
         - `idx_daily_stats_app_id_date ON daily_stats(app_id, local_date)`
       - Insert `(1, current_epoch_ms)` into `schema_migrations` and `PRAGMA user_version = 1;`.
3. Create `rust/src/database/seed.rs`:
   - `app_id_to_db_id(AppId) -> i64` (`TikTok => 1`, `Instagram => 2`, `Facebook => 3`) and `db_id_to_app_id(i64) -> Option<AppId>`.
   - Setting key constants: `KEY_DOOMSCROLL_MIN_MS = "doomscroll_min_duration_ms"`, `KEY_DOOMSCROLL_MIN_TRANSITIONS = "doomscroll_min_transitions"`, `KEY_EXTREME_MIN_MS = "extreme_min_duration_ms"`, `KEY_TRACKING_ENABLED = "tracking_enabled"`, `KEY_THEME_PREFERENCE = "theme_preference"`.
   - `seed_defaults(conn: &mut Connection) -> Result<(), DbError>` using `INSERT OR IGNORE` in a transaction:
     - Applications: `(1, "com.zhiliaoapp.musically", "TikTok", 1)`, `(2, "com.instagram.android", "Instagram", 1)`, `(3, "com.facebook.katana", "Facebook", 1)`.
     - Settings: `900000`, `20`, `3600000`, `true`, `system`.
   - Typed structs and CRUD functions: `AppPreference`, `AppSettings`, `load_settings`, `load_enabled_apps`, `save_thresholds`, `save_tracking_enabled`, `save_theme_preference` (validating `"system" | "light" | "dark"`), `set_app_tracking_enabled` (accepting canonical or regional TikTok package via `AppId::from_package_name`).

## Step 2: Local-Day Splitting & Analytics (`rust/src/analytics.rs`)
1. Implement pure-Rust civil date math (Howard Hinnant's `civil_from_days` / `days_from_civil`):
   - `local_days_from_epoch_ms(epoch_ms: i64, tz_offset_minutes: i32) -> i64` using `div_euclid(86_400_000)`.
   - `local_date_from_epoch_ms(epoch_ms: i64, tz_offset_minutes: i32) -> String` (`YYYY-MM-DD`).
   - `local_midnight_epoch_ms(local_days: i64, tz_offset_minutes: i32) -> i64`.
   - `format_local_days(local_days: i64) -> String` and `shift_local_days(local_days: i64, delta: i64) -> String`.
2. `DailySessionSlice { local_date: String, app_id: AppId, feed_ms: u64, doomscroll_ms: u64, session_count: u32, estimated_transitions: u32 }`.
3. `split_session_by_local_day(session: &SessionRecord, tz_offset_minutes: i32) -> Vec<DailySessionSlice>`:
   - `end_wall = session.end_wall_ms.unwrap_or(session.last_reliable_wall_ms)`.
   - `is_doomscroll = matches!(session.classification, Classification::Doomscrolling | Classification::Extreme)`.
   - If `start_days == end_days` or `end_wall <= session.start_wall_ms`: single slice with full `active_ms`, `doomscroll_ms`, `session_count = 1`, `estimated_transitions = session.estimated_transitions.unwrap_or(0)`.
   - Otherwise, split `[start_wall_ms, end_wall]` across each local midnight boundary into weights `w_i = (seg_end - seg_start) as u128`, total `W = sum(w_i)`.
   - Allocate `active_ms` and `transitions` proportionally using largest-remainder method (floor `total * w_i / W`, distribute remaining `total - sum(floors)` to slices with largest remainders) so sums match `session.active_ms` and `estimated_transitions` **exactly**.
   - Set `session_count = 1` for each slice that gets `feed_ms > 0` (or the first slice if `active_ms == 0`).
4. `rebuild_daily_stats(conn: &mut Connection, tz_offset_minutes: i32) -> Result<(), DbError>`:
   - Inside one transaction: `DELETE FROM daily_stats`, query all rows from `sessions WHERE status = 'Closed'`, split each with `split_session_by_local_day`, aggregate by `(local_date, app_id)`, insert into `daily_stats`.
5. `AnalyticsRange` (`Day`, `Week`, `Month`, `Lifetime` + `parse(&str) -> Result<Self, DbError>`).
6. `query_analytics(conn: &Connection, range: AnalyticsRange, now_wall_ms: i64, tz_offset_minutes: i32) -> Result<AnalyticsSummary, DbError>`:
   - Compute `today_days`, `start_date`, `end_date` (`Day`: today..=today; `Week`: today-6..=today; `Month`: today-29..=today; `Lifetime`: all dates).
   - Read `daily_stats` for the range to build `total_feed_ms`, `total_doomscroll_ms`, `total_estimated_transitions`, `per_app` (always including all 3 apps in canonical order TikTok, Instagram, Facebook), and `daily_series` (for `Day`/`Week`/`Month` include every date in the window with 0s for empty days; for `Lifetime` include every date present in `daily_stats` sorted ascending).
   - Query `sessions WHERE status = 'Closed'` overlapping the range window to compute exact `session_count`, `longest_session_ms`, `average_session_ms`, and `has_uncertain_sessions` (so midnight-crossing sessions aren't double-counted in multi-day `session_count`).
   - Compute `transitions_per_minute = if total_feed_ms > 0 { (total_estimated_transitions as f64) / (total_feed_ms as f64 / 60_000.0) } else { 0.0 }`.
   - Compute `day_over_day` from `daily_stats` for `today` vs `yesterday` (`feed_delta_ms`, `feed_delta_percent`, `doomscroll_delta_ms`).
   - Compute `lifetime_feed_ms` and `lifetime_doomscroll_ms` from `SELECT COALESCE(SUM(feed_ms), 0), COALESCE(SUM(doomscroll_ms), 0) FROM daily_stats`.

## Step 3: Session Store, Checkpointing & Crash Recovery (`rust/src/database/session_store.rs`)
1. Enum string serialization/deserialization helpers for `Classification`, `Confidence`, `LaunchOrigin`, `SessionState` (`Active` / `PausedNonFeed` / `Closed`), `SessionEndReason`, `EventType`.
2. `upsert_session(conn: &Connection, session: &SessionRecord) -> Result<(), DbError>` using `INSERT INTO sessions (...) VALUES (...) ON CONFLICT(id) DO UPDATE SET ...`.
3. `record_scroll_event(conn: &Connection, session_id: u64, event_at: i64, event_type: EventType, transition_delta: u32) -> Result<(), DbError>` inserting strictly `(session_id, event_at, normalized_event_type, transition_delta)`.
4. `close_session_and_update_daily_stats(conn: &mut Connection, session: &SessionRecord, tz_offset_minutes: i32) -> Result<(), DbError>`:
   - In a single transaction:
     - Check existing `status` for `session.id` (if already `'Closed'`, update session fields only and do NOT re-add to `daily_stats` to prevent double counting).
     - Upsert the closed session row.
     - If it was not previously `'Closed'`, split via `split_session_by_local_day` and `INSERT INTO daily_stats ... ON CONFLICT(local_date, app_id) DO UPDATE SET feed_ms = feed_ms + excluded.feed_ms, ...`.
5. `recover_interrupted_sessions(conn: &mut Connection, thresholds: &ClassifierThresholds, tz_offset_minutes: i32) -> Result<RecoveryReport, DbError>`:
   - Query all rows `WHERE status != 'Closed'`.
   - For each row: set `end_at = last_reliable_wall_ms`, `status = 'Closed'`, `end_reason = 'InterruptedRecovery'`, re-classify with `classify_session(true, active_ms, estimated_transitions, confidence, thresholds)`, update row.
   - If any rows were recovered, call `rebuild_daily_stats(conn, tz_offset_minutes)` so `daily_stats` is guaranteed consistent and idempotent.
   - Query `COALESCE(MAX(id), 0) + 1 FROM sessions` for `next_session_id`.
   - Return `RecoveryReport { recovered_count, next_session_id }`.
6. `load_recent_sessions(conn: &Connection, limit: u32) -> Result<Vec<SessionRecord>, DbError>`: query closed sessions `ORDER BY start_at DESC, id DESC LIMIT ?1`.

## Step 4: Reality Check (`rust/src/reality_check.rs`)
- `RealityCheckItem { id: String, title: String, description: String, metric_label: String, category: String }`.
- `generate_reality_checks(feed_ms: u64, doomscroll_ms: u64, estimated_transitions: u32) -> Vec<RealityCheckItem>`:
  - If `feed_ms == 0`: return 1 clean-slate item (`id: "clean_slate"`, encouraging zero-doomscroll copy).
  - Otherwise compute deterministic local comparisons from `minutes = feed_ms as f64 / 60_000.0`:
    - Reading pages (`minutes / 2.0`, if >= 1 page)
    - Walking distance (`minutes * (5.0 / 60.0)` km, if >= 0.1 km)
    - Thumb scroll distance (`estimated_transitions as f64 * 0.10` meters, if `estimated_transitions > 0`)
    - Home-cooked meals (`(minutes / 25.0).floor()`, if >= 1)
    - TV episodes (`(minutes / 45.0).floor()`, if >= 1)
    - Always ensure at least 2 items when `feed_ms > 0` (e.g., short-session fallback like songs listened at ~3.5 min/song or stretches/water breaks).

## Step 5: Backup/Restore & Reset (`rust/src/database/backup.rs`, `rust/src/database/reset.rs`)
1. `rust/src/database/backup.rs`:
   - `BACKUP_APP_ID = "doomscroll_tracker"`, `BACKUP_SCHEMA_VERSION = 1`.
   - `BackupPayload` (`Serialize, Deserialize`) containing `app`, `schema_version`, `exported_at_ms`, `applications`, `sessions`, `scroll_events`, `daily_stats`, `achievements`, `settings`.
   - `export_backup_json(conn, exported_at_ms) -> Result<String, DbError>` and `export_backup_to_file(conn, path, exported_at_ms) -> Result<u32, DbError>` (returns session count exported).
   - `validate_backup(payload) -> Result<(), DbError>` validating every field, enum, FK (`sessions.app_id` in `applications`, `scroll_events.session_id` in `sessions`), non-negative numbers, and settings values *before* touching SQLite.
   - `import_backup_json(conn, json, tz_offset_minutes) -> Result<BackupImportResult, DbError>` and `import_backup_from_file`: parse + validate first; then in one transaction clear tables in FK order (`scroll_events`, `daily_stats`, `achievements`, `sessions`, `settings`, `applications`), insert validated rows, seed any missing defaults, and call `rebuild_daily_stats` inside/after transaction so `daily_stats` matches `sessions`.
2. `rust/src/database/reset.rs`:
   - `ResetResult { sessions_deleted: u64, scroll_events_deleted: u64, daily_stats_deleted: u64, achievements_deleted: u64 }`.
   - `reset_tracking_data(conn: &mut Connection, confirm: bool) -> Result<ResetResult, DbError>`: if `!confirm` return `Err(DbError::ConfirmationRequired)`; otherwise in one transaction delete from `scroll_events`, `sessions`, `daily_stats`, `achievements` and return counts. Preserve `applications` and `settings`.

## Step 6: Wire Engine, FFI Bridges & Bindings
1. `rust/src/lib.rs`: add `pub mod analytics; pub mod database; pub mod reality_check;`.
2. `rust/src/sessions.rs`:
   - Add `pub fn set_next_id(&mut self, next_id: u64)`.
   - Add `pub struct ProcessOutcome { pub closed_session: Option<SessionRecord>, pub counted_transitions: u32, pub started_new: bool, pub state_changed: bool }` and `pub fn process_event_detailed(&mut self, event: &NormalizedEvent, thresholds: &ClassifierThresholds) -> ProcessOutcome`. Keep `process_event` calling `process_event_detailed(...).closed_session`.
3. `rust/src/engine.rs`:
   - Add `db: Option<Arc<Database>>`, `tz_offset_minutes: i32`, `enabled_apps: HashSet<AppId>` (default all 3), `last_checkpoint_elapsed_ms: Option<i64>`, `checkpoint_interval_ms: u64` (default `15_000`).
   - Add `attach_database(&mut self, db: Arc<Database>, tz_offset_minutes: i32) -> Result<RecoveryReport, DbError>`: runs `recover_interrupted_sessions`, calls `sessions.set_next_id(report.next_session_id)`, loads `settings` (`tracking_enabled`, `thresholds`, `enabled_apps`) into engine, stores `self.db = Some(db)`.
   - Add `database(&self) -> Option<Arc<Database>>`, `set_app_enabled(&mut self, app_id: AppId, enabled: bool)`, `set_checkpoint_interval_ms(&mut self, interval_ms: u64)`.
   - In `ingest_event`: ignore event if `event.app_id` is `Some(id)` and `!self.enabled_apps.contains(&id)`. Use `process_event_detailed`. When DB is attached:
     - If `closed_session`: call `close_session_and_update_daily_stats`.
     - If active session exists: checkpoint to DB via `upsert_session` when `started_new || state_changed || counted_transitions > 0 || elapsed_since_checkpoint >= checkpoint_interval_ms`.
     - If active session exists and (`event.event_type == EventType::ViewScrolled` || `counted_transitions > 0`): call `record_scroll_event`.
   - In `notify_screen_state`, `notify_foreground_app`, `notify_service_disconnected`, `set_tracking_enabled(false)`: persist any closed session via `close_session_and_update_daily_stats`.
   - Add `reset_with_database(&mut self, confirm: bool) -> Result<ResetResult, DbError>` that resets SQLite (if attached) and resets in-memory session state while preserving `db`, `tz_offset_minutes`, `tracking_enabled`, `thresholds`, and `enabled_apps`.
4. `rust/src/api.rs`:
   - Keep all existing Phase 2 functions working identically when no DB is attached, and backed by SQLite when attached (`get_recent_sessions` queries DB when attached, `set_classifier_thresholds` and `set_tracking_enabled` persist to DB when attached).
   - Add FRB DTOs and functions:
     - `init_database(db_path: String, tz_offset_minutes: i32) -> Result<DatabaseInitDto, String>` (idempotent if already attached to same path).
     - `get_analytics_summary(range: String, now_wall_ms: i64, tz_offset_minutes: i32) -> Result<AnalyticsSummaryDto, String>`.
     - `get_reality_check(range: String, now_wall_ms: i64, tz_offset_minutes: i32) -> Result<Vec<RealityCheckDto>, String>`.
     - `get_app_settings() -> Result<AppSettingsDto, String>`.
     - `set_app_tracking_enabled(package_name: String, enabled: bool) -> Result<(), String>`.
     - `set_theme_preference(theme: String) -> Result<(), String>`.
     - `export_backup_json() -> Result<String, String>`.
     - `import_backup_json(payload: String, tz_offset_minutes: i32) -> Result<BackupImportResultDto, String>`.
     - `export_backup_to_file(path: String) -> Result<u32, String>`.
     - `import_backup_from_file(path: String, tz_offset_minutes: i32) -> Result<BackupImportResultDto, String>`.
     - `reset_all_tracking_data(confirm: bool) -> Result<ResetResultDto, String>`.
5. `rust/src/bridge_kotlin.rs` and `android/app/src/main/kotlin/com/doomscroll/tracker/bridge/RustEventDispatcher.kt`:
   - Export `#[uniffi::export] pub fn init_database(db_path: String, tz_offset_minutes: i32) -> bool`.
   - In `RustEventDispatcher(context: Context, usageStatsHelper: UsageStatsHelper)` only, initialize SQLite at `File(context.filesDir, "doomscroll_tracker.db").absolutePath` with `TimeZone.getDefault().getOffset(System.currentTimeMillis()) / 60_000`.
6. Regenerate bindings:
   - `flutter_rust_bridge_codegen generate`
   - `cargo build --manifest-path rust/Cargo.toml`
   - `Push-Location rust; cargo run --bin uniffi-bindgen -- generate --library target/debug/doomscroll_core.dll --language kotlin --out-dir ../bindings/kotlin; Pop-Location`

## Step 7: Integration Tests & Docs
1. Create `rust/tests/database_tests.rs` testing:
   - Migrations, WAL mode, `foreign_keys = 1`, all 6 tables + 7 indexes, idempotent reopen, seeded `applications` and `settings`.
   - Atomic session persistence & sanitized `scroll_events` (asserting schema has no content columns and rows store metadata only).
   - Periodic checkpointing & crash recovery (simulate active session checkpointed -> drop engine -> reopen DB + attach new engine -> session closed at `last_reliable_wall_ms` with `InterruptedRecovery`; running recovery again produces identical `daily_stats` with zero double counting).
   - Midnight session splitting (UTC+8 and UTC-5, multi-day session) and exact parity between incremental `daily_stats` and `rebuild_daily_stats`.
   - Analytics queries (`Day`, `Week`, `Month`, `Lifetime`, per-app breakdown, longest/avg session, transition rate, day-over-day comparison, recent sessions, uncertain flag).
   - Reality Check comparisons (0 ms and active totals).
   - Valid backup export/import round-trip (JSON and file) and rejection of invalid backups (bad JSON, unsupported schema version, missing app FK, invalid enum, negative active_ms) leaving existing DB rows untouched.
   - Confirmed reset (`confirm = false` rejected; `confirm = true` clears `sessions`, `scroll_events`, `daily_stats`, `achievements` while preserving `applications` and `settings`).
2. Update `test/rust_bridge_test.dart` to also test `initDatabase` (temp file cleaned up in `addTearDown`), `getAppSettings`, `getAnalyticsSummary`, `getRealityCheck`, `exportBackupJson`, `importBackupJson`, and `resetAllTrackingData`.
3. Update `docs/database/schema.md` with exact schema version, tables, columns, constraints, indexes, migration rules, splitting/recovery rules, backup schema, and reset rules.
4. Update `docs/implementation-plan/doomscroll-tracker/phase-3.md` checkboxes and status (`✅ Done`) only after all verification checks pass.

## Verification Commands
- `cargo test --manifest-path rust/Cargo.toml`
- `flutter_rust_bridge_codegen generate`
- `cargo build --manifest-path rust/Cargo.toml`
- `Push-Location rust; cargo run --bin uniffi-bindgen -- generate --library target/debug/doomscroll_core.dll --language kotlin --out-dir ../bindings/kotlin; Pop-Location`
- `flutter analyze`
- `flutter test`
- `$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"; Push-Location android; .\gradlew.bat testDebugUnitTest; Pop-Location`
- `graphify update .` (if installed on PATH)

## Pitfalls to Watch
- PowerShell 5.1 does not support `&&`; use `;` and check `$LASTEXITCODE`.
- `flutter_rust_bridge_codegen` does not support `u128` or certain complex generic types in `api.rs` — stick to standard primitives (`u32`, `u64`, `i64`, `i32`, `f64`, `bool`, `String`, `Option<T>`, `Vec<T>`, `Result<T, String>`) in `api.rs` DTOs and signatures.
- Ensure `test/rust_bridge_test.dart` still passes all Phase 2 assertions first (before `initDatabase` is called) so in-memory fallback stays verified, and cleans up its temp SQLite file (`-wal`/`-shm` included) on teardown.
- Do NOT commit any changes (`git status` only).

## Re-plan if:
- `flutter_rust_bridge_codegen generate` or `uniffi-bindgen` fails due to an incompatible type/signature or toolchain mismatch.
- `rusqlite` bundled compilation fails on host or Android target.
- Any existing Phase 2 test in `core_tests.rs`, `test/rust_bridge_test.dart`, or Android `testDebugUnitTest` breaks due to an unexpected coupling.
