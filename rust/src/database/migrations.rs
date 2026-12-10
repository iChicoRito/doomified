use std::time::{SystemTime, UNIX_EPOCH};

use rusqlite::Connection;

use super::DbError;

pub const CURRENT_SCHEMA_VERSION: u32 = 1;

/// Applies all pending versioned migrations in order inside atomic transactions.
pub fn run_migrations(conn: &mut Connection) -> Result<(), DbError> {
    conn.execute_batch(
        "CREATE TABLE IF NOT EXISTS schema_migrations (
            version INTEGER PRIMARY KEY,
            applied_at INTEGER NOT NULL
        );",
    )?;

    let current_version: u32 = conn.query_row(
        "SELECT COALESCE(MAX(version), 0) FROM schema_migrations",
        [],
        |row| row.get(0),
    )?;

    if current_version < 1 {
        apply_v1(conn)?;
    }

    Ok(())
}

fn apply_v1(conn: &mut Connection) -> Result<(), DbError> {
    let tx = conn.transaction()?;
    tx.execute_batch(
        "CREATE TABLE IF NOT EXISTS applications (
            id INTEGER PRIMARY KEY,
            package_name TEXT NOT NULL UNIQUE,
            display_name TEXT NOT NULL,
            tracking_enabled INTEGER NOT NULL DEFAULT 1 CHECK (tracking_enabled IN (0, 1))
        );

        CREATE TABLE IF NOT EXISTS sessions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            app_id INTEGER NOT NULL REFERENCES applications(id) ON DELETE RESTRICT,
            package_name TEXT NOT NULL,
            app_version TEXT,
            start_at INTEGER NOT NULL,
            end_at INTEGER,
            start_elapsed_ms INTEGER NOT NULL,
            last_reliable_elapsed_ms INTEGER NOT NULL,
            last_reliable_wall_ms INTEGER NOT NULL,
            active_ms INTEGER NOT NULL DEFAULT 0 CHECK (active_ms >= 0),
            estimated_transitions INTEGER,
            classification TEXT NOT NULL,
            is_classification_uncertain INTEGER NOT NULL DEFAULT 0 CHECK (is_classification_uncertain IN (0, 1)),
            confidence TEXT NOT NULL,
            launch_origin TEXT NOT NULL DEFAULT 'Direct',
            status TEXT NOT NULL,
            end_reason TEXT
        );

        CREATE TABLE IF NOT EXISTS scroll_events (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            session_id INTEGER NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
            event_at INTEGER NOT NULL,
            normalized_event_type TEXT NOT NULL,
            transition_delta INTEGER NOT NULL DEFAULT 0 CHECK (transition_delta >= 0)
        );

        CREATE TABLE IF NOT EXISTS daily_stats (
            local_date TEXT NOT NULL,
            app_id INTEGER NOT NULL REFERENCES applications(id) ON DELETE RESTRICT,
            feed_ms INTEGER NOT NULL DEFAULT 0 CHECK (feed_ms >= 0),
            doomscroll_ms INTEGER NOT NULL DEFAULT 0 CHECK (doomscroll_ms >= 0),
            session_count INTEGER NOT NULL DEFAULT 0 CHECK (session_count >= 0),
            estimated_transitions INTEGER NOT NULL DEFAULT 0 CHECK (estimated_transitions >= 0),
            PRIMARY KEY (local_date, app_id)
        );

        CREATE TABLE IF NOT EXISTS achievements (
            key TEXT PRIMARY KEY,
            earned_at INTEGER NOT NULL
        );

        CREATE TABLE IF NOT EXISTS settings (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
        );

        CREATE INDEX IF NOT EXISTS idx_sessions_start_at ON sessions(start_at);
        CREATE INDEX IF NOT EXISTS idx_sessions_end_at ON sessions(end_at);
        CREATE INDEX IF NOT EXISTS idx_sessions_app_id_start_at ON sessions(app_id, start_at);
        CREATE INDEX IF NOT EXISTS idx_sessions_status ON sessions(status);
        CREATE INDEX IF NOT EXISTS idx_scroll_events_session_id ON scroll_events(session_id);
        CREATE INDEX IF NOT EXISTS idx_scroll_events_event_at ON scroll_events(event_at);
        CREATE INDEX IF NOT EXISTS idx_daily_stats_app_id_date ON daily_stats(app_id, local_date);",
    )?;

    let applied_at = current_epoch_ms();
    tx.execute(
        "INSERT INTO schema_migrations (version, applied_at) VALUES (?1, ?2)",
        rusqlite::params![1i64, applied_at],
    )?;
    tx.pragma_update(None, "user_version", 1i64)?;
    tx.commit()?;
    Ok(())
}

fn current_epoch_ms() -> i64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_millis() as i64)
        .unwrap_or(0)
}
