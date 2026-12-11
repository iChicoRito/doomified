# Approved Plan: Design System Port, Three-Screen Onboarding, and Two-Page Dashboard & Settings

Execute the approved plan in order. Do not skip any component, animation, or verification step.

## Step 0: Save Plan File (Required by `.claude/rules/plan-before-bigger-tasks.md`)
Before making any code change, create `.agents/plan/2026-12-10-design-system-onboarding-multipage.md` containing the approved plan from the previous turn word-for-word.

---

## Step 1: Rust Local Settings Persistence (`user_name` & `onboarding_completed`)
1. `rust/src/database/seed.rs`:
   - Add `pub const KEY_USER_NAME: &str = "user_name";` (default `"Scroller"`) and `pub const KEY_ONBOARDING_COMPLETED: &str = "onboarding_completed";` (default `"false"`).
   - Add `pub user_name: String` and `pub onboarding_completed: bool` to `AppSettings`.
   - Seed both keys idempotently in `seed_defaults` and load them in `load_settings`.
   - Add `pub fn save_user_name(conn: &Connection, name: &str) -> Result<String, DbError>` (trims whitespace; falls back to `"Scroller"` if empty; clamps/validates <= 64 chars).
   - Add `pub fn save_onboarding_completed(conn: &Connection, completed: bool) -> Result<(), DbError>`.
2. `rust/src/database/backup.rs`:
   - Validate `KEY_ONBOARDING_COMPLETED` (`"true" | "false" | "1" | "0"`) and `KEY_USER_NAME` (non-empty trimmed, <= 64 chars) in `validate_backup`.
3. `rust/src/api.rs`:
   - Add `pub user_name: String` and `pub onboarding_completed: bool` to `AppSettingsDto` and wire them in `get_app_settings()`.
   - Add FRB functions `pub fn set_user_name(name: String) -> Result<String, String>` and `pub fn set_onboarding_completed(completed: bool) -> Result<(), String>`.
4. Add Rust unit tests covering `save_user_name` (normal, whitespace trimming, empty -> `"Scroller"`), `save_onboarding_completed`, `load_settings`, and backup validation.
5. Run `cargo test --manifest-path rust/Cargo.toml` and `flutter_rust_bridge_codegen generate`.
6. Update `lib/services/rust_core_service.dart` (`setUserName`, `setOnboardingCompleted`) and `lib/providers/settings_provider.dart` (add `hasLoaded: bool` to `SettingsState`, include `userName: 'Scroller'` and `onboardingCompleted: false` in `SettingsState.initial()`, add `setUserName` and `setOnboardingCompleted` to `SettingsNotifier`, set `hasLoaded: true` when `load()` finishes even on fallback).
7. Update `docs/database/schema.md` to document `user_name` and `onboarding_completed` under `settings`.

---

## Step 2: Port Complete Design System & Animations from `docs/source/doomscroll-design-system/`
Every animation MUST check `DuoMotion.isDisabled(context)` (`MediaQuery.disableAnimationsOf(context)`) and disable/stop cleanly when true.
1. **NEW `lib/design_system/widgets/duo_particles.dart`**:
   - `DuoParticleOverlay` + `DuoParticles.of(context)` controller + `CustomPainter` driven by a `Ticker`.
   - All 6 palettes (`green`, `blue`, `orange`, `red`, `purple`, `yellow`) matching `js/main.js`.
   - All 11 spawners: `burst`, `rise`, `embers`, `shockwave`, `sparkle`, `confetti`, `sparks`, `puffs`, `celSmoke` (multi-lobed sakuga cloud with thick outline + solid fill + white highlight), `flameBurst` (curving embers with glow + hot cream center + sparks), `frostBurst` (icy stars).
2. **MODIFY `lib/design_system/widgets/duo_button.dart`**:
   - Ghost button gets 4px solid `surfaceBorder` bottom lip and translates down 4px on press; disabled button shows flat 4px `surfaceBorder` lip without press translation.
   - Add expanding white circular tap ripple inside clipped button bounds.
   - Add `isCelebration` pulsing glow (`celebratePulse`) + optional `DuoParticleVariant particleVariant` that fires particles from the button's global center on tap.
   - Loading state hides label/icon and centers white spinner; `isSuccess` smoothly morphs to `colors.success` + check icon.
   - Update `DuoIconButton` to match ghost 4px lip and press physics.
