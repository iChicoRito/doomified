use std::collections::VecDeque;
use std::sync::{Mutex, OnceLock};

use crate::classifier::ClassifierThresholds;
use crate::events::{AppId, Classification, LaunchOrigin, NormalizedEvent};
use crate::sessions::{SessionConfig, SessionManager, SessionRecord};

const MAX_IN_MEMORY_COMPLETED_SESSIONS: usize = 200;

#[derive(Debug)]
pub struct TrackingEngine {
    pub tracking_enabled: bool,
    pub events_ingested: u64,
    pub thresholds: ClassifierThresholds,
    sessions: SessionManager,
    completed_sessions: VecDeque<SessionRecord>,
}

impl Default for TrackingEngine {
    fn default() -> Self {
        Self {
            tracking_enabled: true,
            events_ingested: 0,
            thresholds: ClassifierThresholds::default(),
            sessions: SessionManager::new(SessionConfig::default()),
            completed_sessions: VecDeque::with_capacity(MAX_IN_MEMORY_COMPLETED_SESSIONS),
        }
    }
}

impl TrackingEngine {
    pub fn new() -> Self {
        Self::default()
    }

    pub fn set_tracking_enabled(&mut self, enabled: bool) {
        self.tracking_enabled = enabled;
        if !enabled {
            if let Some(closed) = self.sessions.close_interrupted(&self.thresholds) {
                self.push_completed(closed);
            }
        }
    }

    pub fn set_thresholds(&mut self, thresholds: ClassifierThresholds) {
        self.thresholds = thresholds;
    }

    pub fn record_launch_origin(&mut self, app_id: AppId, origin: LaunchOrigin, elapsed_ms: i64) {
        self.sessions.record_launch_origin(app_id, origin, elapsed_ms);
    }

    pub fn ingest_event(&mut self, event: &NormalizedEvent) {
        if !self.tracking_enabled {
            return;
        }
        self.events_ingested += 1;
        if let Some(closed) = self.sessions.process_event(event, &self.thresholds) {
            self.push_completed(closed);
        }
    }

    pub fn notify_screen_state(&mut self, is_interactive: bool, elapsed_ms: i64, wall_ms: i64) {
        if !is_interactive {
            if let Some(closed) = self
                .sessions
                .on_screen_off(elapsed_ms, wall_ms, &self.thresholds)
            {
                self.push_completed(closed);
            }
        }
    }

    pub fn notify_foreground_app(
        &mut self,
        foreground_package: Option<&str>,
        elapsed_ms: i64,
        wall_ms: i64,
    ) {
        if let Some(closed) = self.sessions.on_foreground_changed(
            foreground_package,
            elapsed_ms,
            wall_ms,
            &self.thresholds,
        ) {
            self.push_completed(closed);
        }
    }

    pub fn notify_service_disconnected(&mut self, elapsed_ms: i64, wall_ms: i64) {
        if let Some(closed) =
            self.sessions
                .on_service_disconnected(elapsed_ms, wall_ms, &self.thresholds)
        {
            self.push_completed(closed);
        }
    }

    pub fn active_session(&self) -> Option<&SessionRecord> {
        self.sessions.active_session()
    }

    pub fn completed_sessions(&self) -> &VecDeque<SessionRecord> {
        &self.completed_sessions
    }

    pub fn totals(&self) -> (u64, u64, u32) {
        let mut feed_ms = 0u64;
        let mut doomscroll_ms = 0u64;
        let mut transitions = 0u32;

        for s in self.completed_sessions.iter().chain(self.active_session()) {
            feed_ms += s.active_ms;
            if matches!(
                s.classification,
                Classification::Doomscrolling | Classification::Extreme
            ) {
                doomscroll_ms += s.active_ms;
            }
            transitions += s.estimated_transitions.unwrap_or(0);
        }

        (feed_ms, doomscroll_ms, transitions)
    }

    pub fn reset(&mut self) {
        let enabled = self.tracking_enabled;
        let thresholds = self.thresholds.clone();
        *self = Self {
            tracking_enabled: enabled,
            thresholds,
            ..Self::default()
        };
    }

    fn push_completed(&mut self, session: SessionRecord) {
        if self.completed_sessions.len() >= MAX_IN_MEMORY_COMPLETED_SESSIONS {
            self.completed_sessions.pop_front();
        }
        self.completed_sessions.push_back(session);
    }
}

static GLOBAL_ENGINE: OnceLock<Mutex<TrackingEngine>> = OnceLock::new();

pub fn global_engine() -> &'static Mutex<TrackingEngine> {
    GLOBAL_ENGINE.get_or_init(|| Mutex::new(TrackingEngine::new()))
}
