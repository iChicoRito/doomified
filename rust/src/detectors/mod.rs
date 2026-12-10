pub mod facebook;
pub mod instagram;
pub mod tiktok;
pub mod transitions;

use crate::events::{AppId, Confidence, NormalizedEvent};

#[derive(Copy, Clone, Debug, PartialEq, Eq)]
pub enum ExclusionReason {
    DirectMessages,
    Comments,
    Search,
    Profile,
    Stories,
    RegularFeed,
    Marketplace,
    OutsideApp,
}

#[derive(Copy, Clone, Debug, PartialEq, Eq)]
pub enum DetectedSurface {
    ShortVideoFeed,
    NonFeed(ExclusionReason),
    Unknown,
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct FeedDetection {
    pub surface: DetectedSurface,
    pub confidence: Confidence,
    pub rule_version: &'static str,
}

pub fn detect_feed(event: &NormalizedEvent, active_feed_app: Option<AppId>) -> FeedDetection {
    let Some(app_id) = event
        .app_id
        .or_else(|| AppId::from_package_name(&event.package_name))
    else {
        return FeedDetection {
            surface: DetectedSurface::NonFeed(ExclusionReason::OutsideApp),
            confidence: Confidence::High,
            rule_version: "core-v1",
        };
    };

    if is_launcher_transition_artifact(event) || is_foreground_other_app(event, app_id) {
        return FeedDetection {
            surface: DetectedSurface::NonFeed(ExclusionReason::OutsideApp),
            confidence: Confidence::Medium,
            rule_version: "core-v1",
        };
    }

    match app_id {
        AppId::TikTok => tiktok::detect(event),
        AppId::Instagram => instagram::detect(event),
        AppId::Facebook => facebook::detect(event, active_feed_app),
    }
}

pub(crate) fn id_matches_suffix(id: &str, suffix: &str) -> bool {
    id.rsplit(":id/").next() == Some(suffix) && id.contains(":id/")
}

pub(crate) fn has_view_id_suffix(event: &NormalizedEvent, suffix: &str) -> bool {
    event
        .source_view_id
        .as_deref()
        .is_some_and(|id| id_matches_suffix(id, suffix))
        || event
            .visible_view_ids
            .iter()
            .any(|id| id_matches_suffix(id, suffix))
}

pub(crate) fn is_selected_view_id_suffix(event: &NormalizedEvent, suffix: &str) -> bool {
    event.container_hierarchy.iter().any(|node| {
        node.selected
            && node
                .view_id
                .as_deref()
                .is_some_and(|id| id_matches_suffix(id, suffix))
    })
}

fn is_launcher_transition_artifact(event: &NormalizedEvent) -> bool {
    !event.visible_view_ids.is_empty()
        && event.visible_view_ids.iter().all(|id| {
            id.starts_with("com.miui.home:")
                || id.starts_with("com.android.launcher")
                || id.starts_with("com.google.android.apps.nexuslauncher:")
        })
}

fn is_foreground_other_app(event: &NormalizedEvent, app_id: AppId) -> bool {
    match event.foreground_package.as_deref() {
        Some(fg) if !fg.is_empty() => AppId::from_package_name(fg) != Some(app_id),
        _ => false,
    }
}
