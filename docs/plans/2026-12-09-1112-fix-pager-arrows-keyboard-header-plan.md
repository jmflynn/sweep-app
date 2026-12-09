---
title: Sweep V2 Navigation and Input Fixes - Plan
type: fix
date: 2026-12-09
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-plan-bootstrap
execution: code
---

# Sweep V2 Navigation and Input Fixes - Plan

**Target project:** `projects/daily-planner-app/` — all paths below are relative to that folder.

## Goal Capsule

- **Objective:** After a few days of real use, Jason can move between area pages, write a habit note, and read the top of the screen without fighting the app — pages change only when he asks, the keyboard always has an obvious way out, and the header carries only the date, the day's progress, and settings.
- **Means:** replace the pager's drag gesture with a fixed bottom navigation bar (arrows, dots, and the relocated Today/Tomorrow toggle) (KTD1, KTD2), and fix the multiline note field's return-key behavior (KTD3).
- **Authority:** this plan's Product Contract governs behavior; the V2 plan (`docs/plans/2026-12-07-1006-feat-sweep-v2-habit-tracker-plan.md`) remains authoritative for everything this plan does not touch.
- **Stop conditions:** stop and ask if stripping the return key from notes conflicts with a real need for multi-line notes, or if removing the page drag breaks the habit rows' swipe-to-complete in any way.
- **Finish line:** all three fixes demonstrated in the simulator; Jason installs via ⌘R on his iPhone.

## Product Contract

### Summary

Page swiping goes away: a fixed bar below the pager holds left/right arrows with the page dots between them, and the Today/Tomorrow toggle moves down from the header into that bar. The habit-note keyboard becomes dismissible — return saves and closes, tapping outside closes. The header slims to date, gear, progress meter, and the 1s/0s totals.

### Problem Frame

V2's custom pager layered a page-level drag over the habit rows' swipe-to-complete drag. The V2 plan's own stop condition flagged this risk, and days of testing confirmed it: page drags fire while working the rows. Separately, the note field is a multiline `TextField`, where SwiftUI treats the return key as a newline insertion — the keyboard's check mark "saves" nothing and never dismisses, leaving no way out. And the header's third row (DAY totals plus the day toggle) has grown crowded.

### Key Decisions

