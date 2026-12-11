# Onboarding page 1: real animated mascot, remove privacy chip

Goal: page 1 of onboarding plays the real CSS "welcome" animation of the mascot (wave, bounce, blink, checklist, swooshes, shadow) instead of a static pose that only floats. Remove the "100% Private • Works Offline • No Account Needed" chip.

Decision (user): use a WebView, because flutter_svg cannot run CSS animations.

## Changes

1. `pubspec.yaml`: add `webview_flutter`.
2. `lib/widgets/doomified_mascot.dart`: add `DoomifiedAnimatedMascot`.
   - Load the existing asset `assets/mascots/animated-doomified-mascot.svg` (same bytes as `doomscroll-tracker-mascot/svg/doomscroll-tracker-mascot-animated-8s-v2.svg`).
   - Remove title, pose labels and the white page rect (same as the static widget).
   - Crop the viewBox to the welcome pose; hide the other 15 poses with CSS so they do not animate off screen.
   - Show it in a transparent local WebView (`loadHtmlString`, JavaScript off). No network, no INTERNET permission.
   - Fall back to the static `DoomifiedMascot` when animations are turned off (reduce motion) or no WebView platform exists (widget tests).
3. `lib/screens/onboarding_screen.dart`: page 1 uses `DoomifiedAnimatedMascot`; remove the `DuoChip`.
4. `test/features/onboarding_test.dart`: update for the removed chip and new widget.

## Checks

- `flutter analyze`, `flutter test`.
- Build debug APK, install on phone, look at page 1 (screenshot).
- Confirm merged manifest still has no INTERNET permission.
