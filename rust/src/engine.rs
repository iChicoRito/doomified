use std::collections::{HashSet, VecDeque};
use std::sync::{Arc, Mutex, OnceLock};

use crate::classifier::ClassifierThresholds;
use crate::database::reset::{reset_tracking_data, ResetResult};
use crate::database::seed::load_settings;
use crate::database::session_store::{
    close_session_and_update_daily_stats, record_scroll_event, recover_interrupted_sessions,
    upsert_session, RecoveryReport,
};
use crate::database::{Database, DbError};
use crate::events::{AppId, Classification, EventType, LaunchOrigin, NormalizedEvent};
use crate::sessions::{SessionConfig, SessionManager, SessionRecord};

const MAX_IN_MEMORY_COMPLETED_SESSIONS: usize = 200;
const DEFAULT_CHECKPOINT_INTERVAL_MS: u64 = 15_000;

#[derive(Debug)]
pub struct TrackingEngine {
    pub tracking_enabled: bool,
    pub events_ingested: u64,
    pub thresholds: ClassifierThresholds,
    sessions: SessionManager,
    completed_sessions: VecDeque<SessionRecord>,
    db: Option<Arc<Database>>,
    tz_offset_minutes: i32,
    enabled_apps: HashSet<AppId>,
    last_checkpoint_elapsed_ms: Option<i64>,
    checkpoint_interval_ms: u64,
}

impl Default for TrackingEngine {
    fn default() -> Self {
        Self {
            tracking_enabled: true,
            events_ingested: 0,
            thresholds: ClassifierThresholds::default(),
            sessions: SessionManager::new(SessionConfig::default()),
            completed_sessions: VecDeque::with_capacity(MAX_IN_MEMORY_COMPLETED_SESSIONS),
            db: None,
            tz_offset_minutes: 0,
            enabled_apps: HashSet::from([AppId::TikTok, AppId::Instagram, AppId::Facebook]),
            last_checkpoint_elapsed_ms: None,
            checkpoint_interval_ms: DEFAULT_CHECKPOINT_INTERVAL_MS,
        }
    }
}

impl TrackingEngine {
    pub fn new() -> Self {
        Self::default()
    }

    /// Attaches a SQLite database, recovers any interrupted sessions from a previous run
    /// without double counting, syncs session IDs, and loads persisted settings.
    pub fn attach_database(
        &mut self,
        db: Arc<Database>,
        tz_offset_minutes: i32,
    ) -> Result<RecoveryReport, DbError> {
        let settings = db.with_conn(|conn| load_settings(conn))?;
        self.tracking_enabled = settings.tracking_enabled;
        self.thresholds = settings.thresholds.clone();
        self.enabled_apps = settings
            .apps
            .into_iter()
            .filter(|a| a.tracking_enabled)
            .map(|a| a.app_id)
            .collect();

        let report = db.with_conn(|conn| {
            recover_interrupted_sessions(conn, &self.thresholds, tz_offset_minutes)
        })?;
        self.sessions.set_next_id(report.next_session_id);
        self.tz_offset_minutes = tz_offset_minutes;
        self.db = Some(db);
        Ok(report)
    }

    pub fn database(&self) -> Option<Arc<Database>> {
        self.db.clone()
    }

    pub fn tz_offset_minutes(&self) -> i32 {
        self.tz_offset_minutes
    }

    pub fn set_tz_offset_minutes(&mut self, tz_offset_minutes: i32) {
        self.tz_offset_minutes = tz_offset_minutes;
    }

    pub fn set_checkpoint_interval_ms(&mut self, interval_ms: u64) {
        self.checkpoint_interval_ms = interval_ms;
    }

    pub fn set_app_enabled(&mut self, app_id: AppId, enabled: bool) {
        if enabled {
            self.enabled_apps.insert(app_id);
        } else {
            self.enabled_apps.remove(&app_id);
            if self.active_session().is_some_and(|s| s.app_id == app_id) {
                if let Some(closed) = self.sessions.close_interrupted(&self.thresholds) {
                    self.persist_closed_session(&closed);
                    self.push_completed(closed);
                }
            }
        }
    }

