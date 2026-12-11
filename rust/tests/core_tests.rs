use doomscroll_core::classifier::{classify_session, ClassifierThresholds};
use doomscroll_core::events::{AppId, Classification, Confidence};

#[test]
fn app_id_maps_global_and_regional_packages() {
    assert_eq!(
        AppId::from_package_name("com.zhiliaoapp.musically"),
        Some(AppId::TikTok)
    );
    assert_eq!(
        AppId::from_package_name("com.ss.android.ugc.trill"),
        Some(AppId::TikTok)
    );
    assert_eq!(
        AppId::from_package_name("com.instagram.android"),
        Some(AppId::Instagram)
    );
    assert_eq!(
        AppId::from_package_name("com.facebook.katana"),
        Some(AppId::Facebook)
    );
    assert_eq!(AppId::from_package_name("com.facebook.orca"), None);
    assert_eq!(AppId::from_package_name("com.android.chrome"), None);
}

#[test]
fn classifier_enforces_default_thresholds_and_uncertain_flags() {
    let defaults = ClassifierThresholds::default();

    // Non-feed -> Normal
    let normal = classify_session(false, 2_000_000, Some(0), Confidence::High, &defaults);
    assert_eq!(normal.classification, Classification::Normal);
    assert!(!normal.is_uncertain);

    // Below duration threshold -> Casual
    let short = classify_session(true, 14 * 60_000 + 59_000, Some(30), Confidence::High, &defaults);
    assert_eq!(short.classification, Classification::Casual);
    assert!(!short.is_uncertain);

    // Below transition threshold -> Casual
    let low_scroll = classify_session(true, 30 * 60_000, Some(19), Confidence::High, &defaults);
    assert_eq!(low_scroll.classification, Classification::Casual);
    assert!(!low_scroll.is_uncertain);

    // 15 min AND 20 transitions -> Doomscrolling
    let doom = classify_session(true, 15 * 60_000, Some(20), Confidence::High, &defaults);
    assert_eq!(doom.classification, Classification::Doomscrolling);
    assert!(!doom.is_uncertain);

    // 60 min AND >= 20 transitions -> Extreme
    let extreme = classify_session(true, 60 * 60_000, Some(20), Confidence::High, &defaults);
    assert_eq!(extreme.classification, Classification::Extreme);
    assert!(!extreme.is_uncertain);

    // 60 min with < 20 transitions stays Casual (Extreme requires doomscroll criteria met)
    let passive_hour = classify_session(true, 60 * 60_000, Some(10), Confidence::High, &defaults);
    assert_eq!(passive_hour.classification, Classification::Casual);
    assert!(!passive_hour.is_uncertain);

    // Missing transition count flags uncertain instead of fabricating Doomscrolling
    let missing_counts =
        classify_session(true, 25 * 60_000, None, Confidence::Uncertain, &defaults);
    assert_eq!(missing_counts.classification, Classification::Casual);
    assert!(missing_counts.is_uncertain);

    // Custom thresholds work cleanly
    let custom = ClassifierThresholds {
        doomscroll_min_ms: 5 * 60_000,
        doomscroll_min_transitions: 10,
        extreme_min_ms: 20 * 60_000,
    };
    let custom_doom = classify_session(true, 5 * 60_000, Some(10), Confidence::Medium, &custom);
    assert_eq!(custom_doom.classification, Classification::Doomscrolling);
    assert!(!custom_doom.is_uncertain);
}

use doomscroll_core::detectors::transitions::{TransitionDeduplicator, TransitionSignal};
use doomscroll_core::detectors::{detect_feed, DetectedSurface, ExclusionReason};
use doomscroll_core::events::{ContainerNodeSummary, EventType, NormalizedEvent};

