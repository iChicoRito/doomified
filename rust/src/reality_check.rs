#[derive(Clone, Debug, PartialEq, Eq)]
pub struct RealityCheckItem {
    pub id: String,
    pub title: String,
    pub description: String,
    pub metric_label: String,
    pub category: String,
}

/// Generates local, rule-based humorous comparisons from on-device totals (no AI, no network).
pub fn generate_reality_checks(
    feed_ms: u64,
    doomscroll_ms: u64,
    estimated_transitions: u32,
) -> Vec<RealityCheckItem> {
    if feed_ms == 0 {
        return vec![RealityCheckItem {
            id: "clean_slate".to_string(),
            title: "Zero short-video drift".to_string(),
            description: "No short-form feed time recorded in this window yet. Your thumb is enjoying a peaceful day off.".to_string(),
            metric_label: "0 min".to_string(),
            category: "rest".to_string(),
        }];
    }

    let minutes = feed_ms as f64 / 60_000.0;
    let mut items = Vec::new();

    let pages = (minutes / 2.0).floor() as u64;
    if pages >= 1 {
        items.push(RealityCheckItem {
            id: "book_pages".to_string(),
            title: format!("~{pages} book pages"),
            description: format!(
                "At 2 minutes per page, your feed time equals about {pages} pages of a paperback."
            ),
            metric_label: format!("{pages} pages"),
            category: "reading".to_string(),
        });
    }

    let walk_km = minutes * (5.0 / 60.0);
    if walk_km >= 0.1 {
        items.push(RealityCheckItem {
            id: "walk_distance".to_string(),
            title: format!("{walk_km:.1} km walk"),
            description: format!(
                "At a brisk 5 km/h pace, you could have walked roughly {walk_km:.1} km around the neighborhood."
            ),
            metric_label: format!("{walk_km:.1} km"),
            category: "movement".to_string(),
        });
    }

    if estimated_transitions > 0 {
        let thumb_meters = f64::from(estimated_transitions) * 0.10;
        items.push(RealityCheckItem {
            id: "thumb_marathon".to_string(),
            title: format!("{thumb_meters:.1} m of thumb swipes"),
            description: format!(
                "~{estimated_transitions} video transitions at ~10 cm a flick — your thumb logged {thumb_meters:.1} meters."
            ),
            metric_label: format!("{thumb_meters:.1} m"),
            category: "swipes".to_string(),
        });
    }

    let meals = (minutes / 25.0).floor() as u64;
    if meals >= 1 {
        items.push(RealityCheckItem {
            id: "home_meals".to_string(),
            title: format!("{meals} quick home-cooked meal{}", if meals == 1 { "" } else { "s" }),
            description: format!(
                "At ~25 minutes per pan meal, that's enough time to cook {meals} decent dinner{}.",
                if meals == 1 { "" } else { "s" }
            ),
            metric_label: format!("{meals} meal{}", if meals == 1 { "" } else { "s" }),
            category: "cooking".to_string(),
        });
    }

    let episodes = (minutes / 45.0).floor() as u64;
    if episodes >= 1 {
        items.push(RealityCheckItem {
            id: "tv_episodes".to_string(),
            title: format!("{episodes} full TV episode{}", if episodes == 1 { "" } else { "s" }),
            description: format!(
                "Your feed time matches {episodes} 45-minute episode{} with a real plot and ending credits.",
                if episodes == 1 { "" } else { "s" }
            ),
            metric_label: format!("{episodes} ep"),
            category: "media".to_string(),
        });
    }

    if doomscroll_ms > 0 {
        let doom_mins = (doomscroll_ms as f64 / 60_000.0).round() as u64;
        items.push(RealityCheckItem {
            id: "doomscroll_share".to_string(),
            title: format!("{doom_mins} min classified doomscrolling"),
            description: "Sessions that crossed both your duration and swipe-count thresholds.".to_string(),
            metric_label: format!("{doom_mins} min"),
            category: "classification".to_string(),
        });
    }

    if items.len() < 2 {
        let songs = ((minutes / 3.5).ceil() as u64).max(1);
        items.push(RealityCheckItem {
            id: "songs_listened".to_string(),
            title: format!("~{songs} song{}", if songs == 1 { "" } else { "s" }),
            description: format!(
                "Roughly {songs} track{} worth of short-form clips before the timer stopped.",
                if songs == 1 { "" } else { "s" }
            ),
            metric_label: format!("{songs} track{}", if songs == 1 { "" } else { "s" }),
            category: "audio".to_string(),
        });
    }

    items
}
