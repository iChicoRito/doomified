# Daily streak page

Goal: a full-screen page that celebrates the streak once per day, the first time the app sees a streak that day, with a different message each day.

User opted out of design questions ("build it so we can test it"). Calls made:

- Streak = existing count (days in a row with short-video time, from `dailySeries`). Not changed.
- Tone: honest and light. Messages frame it as days of honest numbers, never cheer the scrolling.
- Trigger: once per local day, when the dashboard summary loads with streak >= 1 and the page was not shown today. Also opens when the user taps the streak pill on Play (for testing and for looking again).
- "Shown today" is stored in the Rust `settings` table under `streak_celebrated_day` (`YYYY-MM-DD`). Backup import already accepts unknown keys.

## Changes

1. Rust `rust/src/database/seed.rs`: `KEY_STREAK_CELEBRATED_DAY`, `load_streak_celebrated_day`, `save_streak_celebrated_day` (+ test).
2. Rust `rust/src/api.rs`: `get_streak_celebrated_day()`, `set_streak_celebrated_day(day)` (validates `YYYY-MM-DD`). Regenerate FRB bindings.
3. Dart `lib/services/rust_core_service.dart` + `test/features/fakes.dart`: the two calls.
4. `lib/widgets/formatters.dart`: shared `computeStreakDays(summary)`; dashboard and Play use it instead of their copies.
5. `lib/widgets/doomified_mascot.dart`: `DoomifiedPose.streak` (pose-10) crop.
6. New `lib/screens/streak_screen.dart`: animated mascot, big streak number, title, message picked per day from a list (milestones at 1, 7, 14, 30), today's watched time and swipes, "Got it" button. `streakMessage(streak, day)` pure function.
7. `lib/screens/main_shell_screen.dart`: listen to dashboard summary, open the page once per day.
8. `lib/screens/play_screen.dart`: tapping the streak pill opens the page.
9. Tests: message picker (stable per day, milestone, varies across days) and a widget test that the shell opens the page once.
10. Docs: `docs/database/schema.md` settings key; `docs/api/README.md` + `openapi.yaml` if they list FRB calls.

## Checks

`cargo test`, `flutter analyze`, `flutter test`, debug build on phone, screenshot of the page.