    pub fn set_tracking_enabled(&mut self, enabled: bool) {
        self.tracking_enabled = enabled;
        if !enabled {
            if let Some(closed) = self.sessions.close_interrupted(&self.thresholds) {
                self.persist_closed_session(&closed);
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
        if let Some(app_id) = event.app_id {
            if !self.enabled_apps.contains(&app_id) {
                return;
            }
        }
        self.events_ingested += 1;
        let outcome = self.sessions.process_event_detailed(event, &self.thresholds);
        if let Some(closed) = outcome.closed_session {
            self.persist_closed_session(&closed);
            self.push_completed(closed);
        }

        if let Some(active) = self.sessions.active_session().cloned() {
            let should_record_scroll =
                event.event_type == EventType::ViewScrolled || outcome.counted_transitions > 0;
            let elapsed_since_checkpoint = self
                .last_checkpoint_elapsed_ms
                .map(|prev| {
                    if event.elapsed_realtime_ms >= prev {
                        (event.elapsed_realtime_ms - prev) as u64
                    } else {
                        0
                    }
                })
                .unwrap_or(u64::MAX);

            let should_checkpoint = outcome.started_new
                || outcome.state_changed
                || outcome.counted_transitions > 0
                || elapsed_since_checkpoint >= self.checkpoint_interval_ms;

            if should_checkpoint {
                if let Some(db) = &self.db {
                    let _ = db.with_conn(|conn| upsert_session(conn, &active));
                }
                self.last_checkpoint_elapsed_ms = Some(event.elapsed_realtime_ms);
            }

            if should_record_scroll {
                if let Some(db) = &self.db {
                    let _ = db.with_conn(|conn| {
                        record_scroll_event(
                            conn,
                            active.id,
                            event.wall_clock_epoch_ms,
                            event.event_type,
                            outcome.counted_transitions,
                        )
                    });
                }
            }
        } else {
            self.last_checkpoint_elapsed_ms = None;
        }
    }

    pub fn notify_screen_state(&mut self, is_interactive: bool, elapsed_ms: i64, wall_ms: i64) {
        if !is_interactive {
            if let Some(closed) = self
                .sessions
                .on_screen_off(elapsed_ms, wall_ms, &self.thresholds)
            {
                self.persist_closed_session(&closed);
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
            self.persist_closed_session(&closed);
            self.push_completed(closed);
        }
    }

    pub fn notify_service_disconnected(&mut self, elapsed_ms: i64, wall_ms: i64) {
        if let Some(closed) =
            self.sessions
                .on_service_disconnected(elapsed_ms, wall_ms, &self.thresholds)
        {
            self.persist_closed_session(&closed);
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
        let db = self.db.clone();
        let tz = self.tz_offset_minutes;
        let enabled_apps = self.enabled_apps.clone();
        let checkpoint_interval_ms = self.checkpoint_interval_ms;
        *self = Self {
            tracking_enabled: enabled,
            thresholds,
            db,
            tz_offset_minutes: tz,
            enabled_apps,
            checkpoint_interval_ms,
            ..Self::default()
        };
    }

    pub fn reset_with_database(&mut self, confirm: bool) -> Result<ResetResult, DbError> {
        let result = if let Some(db) = &self.db {
            db.with_conn(|conn| reset_tracking_data(conn, confirm))?
        } else {
            if !confirm {
                return Err(DbError::ConfirmationRequired);
            }
            ResetResult {
                sessions_deleted: self.completed_sessions.len() as u64,
                scroll_events_deleted: 0,
                daily_stats_deleted: 0,
                achievements_deleted: 0,
            }
        };
        self.reset();
        Ok(result)
    }

    fn persist_closed_session(&mut self, session: &SessionRecord) {
        self.last_checkpoint_elapsed_ms = None;
        if let Some(db) = &self.db {
            let tz = self.tz_offset_minutes;
            let _ = db.with_conn(|conn| close_session_and_update_daily_stats(conn, session, tz));
        }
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
