# PRD — Daily Planner App (working title: "Sweep")

**Version:** 1.3 · **Date:** 2026-08-27 · **Owner:** Jason
**Purpose:** Build-ready spec for a coding agent. Build exactly this. When ambiguous, choose the simpler option.

---

## 1. What we're building

A personal iOS daily planner. Each life area (Golf, Training, Entrepreneurial Platform, …) gets its own swipeable page — like Apple Weather's city pages. Each area page keeps the "why" visible (the area's Big Hairy Audacious Goal and current season's focus) above the "what": exactly **three tasks** each day — a **Spin Up**, a **Timed**, and an **Outcome**. At the end of the day, the whole day automatically scores a **1** (everything done) or a **0** (anything missed). The app keeps a running total of 1s and 0s. That's the entire product.

**Type:** Native iOS app. SwiftUI + SwiftData. All data on-device. No backend, no accounts, no network calls.

## 2. Who it's for

One user: the phone's owner. Not a product for the App Store (yet). The single daily action: fill three slots per area in the morning, check them off through the day.

The insight the app is built on: getting started is the hardest part. The three task types encode that:

| Slot | Rule | Job |
|---|---|---|
| **Spin Up** | Max 15 min | The smallest possible first step. Kills activation energy. |
| **Timed** | Min 25 min | Time-on-task for open-ended work with no clean finish line. |
| **Outcome** | Tightly bound | A finishable task. Schedule it, get it done. |

The app does NOT run timers. The durations are labels/rules the user follows on their own.

The sharper definition of the three types (use this when writing any helper copy): **Spin Up creates an opening. Timed develops an asset or relationship. Outcome ships something or closes a loop.** Outcomes should describe things the user controls — "send the proposal," not "win a client."

## 3. Core rules (data model drives everything)

1. **Areas** are user-defined: name, accent color, sort order, active/inactive — plus a goal hierarchy:
   - **BHAG** — one line (e.g., "Independent product and AI consultancy").
   - **12–18 month goals** — up to ~4 short lines (e.g., "Launch consultancy", "Establish consistent client pipeline").
   - **Current season** — up to ~4 short lines naming this quarter's focus (e.g., "Define offer", "Create proof", "Establish publishing cadence").
   All are plain editable strings. No dates, no progress tracking, no completion state on goals — they are context, not tasks.
2. **Each day × each active area** has exactly 3 slots (Spin Up, Timed, Outcome). Slots start blank; the user types tasks fresh each day. No rollover of yesterday's tasks, ever.
3. **Activity Menu:** each area has three editable, flat idea lists — **Spin Up ideas**, **Timed ideas**, **Outcome ideas** — of activities aligned with the current season. Every empty slot has a dice button that fills the slot with a *random* entry from that area's matching list (Spin Up dice pulls only Spin Up ideas). User can re-roll or edit the result. Google "I'm Feeling Lucky" energy.
   - **Seed data:** bundle `seed-activity-menus.json` (in this folder) with the app. On first launch, create each area it defines — currently **Golf** (46 / 78 / 62 items) and **Entrepreneurship** (77 / 89 / 97 items). The Entrepreneurship lists are flattened from the categorized source doc `activity-menu-entrepreneurship.md` — the app stores flat lists, no categories. Lists remain fully editable in-app afterward; the seed is a starting point, not a sync source.
4. **Skip:** an area can be marked **"Off today"** — it's excluded from that day's score (e.g., Golf on a travel day). Skipped area pages gray out for the day.
5. **Scoring — whole day, automatic, binary:**
   - At local midnight, the day locks and scores.
   - **1** = every non-skipped area had all 3 slots filled AND all checked complete.
   - **0** = any slot in any non-skipped area was blank or unchecked.
   - **Untracked** = no tasks entered in any area all day → the day is not counted at all (no 0). Vacations don't poison the totals.
6. **Display:** running totals only — lifetime count of 1s and count of 0s. No streaks, no calendar grid, no charts.

## 4. Screens (3 total)

