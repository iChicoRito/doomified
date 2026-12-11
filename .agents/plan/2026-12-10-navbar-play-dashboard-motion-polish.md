# Plan: 3-Button Modern Bottom Navbar, Play Apps Launcher View, Compact Dashboard with Animated Charts, and Bouncy Motion Polish

## Step 0: Save Plan File
Copy this plan word-for-word to `.agents/plan/2026-12-10-navbar-play-dashboard-motion-polish.md` before making code changes.

---

## Step 1: Modern 3-Button Bottom Navbar (`lib/design_system/widgets/duo_navigation.dart`)
Update `DuoBottomNavItem` and `DuoBottomNavBar`:
- Add `bool isHighlighted = false` (default `false`) to `DuoBottomNavItem` so the center **Play** button stands out with a modern raised 3D brand-green pill (`brandPrimary`, `3px` `brandPrimaryDeep` bottom lip, white play icon) and `"Play"` label below it.
- Switch each nav item layout from horizontal `Row` to a modern vertical `Column` (icon on top, compact label underneath with `11px` ExtraBold Nunito).
- For regular tabs (`Dashboard`, `Settings`), show a sleek top/pill active highlight behind the icon (`brandPrimaryPale` capsule, `width: 56, height: 32`) when selected, with spring icon bounce (`AnimatedScale` `1.0 -> 1.15` using `DuoMotion.easeExpressive`) and crisp color transition.
- For the highlighted center **Play** button, add tactile 3D press-down (`translateY(3)`) + spring bounce feedback on tap and optional green `burst` particle effect (respecting `DuoMotion.isDisabled(context)`).
- Enforce `minHeight: 56` and `>= 48dp` touch targets on all 3 buttons.

---

## Step 2: Rich Play Apps Launcher View (`lib/widgets/play_apps_sheet.dart`) & `MainShellScreen` (`lib/screens/main_shell_screen.dart`)
1. **NEW `lib/widgets/play_apps_sheet.dart` (`PlayAppsSheet`):**
   - Static `PlayAppsSheet.show(BuildContext context)` presenting an expressive, rounded top-sheet (`showModalBottomSheet` with transparent background, `isScrollControlled: true`, blurred backdrop or dimmed barrier) with strong visual hierarchy — NOT plain uniform cards:
     - **Header:** Drag handle, `"Launch & Track"` title + live tracking badge (`Tracking active` / `Setup needed`) + today's feed time summary pill so the user has an instant mindful check before opening an app.
     - **Featured Hero Spotlight (1st installed app, or top-used app today):** Full-width branded hero tile with distinct platform accent color (TikTok: Feather Green/Dark contrast, Instagram Reels: Beetle Purple `#CE82FF`, Facebook Reels: Macaw Blue `#1CB0F6`), large 52x52 rounded icon emblem with 2px border, app name + `"Reels / Short-Video Feed"` subtitle, today's feed duration + estimated videos badge, share `DuoProgressBar`, and a tactile 3D `"Play Now"` `DuoButton` (with `isCelebration: true` when installed, or disabled `"Not Installed"` badge).
     - **2-Column Quick-Launch Grid (remaining 2 apps):** Side-by-side rich visual tiles with colored top accent strip, centered app icon badge, app name, compact stats pill (`12m · 18 vids` or `Not installed`), and full-width compact `"Open"` tactile button.
     - Staggered `DuoReveal` entrance (`0ms`, `60ms`, `120ms`) for header, spotlight, and grid.
     - Tapping an installed app calls `ref.read(dashboardProvider.notifier).launchApp(app.packageName)`, closes the sheet on success, or shows a `DuoToast` error if launch fails.
2. **MODIFY `lib/screens/main_shell_screen.dart`:**
   - Wire `DuoBottomNavBar` with 3 items:
     - Index `0`: `DuoBottomNavItem(label: 'Dashboard', icon: LucideIcons.layoutDashboard)`
     - Index `1`: `DuoBottomNavItem(label: 'Play', icon: LucideIcons.play, isHighlighted: true)` -> tapping index `1` opens `PlayAppsSheet.show(context)` without changing the underlying tab index!
     - Index `2`: `DuoBottomNavItem(label: 'Settings', icon: LucideIcons.settings)` -> switches `IndexedStack` to Settings (`_tabIndex = 1`).
   - Map `currentIndex` cleanly: `_tabIndex == 0 ? 0 : 2`.

---

## Step 3: Compact, High-Hierarchy Dashboard with Animated Charts
1. **MODIFY `lib/screens/dashboard_screen.dart`:**
   - Remove the bulky inline `AppLauncherSection` ("Choose your poison") from the Dashboard body since the center **Play** navbar button now opens the dedicated `PlayAppsSheet`.
   - Tighten vertical rhythm (`DuoSpacing.s3` = 12dp between sections, `DuoSpacing.s4` = 16dp horizontal padding) so more content is visible above the fold.
   - Keep `DashboardHeader`, permission alert banner (when needed), `HeroStatCard`, `QuickStatsGrid`, `ActivitySection`, `RealityCheckCard`, and `RecentSessionsSection` wrapped in crisp staggered `DuoReveal` animations.
