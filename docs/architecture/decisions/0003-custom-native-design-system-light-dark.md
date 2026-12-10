# 0003. Custom native Flutter design system with light and dark themes

- Status: accepted
- Date: 2026-12-10

## Context

`docs/source/doomscroll-design-system.html` defines a Duolingo-inspired visual system (light and dark tokens, Nunito typography, 3D tactile buttons, and rounded cards) alongside a broad component catalog, while `docs/source/doomscroll-documentation.html` forbids awarding streaks or pressuring users to scroll more.

## Decision

Implement a custom native Flutter design system (`lib/design_system/`) supporting both light and dark themes (`DuoTheme.light()` / `DuoTheme.dark()`) from day one, scoped strictly to the ~16 reusable widgets the app uses. Omit unused catalog components (breadcrumbs, textarea, select, avatars) and streak/gem/heart gamification widgets.

## Consequences

- Easier: Consistent native rendering, reduced-motion support (`MediaQuery.disableAnimations`), `>= 48dp` touch targets, and no third-party UI licensing or bloat.
- Harder: Any future screen needing an omitted component must add and test it in `lib/design_system/` when needed.
