use std::collections::BTreeMap;
use std::sync::Arc;
use std::time::{SystemTime, UNIX_EPOCH};

use doomscroll_core::analytics::{
    local_date_from_epoch_ms, query_analytics, rebuild_daily_stats, split_session_by_local_day,
    AnalyticsRange,
};
use doomscroll_core::classifier::ClassifierThresholds;
use doomscroll_core::database::backup::{
    export_backup_json, export_backup_to_file, import_backup_from_file, import_backup_json,
};
use doomscroll_core::database::migrations::CURRENT_SCHEMA_VERSION;
use doomscroll_core::database::reset::reset_tracking_data;
use doomscroll_core::database::seed::{
    load_settings, save_theme_preference, save_thresholds, set_app_tracking_enabled,
};
use doomscroll_core::database::session_store::{
    close_session_and_update_daily_stats, load_recent_sessions, recover_interrupted_sessions,
};
use doomscroll_core::database::{Database, DbError};
use doomscroll_core::engine::TrackingEngine;
use doomscroll_core::events::{
    AppId, Classification, Confidence, ContainerNodeSummary, EventType, LaunchOrigin,
    NormalizedEvent,
};
use doomscroll_core::reality_check::generate_reality_checks;
use doomscroll_core::sessions::{SessionEndReason, SessionRecord, SessionState};

fn temp_path(name: &str) -> std::path::PathBuf {
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_nanos())
        .unwrap_or(0);
    std::env::temp_dir().join(format!(
        "doomscroll_test_{name}_{}_{nanos}",
        std::process::id()
    ))
}

fn cleanup_db_files(db_path: &std::path::Path) {
    let _ = std::fs::remove_file(db_path);
    let wal = db_path.with_file_name(format!(
        "{}-wal",
        db_path.file_name().unwrap().to_string_lossy()
    ));
    let shm = db_path.with_file_name(format!(
        "{}-shm",
        db_path.file_name().unwrap().to_string_lossy()
    ));
    let _ = std::fs::remove_file(wal);
    let _ = std::fs::remove_file(shm);
}

fn tiktok_feed_event(
    event_type: EventType,
    elapsed_ms: i64,
    wall_ms: i64,
    to_index: Option<i32>,
) -> NormalizedEvent {
    NormalizedEvent {
        app_id: Some(AppId::TikTok),
        package_name: "com.zhiliaoapp.musically".to_string(),
        app_version: Some("36.0.0".to_string()),
        event_type,
        elapsed_realtime_ms: elapsed_ms,
        wall_clock_epoch_ms: wall_ms,
        window_class_name: Some("com.ss.android.ugc.aweme.main.MainActivity".to_string()),
        source_class_name: Some("androidx.viewpager.widget.ViewPager".to_string()),
        source_view_id: Some("com.zhiliaoapp.musically:id/view_pager".to_string()),
        is_scrollable: true,
        scroll_delta_x: None,
        scroll_delta_y: Some(600),
        scroll_x: None,
        scroll_y: None,
        max_scroll_x: None,
        max_scroll_y: None,
        from_index: to_index.map(|i| i.saturating_sub(1)),
        to_index,
        item_count: Some(100),
        visible_view_ids: vec!["com.zhiliaoapp.musically:id/view_pager".to_string()],
        container_hierarchy: vec![ContainerNodeSummary {
            depth: 0,
            class_name: Some("androidx.viewpager.widget.ViewPager".to_string()),
            view_id: Some("com.zhiliaoapp.musically:id/view_pager".to_string()),
            scrollable: true,
            selected: false,
        }],
        foreground_package: Some("com.zhiliaoapp.musically".to_string()),
        is_foreground_confirmed: true,
        is_screen_interactive: true,
    }
}

