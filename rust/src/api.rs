use std::path::Path;
use std::sync::Arc;
use std::time::{SystemTime, UNIX_EPOCH};

use crate::analytics::{query_analytics, AnalyticsRange};
use crate::classifier::ClassifierThresholds;
use crate::database::backup::{
    export_backup_json as db_export_backup_json, export_backup_to_file as db_export_backup_to_file,
    import_backup_json as db_import_backup_json,
    import_backup_from_file as db_import_backup_from_file,
};
use crate::database::seed::{
    load_settings, load_streak_celebrated_day, save_onboarding_completed,
    save_streak_celebrated_day, save_theme_preference, save_thresholds, save_tracking_enabled,
    save_user_name, set_app_tracking_enabled as db_set_app_tracking_enabled,
};
use crate::database::session_store::load_recent_sessions;
use crate::database::Database;
use crate::engine::global_engine;
use crate::reality_check::generate_reality_checks;
use crate::sessions::SessionRecord;

/// Summary of an active or completed feed session for the Flutter dashboard.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct SessionSummaryDto {
    pub id: u64,
    pub app_name: String,
    pub package_name: String,
    pub start_wall_ms: i64,
    pub end_wall_ms: Option<i64>,
    pub active_ms: u64,
    pub estimated_transitions: Option<u32>,
    pub classification: String,
    pub is_classification_uncertain: bool,
    pub confidence: String,
}

/// Live tracking status snapshot exposed from Rust to Flutter.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct TrackingStatusDto {
    pub tracking_enabled: bool,
    pub events_ingested: u64,
    pub has_active_session: bool,
    pub active_session: Option<SessionSummaryDto>,
    pub completed_session_count: u32,
    pub total_feed_ms: u64,
    pub total_doomscroll_ms: u64,
    pub total_estimated_transitions: u32,
}

/// Configurable rule-based classification thresholds.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct ClassifierThresholdsDto {
    pub doomscroll_min_duration_ms: u64,
    pub doomscroll_min_transitions: u32,
    pub extreme_min_duration_ms: u64,
}

/// Result returned when initializing the local SQLite database.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct DatabaseInitDto {
    pub recovered_sessions: u32,
    pub next_session_id: u64,
}

/// Per-app tracking toggle and display metadata.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct AppPreferenceDto {
    pub package_name: String,
    pub display_name: String,
    pub tracking_enabled: bool,
}

/// Persisted user settings exposed to Flutter.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct AppSettingsDto {
    pub tracking_enabled: bool,
    pub theme_preference: String,
    pub user_name: String,
    pub onboarding_completed: bool,
    pub thresholds: ClassifierThresholdsDto,
    pub apps: Vec<AppPreferenceDto>,
}

/// Per-app metrics inside an analytics summary.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct AppBreakdownDto {
    pub package_name: String,
    pub display_name: String,
    pub feed_ms: u64,
    pub doomscroll_ms: u64,
    pub session_count: u32,
    pub estimated_transitions: u32,
}

/// Single day bucket for activity charts.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct DailyTrendPointDto {
    pub local_date: String,
    pub feed_ms: u64,
    pub doomscroll_ms: u64,
    pub session_count: u32,
    pub estimated_transitions: u32,
}

/// Day-over-day comparison (today vs yesterday).
#[derive(Clone, Debug, PartialEq)]
pub struct DayOverDayComparisonDto {
    pub today_feed_ms: u64,
    pub yesterday_feed_ms: u64,
    pub feed_delta_ms: i64,
    pub feed_delta_percent: Option<f64>,
    pub today_doomscroll_ms: u64,
    pub yesterday_doomscroll_ms: u64,
    pub doomscroll_delta_ms: i64,
}

