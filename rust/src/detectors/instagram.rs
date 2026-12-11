use crate::detectors::{
    has_view_id_suffix, is_selected_view_id_suffix, DetectedSurface, ExclusionReason, FeedDetection,
};
use crate::events::{Confidence, EventType, NormalizedEvent};

pub const RULE_VERSION: &str = "instagram-v2";

/// Versioned Instagram Reels detector calibrated on com.instagram.android 457.0.0.55.73 and 458.0.0.58.163.
pub fn detect(event: &NormalizedEvent) -> FeedDetection {
    // 1. Critical exclusion: Instagram internally names Stories `reel_viewer_*`, NOT Reels (`clips_*`).
    if has_view_id_suffix(event, "reel_viewer_root")
        || has_view_id_suffix(event, "reel_viewer_header")
        || has_view_id_suffix(event, "reel_viewer_text_container")
    {
        return FeedDetection {
            surface: DetectedSurface::NonFeed(ExclusionReason::Stories),
            confidence: Confidence::High,
            rule_version: RULE_VERSION,
        };
    }

    let is_clips_pager_source = event
        .source_view_id
        .as_deref()
        .is_some_and(|id| id.ends_with(":id/clips_viewer_view_pager"));
    let in_reels = is_clips_pager_source || is_selected_view_id_suffix(event, "clips_tab");

    // Instagram 458+ keeps the quick-snap preview in the Reels tree, so only trust it outside Reels.
    if is_selected_view_id_suffix(event, "direct_tab")
        || (has_view_id_suffix(event, "direct_quick_snap_consumption_preview") && !in_reels)
    {
        return FeedDetection {
            surface: DetectedSurface::NonFeed(ExclusionReason::DirectMessages),
            confidence: Confidence::High,
            rule_version: RULE_VERSION,
        };
    }

    if is_selected_view_id_suffix(event, "search_tab")
        || has_view_id_suffix(event, "action_bar_search_edit_text")
    {
        return FeedDetection {
            surface: DetectedSurface::NonFeed(ExclusionReason::Search),
            confidence: Confidence::High,
            rule_version: RULE_VERSION,
        };
    }

    if is_selected_view_id_suffix(event, "profile_tab")
        || has_view_id_suffix(event, "profile_header_followers_stacked_familiar")
        || has_view_id_suffix(event, "profile_viewpager")
    {
        return FeedDetection {
            surface: DetectedSurface::NonFeed(ExclusionReason::Profile),
            confidence: Confidence::High,
            rule_version: RULE_VERSION,
        };
    }

    // Comments sheet inside Reels scrolls `android:id/list` with non-zero vertical delta.
    if event.event_type == EventType::ViewScrolled
        && event.source_view_id.as_deref() == Some("android:id/list")
        && event.scroll_delta_y.unwrap_or(0).abs() > 0
        && !is_selected_view_id_suffix(event, "feed_tab")
    {
        return FeedDetection {
            surface: DetectedSurface::NonFeed(ExclusionReason::Comments),
            confidence: Confidence::High,
            rule_version: RULE_VERSION,
        };
    }

    let has_feed_post_views = has_view_id_suffix(event, "row_feed_photo_imageview")
        || has_view_id_suffix(event, "row_feed_profile_header");
    if (is_selected_view_id_suffix(event, "feed_tab") && !is_clips_pager_source)
        || (has_feed_post_views && !has_view_id_suffix(event, "clips_viewer_view_pager"))
    {
        return FeedDetection {
            surface: DetectedSurface::NonFeed(ExclusionReason::RegularFeed),
            confidence: Confidence::High,
            rule_version: RULE_VERSION,
        };
    }

    // 2. Reels feed signals (`clips_*`)
    let has_clips_views = has_view_id_suffix(event, "clips_viewer_view_pager")
        || has_view_id_suffix(event, "clips_video_container")
        || has_view_id_suffix(event, "clips_media_component")
        || has_view_id_suffix(event, "clips_expanded_touch_view");

    if is_clips_pager_source || (is_selected_view_id_suffix(event, "clips_tab") && has_clips_views) {
        return FeedDetection {
            surface: DetectedSurface::ShortVideoFeed,
            confidence: Confidence::High,
            rule_version: RULE_VERSION,
        };
    }

    if is_selected_view_id_suffix(event, "clips_tab") || has_clips_views {
        return FeedDetection {
            surface: DetectedSurface::ShortVideoFeed,
            confidence: Confidence::Medium,
            rule_version: RULE_VERSION,
        };
    }

    FeedDetection {
        surface: DetectedSurface::Unknown,
        confidence: Confidence::Uncertain,
        rule_version: RULE_VERSION,
    }
}
