use rusqlite::{params, Connection, OptionalExtension, Row};

use crate::analytics::{rebuild_daily_stats, split_session_by_local_day};
use crate::classifier::{classify_session, ClassifierThresholds};
use crate::database::seed::{app_id_to_db_id, db_id_to_app_id};
use crate::database::DbError;
use crate::events::{AppId, Classification, Confidence, EventType, LaunchOrigin};
use crate::sessions::{SessionEndReason, SessionRecord, SessionState};

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct RecoveryReport {
    pub recovered_count: u32,
    pub next_session_id: u64,
}

/// Inserts or updates a session row atomically (preserving `id` across checkpoints).
pub fn upsert_session(conn: &Connection, session: &SessionRecord) -> Result<(), DbError> {
    let app_db_id = app_id_to_db_id(session.app_id);
    let (status_str, end_reason_str) = encode_state_and_reason(session.state, session.end_reason);

    conn.execute(
        "INSERT INTO sessions (
            id, app_id, package_name, app_version, start_at, end_at,
            start_elapsed_ms, last_reliable_elapsed_ms, last_reliable_wall_ms,
            active_ms, estimated_transitions, classification,
            is_classification_uncertain, confidence, launch_origin, status, end_reason
         ) VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10, ?11, ?12, ?13, ?14, ?15, ?16, ?17)
         ON CONFLICT(id) DO UPDATE SET
            app_id = excluded.app_id,
            package_name = excluded.package_name,
            app_version = excluded.app_version,
            start_at = excluded.start_at,
            end_at = excluded.end_at,
            start_elapsed_ms = excluded.start_elapsed_ms,
            last_reliable_elapsed_ms = excluded.last_reliable_elapsed_ms,
            last_reliable_wall_ms = excluded.last_reliable_wall_ms,
            active_ms = excluded.active_ms,
            estimated_transitions = excluded.estimated_transitions,
            classification = excluded.classification,
            is_classification_uncertain = excluded.is_classification_uncertain,
            confidence = excluded.confidence,
            launch_origin = excluded.launch_origin,
            status = excluded.status,
            end_reason = excluded.end_reason",
        params![
            session.id as i64,
            app_db_id,
            session.package_name,
            session.app_version,
            session.start_wall_ms,
            session.end_wall_ms,
            session.start_elapsed_ms,
            session.last_reliable_elapsed_ms,
            session.last_reliable_wall_ms,
            session.active_ms as i64,
            session.estimated_transitions.map(i64::from),
            classification_to_str(session.classification),
            i64::from(session.is_classification_uncertain),
            confidence_to_str(session.confidence),
            launch_origin_to_str(session.launch_origin),
            status_str,
            end_reason_str,
        ],
    )?;
    Ok(())
}

/// Persists minimal sanitized scroll metadata with zero content payloads.
pub fn record_scroll_event(
    conn: &Connection,
    session_id: u64,
    event_at: i64,
    event_type: EventType,
    transition_delta: u32,
) -> Result<(), DbError> {
    conn.execute(
        "INSERT INTO scroll_events (session_id, event_at, normalized_event_type, transition_delta)
         VALUES (?1, ?2, ?3, ?4)",
        params![
            session_id as i64,
            event_at,
            event_type_to_str(event_type),
            i64::from(transition_delta),
        ],
    )?;
    Ok(())
}

/// Atomically persists a closed session and increments `daily_stats` across its local-day slices.
/// If the session row was already `'Closed'`, `daily_stats` is not incremented again (no double counting).
pub fn close_session_and_update_daily_stats(
    conn: &mut Connection,
    session: &SessionRecord,
    tz_offset_minutes: i32,
) -> Result<(), DbError> {
    let tx = conn.transaction()?;

    let existing_status: Option<String> = tx
        .query_row(
            "SELECT status FROM sessions WHERE id = ?1",
            params![session.id as i64],
            |row| row.get(0),
        )
        .optional()?;

    let already_closed = existing_status.as_deref() == Some("Closed");

    upsert_session(&tx, session)?;

    if !already_closed {
        for slice in split_session_by_local_day(session, tz_offset_minutes) {
            let app_db_id = app_id_to_db_id(slice.app_id);
            tx.execute(
                "INSERT INTO daily_stats (
                    local_date, app_id, feed_ms, doomscroll_ms, session_count, estimated_transitions
                 ) VALUES (?1, ?2, ?3, ?4, ?5, ?6)
                 ON CONFLICT(local_date, app_id) DO UPDATE SET
                    feed_ms = feed_ms + excluded.feed_ms,
                    doomscroll_ms = doomscroll_ms + excluded.doomscroll_ms,
                    session_count = session_count + excluded.session_count,
                    estimated_transitions = estimated_transitions + excluded.estimated_transitions",
                params![
                    slice.local_date,
                    app_db_id,
                    slice.feed_ms as i64,
                    slice.doomscroll_ms as i64,
                    i64::from(slice.session_count),
                    i64::from(slice.estimated_transitions),
                ],
            )?;
        }
    }

    tx.commit()?;
    Ok(())
}

