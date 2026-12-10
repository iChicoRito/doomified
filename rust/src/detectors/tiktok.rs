use crate::detectors::{
    has_view_id_suffix, is_selected_view_id_suffix, DetectedSurface, ExclusionReason, FeedDetection,
};
use crate::events::{Confidence, EventType, NormalizedEvent};

pub const RULE_VERSION: &str = "tiktok-v1";
const MAIN_ACTIVITY: &str = "com.ss.android.ugc.aweme.main.MainActivity";
const SEARCH_HOST_ACTIVITY: &str = "com.ss.android.ugc.aweme.host.TikTokHostActivity";

/// Versioned TikTok detector calibrated on com.ss.android.ugc.trill 48.0.4 (and global com.zhiliaoapp.musically).
pub fn detect(event: &NormalizedEvent) -> FeedDetection {
    // 1. Explicit non-feed exclusions
    if event.window_class_name.as_deref() == Some(SEARCH_HOST_ACTIVITY)
        || has_view_id_suffix(event, "qbp")
    {
        return FeedDetection {
            surface: DetectedSurface::NonFeed(ExclusionReason::Search),
            confidence: Confidence::High,
            rule_version: RULE_VERSION,
        };
    }

    if has_view_id_suffix(event, "ucx") || has_view_id_suffix(event, "tv_reply_comment_title") {
        return FeedDetection {
            surface: DetectedSurface::NonFeed(ExclusionReason::Comments),
            confidence: Confidence::High,
            rule_version: RULE_VERSION,
        };
    }

    if is_selected_view_id_suffix(event, "osf") {
        return FeedDetection {
            surface: DetectedSurface::NonFeed(ExclusionReason::DirectMessages),
            confidence: Confidence::High,
            rule_version: RULE_VERSION,
        };
    }

    if is_selected_view_id_suffix(event, "osg")
        || has_view_id_suffix(event, "igs")
        || has_view_id_suffix(event, "touchpoint_profile_icon")
    {
        return FeedDetection {
            surface: DetectedSurface::NonFeed(ExclusionReason::Profile),
            confidence: Confidence::High,
            rule_version: RULE_VERSION,
        };
    }

    // 2. Short-form video feed signals
    let feed_structural = has_view_id_suffix(event, "viewpager")
        || has_view_id_suffix(event, "player_view_pager")
        || has_view_id_suffix(event, "video_player_progress")
        || has_view_id_suffix(event, "long_press_layout")
        || has_view_id_suffix(event, "vyn")
        || event.window_class_name.as_deref() == Some(MAIN_ACTIVITY);

    if is_selected_view_id_suffix(event, "ose") && feed_structural {
        return FeedDetection {
            surface: DetectedSurface::ShortVideoFeed,
            confidence: Confidence::High,
            rule_version: RULE_VERSION,
        };
    }

    // Fallback when ProGuard tab IDs change across app updates
    let vertical_pager_scroll = event.event_type == EventType::ViewScrolled
        && event.source_class_name.as_deref() == Some("androidx.viewpager.widget.ViewPager")
        && event.scroll_delta_y.unwrap_or(0).abs() >= 600;

    if vertical_pager_scroll
        || (event.source_class_name.as_deref() == Some("androidx.viewpager.widget.ViewPager")
            && feed_structural)
    {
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