2. **MODIFY `lib/widgets/dashboard_header.dart`:**
   - Compact single-block header: `DuoAvatar(sm/md)` + `"Hey, $userName"` + compact inline status chip (`Tracking active` / `Setup needed`) on the subtitle line, with `DuoStreakPill(sm)` and refresh `DuoIconButton(sm)` on the right.
3. **MODIFY `lib/widgets/hero_stat_card.dart`:**
   - Tighter padding (`s4`), prominent animated count-up display for Today's Feed Time, inline doomscroll ratio `DuoProgressBar` (`height: 10`, danger color when > 0), and compact `DuoChip(sm)` pills for Classified Doomscrolling and vs-yesterday delta.
4. **MODIFY `lib/widgets/quick_stats_grid.dart`:**
   - Compact 2x2 grid with `s2`/`s3` spacing and crisp typography hierarchy (`DuoMetricTile` with compact padding option).
5. **MODIFY `lib/widgets/activity_section.dart`:**
   - Include BOTH animated chart components inside the Activity section:
     - Sliding `DuoSegmentedControl` (`Day` / `Week` / `Month`).
     - `DuoChartCard` with `DuoAnimatedBarChart` (Feed vs. Doomscrolling) + replay button.
     - Inside the per-app breakdown below the divider, add a side-by-side **App Share Donut (`DuoAnimatedDonutChart`)** alongside the per-app shimmer `DuoProgressBar` breakdown list so users see both trend bars and proportional donut sweeps animating smoothly!
6. **MODIFY `lib/widgets/recent_sessions_section.dart` & `lib/widgets/reality_check_card.dart`:**
   - Group recent sessions inside a single sleek `DuoCard` separated by hairline dividers (instead of separate padded cards per row) for a much more compact, scannable layout.

---

## Step 4: Bouncy Motion Polish (Slider, Switch & Interactive Controls)
1. **MODIFY `lib/design_system/widgets/duo_selection.dart` (`DuoToggle`):**
   - Add a `SingleTickerProviderStateMixin` bounce `AnimationController` (`420ms`) triggered on every toggle (when `!DuoMotion.isDisabled(context)`):
     - Knob performs a juicy squash-and-stretch overshoot (`scaleX: 1.0 -> 1.28 -> 0.88 -> 1.06 -> 1.0`, `scaleY: 1.0 -> 0.80 -> 1.14 -> 0.96 -> 1.0`) as it snaps across.
     - Track pill performs a subtle spring pop (`scale: 1.0 -> 1.06 -> 0.98 -> 1.0`).
   - Keep existing widening-on-press (`32px`) and `celSmoke` particle burst on toggle.
2. **MODIFY `lib/design_system/widgets/duo_inputs.dart` (`DuoSlider`):**
   - Trigger the bouncy `blobSettle` squash-and-stretch animation on **both** track tap-to-jump AND drag release (`onHorizontalDragEnd` / `onHorizontalDragCancel`) so every interaction finishes with a satisfying jelly bounce!
   - Smoothly animate visual thumb & fill travel (`AnimatedPositioned` / `TweenAnimationBuilder` `120ms easeExpressive` when not actively dragging, instant during active drag for zero lag).
   - Animate the floating value bubble entrance/exit with `AnimatedScale` + `AnimatedOpacity` (`200ms easeExpressive`) instead of abruptly appearing/disappearing.
3. **MODIFY `lib/design_system/widgets/duo_display.dart` (`DuoMetricTile`):**
   - Add optional `EdgeInsetsGeometry padding` (default `EdgeInsets.all(DuoSpacing.s4)`) so `QuickStatsGrid` can use compact `EdgeInsets.all(DuoSpacing.s3)`.

---

## Step 5: Tests, Verification & Walkthrough
1. Update `test/widget_test.dart`: verify all 3 navbar buttons (`Dashboard`, `Play`, `Settings`) and that tapping `Play` opens `PlayAppsSheet` with TikTok, Instagram, and Facebook.
2. Update `test/features/dashboard_test.dart`:
   - Verify compact dashboard sections, animated bar & donut charts, and launching TikTok / disabled Facebook via tapping the center `Play` navbar button -> `PlayAppsSheet`.
3. Update `test/features/settings_and_setup_test.dart` if any label casing changed on `Settings` bottom nav item (`Settings` instead of `SETTINGS`).
4. Expand `test/design_system/design_system_test.dart`: test bouncy `DuoToggle` toggle animation, `DuoSlider` drag+release settle animation, and 3-item `DuoBottomNavBar` with highlighted center button.
5. Run and confirm 0 errors/failures:
   - `flutter analyze`
   - `flutter test`
   - `flutter build apk --debug`
   - `graphify update .`
6. Update `walkthrough.md` artifact summarizing the new changes and verification results.

---

## Pitfalls & Re-plan Triggers
- **Pitfall:** All new bounce `AnimationController`s on `DuoToggle`, `DuoSlider`, and `DuoBottomNavBar` must be one-shot (`forward(from: 0)`) and check `DuoMotion.isDisabled(context)` so `pumpAndSettle()` in tests never stalls.
- **Pitfall:** In `PlayAppsSheet`, `apps` list may have 0, 1, 2, or 3 items — handle gracefully without index out-of-bounds.
- **Re-plan if:** Any test fails twice for an unexpected reason or `flutter build apk --debug` fails.