- **Arrow buttons replace swipe paging** (session-settled: user-directed — chosen over keeping or further tuning the gesture split: days of testing showed page drags firing during row interactions). Governs R1, R2.
- **The Today/Tomorrow toggle moves to the bottom bar; the 1s/0s totals stay in the header** (session-settled: user-approved — chosen over placing the toggle under each page's habit card: one fixed bar serves every page and frees the header). Governs R2, R6.
- **Return saves and dismisses; tapping outside also dismisses** (session-settled: user-approved — chosen over a keyboard-toolbar Done button alone: fewer taps, and return already reads as "done"). Governs R4, R5.

### Requirements

**Page navigation**

- R1. A horizontal swipe never changes the page; arrow buttons are the only page navigation.
- R2. A bar fixed below the pager shows a left arrow, the page dots, a right arrow, and the Today/Tomorrow toggle; arrows visibly disable at the first and last page (no wrap-around).
- R3. Pressing an arrow slides to the adjacent page with the existing spring animation, and the habit rows' swipe-to-complete keeps working across the full row.

**Note keyboard**

- R4. Pressing return in a habit note saves the note and dismisses the keyboard; a saved note never contains a newline.
- R5. Tapping outside a focused note dismisses the keyboard, keeping the existing save-on-focus-loss behavior.

**Header**

- R6. The header contains only the date, the gear button, the progress meter, and the DAY 1s/0s totals.

### Scope Boundaries

- No changes to scoring, the data model, planning semantics, the Areas list, or the edit screen.
- Swipe-to-complete on habit rows is untouched (it is the gesture being protected, not changed).
- Notes stay single-paragraph: intentional line breaks are not supported. Considered and not built — nothing in daily use has needed one; revisit if a real multi-line note shows up.
- Tapping a page dot to jump directly to that page: considered and not built — arrows cover 2–6 pages fine; add it only if page count grows.

## Planning Contract

### Key Technical Decisions

- KTD1. **Delete the pager's drag; keep the offset pager.** Remove `pageDragOffset`, `pageDrag(width:)`, and the rubber-band logic from `TodayView`; the `HStack` pager driven by `selection` stays, and arrow taps wrap the `selection` change in the same `withAnimation(.spring(duration: 0.35))` that `pageDrag`'s `onEnded` uses today — that call site is deleted with the gesture, so the animation moves into the arrow handlers. Chosen over reverting to `TabView(.page)`, which the V2 build already rejected for claiming every horizontal drag. The `DragGesture.Value.isHorizontal` extension stays — `HabitRow` still uses it. Update `HabitRow`'s gesture comment: it no longer competes with an ancestor drag.
- KTD2. **The bottom bar is a layout sibling, not an overlay.** `TodayView`'s body becomes header / pager / bottom bar in one `VStack`, and `pageDots` moves out of the pager's `.overlay` into the bar — page content can no longer scroll under the dots. The existing `dayToggle` view moves into the bar unchanged. The bar is always visible so the toggle stays reachable in the empty and inactive states (arrows and dots render only when a pager is showing), and it takes `.ignoresSafeArea(.keyboard)` so the keyboard covers it while a note is focused — paging and day flips wait until the keyboard is dismissed, and the layout above never gets squeezed by a bar riding on top of the keyboard.
- KTD3. **Return-key fix via newline interception.** With `axis: .vertical`, SwiftUI inserts a newline instead of calling `onSubmit` — that is the bug. Watch `noteDraft` for `"\n"`, replace each newline with a single space, commit, and clear focus. Tap-outside: a background tap on the page content clears `noteFocused`; the existing `onChange(of: noteFocused)` commit already saves on focus loss. Chosen over dropping `axis: .vertical` (restores `onSubmit` but clips long notes to one line) and over a keyboard toolbar button (works, but leaves the checkmark key still inserting newlines).

## Implementation Units

### U1. Bottom navigation bar; remove page drag and slim the header

- **Goal:** Arrow-driven paging in a fixed bottom bar that also hosts the dots and the Today/Tomorrow toggle; swiping no longer pages; header loses the toggle.
- **Requirements:** R1, R2, R3, R6.
- **Dependencies:** none.
- **Files:** `Sweep/Sweep/TodayView.swift`.
- **Approach:**
  1. Remove `pageDragOffset`, `pageDrag(width:)`, and the `.gesture`/`.offset(... + pageDragOffset)` drag plumbing per KTD1; keep `selection`-driven offset and animation.
  2. Restructure body per KTD2: `VStack { header / content / bottomBar }`; move `pageDots` into `bottomBar`; delete the pager's `.overlay(alignment: .bottom)`.
  3. `bottomBar`: `dayToggle` on the left, then arrows flanking the dots on the right — chevron buttons styled like the gear (circle, surface fill, stroke), ≥44pt tap targets, disabled + dimmed at the ends.
  4. Header: delete `dayToggle` from the third row; keep DAY totals. The bar always shows, so the toggle stays reachable in the empty and inactive states, where the header carries it today; arrows and dots appear only when a pager is showing, the full-height messages keep the rest of the space, and the bar takes `.ignoresSafeArea(.keyboard)` per KTD2.
- **Patterns to follow:** the gear button in `header` for the arrow button chrome; `Brand`/`Typo` tokens throughout; `dayToggleButton` stays as is.
- **Test scenarios** (simulator, no test target exists):
  - Horizontal swipe on a page body, on a habit row, and on the context block → page never changes; row swipe still completes/uncompletes a habit.
  - Right arrow from page 1 of 3 → slides to page 2, dots update; right arrow on the last page is dimmed and inert; same for left arrow on page 1.
  - Toggle to Tomorrow from the bar → planning view loads, arrows still page, bar still visible; back to Today.
  - Single area (no second page) → both arrows dimmed, bar still shows toggle and one dot.
  - No areas at all, and all areas turned off for the day → bar still shows the Today/Tomorrow toggle (arrows and dots hidden), full-height message intact.
  - Area added/removed while on a late page → existing `selection` clamp still lands on a valid page.
- **Verification:** build succeeds; every scenario above observed in the simulator.

### U2. Note keyboard dismissal

- **Goal:** The note field's return key saves and closes the keyboard; tapping outside closes it too.
- **Requirements:** R4, R5.
- **Dependencies:** none for the code changes; the Today/Tomorrow test scenario uses U1's bar, so run it after U1 lands.
- **Files:** `Sweep/Sweep/AreaPageView.swift`.
- **Approach:**
  1. In `HabitRow.noteLine`, intercept newlines in `noteDraft` per KTD3: strip, commit via the existing `commitNote()`, clear `noteFocused`.
  2. Add a tap-to-dismiss on the area page's non-interactive background that clears note focus; it must not swallow taps on the checkbox, note field, add-habit row, footer controls, or season chips.
  3. Leave `addHabitRow` untouched — single-line, `onSubmit` already works.
- **Patterns to follow:** the existing `onChange(of: noteFocused)` commit path and the `dayKey`-flush comment block — the fix routes through `commitNote()`, not a second save path.
- **Test scenarios** (simulator):
  - Type a note, press return → keyboard dismisses, note shows, relaunch shows it persisted without a newline.
  - Press return on an empty note → keyboard dismisses, no note saved.
  - Paste text containing a newline → saved note has each newline replaced with a space.
  - Focus a note, tap the context block above the card → keyboard dismisses, draft saved.
  - Focus a note, tap the habit's checkbox → checkbox toggles normally.
  - Add-habit field: type a name, press return → habit added exactly as before.
  - Focus a note → the keyboard covers the bottom bar, so no paging or day flip is possible mid-edit; tap outside to dismiss → the bar's controls return, then flip Today/Tomorrow → the note persisted on the day it was typed under.
- **Verification:** build succeeds; every scenario above observed in the simulator.

## Verification Contract

| Check | How |
|---|---|
| Build | Headless simulator build via the Claude Code iOS build tool, destination iPhone 17 Pro (iOS 26.5 — the iOS 27 simulator is not drivable by the current tooling) |
| Behavior | Simulator smoke pass covering every U1/U2 test scenario; screenshots for the bar layout and keyboard dismissal |
| Regression | Swipe-to-complete, scoring meter, Tomorrow planning, and area add/edit each exercised once |
| Device | Jason ⌘Rs to his iPhone as the final acceptance step |

There is no XCTest target in the project; verification is build + in-simulator behavior, matching every prior Sweep iteration.

## Definition of Done

- All six requirements observed working in the simulator, including the regression checks above.
- The removed drag plumbing is fully gone — no dead `pageDragOffset`/`pageDrag` code or stale comments remain.
- `HabitRow`'s gesture comment reflects the new, competition-free reality.
- Jason has the build on his phone.