/// Full analytics summary for Day, Week, Month, or Lifetime ranges.
#[derive(Clone, Debug, PartialEq)]
pub struct AnalyticsSummaryDto {
    pub range: String,
    pub start_date: String,
    pub end_date: String,
    pub total_feed_ms: u64,
    pub total_doomscroll_ms: u64,
    pub session_count: u32,
    pub longest_session_ms: u64,
    pub average_session_ms: u64,
    pub total_estimated_transitions: u32,
    pub transitions_per_minute: f64,
    pub has_uncertain_sessions: bool,
    pub per_app: Vec<AppBreakdownDto>,
    pub daily_series: Vec<DailyTrendPointDto>,
    pub day_over_day: DayOverDayComparisonDto,
    pub lifetime_feed_ms: u64,
    pub lifetime_doomscroll_ms: u64,
}

/// Local rule-based Reality Check comparison card.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct RealityCheckDto {
    pub id: String,
    pub title: String,
    pub description: String,
    pub metric_label: String,
    pub category: String,
}

/// Result summary from importing a versioned backup file.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct BackupImportResultDto {
    pub schema_version: u32,
    pub sessions_imported: u32,
    pub scroll_events_imported: u32,
    pub achievements_imported: u32,
    pub settings_imported: u32,
}

/// Result summary from confirmed destructive reset.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct ResetResultDto {
    pub sessions_deleted: u64,
    pub scroll_events_deleted: u64,
    pub daily_stats_deleted: u64,
    pub achievements_deleted: u64,
}

impl From<&SessionRecord> for SessionSummaryDto {
    fn from(s: &SessionRecord) -> Self {
        Self {
            id: s.id,
            app_name: s.app_id.display_name().to_string(),
            package_name: s.package_name.clone(),
            start_wall_ms: s.start_wall_ms,
            end_wall_ms: s.end_wall_ms,
            active_ms: s.active_ms,
            estimated_transitions: s.estimated_transitions,
            classification: s.classification.as_label().to_string(),
            is_classification_uncertain: s.is_classification_uncertain,
            confidence: format!("{:?}", s.confidence),
        }
    }
}

/// Returns the core library readiness string.
#[flutter_rust_bridge::frb(sync)]
pub fn core_scaffold_status() -> String {
    "doomscroll_core:ready".to_string()
}

/// Opens (or reuses) the local SQLite database, recovers interrupted sessions, and attaches it
/// to the global tracking engine. Idempotent when called with the same path.
pub fn init_database(db_path: String, tz_offset_minutes: i32) -> Result<DatabaseInitDto, String> {
    let mut guard = global_engine()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());

    if let Some(existing) = guard.database() {
        if existing.path() == Some(Path::new(&db_path)) {
            guard.set_tz_offset_minutes(tz_offset_minutes);
            return Ok(DatabaseInitDto {
                recovered_sessions: 0,
                next_session_id: 1,
            });
        }
    }

    let db = Arc::new(Database::open(&db_path).map_err(|e| e.to_string())?);
    let report = guard
        .attach_database(db, tz_offset_minutes)
        .map_err(|e| e.to_string())?;
    Ok(DatabaseInitDto {
        recovered_sessions: report.recovered_count,
        next_session_id: report.next_session_id,
    })
}

/// Returns the current tracking engine status and totals.
pub fn get_tracking_status() -> TrackingStatusDto {
    let guard = global_engine()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    let (total_feed_ms, total_doomscroll_ms, total_estimated_transitions) = guard.totals();
    TrackingStatusDto {
        tracking_enabled: guard.tracking_enabled,
        events_ingested: guard.events_ingested,
        has_active_session: guard.active_session().is_some(),
        active_session: guard.active_session().map(SessionSummaryDto::from),
        completed_session_count: guard.completed_sessions().len() as u32,
        total_feed_ms,
        total_doomscroll_ms,
        total_estimated_transitions,
    }
}

/// Returns up to `limit` most recently completed sessions (newest first), reading from SQLite
/// when initialized and falling back to in-memory sessions otherwise.
pub fn get_recent_sessions(limit: u32) -> Vec<SessionSummaryDto> {
    let guard = global_engine()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    if let Some(db) = guard.database() {
        if let Ok(sessions) = db.with_conn(|conn| load_recent_sessions(conn, limit)) {
            return sessions.iter().map(SessionSummaryDto::from).collect();
        }
    }
    guard
        .completed_sessions()
        .iter()
        .rev()
        .take(limit as usize)
        .map(SessionSummaryDto::from)
        .collect()
}