fn base_event(package_name: &str, event_type: EventType) -> NormalizedEvent {
    NormalizedEvent {
        app_id: AppId::from_package_name(package_name),
        package_name: package_name.to_string(),
        app_version: None,
        event_type,
        elapsed_realtime_ms: 1_000,
        wall_clock_epoch_ms: 1_700_000_000_000,
        window_class_name: None,
        source_class_name: None,
        source_view_id: None,
        is_scrollable: false,
        scroll_delta_x: None,
        scroll_delta_y: None,
        scroll_x: None,
        scroll_y: None,
        max_scroll_x: None,
        max_scroll_y: None,
        from_index: None,
        to_index: None,
        item_count: None,
        visible_view_ids: Vec::new(),
        container_hierarchy: Vec::new(),
        foreground_package: Some(package_name.to_string()),
        is_foreground_confirmed: true,
        is_screen_interactive: true,
    }
}

fn selected_node(depth: u32, class_name: &str, view_id: Option<&str>) -> ContainerNodeSummary {
    ContainerNodeSummary {
        depth,
        class_name: Some(class_name.to_string()),
        view_id: view_id.map(str::to_string),
        scrollable: false,
        selected: true,
    }
}

#[test]
fn detector_rejects_launcher_transition_windows() {
    let mut event = base_event("com.instagram.android", EventType::WindowContentChanged);
    event.visible_view_ids = vec![
        "com.miui.home:id/title".to_string(),
        "com.miui.home:id/icon_icon".to_string(),
    ];
    let res = detect_feed(&event, Some(AppId::Instagram));
    assert_eq!(
        res.surface,
        DetectedSurface::NonFeed(ExclusionReason::OutsideApp)
    );
}

#[test]
fn tiktok_detector_separates_feed_from_comments_inbox_search_profile_and_missing() {
    // 1. For You / Following feed
    let mut feed = base_event("com.ss.android.ugc.trill", EventType::ViewScrolled);
    feed.app_version = Some("48.0.4".to_string());
    feed.source_class_name = Some("androidx.viewpager.widget.ViewPager".to_string());
    feed.source_view_id = Some("com.ss.android.ugc.trill:id/viewpager".to_string());
    feed.is_scrollable = true;
    feed.scroll_delta_y = Some(2561);
    feed.visible_view_ids = vec![
        "com.ss.android.ugc.trill:id/viewpager".to_string(),
        "com.ss.android.ugc.trill:id/ose".to_string(),
        "com.ss.android.ugc.trill:id/vyn".to_string(),
    ];
    feed.container_hierarchy = vec![selected_node(
        4,
        "android.widget.FrameLayout",
        Some("com.ss.android.ugc.trill:id/ose"),
    )];
    let detected = detect_feed(&feed, None);
    assert_eq!(detected.surface, DetectedSurface::ShortVideoFeed);
    assert_eq!(detected.confidence, Confidence::High);

    // 2. Comments sheet (:id/ucx)
    let mut comments = base_event("com.ss.android.ugc.trill", EventType::ViewScrolled);
    comments.source_class_name = Some("androidx.recyclerview.widget.RecyclerView".to_string());
    comments.source_view_id = Some("com.ss.android.ugc.trill:id/ucx".to_string());
    comments.from_index = Some(4);
    comments.to_index = Some(11);
    comments.scroll_delta_y = Some(1031);
    assert_eq!(
        detect_feed(&comments, Some(AppId::TikTok)).surface,
        DetectedSurface::NonFeed(ExclusionReason::Comments)
    );

    // 3. Inbox (:id/osf selected)
    let mut inbox = base_event("com.ss.android.ugc.trill", EventType::WindowContentChanged);
    inbox.container_hierarchy = vec![selected_node(
        4,
        "android.widget.FrameLayout",
        Some("com.ss.android.ugc.trill:id/osf"),
    )];
    assert_eq!(
        detect_feed(&inbox, Some(AppId::TikTok)).surface,
        DetectedSurface::NonFeed(ExclusionReason::DirectMessages)
    );

    // 4. Search (TikTokHostActivity / :id/qbp)
    let mut search = base_event("com.ss.android.ugc.trill", EventType::WindowStateChanged);
    search.window_class_name = Some("com.ss.android.ugc.aweme.host.TikTokHostActivity".to_string());
    assert_eq!(
        detect_feed(&search, Some(AppId::TikTok)).surface,
        DetectedSurface::NonFeed(ExclusionReason::Search)
    );

    // 5. Profile (:id/osg selected)
    let mut profile = base_event("com.ss.android.ugc.trill", EventType::WindowContentChanged);
    profile.container_hierarchy = vec![selected_node(
        4,
        "android.widget.FrameLayout",
        Some("com.ss.android.ugc.trill:id/osg"),
    )];
    assert_eq!(
        detect_feed(&profile, Some(AppId::TikTok)).surface,
        DetectedSurface::NonFeed(ExclusionReason::Profile)
    );

    // 6. Missing signals -> Uncertain
    let empty = base_event("com.zhiliaoapp.musically", EventType::WindowContentChanged);
    let missing = detect_feed(&empty, None);
    assert_eq!(missing.surface, DetectedSurface::Unknown);
    assert_eq!(missing.confidence, Confidence::Uncertain);
}

