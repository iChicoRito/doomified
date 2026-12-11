use std::collections::HashSet;

use rusqlite::{params, Connection, OptionalExtension};

use crate::classifier::ClassifierThresholds;
use crate::events::AppId;

use super::DbError;

pub const KEY_DOOMSCROLL_MIN_MS: &str = "doomscroll_min_duration_ms";
pub const KEY_DOOMSCROLL_MIN_TRANSITIONS: &str = "doomscroll_min_transitions";
pub const KEY_EXTREME_MIN_MS: &str = "extreme_min_duration_ms";
pub const KEY_TRACKING_ENABLED: &str = "tracking_enabled";
pub const KEY_THEME_PREFERENCE: &str = "theme_preference";
pub const KEY_USER_NAME: &str = "user_name";
pub const KEY_ONBOARDING_COMPLETED: &str = "onboarding_completed";
/// Local day (`YYYY-MM-DD`) the daily streak page was last shown.
pub const KEY_STREAK_CELEBRATED_DAY: &str = "streak_celebrated_day";
pub const DEFAULT_USER_NAME: &str = "Scroller";
pub const MAX_USER_NAME_LEN: usize = 64;

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct AppPreference {
    pub id: i64,
    pub app_id: AppId,
    pub package_name: String,
    pub display_name: String,
    pub tracking_enabled: bool,
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct AppSettings {
    pub tracking_enabled: bool,
    pub theme_preference: String,
    pub user_name: String,
    pub onboarding_completed: bool,
    pub thresholds: ClassifierThresholds,
    pub apps: Vec<AppPreference>,
}

pub fn app_id_to_db_id(app_id: AppId) -> i64 {
    match app_id {
        AppId::TikTok => 1,
        AppId::Instagram => 2,
        AppId::Facebook => 3,
    }
}

pub fn db_id_to_app_id(id: i64) -> Option<AppId> {
    match id {
        1 => Some(AppId::TikTok),
        2 => Some(AppId::Instagram),
        3 => Some(AppId::Facebook),
        _ => None,
    }
}

/// Seeds default target applications and default user settings idempotently.
pub fn seed_defaults(conn: &mut Connection) -> Result<(), DbError> {
    let tx = conn.transaction()?;

    for app in [AppId::TikTok, AppId::Instagram, AppId::Facebook] {
        tx.execute(
            "INSERT OR IGNORE INTO applications (id, package_name, display_name, tracking_enabled)
             VALUES (?1, ?2, ?3, 1)",
            params![app_id_to_db_id(app), app.canonical_package(), app.display_name()],
        )?;
    }

    let defaults = ClassifierThresholds::default();
    let default_settings = [
        (KEY_DOOMSCROLL_MIN_MS, defaults.doomscroll_min_ms.to_string()),
        (
            KEY_DOOMSCROLL_MIN_TRANSITIONS,
            defaults.doomscroll_min_transitions.to_string(),
        ),
        (KEY_EXTREME_MIN_MS, defaults.extreme_min_ms.to_string()),
        (KEY_TRACKING_ENABLED, "true".to_string()),
        (KEY_THEME_PREFERENCE, "system".to_string()),
        (KEY_USER_NAME, DEFAULT_USER_NAME.to_string()),
        (KEY_ONBOARDING_COMPLETED, "false".to_string()),
    ];

    for (key, value) in default_settings {
        tx.execute(
            "INSERT OR IGNORE INTO settings (key, value) VALUES (?1, ?2)",
            params![key, value],
        )?;
    }

    tx.commit()?;
    Ok(())
}

pub fn load_settings(conn: &Connection) -> Result<AppSettings, DbError> {
    let defaults = ClassifierThresholds::default();
    let doomscroll_min_ms = get_setting_u64(conn, KEY_DOOMSCROLL_MIN_MS)?
        .unwrap_or(defaults.doomscroll_min_ms);
    let doomscroll_min_transitions = get_setting_u32(conn, KEY_DOOMSCROLL_MIN_TRANSITIONS)?
        .unwrap_or(defaults.doomscroll_min_transitions);
    let extreme_min_ms =
        get_setting_u64(conn, KEY_EXTREME_MIN_MS)?.unwrap_or(defaults.extreme_min_ms);
    let tracking_enabled = get_setting_bool(conn, KEY_TRACKING_ENABLED)?.unwrap_or(true);
    let theme_preference =
        get_setting_string(conn, KEY_THEME_PREFERENCE)?.unwrap_or_else(|| "system".to_string());
    let user_name = get_setting_string(conn, KEY_USER_NAME)?
        .map(|s| s.trim().to_string())
        .filter(|s| !s.is_empty())
        .unwrap_or_else(|| DEFAULT_USER_NAME.to_string());
    let onboarding_completed = get_setting_bool(conn, KEY_ONBOARDING_COMPLETED)?.unwrap_or(false);

    let mut stmt = conn.prepare(
        "SELECT id, package_name, display_name, tracking_enabled
         FROM applications
         ORDER BY id ASC",
    )?;
    let rows = stmt.query_map([], |row| {
        let id: i64 = row.get(0)?;
        let package_name: String = row.get(1)?;
        let display_name: String = row.get(2)?;
        let enabled_int: i64 = row.get(3)?;
        Ok((id, package_name, display_name, enabled_int != 0))
    })?;

    let mut apps = Vec::new();
    for row in rows {
        let (id, package_name, display_name, tracking_enabled) = row?;
        let app_id = db_id_to_app_id(id)
            .or_else(|| AppId::from_package_name(&package_name))
            .ok_or_else(|| DbError::Validation(format!("Unknown application id {id}")))?;
        apps.push(AppPreference {
            id,
            app_id,
            package_name,
            display_name,
            tracking_enabled,
        });
    }

    Ok(AppSettings {
        tracking_enabled,
        theme_preference,
        user_name,
        onboarding_completed,
        thresholds: ClassifierThresholds {
            doomscroll_min_ms,
            doomscroll_min_transitions,
            extreme_min_ms,
        },
        apps,
    })
}

pub fn load_enabled_apps(conn: &Connection) -> Result<HashSet<AppId>, DbError> {
    let settings = load_settings(conn)?;
    Ok(settings
        .apps
        .into_iter()
        .filter(|a| a.tracking_enabled)
        .map(|a| a.app_id)
        .collect())
}

pub fn save_thresholds(
    conn: &mut Connection,
    thresholds: &ClassifierThresholds,
) -> Result<(), DbError> {
    if thresholds.doomscroll_min_ms == 0 || thresholds.doomscroll_min_transitions == 0 {
        return Err(DbError::Validation(
            "Doomscroll thresholds must be greater than zero".to_string(),
        ));
    }
    if thresholds.extreme_min_ms < thresholds.doomscroll_min_ms {
        return Err(DbError::Validation(
            "Extreme threshold must be >= doomscroll duration threshold".to_string(),
        ));
    }

    let tx = conn.transaction()?;
    set_setting_in_tx(
        &tx,
        KEY_DOOMSCROLL_MIN_MS,
        &thresholds.doomscroll_min_ms.to_string(),
    )?;
    set_setting_in_tx(
        &tx,
        KEY_DOOMSCROLL_MIN_TRANSITIONS,
        &thresholds.doomscroll_min_transitions.to_string(),
    )?;
    set_setting_in_tx(
        &tx,
        KEY_EXTREME_MIN_MS,
        &thresholds.extreme_min_ms.to_string(),
    )?;
    tx.commit()?;
    Ok(())
}

pub fn save_tracking_enabled(conn: &Connection, enabled: bool) -> Result<(), DbError> {
    conn.execute(
        "INSERT INTO settings (key, value) VALUES (?1, ?2)
         ON CONFLICT(key) DO UPDATE SET value = excluded.value",
        params![KEY_TRACKING_ENABLED, if enabled { "true" } else { "false" }],
    )?;
    Ok(())
}

pub fn save_theme_preference(conn: &Connection, theme: &str) -> Result<(), DbError> {
    if !matches!(theme, "system" | "light" | "dark") {
        return Err(DbError::Validation(format!(
            "Unsupported theme preference '{theme}' (expected system, light, or dark)"
        )));
    }
    conn.execute(
        "INSERT INTO settings (key, value) VALUES (?1, ?2)
         ON CONFLICT(key) DO UPDATE SET value = excluded.value",
        params![KEY_THEME_PREFERENCE, theme],
    )?;
    Ok(())
}

pub fn save_user_name(conn: &Connection, name: &str) -> Result<String, DbError> {
    let trimmed = name.trim();
    let normalized: String = if trimmed.is_empty() {
        DEFAULT_USER_NAME.to_string()
    } else {
        trimmed.chars().take(MAX_USER_NAME_LEN).collect()
    };
    conn.execute(
        "INSERT INTO settings (key, value) VALUES (?1, ?2)
         ON CONFLICT(key) DO UPDATE SET value = excluded.value",
        params![KEY_USER_NAME, normalized],
    )?;
    Ok(normalized)
}

pub fn save_onboarding_completed(conn: &Connection, completed: bool) -> Result<(), DbError> {
    conn.execute(
        "INSERT INTO settings (key, value) VALUES (?1, ?2)
         ON CONFLICT(key) DO UPDATE SET value = excluded.value",
        params![KEY_ONBOARDING_COMPLETED, if completed { "true" } else { "false" }],
    )?;
    Ok(())
}

pub fn load_streak_celebrated_day(conn: &Connection) -> Result<Option<String>, DbError> {
    get_setting_string(conn, KEY_STREAK_CELEBRATED_DAY)
}

/// Saves the local day the streak page was shown. Only `YYYY-MM-DD` is accepted.
pub fn save_streak_celebrated_day(conn: &Connection, day: &str) -> Result<(), DbError> {
    let valid = day.len() == 10
        && day.char_indices().all(|(i, c)| match i {
            4 | 7 => c == '-',
            _ => c.is_ascii_digit(),
        });
    if !valid {
        return Err(DbError::Validation(format!(
            "Invalid streak_celebrated_day '{day}' (expected YYYY-MM-DD)"
        )));
    }
    conn.execute(
        "INSERT INTO settings (key, value) VALUES (?1, ?2)
         ON CONFLICT(key) DO UPDATE SET value = excluded.value",
        params![KEY_STREAK_CELEBRATED_DAY, day],
    )?;
    Ok(())
}

pub fn set_app_tracking_enabled(
    conn: &Connection,
    package_name: &str,
    enabled: bool,
) -> Result<AppId, DbError> {
    let app_id = AppId::from_package_name(package_name).ok_or_else(|| {
        DbError::Validation(format!("Unsupported application package '{package_name}'"))
    })?;
    let db_id = app_id_to_db_id(app_id);
    conn.execute(
        "UPDATE applications SET tracking_enabled = ?1 WHERE id = ?2",
        params![if enabled { 1i64 } else { 0i64 }, db_id],
    )?;
    Ok(app_id)
}

fn set_setting_in_tx(tx: &rusqlite::Transaction<'_>, key: &str, value: &str) -> Result<(), DbError> {
    tx.execute(
        "INSERT INTO settings (key, value) VALUES (?1, ?2)
         ON CONFLICT(key) DO UPDATE SET value = excluded.value",
        params![key, value],
    )?;
    Ok(())
}

fn get_setting_string(conn: &Connection, key: &str) -> Result<Option<String>, DbError> {
    conn.query_row(
        "SELECT value FROM settings WHERE key = ?1",
        params![key],
        |row| row.get(0),
    )
    .optional()
    .map_err(DbError::from)
}

fn get_setting_u64(conn: &Connection, key: &str) -> Result<Option<u64>, DbError> {
    let Some(raw) = get_setting_string(conn, key)? else {
        return Ok(None);
    };
    let parsed = raw
        .parse::<u64>()
        .map_err(|_| DbError::Validation(format!("Invalid u64 setting for {key}: {raw}")))?;
    Ok(Some(parsed))
}

fn get_setting_u32(conn: &Connection, key: &str) -> Result<Option<u32>, DbError> {
    let Some(raw) = get_setting_string(conn, key)? else {
        return Ok(None);
    };
    let parsed = raw
        .parse::<u32>()
        .map_err(|_| DbError::Validation(format!("Invalid u32 setting for {key}: {raw}")))?;
    Ok(Some(parsed))
}

fn get_setting_bool(conn: &Connection, key: &str) -> Result<Option<bool>, DbError> {
    let Some(raw) = get_setting_string(conn, key)? else {
        return Ok(None);
    };
    match raw.as_str() {
        "true" | "1" => Ok(Some(true)),
        "false" | "0" => Ok(Some(false)),
        _ => Err(DbError::Validation(format!(
            "Invalid boolean setting for {key}: {raw}"
        ))),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::database::Database;

    #[test]
    fn seeds_user_name_and_onboarding_defaults() {
        let db = Database::open_in_memory().unwrap();
        let settings = db.with_conn(|conn| load_settings(conn)).unwrap();
        assert_eq!(settings.user_name, "Scroller");
        assert!(!settings.onboarding_completed);
    }

    #[test]
    fn saves_and_normalizes_user_name_and_onboarding() {
        let db = Database::open_in_memory().unwrap();
        let saved = db
            .with_conn(|conn| save_user_name(conn, "  Alex  "))
            .unwrap();
        assert_eq!(saved, "Alex");

        let fallback = db.with_conn(|conn| save_user_name(conn, "   ")).unwrap();
        assert_eq!(fallback, "Scroller");

        let long_name = "A".repeat(80);
        let clamped = db
            .with_conn(|conn| save_user_name(conn, &long_name))
            .unwrap();
        assert_eq!(clamped.chars().count(), MAX_USER_NAME_LEN);

        db.with_conn(|conn| save_onboarding_completed(conn, true))
            .unwrap();
        let settings = db.with_conn(|conn| load_settings(conn)).unwrap();
        assert_eq!(settings.user_name, clamped);
        assert!(settings.onboarding_completed);
    }

    #[test]
    fn saves_streak_celebrated_day_and_rejects_bad_format() {
        let db = Database::open_in_memory().unwrap();
        assert_eq!(db.with_conn(|conn| load_streak_celebrated_day(conn)).unwrap(), None);

        db.with_conn(|conn| save_streak_celebrated_day(conn, "2026-12-12"))
            .unwrap();
        db.with_conn(|conn| save_streak_celebrated_day(conn, "2026-12-13"))
            .unwrap();
        assert_eq!(
            db.with_conn(|conn| load_streak_celebrated_day(conn)).unwrap(),
            Some("2026-12-13".to_string())
        );

        for bad in ["", "2026-1-13", "2026/12/13", "abcd-ef-gh", "2026-12-130"] {
            assert!(db.with_conn(|conn| save_streak_celebrated_day(conn, bad)).is_err());
        }
    }
}