#[test]
fn migrations_enable_wal_foreign_keys_indexes_and_seed_defaults() {
    let db_path = temp_path("migrations.db");
    cleanup_db_files(&db_path);

    {
        let db = Database::open(&db_path).expect("database should open and migrate");
        db.with_conn(|conn| {
            let journal_mode: String =
                conn.query_row("PRAGMA journal_mode;", [], |row| row.get(0))?;
            assert_eq!(journal_mode.to_ascii_lowercase(), "wal");

            let fk_enabled: i64 = conn.query_row("PRAGMA foreign_keys;", [], |row| row.get(0))?;
            assert_eq!(fk_enabled, 1);

            let user_version: u32 =
                conn.query_row("PRAGMA user_version;", [], |row| row.get(0))?;
            assert_eq!(user_version, CURRENT_SCHEMA_VERSION);

            // Verify all 7 indexes exist.
            let index_count: i64 = conn.query_row(
                "SELECT COUNT(*) FROM sqlite_master
                 WHERE type = 'index' AND name LIKE 'idx_%'",
                [],
                |row| row.get(0),
            )?;
            assert_eq!(index_count, 7);

            // Verify scroll_events has only minimal sanitized columns (no text/content payloads).
            let mut stmt = conn.prepare("PRAGMA table_info(scroll_events);")?;
            let cols: Vec<String> = stmt
                .query_map([], |row| row.get(1))?
                .collect::<Result<Vec<_>, _>>()?;
            assert_eq!(
                cols,
                vec![
                    "id",
                    "session_id",
                    "event_at",
                    "normalized_event_type",
                    "transition_delta"
                ]
            );

            // Verify seeded settings and applications.
            let settings = load_settings(conn)?;
            assert!(settings.tracking_enabled);
            assert_eq!(settings.theme_preference, "system");
            assert_eq!(settings.thresholds, ClassifierThresholds::default());
            assert_eq!(settings.apps.len(), 3);
            assert!(settings.apps.iter().all(|a| a.tracking_enabled));
            Ok(())
        })
        .unwrap();
    }

    // Reopening is idempotent.
    let db2 = Database::open(&db_path).expect("reopen should be idempotent");
    db2.with_conn(|conn| {
        let count: i64 = conn.query_row("SELECT COUNT(*) FROM applications", [], |r| r.get(0))?;
        assert_eq!(count, 3);
        Ok(())
    })
    .unwrap();
    drop(db2);
    cleanup_db_files(&db_path);
}

#[test]
fn checkpointing_and_crash_recovery_close_without_double_counting() {
    let db_path = temp_path("recovery.db");
    cleanup_db_files(&db_path);

    let db = Arc::new(Database::open(&db_path).unwrap());
    let mut engine = TrackingEngine::new();
    engine.attach_database(db.clone(), 0).unwrap();

    // Simulate active TikTok session with scroll transitions that gets checkpointed,
    // then the process crashes (engine dropped without closing the session).
    let base_wall = 1_700_000_000_000i64;
    engine.ingest_event(&tiktok_feed_event(
        EventType::WindowStateChanged,
        1_000,
        base_wall,
        None,
    ));
    engine.ingest_event(&tiktok_feed_event(
        EventType::ViewScrolled,
        6_000,
        base_wall + 5_000,
        Some(1),
    ));
    engine.ingest_event(&tiktok_feed_event(
        EventType::ViewScrolled,
        12_000,
        base_wall + 11_000,
        Some(2),
    ));
    assert!(engine.active_session().is_some());

    // Confirm scroll_events were recorded with sanitized metadata only.
    db.with_conn(|conn| {
        let ev_count: i64 =
            conn.query_row("SELECT COUNT(*) FROM scroll_events", [], |r| r.get(0))?;
        assert_eq!(ev_count, 2);
        let status: String =
            conn.query_row("SELECT status FROM sessions WHERE id = 1", [], |r| r.get(0))?;
        assert_eq!(status, "Active");
        Ok(())
    })
    .unwrap();

    drop(engine);

    // Restart: attach a new engine to the reopened DB.
    let db2 = Arc::new(Database::open(&db_path).unwrap());
    let mut engine2 = TrackingEngine::new();
    let report = engine2.attach_database(db2.clone(), 0).unwrap();
    assert_eq!(report.recovered_count, 1);
    assert_eq!(report.next_session_id, 2);

    // Recovered session closed at last_reliable_wall_ms without inventing missing time.
    db2.with_conn(|conn| {
        let recent = load_recent_sessions(conn, 10)?;
        assert_eq!(recent.len(), 1);
        assert_eq!(recent[0].active_ms, 11_000);
        assert_eq!(recent[0].end_wall_ms, Some(base_wall + 11_000));
        assert_eq!(
            recent[0].end_reason,
            Some(SessionEndReason::InterruptedRecovery)
        );

        let (daily_feed, daily_count): (i64, i64) = conn.query_row(
            "SELECT SUM(feed_ms), SUM(session_count) FROM daily_stats",
            [],
            |r| Ok((r.get(0)?, r.get(1)?)),
        )?;
        assert_eq!(daily_feed, 11_000);
        assert_eq!(daily_count, 1);

        // Running recovery again must be a no-op with zero double counting.
        let report2 = recover_interrupted_sessions(conn, &ClassifierThresholds::default(), 0)?;
        assert_eq!(report2.recovered_count, 0);
        let (daily_feed_after, daily_count_after): (i64, i64) = conn.query_row(
            "SELECT SUM(feed_ms), SUM(session_count) FROM daily_stats",
            [],
            |r| Ok((r.get(0)?, r.get(1)?)),
        )?;
        assert_eq!(daily_feed_after, 11_000);
        assert_eq!(daily_count_after, 1);
        Ok(())
    })
    .unwrap();

    drop(engine2);
    drop(db2);
    drop(db);
    cleanup_db_files(&db_path);
}