#[test]
fn instagram_detector_separates_reels_from_stories_trap_dms_feed_search_profile_comments() {
    // 1. Reels feed
    let mut reels = base_event("com.instagram.android", EventType::ViewScrolled);
    reels.source_class_name = Some("androidx.viewpager.widget.ViewPager".to_string());
    reels.source_view_id = Some("com.instagram.android:id/clips_viewer_view_pager".to_string());
    reels.from_index = Some(1);
    reels.to_index = Some(1);
    reels.scroll_delta_y = Some(1517);
    reels.visible_view_ids = vec![
        "com.instagram.android:id/clips_tab".to_string(),
        "com.instagram.android:id/clips_viewer_view_pager".to_string(),
    ];
    reels.container_hierarchy = vec![selected_node(
        1,
        "android.widget.FrameLayout",
        Some("com.instagram.android:id/clips_tab"),
    )];
    let detected = detect_feed(&reels, None);
    assert_eq!(detected.surface, DetectedSurface::ShortVideoFeed);
    assert_eq!(detected.confidence, Confidence::High);

    // 1b. Instagram 458.0.0.58.163 keeps the DM quick-snap preview in the Reels tree.
    let mut reels_458 = reels.clone();
    reels_458
        .visible_view_ids
        .push("com.instagram.android:id/direct_quick_snap_consumption_preview".to_string());
    assert_eq!(
        detect_feed(&reels_458, None).surface,
        DetectedSurface::ShortVideoFeed
    );
    let mut reels_458_content = reels_458.clone();
    reels_458_content.event_type = EventType::WindowContentChanged;
    reels_458_content.source_view_id = None;
    assert_eq!(
        detect_feed(&reels_458_content, None).surface,
        DetectedSurface::ShortVideoFeed
    );

    // Quick-snap preview outside Reels is still DMs.
    let mut quick_snap = base_event("com.instagram.android", EventType::WindowContentChanged);
    quick_snap.visible_view_ids =
        vec!["com.instagram.android:id/direct_quick_snap_consumption_preview".to_string()];
    assert_eq!(
        detect_feed(&quick_snap, Some(AppId::Instagram)).surface,
        DetectedSurface::NonFeed(ExclusionReason::DirectMessages)
    );

    // 2. Stories naming trap (reel_viewer_root MUST be excluded as Stories!)
    let mut stories = base_event("com.instagram.android", EventType::WindowContentChanged);
    stories.visible_view_ids = vec![
        "com.instagram.android:id/swipeable_tab_view_pager".to_string(),
        "com.instagram.android:id/reel_viewer_root".to_string(),
        "com.instagram.android:id/reel_viewer_header".to_string(),
    ];
    assert_eq!(
        detect_feed(&stories, Some(AppId::Instagram)).surface,
        DetectedSurface::NonFeed(ExclusionReason::Stories)
    );

    // 3. Regular Home feed
    let mut home = base_event("com.instagram.android", EventType::WindowContentChanged);
    home.container_hierarchy = vec![selected_node(
        1,
        "android.widget.FrameLayout",
        Some("com.instagram.android:id/feed_tab"),
    )];
    home.visible_view_ids = vec![
        "com.instagram.android:id/feed_tab".to_string(),
        "com.instagram.android:id/row_feed_photo_imageview".to_string(),
    ];
    assert_eq!(
        detect_feed(&home, Some(AppId::Instagram)).surface,
        DetectedSurface::NonFeed(ExclusionReason::RegularFeed)
    );

    // 4. DMs, Search, Profile, Comments
    let mut dms = base_event("com.instagram.android", EventType::WindowContentChanged);
    dms.container_hierarchy = vec![selected_node(
        1,
        "android.widget.FrameLayout",
        Some("com.instagram.android:id/direct_tab"),
    )];
    assert_eq!(
        detect_feed(&dms, Some(AppId::Instagram)).surface,
        DetectedSurface::NonFeed(ExclusionReason::DirectMessages)
    );

    let mut search = base_event("com.instagram.android", EventType::WindowContentChanged);
    search.container_hierarchy = vec![selected_node(
        1,
        "android.widget.FrameLayout",
        Some("com.instagram.android:id/search_tab"),
    )];
    assert_eq!(
        detect_feed(&search, Some(AppId::Instagram)).surface,
        DetectedSurface::NonFeed(ExclusionReason::Search)
    );

    let mut profile = base_event("com.instagram.android", EventType::WindowContentChanged);
    profile.container_hierarchy = vec![selected_node(
        1,
        "android.widget.FrameLayout",
        Some("com.instagram.android:id/profile_tab"),
    )];
    assert_eq!(
        detect_feed(&profile, Some(AppId::Instagram)).surface,
        DetectedSurface::NonFeed(ExclusionReason::Profile)
    );

    let mut comments = base_event("com.instagram.android", EventType::ViewScrolled);
    comments.source_class_name = Some("androidx.recyclerview.widget.RecyclerView".to_string());
    comments.source_view_id = Some("android:id/list".to_string());
    comments.scroll_delta_y = Some(940);
    comments.from_index = Some(1);
    comments.to_index = Some(5);
    comments.item_count = Some(9);
    comments.container_hierarchy = vec![selected_node(
        1,
        "android.widget.FrameLayout",
        Some("com.instagram.android:id/clips_tab"),
    )];
    assert_eq!(
        detect_feed(&comments, Some(AppId::Instagram)).surface,
        DetectedSurface::NonFeed(ExclusionReason::Comments)
    );
}

