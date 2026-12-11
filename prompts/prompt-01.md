# Objective: Flutter Design System Implementation, Onboarding Flow, and Multi-Page UI/UX Enhancement

## Goal

Implement the complete visual design, layout, and animations from the existing `docs/source/doomscroll-design-system` reference into the Flutter application, add a three-screen onboarding flow, and expand the app into a two-page structure (Dashboard and Settings) with enhanced UI/UX and animations.

## Success Criteria

* Every design element, layout, and animation from `docs/source/doomscroll-design-system` is faithfully replicated in the Flutter component library.
* A three-screen onboarding flow is implemented with exact copy, conditional button states, dynamic name substitution, and fallback defaults.
* The application features a two-item bottom navigation bar separating the Dashboard and Settings pages, both upgraded with engaging UI/UX and animations.

## Constraints

* All design, layout, and animation details from `docs/source/doomscroll-design-system` must be included without omission.

## Context

* **Reference Source:** `docs/source/doomscroll-design-system` contains the target component library and animation specifications that the current Flutter implementation fails to match visually and behaviorally.
* **Current App Structure:** The Flutter app currently consists of a single page.

## Tasks

### Phase 1: Design System and Animation Port

* Audit `docs/source/doomscroll-design-system` and port every UI component, layout rule, and animation into the Flutter library so the actual look and motion match the source.

### Phase 2: Three-Screen Onboarding Flow

* **Screen 1 (Value Proposition & Privacy):**
* **Title:** "Track the scroll. No judgment."
* **Description:** "Automatically see how much time you actually spend on TikTok, Instagram Reels, and Facebook Reels. We don’t block your apps or set forced limits—we just show you the honest numbers."
* **Highlight Tag:** "100% Private • Works Offline • No Account Needed"
* **Primary Button:** "Let’s Go"


* **Screen 2 (Name Input):**
* **Title:** "First things first—what should we call you?"
* **Description:** "We’ll use your name for your personal dashboard greetings and fun reality-check stats. Your name stays right here on your phone and is never shared anywhere."
* **Text Input Placeholder:** "Type your name or nickname"
* **Primary Button:** "Continue" (disabled/grayed out until text is entered)
* **Secondary Link:** "Skip for now" (sets the user's name to "Scroller")


* **Screen 3 (Permissions Setup):**
* **Title:** "Let’s get [Name]’s tracker ready." (dynamically displays the name entered or defaulted in Screen 2)
* **Description:** "To count your video swipes automatically in the background, your phone needs you to turn on two settings. We never look at your messages, passwords, or what videos you watch."
* **Permission Cards (each with a "Turn On" button):**
* **App Activity Access:** "Lets the app know when you open TikTok, Instagram, or Facebook."
* **Screen Scroll Detection:** "Lets the app tell when you are actually watching short videos instead of just texting."


* **Primary Button:** "Start Tracking" (turns bright green once both permission boxes are checked/enabled)



### Phase 3: Navigation and Page Enhancements

* Split the current single-page layout into two distinct pages—**Dashboard** and **Settings**—connected via a two-tab bottom navigation bar.
* Redesign and enhance the UI/UX, layouts, and animations across both the Dashboard and Settings pages to increase engagement.

## Open Questions

* When should the onboarding flow appear (e.g., first launch only, or until both permissions are granted)?
* What specific visual and functional enhancements are expected on the Dashboard and Settings pages beyond applying the design system and animations?
* Should the "Turn On" buttons on Screen 3 launch the corresponding Android system settings screens directly and verify permission states upon return?