#[test]
fn midnight_session_splitting_and_rebuild_daily_stats_match_exactly() {
    let db = Database::open_in_memory().unwrap();
    // UTC+8 (480 minutes): 2026-12-10 23:50:00 local -> 2026-12-11 00:10:00 local (20 min).
    // 2026-12-10 00:00:00 UTC = 1_796_860_800_000? Let's compute exact UTC from local_midnight_epoch_ms:
    // Instead, test using a known UTC timestamp: 2023-11-14T22:13:20Z = 1_700_000_000_000.
    // With tz_offset = 0 (UTC): 2023-11-14 23:50:00Z is 1_700_005_800_000.
    // Let's verify local_date_from_epoch_ms:
    let d1 = local_date_from_epoch_ms(1_700_005_800_000, 0);
    let d2 = local_date_from_epoch_ms(1_700_007_000_000, 0);
    assert_ne!(d1, d2);

    let session = SessionRecord {
        id: 1,
        app_id: AppId::Instagram,
        package_name: "com.instagram.android".to_string(),
        app_version: Some("350.0".to_string()),
        start_wall_ms: 1_700_005_800_000, // 23:50:00Z
        end_wall_ms: Some(1_700_007_000_000), // 00:10:00Z (next day)
        start_elapsed_ms: 1_000,
        last_reliable_elapsed_ms: 1_201_000,
        last_reliable_wall_ms: 1_700_007_000_000,
        active_ms: 1_200_000, // 20 min
        estimated_transitions: Some(30),
        confidence: Confidence::High,
        classification: Classification::Doomscrolling,
        is_classification_uncertain: false,
        launch_origin: LaunchOrigin::DashboardLauncher,
        state: SessionState::Closed(SessionEndReason::AppSwitch),
        end_reason: Some(SessionEndReason::AppSwitch),
    };

    let slices = split_session_by_local_day(&session, 0);
    assert_eq!(slices.len(), 2);
    assert_eq!(slices[0].local_date, d1);
    assert_eq!(slices[1].local_date, d2);
    assert_eq!(slices[0].feed_ms + slices[1].feed_ms, 1_200_000);
    assert_eq!(slices[0].doomscroll_ms + slices[1].doomscroll_ms, 1_200_000);
    assert_eq!(
        slices[0].estimated_transitions + slices[1].estimated_transitions,
        30
    );

    // Persist incrementally, then rebuild from sessions and assert identical daily_stats.
    db.with_conn(|conn| {
        close_session_and_update_daily_stats(conn, &session, 0)?;

        let snapshot_before = read_daily_stats_map(conn)?;
        rebuild_daily_stats(conn, 0)?;
        let snapshot_after = read_daily_stats_map(conn)?;
        assert_eq!(snapshot_before, snapshot_after);

        // Also verify closing the same session again does not double count.
        close_session_and_update_daily_stats(conn, &session, 0)?;
        let snapshot_idempotent = read_daily_stats_map(conn)?;
        assert_eq!(snapshot_before, snapshot_idempotent);
        Ok(())
    })
    .unwrap();
}

