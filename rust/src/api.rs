use crate::classifier::ClassifierThresholds;
use crate::engine::global_engine;
use crate::sessions::SessionRecord;

/// Summary of an active or completed feed session for the Flutter dashboard.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct SessionSummaryDto {
    pub id: u64,
    pub app_name: String,
    pub package_name: String,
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

impl From<&SessionRecord> for SessionSummaryDto {
    fn from(s: &SessionRecord) -> Self {
        Self {
            id: s.id,
            app_name: s.app_id.display_name().to_string(),
            package_name: s.package_name.clone(),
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

/// Returns up to `limit` most recently completed sessions (newest first).
pub fn get_recent_sessions(limit: u32) -> Vec<SessionSummaryDto> {
    let guard = global_engine()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    guard
        .completed_sessions()
        .iter()
        .rev()
        .take(limit as usize)
        .map(SessionSummaryDto::from)
        .collect()
}

/// Reads the active classifier thresholds from the Rust engine.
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

/// Updates the active classifier thresholds in the Rust engine.
pub fn set_classifier_thresholds(thresholds: ClassifierThresholdsDto) {
    let mut guard = global_engine()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    guard.set_thresholds(ClassifierThresholds {
        doomscroll_min_ms: thresholds.doomscroll_min_duration_ms,
        doomscroll_min_transitions: thresholds.doomscroll_min_transitions,
        extreme_min_ms: thresholds.extreme_min_duration_ms,
    });
}

/// Enables or disables tracking in the Rust engine.
pub fn set_tracking_enabled(enabled: bool) {
    let mut guard = global_engine()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    guard.set_tracking_enabled(enabled);
}