### 4.1 Today (main screen)
- Horizontal paging, one page per active area, page-dot indicator at bottom — exactly the Apple Weather interaction.
- **Persistent header** (all pages): today's date; live progress ("4 of 9 done"); lifetime totals rendered as `1s: 23 · 0s: 7`; gear icon → Areas screen.
- **Each area page, top to bottom** — layout mirrors the reference screens in `ui-reference.png` (a fintech dashboard; steal its layout language, not its features — mapping: Total Balance = BHAG, Categories = season goals, Transactions = daily tasks):
  1. Area name — small uppercase label (the "Total balance" label treatment), in the area accent color.
  2. **BHAG** — the hero. One line in very large display type directly under the label — the biggest element on the page, where the reference shows the dollar balance. Static text; tapping it opens the area edit screen (§4.3).
  3. **Current season** — horizontal row of bordered cards (the "Categories" treatment): one card per season line, each with a small accent-colored status dot. Scrolls horizontally if needed. (The 12–18 month goals do NOT appear here — they live in the area's edit screen; see §4.3.)
  4. **Today's three** — one large rounded card (the "Transactions" list treatment) with three rows: Spin Up, Timed, Outcome. Each row: slot name + rule as a caption ("Spin Up · 15 min max"), the task text as the row title, and on the trailing edge — where the reference shows amounts — a circular checkbox.
     - Empty row: the slot's prompt string (§5) + dice button on the trailing edge for a Lucky pick from the matching list.
     - Filled row: task text + checkbox. Tap check = subtle haptic + fill animation. Long-press to edit or clear.
  5. Page footer: "Off today" toggle for the area; small link "Activity menu" → 4.2.
- The BHAG is big but ambient; the Today's-three card is the interactive center of gravity.

### 4.2 Activity Menu (per area)
- One screen, three sections: **Spin Up**, **Timed**, **Outcome**. Each section: add field, swipe-to-delete rows.
- Caption under title: **"Lucky picks from here. Keep it aligned with this season."**
- Flat strings only. No tags, no categories beyond the three sections, no metadata.

### 4.3 Areas (manage)
- List: add / rename / reorder (drag) / delete areas; pick accent color from the brand accent set (§6); active toggle.
- Area edit screen: name, color, **BHAG** (single text field), **12–18 month goals** (editable list, ~4 max), **Current season** (editable list, ~4 max). Editing season lines simply replaces them — no history of past seasons kept.
- Deleting an area keeps historical day scores unchanged.

No other screens. No settings beyond this. No onboarding tour — first launch drops into Today with an empty state.

## 5. Content — use these strings verbatim

- Empty Spin Up slot: **"What's the first step? 15 minutes, max."**
- Empty Timed slot: **"What gets at least 25 focused minutes?"**
- Empty Outcome slot: **"What will you finish today?"**
- Dice button accessibility label: **"Pick one for me"**
- Empty Activity Menu section: **"Add [Spin Up/Timed/Outcome] activities that serve this season."**
- Empty BHAG field placeholder: **"The big one. Where is this area headed?"**
- Empty season field placeholder: **"What does this quarter serve?"**
- First launch: the seeded areas (Golf, Entrepreneurship) appear (see §3.3); their BHAG/season fields start empty with their placeholder strings. If the user ever deletes all areas, show: **"Add an area — a part of life you want daily motion on."** with a single Add Area button.
- New day (slots reset): header shows date; slots show their empty-state prompts. No modal, no fanfare.
- Day scored 1 (shown passively in totals only — no celebration screen, no confetti).

## 6. Style direction

**Aesthetic: editorial neo-brutalism.** Reference screens: `ui-reference.png` in this folder (a fintech dashboard — copy its layout language and finish, not its features). Interaction structure still borrows Apple Weather (paging) and Halo (restraint).

- Warm off-white ground, near-black ink, chunky rounded cards, flat fills. No gradients, no glass, no blurs, no shadows beyond a hairline border or hard offset.
- Oversized display type for the BHAG (the "balance" role); tight editorial hierarchy underneath — small uppercase labels, quiet captions.
- Diagonal hatch-pattern fill is the signature texture (the reference uses it in charts). Use sparingly: e.g., completed rows and the grayed "Off today" page state.
- Season cards = bordered chips with small colored status dots, like the reference's Categories.
- Motion: only the checkbox fill animation and page swipes. No badges, streaks, confetti, or gamification of any kind.

**Color — from the Brand Book ("Brand Book & Assets" in Notion is the source of truth):**

| Role | Value |
|---|---|
| Background | Pebble `#EFEFEF` (warm alt: Clam Shell light `#EFE6E5`) |
| Ink / primary text | Midnight `#161B19` |
| Secondary text | `#686C6B` |
| Card surface | White or `#EFE6E5` on the Pebble ground |
| Area accent set | Forest `#0F393A` / `#3B7376` / `#6BA6A9` · Ember Red `#CB5543` / `#D77D6E` · Clam Shell `#C9ADA7` · Dark Shadow `#51484B` |

Full brand ramps if needed — Forest `0F393A · 3B7376 · 6BA6A9 · 9DD0D2 · CEEDEE`; Ember Red `CB5543 · CE6250 · D37060 · D77D6E · DB8A7D`; Clam Shell `C9ADA7 · CCB2AC · D6C1BD · E4D9D5 · EFE6E5`; Dark Shadow `332D2F · 413A3D · 51484B · 63575A · 75656B`; Midnight & Pebble `161B19 · 3D413F · 686C6B · 999A99 · CBCCCB · EFEFEF`. Do not invent colors outside these ramps.

Dark mode: ship light-only in v1 (lock the appearance). A designed dark theme is out of scope.

**Typography:** brand fonts are Agenda (headings) + Inter (body). Agenda is a licensed local font — if its files aren't supplied, use **Archivo** (the established stand-in) for headings and display numerals and **Inter** for body/labels. Bundle the font files in the app; don't silently fall back to SF. (Confirmed for v1: Archivo + Inter. A later version may swap headings to Ratch — structure type styles so the heading face is swappable in one place.)

## 7. Tech constraints

- SwiftUI, iOS 17+, SwiftData for persistence. Zero third-party dependencies. Zero network permissions.
- Day boundary = local midnight (device timezone). If the app wasn't opened at midnight, score past days lazily on next launch using the rules in §3.5.
- Data survives relaunch and works in airplane mode. Target: runs on a physical iPhone from Xcode.

## 8. Out of scope — do NOT build in v1

No accounts, sync, iCloud, or backend. No notifications or reminders. No timers. No calendar integration. No streaks, calendar heat-maps, charts, or analytics. No task rollover. No notes, subtasks, tags, priorities, or projects. No widgets, Watch app, or Live Activities. No sharing/export. No themes. No AI features.

Goal-hierarchy guardrails: goals and seasons are **plain text context, not objects** — no support systems, no progress bars, no goal check-offs, no linking tasks to goals, no season history, no separate goals screens or browsable tree. If a feature isn't in §4, it doesn't exist.

## 9. Suggested build order

1. SwiftData models: Area (incl. bhag, goals[], season[], three idea lists), DayEntry (per area per date: 3 task strings + 3 done flags + skipped flag), DayScore.
2. Today screen: paging, header, context block, slots, check-off, live progress.
3. Activity Menu + Lucky pick per slot type + seed import from `seed-activity-menus.json` on first launch.
4. Areas management + area edit (hierarchy fields).
5. Midnight/lazy scoring + totals.
6. Polish: haptics, animation, hatch textures, empty states.

## 10. Definition of done

- Create areas with colors, BHAG, 12–18 month goals, and season lines; swipe between them Weather-style with BHAG + season visible on each page.
- Type three fresh tasks per area; each slot's dice fills it from that area's matching idea list.
- Check off tasks; header progress updates live; "Off today" excludes an area.
- Past days score 1/0 automatically per §3.5, including days the app wasn't opened; untracked days don't count.
- Lifetime `1s / 0s` totals are correct and persist across relaunches, fully offline.