#[test]
fn facebook_detector_separates_reels_snaps_news_feed_and_uncertain_static_screens() {
    // 1. Static Litho screen without scroll snap -> Uncertain
    let mut static_fb = base_event("com.facebook.katana", EventType::WindowStateChanged);
    static_fb.window_class_name = Some("com.facebook.katana.activity.FbMainTabActivity".to_string());
    static_fb.visible_view_ids = vec!["android:id/list".to_string()];
    let static_res = detect_feed(&static_fb, None);
    assert_eq!(static_res.surface, DetectedSurface::Unknown);
    assert_eq!(static_res.confidence, Confidence::Uncertain);

    // 2. News Feed multi-row scroll -> RegularFeed
    let mut news_feed = base_event("com.facebook.katana", EventType::ViewScrolled);
    news_feed.source_class_name = Some("androidx.recyclerview.widget.RecyclerView".to_string());
    news_feed.source_view_id = Some("android:id/list".to_string());
    news_feed.from_index = Some(3);
    news_feed.to_index = Some(5);
    news_feed.item_count = Some(8);
    news_feed.scroll_delta_y = Some(942);
    assert_eq!(
        detect_feed(&news_feed, None).surface,
        DetectedSurface::NonFeed(ExclusionReason::RegularFeed)
    );

    // 3. Marketplace / Messages multi-row list under android:id/content -> RegularFeed
    let mut list_screen = base_event("com.facebook.katana", EventType::ViewScrolled);
    list_screen.source_class_name = Some("androidx.recyclerview.widget.RecyclerView".to_string());
    list_screen.visible_view_ids = vec!["android:id/content".to_string()];
    list_screen.from_index = Some(9);
    list_screen.to_index = Some(16);
    list_screen.item_count = Some(25);
    list_screen.scroll_delta_y = Some(1462);
    assert_eq!(
        detect_feed(&list_screen, None).surface,
        DetectedSurface::NonFeed(ExclusionReason::RegularFeed)
    );

    // 4. Facebook Reels 1-item full-height snap -> ShortVideoFeed (Medium confidence)
    let mut fb_reel = base_event("com.facebook.katana", EventType::ViewScrolled);
    fb_reel.source_class_name = Some("androidx.recyclerview.widget.RecyclerView".to_string());
    fb_reel.from_index = Some(1);
    fb_reel.to_index = Some(2);
    fb_reel.item_count = Some(4);
    fb_reel.scroll_delta_y = Some(1477);
    let fb_res = detect_feed(&fb_reel, None);
    assert_eq!(fb_res.surface, DetectedSurface::ShortVideoFeed);
    assert_eq!(fb_res.confidence, Confidence::Medium);
}