3. **MODIFY `lib/design_system/widgets/duo_inputs.dart`**:
   - `DuoTextField`: make `label` optional (`String? label`), add 4px focus glow ring (`info` / `danger` at 0.15 alpha), support `maxLength`, `textInputAction`, `autofocus`.
   - Add `DuoTextArea`: multi-line input with bottom-right live character counter (`len / max`), warning color >= 80%, danger color at 100%.
   - Add `DuoSelect<T>`: squish-on-tap trigger (`scale(0.96)`), 180° rotating chevron (`easeCelebration`), clipped pure-slide menu (`translateY(-100%) -> 0`, `550ms easeCelebration` open / `400ms easeExpressive` close), staggered option entrance (`40ms` per item), popping checkmark (`scale(0) rotate(-90deg) -> scale(1) rotate(0)`).
   - Upgrade `DuoSlider`: `16px` pill track with inset `brandPrimaryDeep` bottom lip, `28px` custom visual blob thumb (`brandPrimary`, `3px` white/snow border, `3px` deep lip + outer ring), continuous `blobMorph` squash-and-stretch + green halo while dragging, `blobSettle` bounce on track tap-to-jump, and floating `slider-value-bubble` above thumb while active.
4. **MODIFY `lib/design_system/widgets/duo_selection.dart`**:
   - `DuoToggle`: `54x32` pill track, `26px` knob widening to `32px` while pressed, `easeExpressive` slide, spawns `celSmoke` particles at knob center on toggle (green `#89E219`/`#58A700` when ON, grey `#E5E5E5`/`#777777` when OFF).
   - `DuoCheckbox`: `24x24` (`6px` radius) with `checkPop` overshoot animation (`scale 0 -> 1.25 -> 1`).
   - `DuoRadio`: `24x24` circle (`3px` `brandPrimary` border when selected) with `radioPop` overshoot (`scale 0 -> 1.2 -> 1`).
5. **MODIFY `lib/design_system/widgets/duo_feedback.dart`**:
   - `DuoAlert`: structural 3D lip (`2px` semantic border + `3px` deep semantic bottom shadow + `radius-md: 16px`), tactile 3px press-down, and slide-right + fade dismiss animation.
   - `DuoProgressBar`: `16px` default height (`sm: 10`, `md: 16`, `lg: 22`), inset bottom lip, smooth width transition, and diagonal white `progressShine` shimmer (respects `DuoMotion.isDisabled`).
   - `DuoProgressRing`: animated arc sweep (`TweenAnimationBuilder` / `1.4s easeStandard`) with size presets (`sm: 56`, `md: 84`, `lg: 120`).
   - `DuoSkeleton`: horizontal gradient shimmer (`snow -> surfaceBorder -> snow`), plus `DuoSkeleton.avatar(size: 48)`.
   - `DuoStateBlock`: geometric flat brand-palette `CustomPainter` illustrations (`empty`, `error`, `loading`).
6. **MODIFY `lib/design_system/widgets/duo_display.dart`**:
   - `DuoCard`: tactile press-down feedback when `onTap != null`, dark-mode `green` tint border at `0.35` alpha.
   - `DuoChip`: `2px` semantic border (`green200`, `blue200`, `yellow200`, `purple200`, `red200`, `0.35` alpha in dark mode) + `sm` size option.
   - `DuoMetricTile`: optional numeric count-up animation and semantic trend pill (`up` / `down` / `flat`).
   - Add `DuoAvatar` (`sm: 32`, `md: 48`, `lg: 64`, `xl: 88`, circle/square, `3px` border + `2px` outer ring, 5 semantic colors) & `DuoAvatarGroup` (`-12px` overlap).
   - Add `DuoAccordion` (bordered items turning `brandPrimary` when open, rotating chevron `easeExpressive`, smooth height expansion).
   - Add `DuoReveal` (staggered `opacity 0->1` + `translateY 24->0` entrance wrapper).
7. **NEW `lib/design_system/widgets/duo_gamification.dart`**:
   - `DuoStreakPill`: states (`active`, `blazing`, `frozen`, `inactive`), sizes (`sm`, `md`, `lg`), 3px 3D bottom lip, optional `tag`, tabular-nums count with `streakCountPop` squash-and-stretch on tap, multi-layer `CustomPainter` animated flame (`outer`, `lick`, `mid`, `core`, `gleam` with incommensurable periods + dual pulsing heat aura + rising embers + ignition shockwave ring). Tapping spawns `flameBurst` (active/blazing), `frostBurst` (frozen), or `celSmoke` + wiggle (inactive).
   - `DuoCounter` and `DuoHearts`.
8. **NEW `lib/design_system/widgets/duo_charts.dart`**:
   - `DuoChartCard` (header, legend, optional replay button).
   - `DuoAnimatedBarChart` (staggered spring `scaleY 0->1` bars for Feed vs. Doomscroll, gridlines, axis labels, replay support via key/controller).
   - `DuoAnimatedDonutChart` (animated radial arc sweep).
   - `DuoHeatmap` (5-level green intensity grid with staggered cell pop-in).