/// Reads the active classifier thresholds from the Rust engine (or SQLite when attached).
pub fn get_classifier_thresholds() -> ClassifierThresholdsDto {
    let guard = global_engine()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    ClassifierThresholdsDto {
        doomscroll_min_duration_ms: guard.thresholds.doomscroll_min_ms,
        doomscroll_min_transitions: guard.thresholds.doomscroll_min_transitions,
        extreme_min_duration_ms: guard.thresholds.extreme_min_ms,
    }
}

/// Updates the active classifier thresholds in the Rust engine and persists them to SQLite.
pub fn set_classifier_thresholds(thresholds: ClassifierThresholdsDto) -> Result<(), String> {
    let mut guard = global_engine()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    let next = ClassifierThresholds {
        doomscroll_min_ms: thresholds.doomscroll_min_duration_ms,
        doomscroll_min_transitions: thresholds.doomscroll_min_transitions,
        extreme_min_ms: thresholds.extreme_min_duration_ms,
    };
    if let Some(db) = guard.database() {
        db.with_conn(|conn| save_thresholds(conn, &next))
            .map_err(|e| e.to_string())?;
    }
    guard.set_thresholds(next);
    Ok(())
}

/// Enables or disables tracking in the Rust engine and persists the setting to SQLite.
pub fn set_tracking_enabled(enabled: bool) -> Result<(), String> {
    let mut guard = global_engine()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    if let Some(db) = guard.database() {
        db.with_conn(|conn| save_tracking_enabled(conn, enabled))
            .map_err(|e| e.to_string())?;
    }
    guard.set_tracking_enabled(enabled);
    Ok(())
}

/// Queries analytics aggregates for `range` (`day`, `week`, `month`, `lifetime`).
pub fn get_analytics_summary(
    range: String,
    now_wall_ms: i64,
    tz_offset_minutes: i32,
) -> Result<AnalyticsSummaryDto, String> {
    let parsed_range = AnalyticsRange::parse(&range).map_err(|e| e.to_string())?;
    let db = {
        let guard = global_engine()
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        guard.database().ok_or_else(|| "Database is not initialized".to_string())?
    };

    let summary = db
        .with_conn(|conn| query_analytics(conn, parsed_range, now_wall_ms, tz_offset_minutes))
        .map_err(|e| e.to_string())?;

    Ok(AnalyticsSummaryDto {
        range: summary.range.as_str().to_string(),
        start_date: summary.start_date,
        end_date: summary.end_date,
        total_feed_ms: summary.total_feed_ms,
        total_doomscroll_ms: summary.total_doomscroll_ms,
        session_count: summary.session_count,
        longest_session_ms: summary.longest_session_ms,
        average_session_ms: summary.average_session_ms,
        total_estimated_transitions: summary.total_estimated_transitions,
        transitions_per_minute: summary.transitions_per_minute,
        has_uncertain_sessions: summary.has_uncertain_sessions,
        per_app: summary
            .per_app
            .into_iter()
            .map(|a| AppBreakdownDto {
                package_name: a.package_name,
                display_name: a.display_name,
                feed_ms: a.feed_ms,
                doomscroll_ms: a.doomscroll_ms,
                session_count: a.session_count,
                estimated_transitions: a.estimated_transitions,
            })
            .collect(),
        daily_series: summary
            .daily_series
            .into_iter()
            .map(|d| DailyTrendPointDto {
                local_date: d.local_date,
                feed_ms: d.feed_ms,
                doomscroll_ms: d.doomscroll_ms,
                session_count: d.session_count,
                estimated_transitions: d.estimated_transitions,
            })
            .collect(),
        day_over_day: DayOverDayComparisonDto {
            today_feed_ms: summary.day_over_day.today_feed_ms,
            yesterday_feed_ms: summary.day_over_day.yesterday_feed_ms,
            feed_delta_ms: summary.day_over_day.feed_delta_ms,
            feed_delta_percent: summary.day_over_day.feed_delta_percent,
            today_doomscroll_ms: summary.day_over_day.today_doomscroll_ms,
            yesterday_doomscroll_ms: summary.day_over_day.yesterday_doomscroll_ms,
            doomscroll_delta_ms: summary.day_over_day.doomscroll_delta_ms,
        },
        lifetime_feed_ms: summary.lifetime_feed_ms,
        lifetime_doomscroll_ms: summary.lifetime_doomscroll_ms,
    })
}

