use std::path::Path;
use std::sync::Arc;

use crate::database::Database;
use crate::engine::global_engine;
use crate::events::{AppId, ContainerNodeSummary, EventType, LaunchOrigin, NormalizedEvent};
use crate::sessions::SessionRecord;

#[derive(Clone, Debug, uniffi::Record)]
pub struct KotlinNodeSummary {
    pub depth: u32,
    pub class_name: Option<String>,
    pub view_id: Option<String>,
    pub scrollable: bool,
    pub selected: bool,
}

#[derive(Clone, Debug, uniffi::Record)]
pub struct KotlinNormalizedEvent {
    pub package_name: String,
    pub app_version: Option<String>,
    pub event_type: String,
    pub elapsed_realtime_ms: i64,
    pub wall_clock_epoch_ms: i64,
    pub window_class_name: Option<String>,
    pub source_class_name: Option<String>,
    pub source_view_id: Option<String>,
    pub is_scrollable: bool,
    pub scroll_delta_x: Option<i32>,
    pub scroll_delta_y: Option<i32>,
    pub scroll_x: Option<i32>,
    pub scroll_y: Option<i32>,
    pub max_scroll_x: Option<i32>,
    pub max_scroll_y: Option<i32>,
    pub from_index: Option<i32>,
    pub to_index: Option<i32>,
    pub item_count: Option<i32>,
    pub visible_view_ids: Vec<String>,
    pub container_hierarchy: Vec<KotlinNodeSummary>,
    pub foreground_package: Option<String>,
    pub is_foreground_confirmed: bool,
    pub is_screen_interactive: bool,
}

#[derive(Clone, Debug, uniffi::Record)]
pub struct KotlinSessionSummary {
    pub id: u64,
    pub app_name: String,
    pub package_name: String,
    pub active_ms: u64,
    pub estimated_transitions: Option<u32>,
    pub classification: String,
    pub is_classification_uncertain: bool,
    pub confidence: String,
    pub is_active: bool,
}

#[derive(Clone, Debug, uniffi::Record)]
pub struct KotlinTrackingSnapshot {
    pub tracking_enabled: bool,
    pub events_ingested: u64,
    pub has_active_session: bool,
    pub active_session: Option<KotlinSessionSummary>,
    pub completed_sessions: Vec<KotlinSessionSummary>,
    pub total_feed_ms: u64,
    pub total_doomscroll_ms: u64,
    pub total_estimated_transitions: u32,
}

#[uniffi::export]
pub fn kotlin_bridge_ready() -> bool {
    true
}

#[uniffi::export]
pub fn init_database(db_path: String, tz_offset_minutes: i32) -> bool {
    let mut engine = global_engine()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    if let Some(existing) = engine.database() {
        if existing.path() == Some(Path::new(&db_path)) {
            engine.set_tz_offset_minutes(tz_offset_minutes);
            return true;
        }
    }
    let Ok(db) = Database::open(&db_path) else {
        return false;
    };
    engine
        .attach_database(Arc::new(db), tz_offset_minutes)
        .is_ok()
}

#[uniffi::export]
pub fn ingest_normalized_event(event: KotlinNormalizedEvent) -> KotlinTrackingSnapshot {
    let parsed_type = parse_event_type(&event.event_type);
    let converted = NormalizedEvent {
        app_id: AppId::from_package_name(&event.package_name),
        package_name: event.package_name,
        app_version: event.app_version,
        event_type: parsed_type,
        elapsed_realtime_ms: event.elapsed_realtime_ms,
        wall_clock_epoch_ms: event.wall_clock_epoch_ms,
        window_class_name: event.window_class_name,
        source_class_name: event.source_class_name,
        source_view_id: event.source_view_id,
        is_scrollable: event.is_scrollable,
        scroll_delta_x: event.scroll_delta_x,
        scroll_delta_y: event.scroll_delta_y,
        scroll_x: event.scroll_x,
        scroll_y: event.scroll_y,
        max_scroll_x: event.max_scroll_x,
        max_scroll_y: event.max_scroll_y,
        from_index: event.from_index,
        to_index: event.to_index,
        item_count: event.item_count,
        visible_view_ids: event.visible_view_ids,
        container_hierarchy: event
            .container_hierarchy
            .into_iter()
            .map(|n| ContainerNodeSummary {
                depth: n.depth,
                class_name: n.class_name,
                view_id: n.view_id,
                scrollable: n.scrollable,
                selected: n.selected,
            })
            .collect(),
        foreground_package: event.foreground_package,
        is_foreground_confirmed: event.is_foreground_confirmed,
        is_screen_interactive: event.is_screen_interactive,
    };

    let mut engine = global_engine()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    engine.ingest_event(&converted);
    snapshot_from_engine(&engine)
}

