# Glossary

| Word | Meaning |
|---|---|
| `NormalizedEvent` | Sanitized event created by Kotlin from Android accessibility/usage signals after stripping all text, video, and message content. |
| `Short-form video feed` | Target vertical video surfaces tracked by the app: TikTok For You / Following, Instagram Reels, and Facebook Reels (excluding DMs, comments, search, profiles, Stories, and regular feeds). |
| `Estimated transition` | Deduplicated move from one short video to the next, inferred from scroll timestamps, deltas, and view indices rather than counting every raw accessibility event. |
| `Session` | A continuous period of recognized feed activity tracked using monotonic elapsed time until app switch, non-feed screen, screen off, or service disconnect. |
| `Classification` | Rule-based session label: `Normal` (non-feed), `Casual` (feed below threshold), `Doomscrolling` (`>= 15 min` and `>= 20` estimated transitions), or `Extreme` (`>= 60 min` with doomscroll criteria met). Thresholds are configurable. |
| `Uncertain confidence` | Fallback state (`Confidence::Uncertain`) recorded when required feed or scroll-transition signals are missing on a device/app version instead of guessing counts. |
| `Reality Check` | Local, rule-based humorous comparisons generated from on-device totals (no AI or network calls). |
| `Launch origin` | Optional marker recording whether a tracked app was opened from Doomscroll Tracker's dashboard launcher or directly from the home screen. |
| `Restricted settings` | Android security restriction on sideloaded APKs that requires manual approval in App info before Accessibility Service can be enabled. |
| `DuoTheme / DuoColors` | Custom native Flutter light and dark design system (`lib/design_system/`) inspired by Duolingo's tactile 3D button and rounded card style, without streak/gem/heart pressure mechanics. |