/// Generates local rule-based Reality Check comparisons for the selected analytics range.
pub fn get_reality_check(
    range: String,
    now_wall_ms: i64,
    tz_offset_minutes: i32,
) -> Result<Vec<RealityCheckDto>, String> {
    let summary = get_analytics_summary(range, now_wall_ms, tz_offset_minutes)?;
    let items = generate_reality_checks(
        summary.total_feed_ms,
        summary.total_doomscroll_ms,
        summary.total_estimated_transitions,
    );
    Ok(items
        .into_iter()
        .map(|item| RealityCheckDto {
            id: item.id,
            title: item.title,
            description: item.description,
            metric_label: item.metric_label,
            category: item.category,
        })
        .collect())
}

/// Loads all persisted settings and per-app tracking toggles.
pub fn get_app_settings() -> Result<AppSettingsDto, String> {
    let db = {
        let guard = global_engine()
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        guard.database().ok_or_else(|| "Database is not initialized".to_string())?
    };

    let settings = db
        .with_conn(|conn| load_settings(conn))
        .map_err(|e| e.to_string())?;

    Ok(AppSettingsDto {
        tracking_enabled: settings.tracking_enabled,
        theme_preference: settings.theme_preference,
        user_name: settings.user_name,
        onboarding_completed: settings.onboarding_completed,
        thresholds: ClassifierThresholdsDto {
            doomscroll_min_duration_ms: settings.thresholds.doomscroll_min_ms,
            doomscroll_min_transitions: settings.thresholds.doomscroll_min_transitions,
            extreme_min_duration_ms: settings.thresholds.extreme_min_ms,
        },
        apps: settings
            .apps
            .into_iter()
            .map(|a| AppPreferenceDto {
                package_name: a.package_name,
                display_name: a.display_name,
                tracking_enabled: a.tracking_enabled,
            })
            .collect(),
    })
}

/// Enables or disables tracking for a specific app package and persists the choice.
pub fn set_app_tracking_enabled(package_name: String, enabled: bool) -> Result<(), String> {
    let mut guard = global_engine()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    let db = guard
        .database()
        .ok_or_else(|| "Database is not initialized".to_string())?;
    let app_id = db
        .with_conn(|conn| db_set_app_tracking_enabled(conn, &package_name, enabled))
        .map_err(|e| e.to_string())?;
    guard.set_app_enabled(app_id, enabled);
    Ok(())
}

/// Persists theme preference (`system`, `light`, or `dark`).
pub fn set_theme_preference(theme: String) -> Result<(), String> {
    let db = {
        let guard = global_engine()
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        guard.database().ok_or_else(|| "Database is not initialized".to_string())?
    };
    db.with_conn(|conn| save_theme_preference(conn, &theme))
        .map_err(|e| e.to_string())
}

/// Persists the user's display name (trims whitespace; defaults to "Scroller" if empty).
pub fn set_user_name(name: String) -> Result<String, String> {
    let db = {
        let guard = global_engine()
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        guard.database().ok_or_else(|| "Database is not initialized".to_string())?
    };
    db.with_conn(|conn| save_user_name(conn, &name))
        .map_err(|e| e.to_string())
}

/// Persists whether the first-launch onboarding flow has been completed.
pub fn set_onboarding_completed(completed: bool) -> Result<(), String> {
    let db = {
        let guard = global_engine()
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        guard.database().ok_or_else(|| "Database is not initialized".to_string())?
    };
    db.with_conn(|conn| save_onboarding_completed(conn, completed))
        .map_err(|e| e.to_string())
}