#[test]
fn transition_deduplicator_merges_two_event_swipe_bursts_and_ignores_noise() {
    let mut dedup = TransitionDeduplicator::new();

    // --- TikTok 2-event swipe burst + horizontal tab swipe ---
    let mut tt_horiz = base_event("com.ss.android.ugc.trill", EventType::ViewScrolled);
    tt_horiz.source_class_name = Some("android.widget.HorizontalScrollView".to_string());
    tt_horiz.scroll_delta_x = Some(356);
    tt_horiz.scroll_delta_y = Some(0);
    tt_horiz.visible_view_ids = vec!["com.ss.android.ugc.trill:id/ose".to_string()];
    tt_horiz.container_hierarchy = vec![selected_node(
        4,
        "android.widget.FrameLayout",
        Some("com.ss.android.ugc.trill:id/ose"),
    )];
    let tt_feed_det = detect_feed(&tt_horiz, Some(AppId::TikTok));
    assert_eq!(dedup.record_scroll(&tt_horiz, &tt_feed_det), TransitionSignal::Ignored);

    // Swipe 1: snap 2367 + settle 194 (2s later) -> 1 transition
    // Swipe 2: rapid flick 2423 + settle 138 (17ms later) -> 1 transition
    // Swipe 3: rapid flick 2458 + settle 103 (50ms later) -> 1 transition
    let tt_swipes = [
        (10_000, 2367),
        (12_074, 194),
        (16_333, 2423),
        (16_350, 138),
        (16_383, 2458),
        (16_391, 103),
    ];
    let mut tt_count = 0;
    for (t, dy) in tt_swipes {
        let mut ev = base_event("com.ss.android.ugc.trill", EventType::ViewScrolled);
        ev.elapsed_realtime_ms = t;
        ev.source_class_name = Some("androidx.viewpager.widget.ViewPager".to_string());
        ev.source_view_id = Some("com.ss.android.ugc.trill:id/viewpager".to_string());
        ev.scroll_delta_y = Some(dy);
        ev.container_hierarchy = vec![selected_node(
            4,
            "android.widget.FrameLayout",
            Some("com.ss.android.ugc.trill:id/ose"),
        )];
        let det = detect_feed(&ev, Some(AppId::TikTok));
        if let TransitionSignal::Counted(n) = dedup.record_scroll(&ev, &det) {
            tt_count += n;
        }
    }
    assert_eq!(tt_count, 3);

    // --- Instagram Reels 2-event settle bursts + background android:id/list noise ---
    dedup.reset();
    let ig_sequence = [
        (20_000, "com.instagram.android:id/clips_viewer_view_pager", 0, 0, 2, 0),
        (20_500, "com.instagram.android:id/clips_viewer_view_pager", 1, 1, 4, 1517),
        (20_900, "com.instagram.android:id/clips_viewer_view_pager", 1, 1, 4, 869),
        (21_100, "android:id/list", 0, 6, 24, 0),
        (22_500, "com.instagram.android:id/clips_viewer_view_pager", 2, 2, 5, 1649),
        (23_100, "com.instagram.android:id/clips_viewer_view_pager", 2, 2, 5, 737),
    ];
    let mut ig_count = 0;
    for (t, src_id, from_i, to_i, cnt, dy) in ig_sequence {
        let mut ev = base_event("com.instagram.android", EventType::ViewScrolled);
        ev.elapsed_realtime_ms = t;
        ev.source_view_id = Some(src_id.to_string());
        ev.source_class_name = Some(if src_id == "android:id/list" {
            "androidx.recyclerview.widget.RecyclerView".to_string()
        } else {
            "androidx.viewpager.widget.ViewPager".to_string()
        });
        ev.from_index = Some(from_i);
        ev.to_index = Some(to_i);
        ev.item_count = Some(cnt);
        ev.scroll_delta_y = Some(dy);
        ev.visible_view_ids = vec![
            "com.instagram.android:id/clips_tab".to_string(),
            "com.instagram.android:id/clips_viewer_view_pager".to_string(),
        ];
        ev.container_hierarchy = vec![selected_node(
            1,
            "android.widget.FrameLayout",
            Some("com.instagram.android:id/clips_tab"),
        )];
        let det = detect_feed(&ev, Some(AppId::Instagram));
        if let TransitionSignal::Counted(n) = dedup.record_scroll(&ev, &det) {
            ig_count += n;
        }
    }
    assert_eq!(ig_count, 2);

    // --- Facebook Reels 1-item snap+settle bursts ---
    dedup.reset();
    let fb_sequence = [
        (30_000, 1, 2, 4, 1477),
        (30_375, 2, 2, 4, 949),
        (32_000, 2, 3, 5, 1439),
        (32_378, 3, 3, 5, 986),
    ];
    let mut fb_count = 0;
    for (t, from_i, to_i, cnt, dy) in fb_sequence {
        let mut ev = base_event("com.facebook.katana", EventType::ViewScrolled);
        ev.elapsed_realtime_ms = t;
        ev.source_class_name = Some("androidx.recyclerview.widget.RecyclerView".to_string());
        ev.from_index = Some(from_i);
        ev.to_index = Some(to_i);
        ev.item_count = Some(cnt);
        ev.scroll_delta_y = Some(dy);
        let det = detect_feed(&ev, Some(AppId::Facebook));
        if let TransitionSignal::Counted(n) = dedup.record_scroll(&ev, &det) {
            fb_count += n;
        }
    }
    assert_eq!(fb_count, 2);
}