/// Closes any interrupted (non-Closed) sessions at `last_reliable_wall_ms` without inventing missing time,
/// and rebuilds `daily_stats` if any sessions were recovered so there is zero double counting.
pub fn recover_interrupted_sessions(
    conn: &mut Connection,
    thresholds: &ClassifierThresholds,
    tz_offset_minutes: i32,
) -> Result<RecoveryReport, DbError> {
    let mut recovered_count = 0u32;

    {
        let tx = conn.transaction()?;
        let mut interrupted = Vec::new();
        {
            let mut stmt = tx.prepare(
                "SELECT id, app_id, package_name, app_version, start_at, end_at,
                        start_elapsed_ms, last_reliable_elapsed_ms, last_reliable_wall_ms,
                        active_ms, estimated_transitions, classification,
                        is_classification_uncertain, confidence, launch_origin, status, end_reason
                 FROM sessions
                 WHERE status != 'Closed'
                 ORDER BY id ASC",
            )?;
            let rows = stmt.query_map([], row_to_session_record)?;
            for row in rows {
                interrupted.push(row?);
            }
        }

        for mut session in interrupted {
            let outcome = classify_session(
                true,
                session.active_ms,
                session.estimated_transitions,
                session.confidence,
                thresholds,
            );
            session.end_wall_ms = Some(session.last_reliable_wall_ms);
            session.state = SessionState::Closed(SessionEndReason::InterruptedRecovery);
            session.end_reason = Some(SessionEndReason::InterruptedRecovery);
            session.classification = outcome.classification;
            session.is_classification_uncertain = outcome.is_uncertain;
            upsert_session(&tx, &session)?;
            recovered_count += 1;
        }

        tx.commit()?;
    }

    if recovered_count > 0 {
        rebuild_daily_stats(conn, tz_offset_minutes)?;
    }

    let next_session_id: u64 = conn.query_row(
        "SELECT COALESCE(MAX(id), 0) + 1 FROM sessions",
        [],
        |row| Ok(row.get::<_, i64>(0)? as u64),
    )?;

    Ok(RecoveryReport {
        recovered_count,
        next_session_id,
    })
}

/// Loads up to `limit` most recent closed sessions (newest first).
pub fn load_recent_sessions(conn: &Connection, limit: u32) -> Result<Vec<SessionRecord>, DbError> {
    let mut stmt = conn.prepare(
        "SELECT id, app_id, package_name, app_version, start_at, end_at,
                start_elapsed_ms, last_reliable_elapsed_ms, last_reliable_wall_ms,
                active_ms, estimated_transitions, classification,
                is_classification_uncertain, confidence, launch_origin, status, end_reason
         FROM sessions
         WHERE status = 'Closed'
         ORDER BY start_at DESC, id DESC
         LIMIT ?1",
    )?;
    let rows = stmt.query_map(params![i64::from(limit)], row_to_session_record)?;
    let mut out = Vec::new();
    for row in rows {
        out.push(row?);
    }
    Ok(out)
}

pub(crate) fn row_to_session_record(row: &Row<'_>) -> rusqlite::Result<SessionRecord> {
    let id = row.get::<_, i64>(0)? as u64;
    let app_db_id = row.get::<_, i64>(1)?;
    let package_name: String = row.get(2)?;
    let app_version: Option<String> = row.get(3)?;
    let start_wall_ms: i64 = row.get(4)?;
    let end_wall_ms: Option<i64> = row.get(5)?;
    let start_elapsed_ms: i64 = row.get(6)?;
    let last_reliable_elapsed_ms: i64 = row.get(7)?;
    let last_reliable_wall_ms: i64 = row.get(8)?;
    let active_ms = row.get::<_, i64>(9)? as u64;
    let estimated_transitions = row.get::<_, Option<i64>>(10)?.map(|v| v as u32);
    let classification_str: String = row.get(11)?;
    let is_classification_uncertain = row.get::<_, i64>(12)? != 0;
    let confidence_str: String = row.get(13)?;
    let launch_origin_str: String = row.get(14)?;
    let status_str: String = row.get(15)?;
    let end_reason_str: Option<String> = row.get(16)?;

    let app_id = db_id_to_app_id(app_db_id)
        .or_else(|| AppId::from_package_name(&package_name))
        .unwrap_or(AppId::TikTok);

    let end_reason = end_reason_str.as_deref().and_then(parse_end_reason);
    let state = parse_session_state(&status_str, end_reason, last_reliable_elapsed_ms);

    Ok(SessionRecord {
        id,
        app_id,
        package_name,
        app_version,
        start_wall_ms,
        end_wall_ms,
        start_elapsed_ms,
        last_reliable_elapsed_ms,
        last_reliable_wall_ms,
        active_ms,
        estimated_transitions,
        confidence: parse_confidence(&confidence_str).unwrap_or(Confidence::Uncertain),
        classification: parse_classification(&classification_str).unwrap_or(Classification::Casual),
        is_classification_uncertain,
        launch_origin: parse_launch_origin(&launch_origin_str).unwrap_or(LaunchOrigin::Direct),
        state,
        end_reason,
    })
}

