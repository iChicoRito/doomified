use serde::{Deserialize, Serialize};

pub const TIKTOK_GLOBAL_PACKAGE: &str = "com.zhiliaoapp.musically";
pub const TIKTOK_REGIONAL_PACKAGE: &str = "com.ss.android.ugc.trill";
pub const INSTAGRAM_PACKAGE: &str = "com.instagram.android";
pub const FACEBOOK_PACKAGE: &str = "com.facebook.katana";

#[derive(Copy, Clone, Debug, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub enum AppId {
    TikTok,
    Instagram,
    Facebook,
}

impl AppId {
    pub fn from_package_name(package_name: &str) -> Option<Self> {
        match package_name {
            TIKTOK_GLOBAL_PACKAGE | TIKTOK_REGIONAL_PACKAGE => Some(Self::TikTok),
            INSTAGRAM_PACKAGE => Some(Self::Instagram),
            FACEBOOK_PACKAGE => Some(Self::Facebook),
            _ => None,
        }
    }

    pub fn display_name(self) -> &'static str {
        match self {
            Self::TikTok => "TikTok",
            Self::Instagram => "Instagram",
            Self::Facebook => "Facebook",
        }
    }

    pub fn canonical_package(self) -> &'static str {
        match self {
            Self::TikTok => TIKTOK_GLOBAL_PACKAGE,
            Self::Instagram => INSTAGRAM_PACKAGE,
            Self::Facebook => FACEBOOK_PACKAGE,
        }
    }
}

#[derive(Copy, Clone, Debug, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub enum EventType {
    WindowStateChanged,
    WindowContentChanged,
    ViewScrolled,
    ScreenOff,
    ForegroundChanged,
    ServiceDisconnected,
}

#[derive(Copy, Clone, Debug, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub enum LaunchOrigin {
    Direct,
    DashboardLauncher,
}

#[derive(Copy, Clone, Debug, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub enum Confidence {
    High,
    Medium,
    Uncertain,
}

#[derive(Copy, Clone, Debug, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub enum Classification {
    Normal,
    Casual,
    Doomscrolling,
    Extreme,
}

impl Classification {
    pub fn as_label(self) -> &'static str {
        match self {
            Self::Normal => "Normal",
            Self::Casual => "Casual",
            Self::Doomscrolling => "Doomscrolling",
            Self::Extreme => "Extreme",
        }
    }
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct ContainerNodeSummary {
    pub depth: u32,
    pub class_name: Option<String>,
    pub view_id: Option<String>,
    pub scrollable: bool,
    pub selected: bool,
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct NormalizedEvent {
    pub app_id: Option<AppId>,
    pub package_name: String,
    pub app_version: Option<String>,
    pub event_type: EventType,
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
    pub container_hierarchy: Vec<ContainerNodeSummary>,
    pub foreground_package: Option<String>,
    pub is_foreground_confirmed: bool,
    pub is_screen_interactive: bool,
}
