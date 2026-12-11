# Ongoing "tracker is running" notification

Goal: while the tracker runs, a persistent notification shows that Doomified is tracking short-video scrolling.

## Calls made

- Posted by `DoomscrollAccessibilityService` (process `:tracker`) when it connects; removed on unbind/destroy. Not a foreground service (an accessibility service is already kept alive by the system), so no FOREGROUND_SERVICE permission.
- Channel "Tracking status", IMPORTANCE_LOW: silent, no sound or pop-up. `setOngoing(true)`, `setOnlyAlertOnce(true)`. Note: Android 14+ lets users swipe away ongoing notifications that are not from a foreground service.
- Text from the live Rust snapshot (already produced on the dispatcher thread):
  - tracking off: "Tracking paused"
  - active session: "Tracking <App> · <n> swipes"
  - otherwise: "Watching for TikTok, Instagram and Facebook Reels"
  - Only re-posted when the text changes.
- Tap opens the app (launch intent, FLAG_IMMUTABLE).
- Android 13+: `POST_NOTIFICATIONS` in manifest; `MainActivity` asks once at launch if not granted.
- Small icon: new monochrome vector `res/drawable/ic_stat_doomified.xml`.

## Changes

1. New `android/.../tracking/TrackingNotification.kt`: channel, `update(snapshot)`, `cancel()`, pure `textFor(trackingEnabled, appName, swipes)`.
2. `RustEventDispatcher`: context constructor takes an optional `onSnapshot` listener, combined with the debug sink.
3. `DoomscrollAccessibilityService`: create notification on init, pass listener, cancel in teardown.
4. `AndroidManifest.xml`: POST_NOTIFICATIONS. `MainActivity`: runtime request on API 33+.
5. Kotlin unit test for `textFor`.
6. Docs: `docs/architecture/overview.md` or data-flow note about the notification.

## Checks

Kotlin unit tests, `flutter build apk --debug`, install, check notification on phone (dumpsys / screenshot).
