---
title: Sweep V2 Habit Tracker - Plan
type: feat
date: 2026-12-07
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-plan-bootstrap
execution: code
---

# Sweep V2 Habit Tracker - Plan

**Target project:** `projects/daily-planner-app/` — all paths below are relative to that folder.

---

## Goal Capsule

- **Objective:** Jason opens Sweep each morning to a fixed set of habits he set up once, sweeps each one done as he goes, and can see at a glance — per area and per day — whether he kept his system, without ever typing a day's tasks again.
- **Means:** rebuild the existing SwiftUI/SwiftData app in place as a habit tracker on a clean data model (KTD1), restyled in the Dark Matter design system (KTD6).
- **Authority:** this plan's Product Contract governs behavior; Jason's reflection notes (2026-12-07 conversation) are the origin of every product decision; the Figma design system (`FQroiSjvlwLulLJRODR0lb`) and `projects/dark-matter-design-system/README.md` govern visual tokens.
- **Stop conditions:** stop and ask if the swipe-complete gesture cannot coexist with page swiping in any form (KTD3 fallback included), or if the Ratch web-font conversion produces broken glyphs — do not silently ship system fonts as the final state.
- **Finish line:** Jason installs V2 on his iPhone via ⌘R and sets up his real areas himself; the app ships with no seed data.

---

## Product Contract

### Summary

Sweep V2 drops daily task entry, the dice page, and the routine page, and becomes what months of use turned it into: a habit tracker shaped around Jason's areas of life. Habits (max 3 per area) persist every day; completion is a swipe in either direction; scoring stays binary but now lands per area as well as per day; per-day notes replace daily typing; the whole app is restyled dark in the Dark Matter design system with bundled Ratch and Pakenu fonts. V1 data does not carry over.

### Problem Frame

V1 was built for a planning workflow — type three fresh tasks per area every morning — that no longer exists. Jason's level-1 execution work moved out of Notion into AI tools and Apple Reminders, and over two months Sweep organically became a habit tracker being used against the grain of its own UI: the same "tasks" re-typed daily, a dice page that no longer gets used, and a visual identity that predates the Dark Matter design system. The app should stop asking for input it doesn't need and start presenting the system he actually runs.

### Key Decisions