use doomscroll_core::events::LaunchOrigin;
use doomscroll_core::sessions::{SessionConfig, SessionEndReason, SessionManager};

fn ig_reels_event(elapsed_ms: i64, wall_ms: i64, ev_type: EventType, idx: Option<i32>, dy: Option<i32>) -> NormalizedEvent {
    let mut ev = base_event("com.instagram.android", ev_type);
    ev.elapsed_realtime_ms = elapsed_ms;
    ev.wall_clock_epoch_ms = wall_ms;
    ev.source_class_name = Some("androidx.viewpager.widget.ViewPager".to_string());
    ev.source_view_id = Some("com.instagram.android:id/clips_viewer_view_pager".to_string());
    ev.from_index = idx;
    ev.to_index = idx;
    ev.item_count = idx.map(|i| i + 3);
    ev.scroll_delta_y = dy;
    ev.visible_view_ids = vec![
        "com.instagram.android:id/clips_tab".to_string(),
        "com.instagram.android:id/clips_viewer_view_pager".to_string(),
    ];
    ev.container_hierarchy = vec![selected_node(
        1,
        "android.widget.FrameLayout",
        Some("com.instagram.android:id/clips_tab"),
    )];
    ev
}

fn ig_comments_event(elapsed_ms: i64, wall_ms: i64) -> NormalizedEvent {
    let mut ev = base_event("com.instagram.android", EventType::ViewScrolled);
    ev.elapsed_realtime_ms = elapsed_ms;
    ev.wall_clock_epoch_ms = wall_ms;
    ev.source_class_name = Some("androidx.recyclerview.widget.RecyclerView".to_string());
    ev.source_view_id = Some("android:id/list".to_string());
    ev.scroll_delta_y = Some(600);
    ev.from_index = Some(1);
    ev.to_index = Some(5);
    ev.item_count = Some(9);
    ev.container_hierarchy = vec![selected_node(
        1,
        "android.widget.FrameLayout",
        Some("com.instagram.android:id/clips_tab"),
    )];
    ev
}

