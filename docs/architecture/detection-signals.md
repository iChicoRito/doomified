# Detection Signals (Phase 1 Device PoC)

Observed accessibility, scroll, and usage signals captured from physical hardware using `SignalInspector` (debug-only, zero user text or media content).

## Target Test Environment

| Item | Observed Value |
|---|---|
| Device | Xiaomi `2506BPN68G` |
| Android Version | Android `17` (API `37`) |
| OS Build | Xiaomi HyperOS `OS3.0` (`CP2A.260605.016`) |
| Screen Geometry | `1280 x 2772` px |
| TikTok Package & Version | `com.ss.android.ugc.trill` `48.0.4` (`versionCode=480004`, regional Play Store ID; global `com.zhiliaoapp.musically` not installed on test phone) |
| Instagram Package & Version | `com.instagram.android` `457.0.0.55.73` (`versionCode=386314341`) |
| Facebook Package & Version | `com.facebook.katana` `589.0.0.103.55` (`versionCode=707827228`) |
| Capture Volume | 1,137 sanitized events across two passes (398 Logcat + 739 cache JSONL): TikTok 232, Instagram 481, Facebook 424 |

## Cross-App Platform Findings

1. **Privacy verification:** All 1,137 captured events contained only structural/numeric JSON keys (`packageName`, `appLabel`, `appVersion`, `eventType`, `elapsedRealtimeMs`, `windowClassName`, `sourceClassName`, `sourceViewId`, `isScrollable`, `scrollDeltaX/Y`, `scrollX/Y`, `maxScrollX/Y`, `fromIndex`, `toIndex`, `itemCount`, `foregroundPackage`, `isForegroundConfirmed`, `isScreenInteractive`, `visibleViewIds`, `containerHierarchy`). Zero user text, captions, usernames, or media payloads were recorded.
2. **HyperOS Logcat & lifecycle quirks:**
   - Xiaomi HyperOS sets `[log.tag]: [M]`, suppressing `Log.d` lines unless logged at `Log.w`+, `setprop log.tag.<TAG> V` is set, or written to app-private debug storage.
   - Sideloading triggers `ACCESS_RESTRICTED_SETTINGS` block until the user taps **Allow restricted settings** in **App info** (sometimes hidden until after the first blocked toggle attempt in Accessibility Settings).
   - Swiping the app out of Recents (`SwipeUpClean`) kills the process and moves `DoomscrollAccessibilityService` into `Crashed services` until the user re-toggles the Accessibility service (or excludes the app from Recents cleanup/battery killer in HyperOS).
3. **Transition-window artifact (`com.miui.home`):** During app launch/close animations, `rootInActiveWindow` can briefly return `com.miui.home:id/*` nodes even while the event's `packageName` is the social app. Phase 2 detectors must verify `visibleViewIds` package prefixes or ignore events whose `visibleViewIds` belong solely to the system launcher.
4. **Two-event swipe burst pattern:** Full-screen vertical short-video pagers emit **two `VIEW_SCROLLED` events** per user swipe (~40–700 ms apart): a main snap scroll plus a short settle adjustment whose `scrollDeltaY` values sum to the viewport height. Phase 2 transition deduplication must merge bursts rather than counting raw `VIEW_SCROLLED` events.

---

## 1. TikTok (`com.ss.android.ugc.trill` `48.0.4`)

- **Primary window classes:** `com.ss.android.ugc.aweme.main.MainActivity` (note internal `aweme` class prefix even on `com.ss.android.ugc.trill`), `android.widget.FrameLayout` (overlays), `com.ss.android.ugc.aweme.host.TikTokHostActivity` (Search/secondary host).
- **Usable feed signals (For You / Following):**
  - Bottom tab container `com.ss.android.ugc.trill:id/ose` has `selected = true` (`android.widget.FrameLayout` at depth 4) together with top feed tab (`X.18dq` / `android:id/text1` `selected = true`).
  - Vertical video pager: `androidx.viewpager.widget.ViewPager` with `sourceViewId = com.ss.android.ugc.trill:id/viewpager` (also `player_view_pager`, `vyn` `SeekBar` with `itemCount=10000`, `video_player_progress`, `long_press_layout`, `feed_multi_tag_layout`, `desc`, `tv_like_count`, `tv_play_count`).
  - **Scroll transition signals:** `VIEW_SCROLLED` on `androidx.viewpager.widget.ViewPager` (`id/viewpager` or `null`) reports `fromIndex = null`, `toIndex = null`, `itemCount = null`, `scrollDeltaX = 0`, and `scrollDeltaY` summing to **`~2561 px`** per video swipe (e.g., `2367 + 194`, `2423 + 138`, `2458 + 103`, `2079 + 482`, `2462 + 99`, or single `2561`), with cumulative `scrollY` advancing by `+2561` per video.