#[uniffi::export]
pub fn notify_screen_state(
    is_interactive: bool,
    elapsed_realtime_ms: i64,
    wall_clock_epoch_ms: i64,
) -> KotlinTrackingSnapshot {
    let mut engine = global_engine()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    engine.notify_screen_state(is_interactive, elapsed_realtime_ms, wall_clock_epoch_ms);
    snapshot_from_engine(&engine)
}

#[uniffi::export]
pub fn notify_foreground_app(
    foreground_package: Option<String>,
    elapsed_realtime_ms: i64,
    wall_clock_epoch_ms: i64,
) -> KotlinTrackingSnapshot {
    let mut engine = global_engine()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    engine.notify_foreground_app(
        foreground_package.as_deref(),
        elapsed_realtime_ms,
        wall_clock_epoch_ms,
    );
    snapshot_from_engine(&engine)
}

#[uniffi::export]
pub fn notify_service_disconnected(
    elapsed_realtime_ms: i64,
    wall_clock_epoch_ms: i64,
) -> KotlinTrackingSnapshot {
    let mut engine = global_engine()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    engine.notify_service_disconnected(elapsed_realtime_ms, wall_clock_epoch_ms);
    snapshot_from_engine(&engine)
}

#[uniffi::export]
pub fn record_launch_origin(
    package_name: String,
    from_dashboard: bool,
    elapsed_realtime_ms: i64,
) {
    let Some(app_id) = AppId::from_package_name(&package_name) else {
        return;
    };
    let origin = if from_dashboard {
        LaunchOrigin::DashboardLauncher
    } else {
        LaunchOrigin::Direct
    };
    let mut engine = global_engine()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    engine.record_launch_origin(app_id, origin, elapsed_realtime_ms);
}

#[uniffi::export]
pub fn get_tracking_snapshot() -> KotlinTrackingSnapshot {
    let engine = global_engine()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    snapshot_from_engine(&engine)
}

#[uniffi::export]
pub fn reset_tracking_state() {
    let mut engine = global_engine()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    engine.reset();
}

fn parse_event_type(raw: &str) -> EventType {
    match raw {
        "WINDOW_STATE_CHANGED" => EventType::WindowStateChanged,
        "WINDOW_CONTENT_CHANGED" => EventType::WindowContentChanged,
        "VIEW_SCROLLED" => EventType::ViewScrolled,
        "SCREEN_OFF" => EventType::ScreenOff,
        "FOREGROUND_CHANGED" => EventType::ForegroundChanged,
        "SERVICE_DISCONNECTED" => EventType::ServiceDisconnected,
        _ => EventType::WindowContentChanged,
    }
}

fn snapshot_from_engine(engine: &crate::engine::TrackingEngine) -> KotlinTrackingSnapshot {
    let (total_feed_ms, total_doomscroll_ms, total_estimated_transitions) = engine.totals();
    let active_session = engine
        .active_session()
        .map(|s| to_kotlin_session(s, true));
    let completed_sessions = engine
        .completed_sessions()
        .iter()
        .map(|s| to_kotlin_session(s, false))
        .collect();

    KotlinTrackingSnapshot {
        tracking_enabled: engine.tracking_enabled,
        events_ingested: engine.events_ingested,
        has_active_session: active_session.is_some(),
        active_session,
        completed_sessions,
        total_feed_ms,
        total_doomscroll_ms,
        total_estimated_transitions,
    }
}

fn to_kotlin_session(s: &SessionRecord, is_active: bool) -> KotlinSessionSummary {
    KotlinSessionSummary {
        id: s.id,
        app_name: s.app_id.display_name().to_string(),
        package_name: s.package_name.clone(),
        active_ms: s.active_ms,
        estimated_transitions: s.estimated_transitions,
        classification: s.classification.as_label().to_string(),
        is_classification_uncertain: s.is_classification_uncertain,
        confidence: format!("{:?}", s.confidence),
        is_active,
    }
}
