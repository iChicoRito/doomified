use serde::{Deserialize, Serialize};

use crate::classifier::{classify_session, ClassifierThresholds};
use crate::detectors::transitions::{TransitionDeduplicator, TransitionSignal};
use crate::detectors::{detect_feed, DetectedSurface, ExclusionReason};
use crate::events::{AppId, Classification, Confidence, EventType, LaunchOrigin, NormalizedEvent};

#[derive(Copy, Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub enum SessionEndReason {
    AppSwitch,
    NonFeedScreen,
    ScreenOff,
    ServiceDisconnect,
    InterruptedRecovery,
}

#[derive(Copy, Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub enum SessionState {
    Active,
    PausedNonFeed { paused_at_elapsed_ms: i64 },
    Closed(SessionEndReason),
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct SessionConfig {
    pub intra_app_pause_timeout_ms: u64,
    pub max_silent_gap_ms: u64,
    pub launch_origin_ttl_ms: u64,
}

impl Default for SessionConfig {
    fn default() -> Self {
        Self {
            intra_app_pause_timeout_ms: 30_000,
            max_silent_gap_ms: 300_000,
            launch_origin_ttl_ms: 15_000,
        }
    }
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct SessionRecord {
    pub id: u64,
    pub app_id: AppId,
    pub package_name: String,
    pub app_version: Option<String>,
    pub start_wall_ms: i64,
    pub end_wall_ms: Option<i64>,
    pub start_elapsed_ms: i64,
    pub last_reliable_elapsed_ms: i64,
    pub last_reliable_wall_ms: i64,
    pub active_ms: u64,
    pub estimated_transitions: Option<u32>,
    pub confidence: Confidence,
    pub classification: Classification,
    pub is_classification_uncertain: bool,
    pub launch_origin: LaunchOrigin,
    pub state: SessionState,
    pub end_reason: Option<SessionEndReason>,
}

#[derive(Clone, Debug)]
struct PendingLaunchOrigin {
    app_id: AppId,
    origin: LaunchOrigin,
    recorded_elapsed_ms: i64,
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct ProcessOutcome {
    pub closed_session: Option<SessionRecord>,
    pub counted_transitions: u32,
    pub started_new: bool,
    pub state_changed: bool,
}

#[derive(Debug)]
pub struct SessionManager {
    config: SessionConfig,
    next_id: u64,
    active: Option<SessionRecord>,
    deduplicator: TransitionDeduplicator,
    pending_launch: Option<PendingLaunchOrigin>,
}

impl SessionManager {
    pub fn new(config: SessionConfig) -> Self {
        Self {
            config,
            next_id: 1,
            active: None,
            deduplicator: TransitionDeduplicator::new(),
            pending_launch: None,
        }
    }

    pub fn active_session(&self) -> Option<&SessionRecord> {
        self.active.as_ref()
    }

    pub fn set_next_id(&mut self, next_id: u64) {
        self.next_id = next_id.max(1);
    }

    pub fn record_launch_origin(&mut self, app_id: AppId, origin: LaunchOrigin, elapsed_ms: i64) {
        self.pending_launch = Some(PendingLaunchOrigin {
            app_id,
            origin,
            recorded_elapsed_ms: elapsed_ms,
        });
    }

    pub fn process_event(
        &mut self,
        event: &NormalizedEvent,
        thresholds: &ClassifierThresholds,
    ) -> Option<SessionRecord> {
        self.process_event_detailed(event, thresholds).closed_session
    }

