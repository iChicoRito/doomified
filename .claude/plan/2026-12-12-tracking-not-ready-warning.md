# Warn before launching when tracking is not ready

Goal: when the user starts a tracked app from Play ("Play Now" / "Open") but tracking cannot record, show a warning modal so they know.

"Not ready" = any of:
- Usage Access not granted
- Accessibility service not on / not connected
- Master Tracking off in Settings
- That app's tracking off in Settings (matched by display name, since TikTok may be the regional package)

## Changes

1. New `lib/modals/tracking_warning_modal.dart`: `trackingIssues(...)` (pure, returns the list of problems) and `TrackingWarningModal.show(...)` using `DuoModal` with a `DuoAlert` + bullet list. Actions:
   - Permissions missing: "Finish Setup" -> opens `SetupModal`.
   - Only settings off: "Turn On Tracking" -> turns master + that app on, then opens the app.
   - Always: "Open Anyway" -> opens the app untracked.
   - Dismiss / close: nothing happens.
2. `lib/screens/play_screen.dart` `_launchApp`: check issues first, show the modal, act on the choice.
3. Tests: `trackingIssues` cases; widget test that Play shows the modal when permissions are missing and "Open Anyway" still launches.

## Checks

`flutter analyze`, `flutter test`, debug build on phone.