9. **MODIFY `lib/design_system/widgets/duo_navigation.dart`**:
   - `DuoTabs`: true sliding indicator (`AnimatedPositioned` / `AnimatedAlign`, `380ms easeExpressive`).
   - `DuoSegmentedControl<T>`: true sliding elevated indicator pill (`380ms easeExpressive`) behind labels.
   - Add `DuoBottomNavBar`: tactile 2-tab (extensible) bottom bar with `2px` top border, active pill highlight (`brandPrimaryPale`), icon bounce on selection, >= 48dp touch targets.
10. **MODIFY `lib/design_system/widgets/duo_overlays.dart`**:
    - `DuoModal.show`: upgrade to `showGeneralDialog` with blurred backdrop (`BackdropFilter` blur 6), fade overlay (`220ms`), and expressive spring dialog entrance (`translateY(30) scale(0.9) -> 0 scale(1)`).
    - Add `DuoDropdown` with staggered menu item entrance.
11. **MODIFY `lib/design_system/design_system.dart`**: export `duo_particles.dart`, `duo_gamification.dart`, `duo_charts.dart`.

---

## Step 3: Three-Screen Onboarding Flow (`lib/screens/onboarding_screen.dart`)
Create `OnboardingScreen` (`ConsumerStatefulWidget`) with `PageController` (`NeverScrollableScrollPhysics`), top `DuoProgressBar` (1/3 -> 2/3 -> 3/3), and back button on Steps 2 & 3:
- **Screen 1 (Value Proposition & Privacy):**
  - Flat geometric `CustomPainter` illustration.
  - Title: `"Track the scroll. No judgment."`
  - Description: `"Automatically see how much time you actually spend on TikTok, Instagram Reels, and Facebook Reels. We don’t block your apps or set forced limits—we just show you the honest numbers."`
  - Highlight Tag (`DuoChip`): `"100% Private • Works Offline • No Account Needed"`
  - Primary Button (`DuoButton`, `lg`, `expand: true`): `"Let’s Go"` -> animates to Screen 2.
- **Screen 2 (Name Input):**
  - Live `DuoAvatar` preview showing first letter of typed name (or `'S'`).
  - Title: `"First things first—what should we call you?"`
  - Description: `"We’ll use your name for your personal dashboard greetings and fun reality-check stats. Your name stays right here on your phone and is never shared anywhere."`
  - Input (`DuoTextField`): placeholder `"Type your name or nickname"`, `maxLength: 32`.
  - Primary Button (`DuoButton`, `lg`, `expand: true`): `"Continue"` — disabled/grayed out (`onPressed: null`, `DuoButtonVariant.disabled`) until trimmed text is non-empty; saves name in local state and advances to Screen 3.
  - Secondary Link: `"Skip for now"` — sets name to `"Scroller"` and advances to Screen 3.
- **Screen 3 (Permissions Setup):**
  - Title: `"Let’s get $name’s tracker ready."` (dynamically substituting Screen 2 name or `"Scroller"`).
  - Description: `"To count your video swipes automatically in the background, your phone needs you to turn on two settings. We never look at your messages, passwords, or what videos you watch."`
  - Permission Card 1: **App Activity Access** — `"Lets the app know when you open TikTok, Instagram, or Facebook."` — `"Turn On"` button (`nativeBridge.openUsageAccessSettings()`), switches to green `"Enabled"` chip when `permissions.usageAccessGranted` is true.
  - Permission Card 2: **Screen Scroll Detection** — `"Lets the app tell when you are actually watching short videos instead of just texting."` — `"Turn On"` button (`nativeBridge.openAccessibilitySettings()`), switches to green `"Enabled"` chip when `permissions.accessibilityEnabled && permissions.accessibilityConnected` is true.
  - Show compact `DuoAlert(warning)` with `"Open App Info"` button if `permissions.restrictedSettingsHint && !permissions.accessibilityConnected`.
  - Primary Button (`DuoButton`, `lg`, `expand: true`): `"Start Tracking"` — disabled while `!permissions.isReady`; turns bright green (`DuoButtonVariant.primary`, `isCelebration: true`, `particleVariant: DuoParticleVariant.confetti`) once both permissions are granted. On tap: calls `setUserName(name)` and `setOnboardingCompleted(true)` via `settingsProvider`, fires confetti, and transitions to `MainShellScreen`.

---

## Step 4: Two-Page Shell (`MainShellScreen`), Enhanced Dashboard, and Dedicated Settings Screen
1. **NEW `lib/screens/main_shell_screen.dart`**:
   - `IndexedStack` with Tab 0 = `DashboardScreen`, Tab 1 = `SettingsScreen`.
   - `bottomNavigationBar: DuoBottomNavBar(...)` with `"Dashboard"` (`LucideIcons.layoutDashboard`) and `"Settings"` (`LucideIcons.settings`).
