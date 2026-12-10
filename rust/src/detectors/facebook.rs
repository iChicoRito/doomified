use crate::detectors::{DetectedSurface, ExclusionReason, FeedDetection};
use crate::events::{AppId, Confidence, EventType, NormalizedEvent};

pub const RULE_VERSION: &str = "facebook-v1";

/// Versioned Facebook Reels detector calibrated on com.facebook.katana 589.0.0.103.55.
/// Facebook's Litho UI strips `com.facebook.katana:id/*` IDs, so only strict 1-item
/// vertical snaps qualify as Reels candidates (`Confidence::Medium`); ambiguous static
/// views return `Unknown` / `Confidence::Uncertain`.
pub fn detect(event: &NormalizedEvent, active_feed_app: Option<AppId>) -> FeedDetection {
    if event.event_type == EventType::ViewScrolled {
        let is_recycler = event
            .source_class_name
            .as_deref()
            .is_some_and(|c| c.contains("RecyclerView"));
        let span = match (event.from_index, event.to_index) {
            (Some(from_i), Some(to_i)) => Some(to_i - from_i),
            _ => None,
        };
        let abs_dy = event.scroll_delta_y.unwrap_or(0).abs();

        // Explicit multi-row News Feed / Marketplace / Messages list scrolls
        if event.source_view_id.as_deref() == Some("android:id/list")
            || span.is_some_and(|s| s >= 2)
            || (event.visible_view_ids.iter().any(|id| id == "android:id/content")
                && event.item_count.unwrap_or(0) > 15)
        {
            return FeedDetection {
                surface: DetectedSurface::NonFeed(ExclusionReason::RegularFeed),
                confidence: Confidence::Medium,
                rule_version: RULE_VERSION,
            };
        }

        // Strict single-item full-card vertical snap characteristic of Facebook Reels
        let is_single_item_snap = is_recycler
            && event.source_view_id.is_none()
            && span.is_some_and(|s| (0..=1).contains(&s))
            && event.item_count.is_some_and(|c| c > 0 && c <= 15)
            && (abs_dy >= 600 || (active_feed_app == Some(AppId::Facebook) && abs_dy > 0));

        if is_single_item_snap {
            return FeedDetection {
                surface: DetectedSurface::ShortVideoFeed,
                confidence: Confidence::Medium,
                rule_version: RULE_VERSION,
            };
        }
    }

    FeedDetection {
        surface: DetectedSurface::Unknown,
        confidence: Confidence::Uncertain,
        rule_version: RULE_VERSION,
    }
}
