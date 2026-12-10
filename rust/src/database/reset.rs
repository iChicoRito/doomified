use rusqlite::Connection;

use super::DbError;

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct ResetResult {
    pub sessions_deleted: u64,
    pub scroll_events_deleted: u64,
    pub daily_stats_deleted: u64,
    pub achievements_deleted: u64,
}

/// Atomically clears all recorded sessions, scroll events, daily stats, and achievements
/// when `confirm` is true, while preserving `applications` and `settings`.
pub fn reset_tracking_data(conn: &mut Connection, confirm: bool) -> Result<ResetResult, DbError> {
    if !confirm {
        return Err(DbError::ConfirmationRequired);
    }

    let tx = conn.transaction()?;
    let scroll_events_deleted = tx.execute("DELETE FROM scroll_events", [])? as u64;
    let sessions_deleted = tx.execute("DELETE FROM sessions", [])? as u64;
    let daily_stats_deleted = tx.execute("DELETE FROM daily_stats", [])? as u64;
    let achievements_deleted = tx.execute("DELETE FROM achievements", [])? as u64;
    tx.commit()?;

    Ok(ResetResult {
        sessions_deleted,
        scroll_events_deleted,
        daily_stats_deleted,
        achievements_deleted,
    })
}