- **Usable non-feed exclusions:**
  - **Comments sheet:** `androidx.recyclerview.widget.RecyclerView` (`com.ss.android.ugc.trill:id/ucx`) with populated indices (`0->6/19`, `4->11/20`, `10->16/20`, `24->27/44`) and comment view IDs (`tv_reply_comment_title`, `v5x`, `vpr`, `q16`, `wva`, `eu8`, `eqg`, `sab`, `evs`).
  - **Inbox:** Bottom tab switches to `selected = com.ss.android.ugc.trill:id/osf` with `RecyclerView` (`viewId = null`, `idx = 28->31/44`..`34->37/64`) and `fo_`, `l96`, `kup`, `gl2`, `l93`.
  - **Search:** Window switches to `com.ss.android.ugc.aweme.host.TikTokHostActivity` with `RecyclerView` (`id/qbp`, `idx = 0->6/7`, `0->11/24`) and `p5_`, `p55`, `p5a`, `ylx`, `yml`, `ylz`, `ymn`, `qap`.
  - **Profile:** Bottom tab switches to `selected = com.ss.android.ugc.trill:id/osg` (`klx`) with `GridView` (`com.ss.android.ugc.trill:id/igs`, `idx = 0->8/9`) and `pxl`, `taw`, `bva`, `zjd`, `vgs`, `touchpoint_profile_icon`.
- **Missing / fragile signals (`Confidence::Uncertain` risks):**
  - Most TikTok resource IDs (`ose`, `osf`, `osg`, `ot7`, `ucx`, `qbp`, `vyn`) and custom classes (`X.00Vw`, `X.18dq`) are ProGuard-obfuscated and **will change across app updates** (require versioned detector profiles in Phase 2).
  - Horizontal `HorizontalScrollView` (`dX=356, dY=0`) also fires `VIEW_SCROLLED` at the top feed tab strip and must be excluded from video counts (`dY == 0`).
  - Live-stream cards inside the feed expose `tv_live_nickname`, `tv_live_title`, `tv_live_tips`.

---

## 2. Instagram (`com.instagram.android` `457.0.0.55.73`)

- **Primary window classes:** `com.instagram.mainactivity.InstagramMainActivity`, `android.widget.FrameLayout`.
- **Usable feed signals (Reels):**
  - Semantic bottom tab selection: **`com.instagram.android:id/clips_tab`** has `selected = true`.
  - Semantic vertical pager: **`androidx.viewpager.widget.ViewPager`** with `sourceViewId = com.instagram.android:id/clips_viewer_view_pager`.
  - Supporting semantic IDs: `clips_video_container`, `clips_media_component`, `clips_single_media_component`, `clips_ufi_component`, `clips_author_info_component`, `clips_caption_component`, `clips_item_overlay_component`, `clips_expanded_touch_view`, `clips_pause_and_mute_component`, `scrubber`.
  - **Scroll transition signals:** `VIEW_SCROLLED` on `clips_viewer_view_pager` emits a 2-event burst per Reel swipe where `fromIndex == toIndex` equals the **settled Reel index** (`1->1/4`, `2->2/5`, `3->3/6`, `4->4/7`), `scrollY` stays `0`, and `scrollDeltaY` sums to **`~2386 px`** (`1517+869`, `1649+737`, `1624+762`, `1850+536`, `1547+839`, `1868+518`).
