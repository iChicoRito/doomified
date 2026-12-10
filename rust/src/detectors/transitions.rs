use crate::detectors::{DetectedSurface, FeedDetection};
use crate::events::{AppId, EventType, NormalizedEvent};

const SNAP_DELTA_THRESHOLD_PX: i32 = 1400;
const TRAILING_SETTLE_MAX_PX: i32 = 900;
const TRAILING_SETTLE_WINDOW_MS: i64 = 450;
const HARDWARE_DEBOUNCE_MS: i64 = 25;

#[derive(Copy, Clone, Debug, PartialEq, Eq)]
pub enum TransitionSignal {
    Counted(u32),
    Ignored,
    Unavailable,
}

#[derive(Debug, Default)]
pub struct TransitionDeduplicator {
    active_app: Option<AppId>,
    last_settled_index: Option<i32>,
    last_transition_elapsed_ms: Option<i64>,
    pending_delta_y: i32,
}

impl TransitionDeduplicator {
    pub fn new() -> Self {
        Self::default()
    }

    pub fn reset(&mut self) {
        *self = Self::default();
    }

    pub fn record_scroll(
        &mut self,
        event: &NormalizedEvent,
        detection: &FeedDetection,
    ) -> TransitionSignal {
        if event.event_type != EventType::ViewScrolled
            || detection.surface != DetectedSurface::ShortVideoFeed
        {
            return TransitionSignal::Ignored;
        }

        let Some(app_id) = event
            .app_id
            .or_else(|| AppId::from_package_name(&event.package_name))
        else {
            return TransitionSignal::Ignored;
        };

        if self.active_app != Some(app_id) {
            self.reset();
            self.active_app = Some(app_id);
        }

        // Ignore horizontal tab swipes (e.g. HorizontalScrollView dX=356, dY=0).
        let dx = event.scroll_delta_x.unwrap_or(0).abs();
        let dy = event.scroll_delta_y.unwrap_or(0);
        if event
            .source_class_name
            .as_deref()
            .is_some_and(|c| c.contains("HorizontalScrollView"))
            || (dx > dy.abs() && event.to_index.is_none())
        {
            return TransitionSignal::Ignored;
        }

        // Ignore background feed RecyclerView preloads while Instagram Reels tab is selected.
        if app_id == AppId::Instagram
            && event.source_view_id.as_deref() == Some("android:id/list")
        {
            return TransitionSignal::Ignored;
        }

        // Index-based pagers (Instagram clips_viewer_view_pager, Facebook Reels RecyclerView).
        if let Some(to_idx) = event.to_index {
            let span = event.from_index.map_or(0, |from_idx| to_idx - from_idx);
            if span >= 2 {
                return TransitionSignal::Ignored;
            }
            if dy == 0 && to_idx == 0 && self.last_settled_index.is_none() {
                return TransitionSignal::Ignored;
            }
            if self.last_settled_index == Some(to_idx) {
                return TransitionSignal::Ignored;
            }
            if dy.abs() == 0 && self.last_settled_index.is_some() {
                return TransitionSignal::Ignored;
            }

            self.last_settled_index = Some(to_idx);
            self.last_transition_elapsed_ms = Some(event.elapsed_realtime_ms);
            self.pending_delta_y = 0;
            return TransitionSignal::Counted(1);
        }

        // Delta-only vertical pagers (TikTok ViewPager where from_index/to_index are null).
        if dy == 0 {
            return TransitionSignal::Ignored;
        }

        let within_settle = self
            .last_transition_elapsed_ms
            .is_some_and(|prev| event.elapsed_realtime_ms - prev <= TRAILING_SETTLE_WINDOW_MS);
        if within_settle && dy.abs() < TRAILING_SETTLE_MAX_PX {
            // Absorb trailing ViewPager settle chunk (e.g., +194px / +138px / +378px) after a snap.
            self.pending_delta_y = 0;
            return TransitionSignal::Ignored;
        }

        let past_debounce = self
            .last_transition_elapsed_ms
            .map_or(true, |prev| event.elapsed_realtime_ms - prev >= HARDWARE_DEBOUNCE_MS);
        if dy.abs() >= SNAP_DELTA_THRESHOLD_PX && past_debounce {
            self.last_transition_elapsed_ms = Some(event.elapsed_realtime_ms);
            self.pending_delta_y = 0;
            return TransitionSignal::Counted(1);
        }

        self.pending_delta_y += dy;
        if self.pending_delta_y.abs() >= SNAP_DELTA_THRESHOLD_PX && past_debounce {
            self.last_transition_elapsed_ms = Some(event.elapsed_realtime_ms);
            self.pending_delta_y = 0;
            return TransitionSignal::Counted(1);
        }

        TransitionSignal::Ignored
    }
}
