use std::collections::HashSet;
use std::path::Path;

use rusqlite::{params, Connection};
use serde::{Deserialize, Serialize};

use crate::analytics::rebuild_daily_stats;
use crate::database::migrations::CURRENT_SCHEMA_VERSION;
use crate::database::seed::{
    seed_defaults, KEY_DOOMSCROLL_MIN_MS, KEY_DOOMSCROLL_MIN_TRANSITIONS, KEY_EXTREME_MIN_MS,
    KEY_ONBOARDING_COMPLETED, KEY_THEME_PREFERENCE, KEY_TRACKING_ENABLED, KEY_USER_NAME,
    MAX_USER_NAME_LEN,
};
use crate::database::session_store::{
    parse_classification, parse_confidence, parse_end_reason, parse_launch_origin,
};
use crate::database::DbError;

pub const BACKUP_APP_ID: &str = "doomscroll_tracker";
pub const BACKUP_SCHEMA_VERSION: u32 = CURRENT_SCHEMA_VERSION;

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct BackupApplicationRow {
    pub id: i64,
    pub package_name: String,
    pub display_name: String,
    pub tracking_enabled: bool,
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct BackupSessionRow {
    pub id: i64,
    pub app_id: i64,
    pub package_name: String,
    pub app_version: Option<String>,
    pub start_at: i64,
    pub end_at: Option<i64>,
    pub start_elapsed_ms: i64,
    pub last_reliable_elapsed_ms: i64,
    pub last_reliable_wall_ms: i64,
    pub active_ms: i64,
    pub estimated_transitions: Option<i64>,
    pub classification: String,
    pub is_classification_uncertain: bool,
    pub confidence: String,
    pub launch_origin: String,
    pub status: String,
    pub end_reason: Option<String>,
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct BackupScrollEventRow {
    pub id: i64,
    pub session_id: i64,
    pub event_at: i64,
    pub normalized_event_type: String,
    pub transition_delta: i64,
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct BackupDailyStatRow {
    pub local_date: String,
    pub app_id: i64,
    pub feed_ms: i64,
    pub doomscroll_ms: i64,
    pub session_count: i64,
    pub estimated_transitions: i64,
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct BackupAchievementRow {
    pub key: String,
    pub earned_at: i64,
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct BackupSettingRow {
    pub key: String,
    pub value: String,
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct BackupPayload {
    pub app: String,
    pub schema_version: u32,
    pub exported_at_ms: i64,
    pub applications: Vec<BackupApplicationRow>,
    pub sessions: Vec<BackupSessionRow>,
    pub scroll_events: Vec<BackupScrollEventRow>,
    pub daily_stats: Vec<BackupDailyStatRow>,
    pub achievements: Vec<BackupAchievementRow>,
    pub settings: Vec<BackupSettingRow>,
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct BackupImportResult {
    pub schema_version: u32,
    pub sessions_imported: u32,
    pub scroll_events_imported: u32,
    pub achievements_imported: u32,
    pub settings_imported: u32,
}

/// Exports the entire local database into a versioned JSON backup string.
pub fn export_backup_json(conn: &Connection, exported_at_ms: i64) -> Result<String, DbError> {
    let payload = build_backup_payload(conn, exported_at_ms)?;
    Ok(serde_json::to_string_pretty(&payload)?)
}

/// Exports the entire local database to a JSON file and returns the exported session count.
pub fn export_backup_to_file(
    conn: &Connection,
    path: &Path,
    exported_at_ms: i64,
) -> Result<u32, DbError> {
    let payload = build_backup_payload(conn, exported_at_ms)?;
    if let Some(parent) = path.parent() {
        if !parent.as_os_str().is_empty() {
            std::fs::create_dir_all(parent)?;
        }
    }
    let json = serde_json::to_string_pretty(&payload)?;
    std::fs::write(path, json)?;
    Ok(payload.sessions.len() as u32)
}

/// Validates a backup JSON string completely *before* modifying the database,
/// then atomically replaces database rows and rebuilds `daily_stats`.
pub fn import_backup_json(
    conn: &mut Connection,
    raw_json: &str,
    tz_offset_minutes: i32,
) -> Result<BackupImportResult, DbError> {
    let payload: BackupPayload = serde_json::from_str(raw_json)
        .map_err(|e| DbError::Validation(format!("Invalid backup JSON: {e}")))?;
    validate_backup(&payload)?;

    {
        let tx = conn.transaction()?;

        tx.execute("DELETE FROM scroll_events", [])?;
        tx.execute("DELETE FROM daily_stats", [])?;
        tx.execute("DELETE FROM achievements", [])?;
        tx.execute("DELETE FROM sessions", [])?;
        tx.execute("DELETE FROM settings", [])?;
        tx.execute("DELETE FROM applications", [])?;

        for app in &payload.applications {
            tx.execute(
                "INSERT INTO applications (id, package_name, display_name, tracking_enabled)
                 VALUES (?1, ?2, ?3, ?4)",
                params![
                    app.id,
                    app.package_name,
                    app.display_name,
                    i64::from(app.tracking_enabled)
                ],
            )?;
        }

        for s in &payload.sessions {
            tx.execute(
                "INSERT INTO sessions (
                    id, app_id, package_name, app_version, start_at, end_at,
                    start_elapsed_ms, last_reliable_elapsed_ms, last_reliable_wall_ms,
                    active_ms, estimated_transitions, classification,
                    is_classification_uncertain, confidence, launch_origin, status, end_reason
                 ) VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10, ?11, ?12, ?13, ?14, ?15, ?16, ?17)",
                params![
                    s.id,
                    s.app_id,
                    s.package_name,
                    s.app_version,
                    s.start_at,
                    s.end_at,
                    s.start_elapsed_ms,
                    s.last_reliable_elapsed_ms,
                    s.last_reliable_wall_ms,
                    s.active_ms,
                    s.estimated_transitions,
                    s.classification,
                    i64::from(s.is_classification_uncertain),
                    s.confidence,
                    s.launch_origin,
                    s.status,
                    s.end_reason,
                ],
            )?;
        }

        for ev in &payload.scroll_events {
            tx.execute(
                "INSERT INTO scroll_events (id, session_id, event_at, normalized_event_type, transition_delta)
                 VALUES (?1, ?2, ?3, ?4, ?5)",
                params![
                    ev.id,
                    ev.session_id,
                    ev.event_at,
                    ev.normalized_event_type,
                    ev.transition_delta,
                ],
            )?;
        }

        for ach in &payload.achievements {
            tx.execute(
                "INSERT INTO achievements (key, earned_at) VALUES (?1, ?2)",
                params![ach.key, ach.earned_at],
            )?;
        }

        for setting in &payload.settings {
            tx.execute(
                "INSERT INTO settings (key, value) VALUES (?1, ?2)",
                params![setting.key, setting.value],
            )?;
        }

        tx.commit()?;
    }

    seed_defaults(conn)?;
    rebuild_daily_stats(conn, tz_offset_minutes)?;

    Ok(BackupImportResult {
        schema_version: payload.schema_version,
        sessions_imported: payload.sessions.len() as u32,
        scroll_events_imported: payload.scroll_events.len() as u32,
        achievements_imported: payload.achievements.len() as u32,
        settings_imported: payload.settings.len() as u32,
    })
}

/// Reads a backup JSON file, validates it, and imports it atomically.
pub fn import_backup_from_file(
    conn: &mut Connection,
    path: &Path,
    tz_offset_minutes: i32,
) -> Result<BackupImportResult, DbError> {
    let content = std::fs::read_to_string(path)?;
    import_backup_json(conn, &content, tz_offset_minutes)
}

pub fn validate_backup(payload: &BackupPayload) -> Result<(), DbError> {
    if payload.app != BACKUP_APP_ID {
        return Err(DbError::Validation(format!(
            "Unexpected backup app identifier '{}'",
            payload.app
        )));
    }
    if payload.schema_version != BACKUP_SCHEMA_VERSION {
        return Err(DbError::Validation(format!(
            "Unsupported backup schema_version {} (expected {})",
            payload.schema_version, BACKUP_SCHEMA_VERSION
        )));
    }

    let mut app_ids = HashSet::new();
    for app in &payload.applications {
        if !(1..=3).contains(&app.id) {
            return Err(DbError::Validation(format!(
                "Invalid application id {}",
                app.id
            )));
        }
        if app.package_name.trim().is_empty() || app.display_name.trim().is_empty() {
            return Err(DbError::Validation(
                "Application package_name and display_name must be non-empty".to_string(),
            ));
        }
        if !app_ids.insert(app.id) {
            return Err(DbError::Validation(format!(
                "Duplicate application id {}",
                app.id
            )));
        }
    }

    let mut session_ids = HashSet::new();
    for s in &payload.sessions {
        if s.id <= 0 || !session_ids.insert(s.id) {
            return Err(DbError::Validation(format!(
                "Invalid or duplicate session id {}",
                s.id
            )));
        }
        if !app_ids.contains(&s.app_id) {
            return Err(DbError::Validation(format!(
                "Session {} references missing application id {}",
                s.id, s.app_id
            )));
        }
        if s.active_ms < 0 {
            return Err(DbError::Validation(format!(
                "Session {} has negative active_ms",
                s.id
            )));
        }
        if let Some(t) = s.estimated_transitions {
            if t < 0 {
                return Err(DbError::Validation(format!(
                    "Session {} has negative estimated_transitions",
                    s.id
                )));
            }
        }
        if parse_classification(&s.classification).is_none() {
            return Err(DbError::Validation(format!(
                "Session {} has invalid classification '{}'",
                s.id, s.classification
            )));
        }
        if parse_confidence(&s.confidence).is_none() {
            return Err(DbError::Validation(format!(
                "Session {} has invalid confidence '{}'",
                s.id, s.confidence
            )));
        }
        if parse_launch_origin(&s.launch_origin).is_none() {
            return Err(DbError::Validation(format!(
                "Session {} has invalid launch_origin '{}'",
                s.id, s.launch_origin
            )));
        }
        if !matches!(s.status.as_str(), "Active" | "PausedNonFeed" | "Closed") {
            return Err(DbError::Validation(format!(
                "Session {} has invalid status '{}'",
                s.id, s.status
            )));
        }
        if let Some(reason) = s.end_reason.as_deref() {
            if parse_end_reason(reason).is_none() {
                return Err(DbError::Validation(format!(
                    "Session {} has invalid end_reason '{}'",
                    s.id, reason
                )));
            }
        }
    }

    for ev in &payload.scroll_events {
        if ev.id <= 0 {
            return Err(DbError::Validation(format!(
                "Invalid scroll_event id {}",
                ev.id
            )));
        }
        if !session_ids.contains(&ev.session_id) {
            return Err(DbError::Validation(format!(
                "Scroll event {} references missing session id {}",
                ev.id, ev.session_id
            )));
        }
        if ev.transition_delta < 0 {
            return Err(DbError::Validation(format!(
                "Scroll event {} has negative transition_delta",
                ev.id
            )));
        }
    }

    let mut doomscroll_ms: Option<u64> = None;
    let mut extreme_ms: Option<u64> = None;
    for setting in &payload.settings {
        match setting.key.as_str() {
            KEY_DOOMSCROLL_MIN_MS => {
                let v = setting.value.parse::<u64>().map_err(|_| {
                    DbError::Validation("Invalid doomscroll_min_duration_ms".to_string())
                })?;
                if v == 0 {
                    return Err(DbError::Validation(
                        "doomscroll_min_duration_ms must be > 0".to_string(),
                    ));
                }
                doomscroll_ms = Some(v);
            }
            KEY_DOOMSCROLL_MIN_TRANSITIONS => {
                let v = setting.value.parse::<u32>().map_err(|_| {
                    DbError::Validation("Invalid doomscroll_min_transitions".to_string())
                })?;
                if v == 0 {
                    return Err(DbError::Validation(
                        "doomscroll_min_transitions must be > 0".to_string(),
                    ));
                }
            }
            KEY_EXTREME_MIN_MS => {
                let v = setting.value.parse::<u64>().map_err(|_| {
                    DbError::Validation("Invalid extreme_min_duration_ms".to_string())
                })?;
                extreme_ms = Some(v);
            }
            KEY_TRACKING_ENABLED => {
                if !matches!(setting.value.as_str(), "true" | "false" | "1" | "0") {
                    return Err(DbError::Validation(format!(
                        "Invalid tracking_enabled '{}'",
                        setting.value
                    )));
                }
            }
            KEY_THEME_PREFERENCE => {
                if !matches!(setting.value.as_str(), "system" | "light" | "dark") {
                    return Err(DbError::Validation(format!(
                        "Invalid theme_preference '{}'",
                        setting.value
                    )));
                }
            }
            KEY_ONBOARDING_COMPLETED => {
                if !matches!(setting.value.as_str(), "true" | "false" | "1" | "0") {
                    return Err(DbError::Validation(format!(
                        "Invalid onboarding_completed '{}'",
                        setting.value
                    )));
                }
            }
            KEY_USER_NAME => {
                let trimmed = setting.value.trim();
                if trimmed.is_empty() || trimmed.chars().count() > MAX_USER_NAME_LEN {
                    return Err(DbError::Validation(format!(
                        "Invalid user_name length (must be 1..={MAX_USER_NAME_LEN})"
                    )));
                }
            }
            _ => {}
        }
    }

    if let (Some(d), Some(e)) = (doomscroll_ms, extreme_ms) {
        if e < d {
            return Err(DbError::Validation(
                "extreme_min_duration_ms must be >= doomscroll_min_duration_ms".to_string(),
            ));
        }
    }

    Ok(())
}

fn build_backup_payload(conn: &Connection, exported_at_ms: i64) -> Result<BackupPayload, DbError> {
    let applications = {
        let mut stmt = conn.prepare(
            "SELECT id, package_name, display_name, tracking_enabled
             FROM applications
             ORDER BY id ASC",
        )?;
        let rows = stmt.query_map([], |row| {
            Ok(BackupApplicationRow {
                id: row.get(0)?,
                package_name: row.get(1)?,
                display_name: row.get(2)?,
                tracking_enabled: row.get::<_, i64>(3)? != 0,
            })
        })?;
        rows.collect::<Result<Vec<_>, _>>()?
    };

    let sessions = {
        let mut stmt = conn.prepare(
            "SELECT id, app_id, package_name, app_version, start_at, end_at,
                    start_elapsed_ms, last_reliable_elapsed_ms, last_reliable_wall_ms,
                    active_ms, estimated_transitions, classification,
                    is_classification_uncertain, confidence, launch_origin, status, end_reason
             FROM sessions
             ORDER BY id ASC",
        )?;
        let rows = stmt.query_map([], |row| {
            Ok(BackupSessionRow {
                id: row.get(0)?,
                app_id: row.get(1)?,
                package_name: row.get(2)?,
                app_version: row.get(3)?,
                start_at: row.get(4)?,
                end_at: row.get(5)?,
                start_elapsed_ms: row.get(6)?,
                last_reliable_elapsed_ms: row.get(7)?,
                last_reliable_wall_ms: row.get(8)?,
                active_ms: row.get(9)?,
                estimated_transitions: row.get(10)?,
                classification: row.get(11)?,
                is_classification_uncertain: row.get::<_, i64>(12)? != 0,
                confidence: row.get(13)?,
                launch_origin: row.get(14)?,
                status: row.get(15)?,
                end_reason: row.get(16)?,
            })
        })?;
        rows.collect::<Result<Vec<_>, _>>()?
    };

    let scroll_events = {
        let mut stmt = conn.prepare(
            "SELECT id, session_id, event_at, normalized_event_type, transition_delta
             FROM scroll_events
             ORDER BY id ASC",
        )?;
        let rows = stmt.query_map([], |row| {
            Ok(BackupScrollEventRow {
                id: row.get(0)?,
                session_id: row.get(1)?,
                event_at: row.get(2)?,
                normalized_event_type: row.get(3)?,
                transition_delta: row.get(4)?,
            })
        })?;
        rows.collect::<Result<Vec<_>, _>>()?
    };

    let daily_stats = {
        let mut stmt = conn.prepare(
            "SELECT local_date, app_id, feed_ms, doomscroll_ms, session_count, estimated_transitions
             FROM daily_stats
             ORDER BY local_date ASC, app_id ASC",
        )?;
        let rows = stmt.query_map([], |row| {
            Ok(BackupDailyStatRow {
                local_date: row.get(0)?,
                app_id: row.get(1)?,
                feed_ms: row.get(2)?,
                doomscroll_ms: row.get(3)?,
                session_count: row.get(4)?,
                estimated_transitions: row.get(5)?,
            })
        })?;
        rows.collect::<Result<Vec<_>, _>>()?
    };

    let achievements = {
        let mut stmt = conn.prepare(
            "SELECT key, earned_at FROM achievements ORDER BY key ASC",
        )?;
        let rows = stmt.query_map([], |row| {
            Ok(BackupAchievementRow {
                key: row.get(0)?,
                earned_at: row.get(1)?,
            })
        })?;
        rows.collect::<Result<Vec<_>, _>>()?
    };

    let settings = {
        let mut stmt = conn.prepare("SELECT key, value FROM settings ORDER BY key ASC")?;
        let rows = stmt.query_map([], |row| {
            Ok(BackupSettingRow {
                key: row.get(0)?,
                value: row.get(1)?,
            })
        })?;
        rows.collect::<Result<Vec<_>, _>>()?
    };

    Ok(BackupPayload {
        app: BACKUP_APP_ID.to_string(),
        schema_version: BACKUP_SCHEMA_VERSION,
        exported_at_ms,
        applications,
        sessions,
        scroll_events,
        daily_stats,
        achievements,
        settings,
    })
}