- **Usable non-feed exclusions:**
  - **Regular Home Feed:** `selected = com.instagram.android:id/feed_tab`; scrollable `RecyclerView` (`android:id/list`); feed post IDs (`row_feed_profile_header`, `row_feed_photo_imageview`, `row_feed_view_group_buttons`, `row_feed_button_like`, `row_feed_button_comment`, `row_feed_button_save`, `row_feed_button_share`, `title_logo`, `carousel_viewpager`).
  - **Stories (CRITICAL naming trap):** Stories use **`com.instagram.android:id/reel_viewer_root`**, `reel_viewer_header`, `reel_viewer_comments_button`, `reel_viewer_text_container`, `reel_viewer_title_row_compose`, `message_composer_container`, `toolbar_like_button`. *Note:* Instagram calls Stories `reel_viewer_*` internally and calls short-video **Reels** `clips_*` — Phase 2 must explicitly exclude `reel_viewer_root`.
  - **DMs:** `selected = com.instagram.android:id/direct_tab`, `direct_quick_snap_consumption_preview`, `igds_action_bar_title`.
  - **Search / Explore:** `selected = com.instagram.android:id/search_tab`, `action_bar_search_edit_text`, `explore_action_bar_secondary_button_stub`, `recycler_view`.
  - **Profile:** `selected = com.instagram.android:id/profile_tab`, `profile_header_followers_stacked_familiar`, `profile_tab_layout`, `profile_viewpager`.
  - **Comments sheet:** `RecyclerView` (`android:id/list`) scrolling (`dY=940, idx=1->5/9`, `dY=560, idx=2->6/9`) while `clips_viewer_view_pager` does not advance.
- **Missing / noisy signals (`Confidence::Uncertain` risks):**
  - Background/nested `RecyclerView` (`android:id/list`) emits `VIEW_SCROLLED` (`dY=0`, `idx=0->6/7`, `0->6/24`) while `clips_tab` is selected; count only `clips_viewer_view_pager` transitions.
  - On one swipe during tab transition, `selected` lagged behind by one event (`feed_tab` reported while `clips_viewer_view_pager` emitted `VIEW_SCROLLED`). Prefer `sourceViewId == clips_viewer_view_pager` plus `clips_*` hierarchy presence.
- **`458.0.0.58.163` change (rule `instagram-v2`):** the Reels tree now always contains `direct_quick_snap_consumption_preview`, so it is a DM signal only when `clips_tab` is not selected and the source is not `clips_viewer_view_pager`. Pager signals are unchanged (`fromIndex == toIndex`, about `1400–1650 px` + `700–1000 px` per swipe). Reels opened from Home also show `row_feed_profile_header`.

---

## 3. Facebook (`com.facebook.katana` `589.0.0.103.55`)

- **Primary window classes:** `com.facebook.katana.activity.FbMainTabActivity`, `android.widget.FrameLayout`, `android.widget.ImageView`.
- **Observed signals (Litho / custom view hierarchy):**
  - **Critical limitation:** Facebook's Meta Litho UI strips almost all Android resource IDs. Across 424 captured events, `visibleViewIds` contained **only** `android:id/list` and `android:id/content` (zero `com.facebook.katana:id/*` identifiers).
  - Top navigation tabs expose `android.app.ActionBar$Tab` (`selected = true` at depth 3 or depth 8) with `viewId = null` and no index.
  - **Reels-candidate scroll signature vs. News Feed / lists:**
    - **Vertical Reels-like single-item snaps:** `androidx.recyclerview.widget.RecyclerView` (`sourceViewId = null`) emits 2-event snap+settle bursts where `fromIndex` advances by `+1` and `toIndex` locks to a single active slot (`1->2/4` then `2->2/4`, `2->3/5` then `3->3/5`, `3->4/6` then `4->4/6`, `4->5/7` then `5->5/7`), with `scrollDeltaY` summing to full-card height (`~2425 px` full-screen or `~1254–1444 px` inline/tabbed).
    - **News Feed & list scrolling (Marketplace / Messages / Comments):** `androidx.recyclerview.widget.RecyclerView` (`android:id/list` or `null` under `android:id/content`) emits continuous multi-step momentum scrolls with wide visible index ranges (`3->4/5..5->6/9`, `0->8/25`, `4->12/25`, `9->16/25`, `13->19/25`, `15->22/25`, `19->26/55`) and decaying positive/negative `scrollDeltaY` bursts (`1311, 395, 447, 942, 634, 473, 349, 257, 187, 132, 92, 51`).
- **Missing signals & Phase 2 `Confidence::Uncertain` guidance:**
  - Because Facebook omits semantic view IDs (`com.facebook.katana:id/*`) and unlabelled `ActionBar$Tab` nodes strip text, **Facebook cannot reliably prove Reels vs. News Feed / Marketplace / Messages from static view IDs alone**.
  - Phase 2's Facebook detector should treat strict 1-item full-height `RecyclerView` (`viewId = null`) snap bursts as tentative Reels transitions when supported by `ActionBar$Tab` context, and record `Confidence::Uncertain` whenever structural signals cannot distinguish Reels from News Feed or Marketplace rather than converting all Facebook foreground time into Reels time.