    pub fn process_event_detailed(
        &mut self,
        event: &NormalizedEvent,
        thresholds: &ClassifierThresholds,
    ) -> ProcessOutcome {
        let mut closed_session: Option<SessionRecord> = None;
        let mut counted_transitions = 0u32;
        let mut started_new = false;
        let mut state_changed = false;

        // Handle explicit OS lifecycle signals first.
        if !event.is_screen_interactive || event.event_type == EventType::ScreenOff {
            let closed = self.on_screen_off(
                event.elapsed_realtime_ms,
                event.wall_clock_epoch_ms,
                thresholds,
            );
            return ProcessOutcome {
                closed_session: closed,
                counted_transitions: 0,
                started_new: false,
                state_changed: false,
            };
        }
        if event.event_type == EventType::ServiceDisconnected {
            let closed = self.on_service_disconnected(
                event.elapsed_realtime_ms,
                event.wall_clock_epoch_ms,
                thresholds,
            );
            return ProcessOutcome {
                closed_session: closed,
                counted_transitions: 0,
                started_new: false,
                state_changed: false,
            };
        }
        if event.event_type == EventType::ForegroundChanged {
            let prev_state = self.active.as_ref().map(|s| s.state);
            let closed = self.on_foreground_changed(
                event.foreground_package.as_deref(),
                event.elapsed_realtime_ms,
                event.wall_clock_epoch_ms,
                thresholds,
            );
            let next_state = self.active.as_ref().map(|s| s.state);
            return ProcessOutcome {
                closed_session: closed,
                counted_transitions: 0,
                started_new: false,
                state_changed: prev_state != next_state,
            };
        }

        // Guard against unexpected OS kill / long silent gap without fabricating missing time.
        if let Some(current) = self.active.as_ref() {
            if event.elapsed_realtime_ms > current.last_reliable_elapsed_ms {
                let gap = (event.elapsed_realtime_ms - current.last_reliable_elapsed_ms) as u64;
                if gap > self.config.max_silent_gap_ms {
                    closed_session = self.close_active_at_last_reliable(
                        SessionEndReason::InterruptedRecovery,
                        thresholds,
                    );
                }
            }
        }

        let active_app = self.active.as_ref().map(|s| s.app_id);
        let detection = detect_feed(event, active_app);

        // Switching to a different app (or outside the active app) closes the active session.
        if let Some(current) = self.active.as_ref() {
            let outside_active_app = event.app_id != Some(current.app_id)
                || detection.surface == DetectedSurface::NonFeed(ExclusionReason::OutsideApp);
            if outside_active_app {
                closed_session =
                    self.close_active_at_last_reliable(SessionEndReason::AppSwitch, thresholds);
            }
        }

        match detection.surface {
            DetectedSurface::ShortVideoFeed => {
                let Some(app_id) = event
                    .app_id
                    .or_else(|| AppId::from_package_name(&event.package_name))
                else {
                    return ProcessOutcome {
                        closed_session,
                        counted_transitions: 0,
                        started_new: false,
                        state_changed: false,
                    };
                };

                if self.active.is_none() {
                    started_new = true;
                    state_changed = true;
                    let origin = self.consume_launch_origin(app_id, event.elapsed_realtime_ms);
                    let id = self.next_id;
                    self.next_id += 1;
                    self.deduplicator.reset();
                    let initial_transitions = match detection.confidence {
                        Confidence::Uncertain => None,
                        Confidence::High | Confidence::Medium => Some(0),
                    };
                    let outcome = classify_session(
                        true,
                        0,
                        initial_transitions,
                        detection.confidence,
                        thresholds,
                    );
                    self.active = Some(SessionRecord {
                        id,
                        app_id,
                        package_name: event.package_name.clone(),
                        app_version: event.app_version.clone(),
                        start_wall_ms: event.wall_clock_epoch_ms,
                        end_wall_ms: None,
                        start_elapsed_ms: event.elapsed_realtime_ms,
                        last_reliable_elapsed_ms: event.elapsed_realtime_ms,
                        last_reliable_wall_ms: event.wall_clock_epoch_ms,
                        active_ms: 0,
                        estimated_transitions: initial_transitions,
                        confidence: detection.confidence,
                        classification: outcome.classification,
                        is_classification_uncertain: outcome.is_uncertain,
                        launch_origin: origin,
                        state: SessionState::Active,
                        end_reason: None,
                    });
                }

                let signal = self.deduplicator.record_scroll(event, &detection);
                if let Some(session) = self.active.as_mut() {
                    match session.state {
                        SessionState::Active => {
                            if event.elapsed_realtime_ms > session.last_reliable_elapsed_ms {
                                session.active_ms +=
                                    (event.elapsed_realtime_ms - session.last_reliable_elapsed_ms) as u64;
                            }
                        }
                        SessionState::PausedNonFeed { .. } => {
                            // Returning from a brief non-feed peek resumes active timing without counting paused duration.
                            session.state = SessionState::Active;
                            state_changed = true;
                        }
                        SessionState::Closed(_) => {}
                    }
                    if event.elapsed_realtime_ms >= session.last_reliable_elapsed_ms {
                        session.last_reliable_elapsed_ms = event.elapsed_realtime_ms;
                        session.last_reliable_wall_ms = event.wall_clock_epoch_ms;
                    }
                    if session.app_version.is_none() {
                        session.app_version = event.app_version.clone();
                    }
                    session.confidence = best_confidence(session.confidence, detection.confidence);
                    if let TransitionSignal::Counted(n) = signal {
                        counted_transitions = n;
                        let next_count = session.estimated_transitions.unwrap_or(0) + n;
                        session.estimated_transitions = Some(next_count);
                    }
                    Self::reclassify(session, thresholds);
                }
            }
            DetectedSurface::NonFeed(reason) => {
                if reason == ExclusionReason::OutsideApp {
                    if self.active.is_some() && closed_session.is_none() {
                        closed_session = self
                            .close_active_at_last_reliable(SessionEndReason::AppSwitch, thresholds);
                    }
                    return ProcessOutcome {
                        closed_session,
                        counted_transitions: 0,
                        started_new: false,
                        state_changed: false,
                    };
                }

                if let Some(current) = self.active.as_mut() {
                    match current.state {
                        SessionState::Active => {
                            current.state = SessionState::PausedNonFeed {
                                paused_at_elapsed_ms: current.last_reliable_elapsed_ms,
                            };
                            state_changed = true;
                        }
                        SessionState::PausedNonFeed {
                            paused_at_elapsed_ms,
                        } => {
                            if event.elapsed_realtime_ms > paused_at_elapsed_ms
                                && (event.elapsed_realtime_ms - paused_at_elapsed_ms) as u64
                                    > self.config.intra_app_pause_timeout_ms
                            {
                                closed_session = self.close_active_at_last_reliable(
                                    SessionEndReason::NonFeedScreen,
                                    thresholds,
                                );
                            }
                        }
                        SessionState::Closed(_) => {}
                    }
                }
            }
            DetectedSurface::Unknown => {
                // Never start a session from unknown/uncertain signals. If already inside an active
                // same-app session, advance monotonic time up to the silent-gap guard.
                if let Some(session) = self.active.as_mut() {
                    if session.state == SessionState::Active
                        && event.app_id == Some(session.app_id)
                        && event.elapsed_realtime_ms > session.last_reliable_elapsed_ms
                    {
                        session.active_ms +=
                            (event.elapsed_realtime_ms - session.last_reliable_elapsed_ms) as u64;
                        session.last_reliable_elapsed_ms = event.elapsed_realtime_ms;
                        session.last_reliable_wall_ms = event.wall_clock_epoch_ms;
                        Self::reclassify(session, thresholds);
                    }
                }
            }
        }

        ProcessOutcome {
            closed_session,
            counted_transitions,
            started_new,
            state_changed,
        }
    }