- **Habits replace daily tasks.** A habit is added once per area (cap 3) and appears every day unchanged (session-settled: user-directed — chosen over keeping daily task entry: after months of use he was re-typing the same three things). Governs R1, R2.
- **Dice roll page is removed entirely** (session-settled: user-directed — chosen over keeping it as an earned bonus: no longer relevant to what the app became). Governs R14.
- **Morning Spin Up routine page type is removed** (session-settled: user-directed — chosen over keeping it as a fixed special page: Jason will rebuild his routine as ordinary habit areas). Governs R15.
- **Clean start, no migration** (session-settled: user-directed — chosen over in-place migration preserving the running 1s/0s totals: simpler build, and he's fine restarting the streak). Governs R16.
- **Swipe in either direction completes a habit** (session-settled: user-directed — chosen over directional semantics like Tinder's accept/reject: he switches hands and wants one action both ways). Governs R8.
- **Dark-locked color scheme** (session-settled: user-directed — chosen over follow-system or light-locked: matches the design system's dark-first rule). Governs R11.
- **Today/Tomorrow toggle survives** for per-day notes — tomorrow is a notes-and-planning view, not a check-off surface (session-settled: user-directed — chosen over dropping the toggle now that content repeats daily: he wants to write tomorrow's note tonight). Governs R4, R9.
- **Habits start empty; no seed data** (session-settled: user-approved — chosen over pre-filling from V1 task menus: setup is a one-time deliberate act). Governs R2, R16.

### Requirements

**Areas and habits**

- R1. The app presents one swipeable page per active area; each area holds at most 3 habits, and an "Add a habit" affordance appears on the area page only while under the cap.
- R2. A habit is created once (named by the user) and appears identically every day; there is no daily task entry anywhere in the app.
- R3. Each area keeps its context block: accent color, BHAG hero text, and season chips, editable in the area's edit screen.
- R4. Each habit holds one free-text note per day, editable for today and tomorrow; a day's note appears under the habit name and does not carry to other days.

**Scoring**

- R5. A day scores 1 when every eligible area is complete, 0 otherwise; a day with no eligible area (every area off or without habits) is untracked and excluded from totals. An area is eligible when it is active, not marked off for that day, and has at least one habit.
- R6. An area scores 1 for a day when all of its habits that day are done, 0 otherwise; each area page shows that area's running 1s/0s totals.
- R7. The header shows the day's running 1s/0s totals plus a visual per-area progress meter (one segment per eligible area, filled when complete); each area page shows per-habit progress pips in place of the old "x of y" text.

**Interaction**

- R8. Swiping a habit row horizontally in either direction completes it (and un-completes it when already done), with drag-follow visual feedback and a haptic; tapping the row's checkbox still works.
- R9. The Tomorrow view shows the same pages with notes editable but no completion controls; checking off is possible only on Today.
- R10. Each area can be marked "Off today" / "Off tomorrow" (rest day); an off area is excluded from that day's area and day scoring per R5.

**Design**

- R11. The app is dark-locked and themed with the DMS dark semantic tokens (midnight background, ivory text, ember accent), while keeping the brutalist hierarchy: hard-offset shadows, rounded corners, hatch texture.
- R12. Ratch (text) and Pakenu Handwriting (notes) ship in the app bundle and are registered at launch; if registration fails the app falls back to system fonts without crashing.
- R13. The app icon is replaced — the die icon is stale once R14 lands.

**Removal and reset**

- R14. The dice page, its models, and its unlock logic are deleted.
- R15. The routine page type and all routine fields are deleted.
- R16. V2 starts with a fresh data store and a fresh bundle identifier; no V1 data, flags, or seeds are read or migrated.

### Success Criteria

- A full morning run — open app, sweep habits done across areas, glance at the meter — involves zero typing.
- The brand fonts visibly render (Ratch headers, handwritten notes); a screenshot of the app reads as a Dark Matter artifact.

### Acceptance Examples

- AE1. **Covers R8.** Given "Core work" is not done, when Jason drags the row left or right past the threshold and releases, then the row fills with the done treatment, a haptic fires, and progress updates. Dragging back past the threshold on a done habit un-completes it.
- AE2. **Covers R5, R10.** Given Golf is marked "Off today" and Dark Matter's 3 habits are all done, when the day rolls over, then the day scores 1, Dark Matter's area score is 1, and Golf gets no area score for that day.
- AE3. **Covers R9, R4.** Given it is tonight, when Jason toggles to Tomorrow and writes "leg day" on "Run or lift", then tomorrow morning the note shows under that habit on Today, and no checkbox was available while writing it.
- AE4. **Covers R5.** Given every area is off (vacation day), when the day rolls over, then the day is untracked: neither the 1s nor the 0s total moves.

### Scope Boundaries

- No sync, widgets, notifications, iPad or watch targets; on-device only, same as V1.
- No AI features, habit statistics, streak mechanics, or calendar/history browsing beyond the running totals.
- No seed areas or habits — the empty state teaches setup.

Considered and not built:

- **Data migration from V1** — rejected by decision (clean start); evidence that would change it: none, the store is already gone from his phone once V2 installs under a new bundle id.
- **An XCTest target for scoring logic** — the project has never had one and adding a target means pbxproj surgery; verification stays simulator-driven (see Verification Contract). Worth revisiting if scoring bugs recur.

#### Deferred to Follow-Up Work

- DMS iconography beyond the app icon (the 90 `Shape/NN` Figma components) — exportable later for empty states or area glyphs.
- Updating `PRD.md`, which still describes V1 and is stale in either case.

---

## Planning Contract

### Key Technical Decisions

- KTD1. **Clean-slate data model with new type names** (`Habit`, `HabitDay`, `AreaDay`; `Area` rebuilt without routine/menu fields; `DayEntry`, `DiceConfig`, `DiceRoll` deleted). No SwiftData migration code at all — the new store never meets the old schema because of KTD2. Instantiates the clean-start Key Decision; governs R16.
- KTD2. **New bundle identifier `com.darkmatter.sweep`** — the V1 id carries accidental trailing dashes and the only reason to keep it was the phone's data store, which the clean start retires. V2 installs as a separate app; Jason deletes old Sweep from his phone manually.
- KTD3. **Swipe-to-complete rides `List` + `.swipeActions` on both edges with `allowsFullSwipe`**, rather than a hand-rolled `DragGesture`. UIKit's swipe-action recognizer is built to arbitrate against horizontal paging, which a custom drag inside the paging `TabView` is not; both edges invoke the same complete/un-complete action per R8. The habit card becomes a plain-style, scroll-disabled `List` styled to match the brutalist card. Fallback if arbitration against the page style proves unreliable in the spike (U3): move area paging off the TabView to header taps/chevrons and keep rows swipeable.
- KTD4. **Fonts register at runtime via CoreText** (`CTFontManagerRegisterFontsForURL` over bundled files in `Sweep/Sweep/Fonts/`) instead of `UIAppFonts` in Info.plist — the target has no Info.plist file (generated), and the synchronized folder group means dropped-in font files ship as resources with zero pbxproj edits. `Typo` keeps its single-swap-point fallback: registration failure → system fonts (R12).
- KTD5. **Ratch converts from woff2 to TTF at build-prep time** (one-time `fonttools`/`woff2` pass on `inbox/ratch-complete-family-webfont-full/` weights: Regular, Medium, Bold, Black), because iOS cannot load woff2 and no desktop Ratch exists on disk; Pakenu OTFs copy as-is from `inbox/Pakenu Font - OTF/`. Converted files are committed into the app's `Fonts/` folder so the build never depends on `inbox/`. PostScript names are read off the converted files at execution time — do not guess them in code.
- KTD6. **Theme.swift is rewritten to the DMS dark tokens** pulled from Figma on 2026-12-07 (values inlined below so execution never needs Figma). Dark-locked via `.preferredColorScheme(.dark)` replacing V1's light lock, plus flipping the pbxproj's `INFOPLIST_KEY_UIUserInterfaceStyle` from Light to Dark in both build configurations — otherwise the generated launch screen and UIKit chrome (alerts, keyboard) stay light and flash white on cold launch. Hard-offset shadows render in pure black; the hatch texture renders in low-opacity ivory. Instantiates the dark-locked Key Decision; governs R11.
- KTD7. **Scoring is materialized at rollover:** `scorePastDays` on launch/foreground walks every calendar day from the day after the last scored `DayScore` (bounded below by first launch / the store's earliest row) through yesterday, and writes `AreaDay.score` and `DayScore` rows, so history survives later habit/area deletion. Do **not** copy V1's enumerate-by-existing-rows walk: a day the app was never opened on has no rows but must still be visited and scored per R5 — a habit with no `HabitDay` row counts as not done, an area with no `AreaDay` row counts as not skipped, so an unopened day with eligible areas scores 0 (never a vacuous 1 over zero rows, never silently skipped). Live "today" state is always computed from `HabitDay` rows, never from score rows.
- KTD8. **Per-area accents come from the DMS primitive ladder** (replacing V1's seven): forest/700 `#1B7B7E`, forest/600 `#21989C`, forest/500 `#27B4B9`, ember/500 `#D1604D`, ember/300 `#D97B6A`, clam/400 `#C9ADA7`, shadow/600 `#807176`. Ember stays the app-wide interactive accent; the brand's "Ember once per composition" instinct maps to: completion states and the add affordance use ember, surfaces stay midnight/forest/shadow.

### DMS token values (resolved from Figma, Dark mode)

| Token | Hex | Use in app |
|---|---|---|
| `bg/primary` | `#171D1A` | app background (replaces Pebble) |
| `bg/secondary` | `#0E4143` | alt surfaces (toggle track, tags) |
| `bg/surface` | `#3A3335` | cards, rows |
| `bg/accent` / `text/accent` | `#D1604D` | ember: done states, add affordance, accents |
| `text/primary` | `#F2E9E4` | ivory: primary text (replaces ink) |
| `text/secondary` | `#C9ADA7` | clam: secondary text (replaces sub) |
| `text/muted` | `#807176` | placeholders, disabled |
| `text/on-accent` | `#171D1A` | text on ember fills |
| `border/default` | `#4B4245` | card borders |
| `border/strong` | `#C9ADA7` | emphasized borders |
| `accent/teal` | `#27B4B9` | sparing highlight |
| `radius` | sm 4 · md 8 · lg 16 · xl 32 | corner radii |

Type mapping (DMS style → app use): Heading (Ratch Black) → page headers and BHAG hero; Title (Ratch Bold) → habit names; Body (Ratch Regular) → prose; Label (Ratch Medium, wide tracking) → uppercase captions like area names; Hand (Pakenu Handwriting) → per-day notes.

### Data model

```mermaid
erDiagram
    Area ||--o{ Habit : "owns (max 3)"
    Area ||--o{ AreaDay : "per day"
    Habit ||--o{ HabitDay : "per day"
    Area {
        UUID id
        string name
        string colorHex
        int sortOrder
        bool isActive
        string bhag
        strings season
    }
    Habit {
        UUID id
        UUID areaID
        string name
        int sortOrder
    }
    HabitDay {
        string dateKey
        UUID habitID
        bool done
        string note
    }
    AreaDay {
        string dateKey
        UUID areaID
        bool skipped
        int score "nil until rolled over"
    }
    DayScore {
        string dateKey
        int value "1, 0, -1 untracked"
    }
```

`ensureDay(dateKey)` creates missing `AreaDay`/`HabitDay` rows for active areas (today always; tomorrow when the toggle is first used). Rollover scoring:

```mermaid
flowchart TB
    A[launch / foreground] --> B{calendar day after last scored, before today?}
    B -->|no| Z[done]
    B -->|yes| C[for each area: eligible = active, not skipped, has habits - missing rows read as not done / not skipped]
    C --> D[each eligible area: AreaDay.score = all its HabitDays done ? 1 : 0 - ineligible areas keep score nil]
    D --> E{any eligible area?}
    E -->|no| F[DayScore = -1 untracked]
    E -->|yes| G[DayScore = all eligible areas scored 1 ? 1 : 0]
    F --> B
    G --> B
```

### Assumptions

- The Ratch webfont license permits app embedding (it ships converted inside a personal, unsigned-for-distribution app); flagged to Jason in scoping, no objection raised.
- "Off today" carries forward from V1 as the rest-day mechanism even though the notes never mentioned it — removing it would make vacation days score 0.

---

## Implementation Units

### U1. Design foundation: tokens, dark lock, bundled fonts

- **Goal:** the app renders dark in DMS colors with Ratch/Pakenu live, before any feature work styles against it.
- **Requirements:** R11, R12.
- **Dependencies:** none.
- **Files:** `Sweep/Sweep/Theme.swift`, `Sweep/Sweep/Fonts/` (new: 4 Ratch TTFs + Pakenu-Handwriting.otf, converted per KTD5), `Sweep/Sweep/SweepApp.swift`, `Sweep/Sweep.xcodeproj/project.pbxproj` (`INFOPLIST_KEY_UIUserInterfaceStyle` Light → Dark only, per KTD6).
- **Approach:**
  1. Convert and commit font files (KTD5); read their real family/PostScript names.
  2. Rewrite `Brand` to the token table and `Brand.accents` to KTD8's ladder; keep the `Color(hex:)` helper and `Hatch` (recolored ivory low-alpha).
  3. Rewrite `Typo` around the type mapping with registration-aware fallback (KTD4); add a `Typo.hand` style for notes.
  4. Register fonts in `SweepApp.init`; swap `.preferredColorScheme(.light)` → `.dark` and flip `INFOPLIST_KEY_UIUserInterfaceStyle` to Dark in the pbxproj (both configurations, per KTD6); page-dot appearance to ivory.
- **Test scenarios:**
  - App launches with midnight background and ivory text on every screen; no white flash.
  - A header renders in Ratch (visually distinct from SF) and a note placeholder in Pakenu Handwriting.
  - Deleting the Fonts folder from the bundle (simulated failure) still launches, on system fonts.
- **Verification:** simulator screenshot shows DMS palette + both brand fonts; registration-failure path logs rather than crashes.

### U2. Clean data model and scoring core

- **Goal:** the V2 schema, scoring, and app plumbing exist; everything dice/routine/menu/task-entry is gone from the model layer.
- **Requirements:** R2, R5, R6, R10, R14, R15, R16.
- **Dependencies:** none (parallel with U1).
- **Files:** `Sweep/Sweep/Models.swift`, `Sweep/Sweep/Planner.swift`, `Sweep/Sweep/SweepApp.swift`, delete `Sweep/Sweep/DicePageView.swift`, `Sweep/Sweep.xcodeproj/project.pbxproj` (bundle id only, per KTD2).
- **Approach:**
  1. Replace the model layer with the ERD above; delete `DayEntry`, `DiceConfig`, `DiceRoll`, `Slot`, routine/menu fields; keep `DateKey` and `String.trimmed`.
  2. Rewrite `Planner`: `ensureDay`, `scorePastDays` per the flowchart (KTD7), `removeDay(for:)` on area deactivation only — never for the Off-today/tomorrow rest-day flag, whose `AreaDay` row must survive to carry `skipped` (R10/AE2); delete all `didSeed*` flags and seed functions (no seeds).
  3. `SweepApp`: new container types; `refresh()` = scorePastDays + ensureDay(today).
  4. Set the new bundle identifier.
- **Execution note:** the cap of 3 is enforced at the UI layer (U3/U5); the model does not hard-fail on a 4th habit.
- **Test scenarios:**
  - Fresh install → empty state, zero totals, no crash on first scoring pass.
  - AE2 and AE4 exactly as specified, exercised by back-dating the device clock or injecting past-day rows in the sim.
  - Area complete with 2 of 3 habits done scores 0 for area and day.
  - Deleting an area after scored days: totals and past `DayScore`/`AreaDay` rows unchanged.
- **Verification:** staged — at U2 completion, the rewritten `Models.swift`/`Planner.swift`/`SweepApp.swift` are done and grep shows no `Dice|routine|spinUp|timedTask|outcomeTask|menu` survivors in those three files; the app target cannot build until U3–U5 land, because the V1 views still reference the deleted types (one module). The full build-and-run check, fresh-install test scenarios, and the whole-folder grep run once U3–U5 are in.

### U3. Area page: habit rows, swipe-complete, notes, add-a-habit

- **Goal:** the daily surface — persistent habit rows that sweep done in either direction, carry a handwritten note, and invite setup below the cap.
- **Requirements:** R1, R2, R3, R4, R8, R9, R10.
- **Dependencies:** U1, U2.
- **Files:** `Sweep/Sweep/AreaPageView.swift`.
- **Approach:**
  1. Spike first: a minimal plain `List` with both-edge `swipeActions` inside the paging `TabView`; confirm row-swipe and page-swipe coexist (KTD3) before styling. If they fight, stop and ask Jason before adopting the KTD3 fallback (per the Goal Capsule stop condition) — the fallback replaces swipe-paging with header taps/chevrons, which conflicts with R1's swipeable pages, so it is his call.
  2. Rebuild the card as that List: one row per habit (Title-style name, Hand-style note line beneath, checkbox trailing), hard-offset card shadow, done rows get hatch + ember treatment carried from V1's visual language.
  3. Swipe either edge (and checkbox tap) toggles `HabitDay.done` with spring + haptic; disabled in planning mode (R9).
  4. Note editing: tapping the note line opens inline text entry, in both Today and Tomorrow views.
  5. "Add a habit" dashed row while under cap; inline name entry; hidden at 3 (R1). The row appears in both Today and Tomorrow views — R9 removes only completion controls — and a habit added in either view exists on every day per R2, so adding to an already-complete area legitimately flips that area and the day meter back to incomplete.
  6. Context block (Label-style area name, Heading-style BHAG hero with V1's placeholder prompts, season chips) and the Off today/tomorrow toggle carry over restyled; per-area 1s/0s totals line (R6) joins the footer, and the card header shows the per-habit progress pips (R7) — one pip per habit, filled when done — replacing V1's "x of y" text.
- **Test scenarios:**
  - AE1 and AE3 exactly as specified.
  - Swiping a row does not change the page; swiping the context block / empty space still pages between areas.
  - Un-completing: full swipe on a done row returns it to open and decrements progress.
  - Add-a-habit: visible with 0 and 2 habits, gone at 3; empty name is rejected silently.
  - A note longer than one line wraps without breaking row swipe.
  - Planning mode: no checkbox, no swipe-complete, note editing works.
  - Progress pips: 0, partial, and all-done states render distinctly and update as habits toggle.
  - Adding a habit to a fully-done area on Today flips the area (and the day meter) back to incomplete; a habit added in the Tomorrow view appears on Today too.
- **Verification:** scripted simulator pass covers every scenario above with screenshots.

### U4. Header, progress meter, and pager

- **Goal:** the day's state is readable at a glance and the pager carries only area pages.
- **Requirements:** R5, R7, R9.
- **Dependencies:** U2 (U3 for full visuals).
- **Files:** `Sweep/Sweep/TodayView.swift`.
- **Approach:**
  1. Drop the dice page, its unlock computation, and the old "x of y done" text.
  2. Add the per-area segmented meter (one hard-bordered segment per eligible area, ember-filled when complete) under the date; keep the 1s/0s totals; keep the Today|Tomorrow pill driving `ensureDay(tomorrow)`.
  3. Empty state (no areas) restyled; copy updated for habits ("Add an area — a part of life you want daily motion on." still fits).
- **Test scenarios:**
  - Meter: 0/2, 1/2, 2/2 eligible areas complete render distinctly; an off area drops its segment that day.
  - Tomorrow view shows tomorrow's date and no meter-fill changes from tapping anything.
  - Last-page swipe stops at the last area — no dice page.
- **Verification:** simulator screenshots of all meter states; page-dot count equals active area count.

### U5. Areas list and edit screen

- **Goal:** area management matches the new model — habits are managed here too, nothing routine/menu-shaped remains.
- **Requirements:** R1, R3, R10, R15.
- **Dependencies:** U2.
- **Files:** `Sweep/Sweep/AreasView.swift`, `Sweep/Sweep/AreaEditView.swift`.
- **Approach:**
  1. AreasView: drop the ROUTINE tag; keep add (auto-accent from KTD8 ladder, auto-open edit) and reorder; the inactive-area tag reads INACTIVE — "Off" is reserved for the rest-day state (R10).
  2. AreaEditView: name, KTD8 swatches, BHAG, season stay; replace the Task-menu section with a Habits section backed by `Habit` entities — a new editor modeled on `EditableLines`' layout, not the `[String]`-bound component itself (its rows are read-only and a delete+re-add "rename" would mint a new UUID, orphaning today's `HabitDay` and failing the rename test below). In-row TextField bound to `habit.name` so renames keep the UUID; onMove writes `sortOrder`; onDelete removes the Habit plus its current-day rows; add row hidden at 3; footer "Three, max. The ones that compound." Active toggle and delete (dialog keeps "Past day scores are kept.") stay.
- **Test scenarios:**
  - Renaming a habit here renames it on the area page; today's done state survives the rename.
  - Deleting a habit removes its rows from today without touching past scores.
  - Habit add field hidden at 3; reorder persists to the area page order.
- **Verification:** edit-screen round-trip in the simulator; above scenarios pass.

### U6. App icon and final polish

- **Goal:** the shelf presence matches V2 — no die, Dark Matter palette.
- **Requirements:** R13.
- **Dependencies:** U1 (tokens/fonts for the icon script).
- **Files:** `Sweep/Sweep/Assets.xcassets/AppIcon.appiconset/AppIcon1024.png` (+ generator script alongside the V1 one).
- **Approach:** regenerate via the same AppKit script pattern as V1's die: midnight ground, hard-offset ivory tile, single ember mark (a check or sweep stroke); keep it one universal 1024.
- **Test scenarios:** `Test expectation: none -- static asset; verified visually.`
- **Verification:** icon renders on the simulator home screen without the old die.

---

## Verification Contract

The project has no test target (long-standing); verification is build + scripted simulator driving, the pattern every prior Sweep iteration used.

| Gate | How |
|---|---|
| Build | `xcodebuild`-based simulator build of scheme `Sweep` succeeds with zero warnings introduced (first green build is expected only once U2–U5 have all landed; U2 alone cannot build — see U2 verification) |
| Behavior | Scripted simulator walkthrough covering every unit's test scenarios and AE1–AE4, with screenshots |
| Fonts | Screenshot diff confirms Ratch/Pakenu rendering; kill-switch scenario (missing fonts) launches clean |
| Reset | Fresh-install launch on an erased simulator shows the empty state with zero totals |
| Device | Jason ⌘Rs to his iPhone (paid team selected in Signing & Capabilities), deletes V1 manually |

## Definition of Done

- All six units land; grep confirms no dice/routine/menu/slot code or assets remain.
- Every AE and per-unit scenario demonstrated in the simulator.
- No abandoned experiments left in the diff (spike code from U3 either becomes the implementation or is deleted).
- V1's PRD is untouched by this work (its refresh is deferred, not forgotten — see Scope Boundaries).
- Jason has the one manual step list: delete old Sweep from the phone, ⌘R, set up areas.