#[test]
fn session_manager_handles_app_switch_comments_pause_timeout_and_screen_lock() {
    let thresholds = ClassifierThresholds::default();
    let mut sm = SessionManager::new(SessionConfig::default());

    // 1. Non-feed screen (Instagram DMs) must NOT start a session.
    let mut dm = base_event("com.instagram.android", EventType::WindowContentChanged);
    dm.container_hierarchy = vec![selected_node(
        1,
        "android.widget.FrameLayout",
        Some("com.instagram.android:id/direct_tab"),
    )];
    assert!(sm.process_event(&dm, &thresholds).is_none());
    assert!(sm.active_session().is_none());

    // 2. Start Instagram Reels session via dashboard launcher, watch 10s, peek Comments for 8s, return to Reels.
    sm.record_launch_origin(AppId::Instagram, LaunchOrigin::DashboardLauncher, 9_000);
    sm.process_event(
        &ig_reels_event(10_000, 1_700_000_010_000, EventType::WindowContentChanged, None, None),
        &thresholds,
    );
    sm.process_event(
        &ig_reels_event(15_000, 1_700_000_015_000, EventType::ViewScrolled, Some(1), Some(1517)),
        &thresholds,
    );
    sm.process_event(
        &ig_reels_event(20_000, 1_700_000_020_000, EventType::WindowContentChanged, None, None),
        &thresholds,
    );
    assert_eq!(sm.active_session().unwrap().active_ms, 10_000);
    assert_eq!(sm.active_session().unwrap().launch_origin, LaunchOrigin::DashboardLauncher);

    // Open Comments at t=22_000, scroll comments at t=25_000 -> 0ms added and 0 transitions added.
    sm.process_event(&ig_comments_event(22_000, 1_700_000_022_000), &thresholds);
    sm.process_event(&ig_comments_event(25_000, 1_700_000_025_000), &thresholds);
    assert_eq!(sm.active_session().unwrap().active_ms, 10_000);
    assert_eq!(sm.active_session().unwrap().estimated_transitions, Some(1));

    // Return to Reels at t=28_000 (within 30s grace), swipe Reel 2 at t=33_000 -> active_ms = 10_000 + 5_000 = 15_000.
    sm.process_event(
        &ig_reels_event(28_000, 1_700_000_028_000, EventType::WindowContentChanged, None, None),
        &thresholds,
    );
    sm.process_event(
        &ig_reels_event(33_000, 1_700_000_033_000, EventType::ViewScrolled, Some(2), Some(1649)),
        &thresholds,
    );
    let active = sm.active_session().unwrap();
    assert_eq!(active.active_ms, 15_000);
    assert_eq!(active.estimated_transitions, Some(2));

    // 3. App switch to TikTok closes Instagram cleanly.
    let mut tt = base_event("com.ss.android.ugc.trill", EventType::ViewScrolled);
    tt.elapsed_realtime_ms = 40_000;
    tt.wall_clock_epoch_ms = 1_700_000_040_000;
    tt.source_class_name = Some("androidx.viewpager.widget.ViewPager".to_string());
    tt.source_view_id = Some("com.ss.android.ugc.trill:id/viewpager".to_string());
    tt.scroll_delta_y = Some(2561);
    tt.container_hierarchy = vec![selected_node(
        4,
        "android.widget.FrameLayout",
        Some("com.ss.android.ugc.trill:id/ose"),
    )];
    let closed_ig = sm.process_event(&tt, &thresholds).expect("switching apps closes prior session");
    assert_eq!(closed_ig.app_id, AppId::Instagram);
    assert_eq!(closed_ig.end_reason, Some(SessionEndReason::AppSwitch));
    assert_eq!(closed_ig.active_ms, 15_000);

    // 4. Screen off closes TikTok session.
    let closed_tt = sm
        .on_screen_off(45_000, 1_700_000_045_000, &thresholds)
        .expect("screen off closes active session");
    assert_eq!(closed_tt.app_id, AppId::TikTok);
    assert_eq!(closed_tt.end_reason, Some(SessionEndReason::ScreenOff));

    // 5. Staying on Comments > 30s closes session at last reliable feed observation (20_000).
    sm.process_event(
        &ig_reels_event(100_000, 1_700_000_100_000, EventType::WindowContentChanged, None, None),
        &thresholds,
    );
    sm.process_event(
        &ig_reels_event(110_000, 1_700_000_110_000, EventType::WindowContentChanged, None, None),
        &thresholds,
    );
    sm.process_event(&ig_comments_event(111_000, 1_700_000_111_000), &thresholds);
    let timed_out = sm
        .process_event(&ig_comments_event(145_000, 1_700_000_145_000), &thresholds)
        .expect("non-feed pause timeout should close session");
    assert_eq!(timed_out.end_reason, Some(SessionEndReason::NonFeedScreen));
    assert_eq!(timed_out.active_ms, 10_000);
    assert_eq!(timed_out.last_reliable_elapsed_ms, 110_000);
}