pub fn classification_to_str(c: Classification) -> &'static str {
    match c {
        Classification::Normal => "Normal",
        Classification::Casual => "Casual",
        Classification::Doomscrolling => "Doomscrolling",
        Classification::Extreme => "Extreme",
    }
}

pub fn parse_classification(raw: &str) -> Option<Classification> {
    match raw {
        "Normal" => Some(Classification::Normal),
        "Casual" => Some(Classification::Casual),
        "Doomscrolling" => Some(Classification::Doomscrolling),
        "Extreme" => Some(Classification::Extreme),
        _ => None,
    }
}

pub fn confidence_to_str(c: Confidence) -> &'static str {
    match c {
        Confidence::High => "High",
        Confidence::Medium => "Medium",
        Confidence::Uncertain => "Uncertain",
    }
}

pub fn parse_confidence(raw: &str) -> Option<Confidence> {
    match raw {
        "High" => Some(Confidence::High),
        "Medium" => Some(Confidence::Medium),
        "Uncertain" => Some(Confidence::Uncertain),
        _ => None,
    }
}

pub fn launch_origin_to_str(o: LaunchOrigin) -> &'static str {
    match o {
        LaunchOrigin::Direct => "Direct",
        LaunchOrigin::DashboardLauncher => "DashboardLauncher",
    }
}

pub fn parse_launch_origin(raw: &str) -> Option<LaunchOrigin> {
    match raw {
        "Direct" => Some(LaunchOrigin::Direct),
        "DashboardLauncher" => Some(LaunchOrigin::DashboardLauncher),
        _ => None,
    }
}

pub fn end_reason_to_str(r: SessionEndReason) -> &'static str {
    match r {
        SessionEndReason::AppSwitch => "AppSwitch",
        SessionEndReason::NonFeedScreen => "NonFeedScreen",
        SessionEndReason::ScreenOff => "ScreenOff",
        SessionEndReason::ServiceDisconnect => "ServiceDisconnect",
        SessionEndReason::InterruptedRecovery => "InterruptedRecovery",
    }
}

pub fn parse_end_reason(raw: &str) -> Option<SessionEndReason> {
    match raw {
        "AppSwitch" => Some(SessionEndReason::AppSwitch),
        "NonFeedScreen" => Some(SessionEndReason::NonFeedScreen),
        "ScreenOff" => Some(SessionEndReason::ScreenOff),
        "ServiceDisconnect" => Some(SessionEndReason::ServiceDisconnect),
        "InterruptedRecovery" => Some(SessionEndReason::InterruptedRecovery),
        _ => None,
    }
}

pub fn event_type_to_str(t: EventType) -> &'static str {
    match t {
        EventType::WindowStateChanged => "WINDOW_STATE_CHANGED",
        EventType::WindowContentChanged => "WINDOW_CONTENT_CHANGED",
        EventType::ViewScrolled => "VIEW_SCROLLED",
        EventType::ScreenOff => "SCREEN_OFF",
        EventType::ForegroundChanged => "FOREGROUND_CHANGED",
        EventType::ServiceDisconnected => "SERVICE_DISCONNECTED",
    }
}

fn encode_state_and_reason(
    state: SessionState,
    end_reason: Option<SessionEndReason>,
) -> (&'static str, Option<&'static str>) {
    match state {
        SessionState::Active => ("Active", None),
        SessionState::PausedNonFeed { .. } => ("PausedNonFeed", None),
        SessionState::Closed(reason) => (
            "Closed",
            Some(end_reason_to_str(end_reason.unwrap_or(reason))),
        ),
    }
}

fn parse_session_state(
    status: &str,
    end_reason: Option<SessionEndReason>,
    last_reliable_elapsed_ms: i64,
) -> SessionState {
    match status {
        "Active" => SessionState::Active,
        "PausedNonFeed" => SessionState::PausedNonFeed {
            paused_at_elapsed_ms: last_reliable_elapsed_ms,
        },
        "Closed" => SessionState::Closed(end_reason.unwrap_or(SessionEndReason::InterruptedRecovery)),
        _ => SessionState::Closed(SessionEndReason::InterruptedRecovery),
    }
}