#[test]
fn analytics_queries_and_reality_check_cover_ranges_and_metrics() {
    let db = Database::open_in_memory().unwrap();
    let day_0_start = 1_700_000_000_000i64; // 2023-11-14T22:13:20Z -> in UTC, day is 2023-11-14
    let yesterday_wall = day_0_start - 86_400_000;

    let s_yesterday = SessionRecord {
        id: 1,
        app_id: AppId::TikTok,
        package_name: "com.zhiliaoapp.musically".to_string(),
        app_version: None,
        start_wall_ms: yesterday_wall,
        end_wall_ms: Some(yesterday_wall + 600_000),
        start_elapsed_ms: 1_000,
        last_reliable_elapsed_ms: 601_000,
        last_reliable_wall_ms: yesterday_wall + 600_000,
        active_ms: 600_000, // 10 min
        estimated_transitions: Some(12),
        confidence: Confidence::High,
        classification: Classification::Casual,
        is_classification_uncertain: false,
        launch_origin: LaunchOrigin::Direct,
        state: SessionState::Closed(SessionEndReason::ScreenOff),
        end_reason: Some(SessionEndReason::ScreenOff),
    };

    let s_today = SessionRecord {
        id: 2,
        app_id: AppId::Facebook,
        package_name: "com.facebook.katana".to_string(),
        app_version: None,
        start_wall_ms: day_0_start,
        end_wall_ms: Some(day_0_start + 1_200_000),
        start_elapsed_ms: 2_000,
        last_reliable_elapsed_ms: 1_202_000,
        last_reliable_wall_ms: day_0_start + 1_200_000,
        active_ms: 1_200_000, // 20 min
        estimated_transitions: Some(40),
        confidence: Confidence::Medium,
        classification: Classification::Doomscrolling,
        is_classification_uncertain: false,
        launch_origin: LaunchOrigin::DashboardLauncher,
        state: SessionState::Closed(SessionEndReason::AppSwitch),
        end_reason: Some(SessionEndReason::AppSwitch),
    };

    db.with_conn(|conn| {
        close_session_and_update_daily_stats(conn, &s_yesterday, 0)?;
        close_session_and_update_daily_stats(conn, &s_today, 0)?;

        let day = query_analytics(conn, AnalyticsRange::Day, day_0_start + 1_200_000, 0)?;
        assert_eq!(day.total_feed_ms, 1_200_000);
        assert_eq!(day.total_doomscroll_ms, 1_200_000);
        assert_eq!(day.session_count, 1);
        assert_eq!(day.longest_session_ms, 1_200_000);
        assert_eq!(day.average_session_ms, 1_200_000);
        assert_eq!(day.total_estimated_transitions, 40);
        assert!((day.transitions_per_minute - 2.0).abs() < 0.001);
        assert_eq!(day.day_over_day.yesterday_feed_ms, 600_000);
        assert_eq!(day.day_over_day.feed_delta_ms, 600_000);
        assert_eq!(day.day_over_day.feed_delta_percent, Some(100.0));
        assert_eq!(day.lifetime_feed_ms, 1_800_000);
        assert_eq!(day.lifetime_doomscroll_ms, 1_200_000);

        let week = query_analytics(conn, AnalyticsRange::Week, day_0_start + 1_200_000, 0)?;
        assert_eq!(week.daily_series.len(), 7);
        assert_eq!(week.total_feed_ms, 1_800_000);
        assert_eq!(week.session_count, 2);
        assert_eq!(week.average_session_ms, 900_000);

        let month = query_analytics(conn, AnalyticsRange::Month, day_0_start + 1_200_000, 0)?;
        assert_eq!(month.daily_series.len(), 30);

        let checks_zero = generate_reality_checks(0, 0, 0);
        assert_eq!(checks_zero[0].id, "clean_slate");

        let checks_active = generate_reality_checks(
            week.total_feed_ms,
            week.total_doomscroll_ms,
            week.total_estimated_transitions,
        );
        assert!(checks_active.len() >= 3);
        Ok(())
    })
    .unwrap();
}