2. **MODIFY `lib/main.dart`**:
   - Wrap app home with `DuoParticleOverlay`.
   - Gate on `settingsState`: if `!settingsState.hasLoaded` show branded loading screen (`DuoSpinner`); else if `!settingsState.settings.onboardingCompleted` show `OnboardingScreen`; else show `MainShellScreen`.
3. **MODIFY `lib/screens/dashboard_screen.dart` & `lib/widgets/*`**:
   - Remove the top-right settings sheet trigger from `DashboardHeader`.
   - Wrap dashboard sections in staggered `DuoReveal` widgets.
   - `DashboardHeader`: personalized greeting `"Hey, $userName"` with `DuoAvatar`, `"Doomscroll Tracker"` subtitle, interactive `DuoStreakPill` (computed from `summary.dailySeries`), and refresh `DuoIconButton`.
   - `HeroStatCard` & `QuickStatsGrid`: animated count-ups, upgraded 3D-lip `DuoAlert` and `DuoChip`s.
   - `AppLauncherSection`: tactile `DuoCard`, app share progress bar, 3D `DuoButton` ("Open").
   - `ActivitySection`: sliding-indicator `DuoSegmentedControl`, `DuoAnimatedBarChart` with replay button, shimmer `DuoProgressBar` per-app breakdown.
   - `RealityCheckCard`: personalized `"$userName's Reality Check"` heading + staggered item reveal.
   - `RecentSessionsSection`: upgraded `DuoCard` rows + geometric `DuoStateBlock` empty state.
4. **NEW `lib/screens/settings_screen.dart`** (and remove unused `lib/sheets/settings_sheet.dart`):
   - Full-page scrollable Settings screen with staggered `DuoReveal` card groups:
     1. Profile Card (`DuoAvatar` + `DuoTextField` display name editor + `"Save"` `DuoButton` with success feedback).
     2. Tracking Controls Card (Master Tracking + per-app `DuoToggle` rows with cel-smoke particles).
     3. Doomscroll Thresholds Card (blob-physics `DuoSlider`s for Duration, Video Transitions, Extreme Threshold).
     4. Appearance Card (sliding-indicator `DuoSegmentedControl` for System / Light / Dark).
     5. Permissions & Service Card (Usage Access, Accessibility Service, App Info `DuoListItem`s with live status chips).
     6. Local Backup & Danger Zone Card (Export / Restore buttons + `"Reset All Data"` danger button with spring `DuoModal` confirmation).

---

## Step 5: Tests, Verification & Walkthrough
1. Update `test/features/fakes.dart`: add `userName` (default `'Scroller'`), `onboardingCompleted` (default `true` so existing dashboard/settings tests open `MainShellScreen` directly unless testing onboarding), `setUserName`, `setOnboardingCompleted`.
2. Update `test/widget_test.dart`, `test/features/dashboard_test.dart`, `test/features/settings_and_setup_test.dart` for the 2-tab `MainShellScreen` (`Settings` tab instead of bottom-sheet button), personalized greeting, Profile Name editor, and `MediaQuery(data: MediaQueryData(disableAnimations: true), ...)` where `pumpAndSettle()` is used on screens with ambient animations.
3. Expand `test/design_system/design_system_test.dart` to test all new/upgraded design system components and pump-frame animation tests with `disableAnimations: false`.
4. Create `test/features/onboarding_test.dart` covering all 3 screens, exact copy, disabled/enabled `"Continue"`, `"Skip for now"` -> `"Scroller"`, dynamic Screen 3 title, `"Turn On"` native bridge calls, `"Start Tracking"` disabled -> green enabled state on permission grant, and transition to `MainShellScreen`.
5. Run all verification commands and confirm 0 errors/failures:
   - `cargo test --manifest-path rust/Cargo.toml`
   - `flutter analyze`
   - `flutter test`
   - `flutter build apk --debug`
6. Run `graphify update .` if `graphify-out/graph.json` exists and `graphify` CLI is available.
7. Write a concise `walkthrough.md` artifact summarizing changes, tests, and verification results.

---

## Pitfalls & Re-plan Triggers
- **Pitfall:** Infinite ambient `AnimationController.repeat()` (flame flicker, progress shimmer, celebratePulse) will time out `tester.pumpAndSettle()` unless every controller stops when `DuoMotion.isDisabled(context)` is true. Always check `DuoMotion.isDisabled(context)` in `didChangeDependencies` and `build`.
- **Pitfall:** Startup flash of `OnboardingScreen` before `settingsProvider.load()` completes — prevent via `hasLoaded` flag in `SettingsState`.
- **Re-plan if:** `flutter_rust_bridge_codegen generate` fails due to toolchain/version mismatch, or any existing Rust/Kotlin bridge test breaks due to `AppSettings` changes.