/// Returns the local day (`YYYY-MM-DD`) the daily streak page was last shown.
pub fn get_streak_celebrated_day() -> Result<Option<String>, String> {
    let db = {
        let guard = global_engine()
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        guard.database().ok_or_else(|| "Database is not initialized".to_string())?
    };
    db.with_conn(|conn| load_streak_celebrated_day(conn))
        .map_err(|e| e.to_string())
}

/// Records the local day (`YYYY-MM-DD`) the daily streak page was shown.
pub fn set_streak_celebrated_day(day: String) -> Result<(), String> {
    let db = {
        let guard = global_engine()
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        guard.database().ok_or_else(|| "Database is not initialized".to_string())?
    };
    db.with_conn(|conn| save_streak_celebrated_day(conn, &day))
        .map_err(|e| e.to_string())
}

/// Exports the local SQLite database as a versioned JSON backup string.
pub fn export_backup_json() -> Result<String, String> {
    let db = {
        let guard = global_engine()
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        guard.database().ok_or_else(|| "Database is not initialized".to_string())?
    };
    let now_ms = current_epoch_ms();
    db.with_conn(|conn| db_export_backup_json(conn, now_ms))
        .map_err(|e| e.to_string())
}

/// Validates and imports a versioned JSON backup string atomically.
pub fn import_backup_json(
    payload: String,
    tz_offset_minutes: i32,
) -> Result<BackupImportResultDto, String> {
    let mut guard = global_engine()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    let db = guard
        .database()
        .ok_or_else(|| "Database is not initialized".to_string())?;

    let result = db
        .with_conn(|conn| db_import_backup_json(conn, &payload, tz_offset_minutes))
        .map_err(|e| e.to_string())?;

    guard.reset();
    let _ = guard.attach_database(db, tz_offset_minutes);

    Ok(BackupImportResultDto {
        schema_version: result.schema_version,
        sessions_imported: result.sessions_imported,
        scroll_events_imported: result.scroll_events_imported,
        achievements_imported: result.achievements_imported,
        settings_imported: result.settings_imported,
    })
}

/// Exports the local SQLite database to a JSON file and returns the exported session count.
pub fn export_backup_to_file(path: String) -> Result<u32, String> {
    let db = {
        let guard = global_engine()
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        guard.database().ok_or_else(|| "Database is not initialized".to_string())?
    };
    let now_ms = current_epoch_ms();
    db.with_conn(|conn| db_export_backup_to_file(conn, Path::new(&path), now_ms))
        .map_err(|e| e.to_string())
}

/// Validates and imports a versioned JSON backup file atomically.
pub fn import_backup_from_file(
    path: String,
    tz_offset_minutes: i32,
) -> Result<BackupImportResultDto, String> {
    let mut guard = global_engine()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    let db = guard
        .database()
        .ok_or_else(|| "Database is not initialized".to_string())?;

    let result = db
        .with_conn(|conn| db_import_backup_from_file(conn, Path::new(&path), tz_offset_minutes))
        .map_err(|e| e.to_string())?;

    guard.reset();
    let _ = guard.attach_database(db, tz_offset_minutes);

    Ok(BackupImportResultDto {
        schema_version: result.schema_version,
        sessions_imported: result.sessions_imported,
        scroll_events_imported: result.scroll_events_imported,
        achievements_imported: result.achievements_imported,
        settings_imported: result.settings_imported,
    })
}

/// Clears all recorded sessions, scroll events, daily stats, and achievements when `confirm` is true,
/// while preserving application definitions and user settings.
pub fn reset_all_tracking_data(confirm: bool) -> Result<ResetResultDto, String> {
    let mut guard = global_engine()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    let result = guard
        .reset_with_database(confirm)
        .map_err(|e| e.to_string())?;
    Ok(ResetResultDto {
        sessions_deleted: result.sessions_deleted,
        scroll_events_deleted: result.scroll_events_deleted,
        daily_stats_deleted: result.daily_stats_deleted,
        achievements_deleted: result.achievements_deleted,
    })
}

fn current_epoch_ms() -> i64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_millis() as i64)
        .unwrap_or(0)
}