#[test]
fn backup_export_import_and_invalid_backup_rejection() {
    let db = Database::open_in_memory().unwrap();
    let backup_file = temp_path("backup.json");
    let _ = std::fs::remove_file(&backup_file);

    let session = SessionRecord {
        id: 1,
        app_id: AppId::TikTok,
        package_name: "com.zhiliaoapp.musically".to_string(),
        app_version: Some("36.0.0".to_string()),
        start_wall_ms: 1_700_000_000_000,
        end_wall_ms: Some(1_700_000_900_000),
        start_elapsed_ms: 1_000,
        last_reliable_elapsed_ms: 901_000,
        last_reliable_wall_ms: 1_700_000_900_000,
        active_ms: 900_000,
        estimated_transitions: Some(25),
        confidence: Confidence::High,
        classification: Classification::Doomscrolling,
        is_classification_uncertain: false,
        launch_origin: LaunchOrigin::Direct,
        state: SessionState::Closed(SessionEndReason::AppSwitch),
        end_reason: Some(SessionEndReason::AppSwitch),
    };

    db.with_conn(|conn| {
        close_session_and_update_daily_stats(conn, &session, 0)?;
        save_theme_preference(conn, "dark")?;
        set_app_tracking_enabled(conn, "com.facebook.katana", false)?;

        let exported_count = export_backup_to_file(conn, &backup_file, 1_700_001_000_000)?;
        assert_eq!(exported_count, 1);

        // Invalid backups must fail validation without mutating existing rows.
        assert!(matches!(
            import_backup_json(conn, "{not valid json", 0),
            Err(DbError::Validation(_))
        ));

        let valid_json = export_backup_json(conn, 1_700_001_000_000)?;
        let wrong_version = valid_json.replace("\"schema_version\": 1", "\"schema_version\": 99");
        assert!(matches!(
            import_backup_json(conn, &wrong_version, 0),
            Err(DbError::Validation(_))
        ));

        let bad_fk = valid_json.replace("\"app_id\": 1", "\"app_id\": 999");
        assert!(matches!(
            import_backup_json(conn, &bad_fk, 0),
            Err(DbError::Validation(_))
        ));

        // Existing rows are still intact after failed imports.
        let recent_before = load_recent_sessions(conn, 10)?;
        assert_eq!(recent_before.len(), 1);

        // Wipe data, then restore from valid backup file.
        let reset = reset_tracking_data(conn, true)?;
        assert_eq!(reset.sessions_deleted, 1);
        assert!(load_recent_sessions(conn, 10)?.is_empty());

        let restored = import_backup_from_file(conn, &backup_file, 0)?;
        assert_eq!(restored.sessions_imported, 1);
        assert_eq!(load_recent_sessions(conn, 10)?.len(), 1);
        let settings = load_settings(conn)?;
        assert_eq!(settings.theme_preference, "dark");
        let fb = settings
            .apps
            .iter()
            .find(|a| a.app_id == AppId::Facebook)
            .unwrap();
        assert!(!fb.tracking_enabled);
        Ok(())
    })
    .unwrap();

    let _ = std::fs::remove_file(&backup_file);
}

#[test]
fn confirmed_reset_clears_tracking_tables_and_preserves_apps_and_settings() {
    let db = Database::open_in_memory().unwrap();

    let session = SessionRecord {
        id: 1,
        app_id: AppId::TikTok,
        package_name: "com.zhiliaoapp.musically".to_string(),
        app_version: None,
        start_wall_ms: 1_700_000_000_000,
        end_wall_ms: Some(1_700_000_300_000),
        start_elapsed_ms: 1_000,
        last_reliable_elapsed_ms: 301_000,
        last_reliable_wall_ms: 1_700_000_300_000,
        active_ms: 300_000,
        estimated_transitions: Some(5),
        confidence: Confidence::High,
        classification: Classification::Casual,
        is_classification_uncertain: false,
        launch_origin: LaunchOrigin::Direct,
        state: SessionState::Closed(SessionEndReason::ScreenOff),
        end_reason: Some(SessionEndReason::ScreenOff),
    };

    db.with_conn(|conn| {
        close_session_and_update_daily_stats(conn, &session, 0)?;
        let custom = ClassifierThresholds {
            doomscroll_min_ms: 10 * 60_000,
            doomscroll_min_transitions: 15,
            extreme_min_ms: 45 * 60_000,
        };
        save_thresholds(conn, &custom)?;

        // Unconfirmed reset must be rejected.
        assert!(matches!(
            reset_tracking_data(conn, false),
            Err(DbError::ConfirmationRequired)
        ));

        let res = reset_tracking_data(conn, true)?;
        assert_eq!(res.sessions_deleted, 1);
        assert_eq!(res.daily_stats_deleted, 1);

        let settings = load_settings(conn)?;
        assert_eq!(settings.apps.len(), 3);
        assert_eq!(settings.thresholds, custom);
        Ok(())
    })
    .unwrap();
}

fn read_daily_stats_map(
    conn: &rusqlite::Connection,
) -> Result<BTreeMap<(String, i64), (i64, i64, i64, i64)>, DbError> {
    let mut stmt = conn.prepare(
        "SELECT local_date, app_id, feed_ms, doomscroll_ms, session_count, estimated_transitions
         FROM daily_stats",
    )?;
    let rows = stmt.query_map([], |row| {
        Ok((
            (row.get::<_, String>(0)?, row.get::<_, i64>(1)?),
            (
                row.get::<_, i64>(2)?,
                row.get::<_, i64>(3)?,
                row.get::<_, i64>(4)?,
                row.get::<_, i64>(5)?,
            ),
        ))
    })?;
    let mut map = BTreeMap::new();
    for r in rows {
        let (k, v) = r?;
        map.insert(k, v);
    }
    Ok(map)
}