    pub fn on_foreground_changed(
        &mut self,
        foreground_package: Option<&str>,
        elapsed_ms: i64,
        _wall_ms: i64,
        thresholds: &ClassifierThresholds,
    ) -> Option<SessionRecord> {
        let Some(current) = self.active.as_ref() else {
            return None;
        };

        let same_app = foreground_package
            .and_then(AppId::from_package_name)
            .is_some_and(|fg_app| fg_app == current.app_id);

        if !same_app {
            return self.close_active_at_last_reliable(SessionEndReason::AppSwitch, thresholds);
        }

        if let Some(paused_at) = match current.state {
            SessionState::PausedNonFeed { paused_at_elapsed_ms } => Some(paused_at_elapsed_ms),
            _ => None,
        } {
            if elapsed_ms > paused_at
                && (elapsed_ms - paused_at) as u64 > self.config.intra_app_pause_timeout_ms
            {
                return self
                    .close_active_at_last_reliable(SessionEndReason::NonFeedScreen, thresholds);
            }
        }

        None
    }

    pub fn on_screen_off(
        &mut self,
        _elapsed_ms: i64,
        _wall_ms: i64,
        thresholds: &ClassifierThresholds,
    ) -> Option<SessionRecord> {
        self.close_active_at_last_reliable(SessionEndReason::ScreenOff, thresholds)
    }

    pub fn on_service_disconnected(
        &mut self,
        _elapsed_ms: i64,
        _wall_ms: i64,
        thresholds: &ClassifierThresholds,
    ) -> Option<SessionRecord> {
        self.close_active_at_last_reliable(SessionEndReason::ServiceDisconnect, thresholds)
    }

    pub fn close_interrupted(&mut self, thresholds: &ClassifierThresholds) -> Option<SessionRecord> {
        self.close_active_at_last_reliable(SessionEndReason::InterruptedRecovery, thresholds)
    }

    fn close_active_at_last_reliable(
        &mut self,
        reason: SessionEndReason,
        thresholds: &ClassifierThresholds,
    ) -> Option<SessionRecord> {
        let mut session = self.active.take()?;
        session.state = SessionState::Closed(reason);
        session.end_reason = Some(reason);
        session.end_wall_ms = Some(session.last_reliable_wall_ms);
        Self::reclassify(&mut session, thresholds);
        self.deduplicator.reset();
        Some(session)
    }

    fn consume_launch_origin(&mut self, app_id: AppId, elapsed_ms: i64) -> LaunchOrigin {
        if let Some(pending) = self.pending_launch.as_ref() {
            if pending.app_id == app_id
                && elapsed_ms >= pending.recorded_elapsed_ms
                && (elapsed_ms - pending.recorded_elapsed_ms) as u64
                    <= self.config.launch_origin_ttl_ms
            {
                let origin = pending.origin;
                self.pending_launch = None;
                return origin;
            }
        }
        LaunchOrigin::Direct
    }

    fn reclassify(session: &mut SessionRecord, thresholds: &ClassifierThresholds) {
        let outcome = classify_session(
            true,
            session.active_ms,
            session.estimated_transitions,
            session.confidence,
            thresholds,
        );
        session.classification = outcome.classification;
        session.is_classification_uncertain = outcome.is_uncertain;
    }
}

fn best_confidence(current: Confidence, incoming: Confidence) -> Confidence {
    match (current, incoming) {
        (Confidence::High, _) | (_, Confidence::High) => Confidence::High,
        (Confidence::Medium, _) | (_, Confidence::Medium) => Confidence::Medium,
        _ => Confidence::Uncertain,
    }
}