#[test]
fn session_manager_survives_midnight_and_clock_jumps_and_closes_interrupted_gaps() {
    let thresholds = ClassifierThresholds::default();
    let mut sm = SessionManager::new(SessionConfig::default());

    // Start at 23:50 wall clock; advance 20 monotonic minutes with 22 transitions while wall clock
    // crosses midnight AND jumps backward by 2 hours mid-session.
    let start_wall = 1_700_000_000_000_i64;
    sm.process_event(
        &ig_reels_event(10_000, start_wall, EventType::WindowContentChanged, None, None),
        &thresholds,
    );

    for i in 1..=22 {
        let elapsed = 10_000 + (i as i64) * 55_000;
        // Simulate backward 2h clock jump after step 10 and midnight rollover
        let wall = if i >= 10 {
            start_wall + (i as i64) * 55_000 - 7_200_000
        } else {
            start_wall + (i as i64) * 55_000
        };
        sm.process_event(
            &ig_reels_event(elapsed, wall, EventType::ViewScrolled, Some(i), Some(1800)),
            &thresholds,
        );
    }

    let active = sm.active_session().unwrap();
    assert_eq!(active.active_ms, 22 * 55_000);
    assert_eq!(active.estimated_transitions, Some(22));
    assert_eq!(active.classification, Classification::Doomscrolling);

    // Unexpected 10-minute silent gap (e.g. OS paused/killed process without disconnect callback):
    // must close at last_reliable_elapsed_ms without inventing 10 minutes of active time!
    let gap_elapsed = 10_000 + 22 * 55_000 + 600_000;
    let recovered = sm
        .process_event(
            &ig_reels_event(
                gap_elapsed,
                start_wall + gap_elapsed,
                EventType::WindowContentChanged,
                None,
                None,
            ),
            &thresholds,
        )
        .expect("silent gap > 5 min closes interrupted session cleanly");
    assert_eq!(recovered.end_reason, Some(SessionEndReason::InterruptedRecovery));
    assert_eq!(recovered.active_ms, 22 * 55_000);
    assert_eq!(recovered.classification, Classification::Doomscrolling);

    // Service disconnect closes active session cleanly
    let disconnected = sm
        .on_service_disconnected(gap_elapsed + 5_000, start_wall + gap_elapsed + 5_000, &thresholds)
        .expect("service disconnect closes new active session");
    assert_eq!(
        disconnected.end_reason,
        Some(SessionEndReason::ServiceDisconnect)
    );
    assert_eq!(disconnected.active_ms, 0);
}
