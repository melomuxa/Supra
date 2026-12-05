# UX flows

**Status:** partly superseded. M3 screens and rules live in [`m3-screens.md`](m3-screens.md) and win over this file. This file is the flow map: M1/M3 flows are current, M4 flows (map, album, region progression) and M5 flows (ads consent) are future and labelled. Cleaned 2026-12-05; removed flows are in git history.

Owner: ux-ui-designer. Screen IDs (`S01`…) refer to [`screens.md`](screens.md). Placeholder text keys appear as `[ui.something]`; final Georgian comes from `cultural-lead`. `ASSUMPTION` marks something that belongs to another role.

## Fixed by the owner (summary)

- **Georgian only**, no language switch. Title **სუფრა**. Never uppercased.
- **No currency, shop, purchases, account or cloud save.** Tabs (M4): **Map · Album**. Honest-ads rules apply to the two rewarded ads only: say what the ad gives, label it as an ad, close X always visible, no fake timers.
- **Lives = 3 Golden Khinkali.** −1 on every failed round (Q35, no free fails); +1 per 20 min, timer runs while the app is closed; quitting before the first move is free, after it counts as a fail (Q14b); out of Khinkali: rewarded ad +1, max 5 a day (Q36). Back to map is always possible.
- **Boosters:** Chokha Whip (tap a tile) and Mountain Wind (shuffle), no move cost, earned only, 2 slots, no "+".
- **Board** up to 8 × 9. **Win screen** shows score vs target and stars 1–3; stars have no rewards tied to them (Q38).
- **Settings** has an assist switch, default ON (Q41).

| Piece | Milestone | Status |
|---|---|---|
| HUD, win / fail, dev level list | M1 | built |
| Goal chips, boosters, specials | M2 | built |
| Khinkali bar, fail cost, quit rule, out-of-Khinkali ad flow, save/resume, settings, assist | M3 | built (spec: `m3-screens.md`; ads are fakes until M5) |
| Map, region/city flow, album | M4 | future |
| Real ads, art, audio | M5 | future |

## Flow index

| ID | Flow | State |
|---|---|---|
| F01 | First launch and FTUE | M1 tutorial level; welcome and guided levels M4 |
| F02 | Returning launch and resume | M3 current |
| F03 | Core loop: list/map → level start → play → end | M1/M3 current; map is M4 |
| F04 | Level win | M1 current; booster and album rewards M2/M4 |
| F05 | Level fail | M3 current (`m3-screens.md` §2) |
| F06 | Golden Khinkali (lives) | M3 current (`m3-screens.md` §1, §3) |
| F08 | Region progression | M4 future |
| F09 | Album | M4 future |
| F12 | Settings | M3 current (`m3-screens.md` §4) |
| F14 | Pause, interruption, back button | M3 current |
| F15 | Offline and errors | M3 current, trimmed |
| F16 | Consent and privacy (rewarded ads) | M5/M6 future |

Removed and not coming (owner decisions): F07 old booster purchase flow (boosters are earned only, specified in `m3-screens.md` and S07), F10 wardrobe, F11 shop and purchase, F13 account and cloud save (backend parked).

## Global navigation rules

1. Portrait only. One-handed: primary actions in the bottom 40 % of the screen; the top 20 % is read-only status (`ui-kit.md`).
2. Main tabs (M4): **Map · Album**. Until M4 the dev level list stands in for the map, with the Khinkali bar and gear on its top bar. Settings is a gear on that top bar and a button in the pause popup. During play there is no tab bar.
3. Android Back / iOS back-swipe: closes the topmost popup, otherwise goes one level up; on the root it backgrounds the app with no dialog; **during play it opens Pause, never quits**.
4. One popup at a time, except the quit confirm (S27), which may sit on top of the pause popup. Order if several want to appear: system error, reward reveal, region unlock, everything else. Nothing is offered on launch or during play; an ad is offered only after the player reaches a decision point (moves out, Khinkali out).
5. Every popup and sheet has a visible close button (≥ 44 pt, top right) from the first frame, plus Back behaviour as above.
6. Nothing in the core loop needs the network. Features that need it (rewarded ads) are shown disabled with a reason, or skipped where a disabled button would be a dead end (`m3-screens.md` §2).
7. Settings apply immediately; there is no Save button.
8. No timers or urgency except the real Khinkali countdown.

### Navigation overview

```mermaid
flowchart TD
    S01["S01 Splash (სუფრა)"] --> Q{"First launch?"}
    Q -->|"yes"| T1["Tutorial level 1 on S07"]
    T1 --> S10a["S10 Win"]
    S10a --> S04["S04 Map (M4) / dev list (M1-M3)"]
    Q -->|"unfinished attempt"| S07
    Q -->|"no"| S04
    S04 --> S06["S06 Level start popup"]
    S06 -->|"0 Khinkali"| S12["S12 Out of Khinkali: ad +1"]
    S06 --> S07["S07 Gameplay HUD"]
    S07 --> S08["S08 Pause"]
    S08 --> S07
    S07 --> S10["S10 Win"]
    S07 -->|"moves 0"| S11A["S11 state A: +5 moves ad"]
    S11A -->|"rewarded"| S07
    S11A -->|"no thanks or X"| S11B["S11 state B: Khinkali -1, result"]
    S07 -->|"moves 0, no ad available"| S11B
    S10 --> S04
    S11B --> S06
    S11B -->|"Retry at 0"| S12
    S11B --> S04
    S04 --> S13["S13 Settings"]
    S04 --> S14["S14 Album (M4)"]
    S14 --> S15["S15 Album item detail (M4)"]
```

---

## F01 First launch and FTUE — M1 tutorial level; rest M4

Goal: the first match within 30 seconds of the first launch, with no sign-up, no permission prompts and no offers.

1. Native launch image, then Godot splash (S01).
2. No save found: first launch. There is no language step.
3. (M4) Short welcome `ui.welcome`.
4. Tutorial level 1 (S07 in tutorial mode) starts directly, without the map and the level-start popup. A coach-mark overlay (S03) highlights one thing at a time: swap two adjacent tiles, make a 3-match, watch the goal. Tap-tap and drag both work. `ASSUMPTION` (game designer owns the level).
5. Win screen (S10), then the list/map with level 2 current.
6. New mechanics get a one-time coach mark the first time they appear (`hints_seen`). Replay from Settings → How to play is planned, not in M3.
7. Not in the FTUE, by design: account prompt, notification or tracking prompts, any offer.
8. Coach marks have a visible Skip; skipping marks the hints as seen.

## F02 Returning launch and resume — M3

1. Splash (S01); the local save loads.
2. **Unfinished attempt in the save** (moves ≥ 1, not won, not lost): the client replays the saved moves and opens **straight onto the board** with the toast `ui.resume.toast`. No Khinkali is lost by a kill. Killed on the fail screen: board then S11 state A (offer unused) or state B. Full table: `m3-screens.md` §5.
3. Otherwise land on the list/map (M4: scrolled to the current node). No "welcome back" or daily-reward popup.
4. Khinkali that regenerated while away are simply shown in the bar.
5. Corrupt save: recovery screen S25-REC (restore from the backup file, or start over with a confirm that states the loss).

## F03 Core loop — M1/M3 (map M4)

1. List/map: tap a level. Locked levels answer with an icon swap and a toast `[ui.map.locked]`, never silence.
2. 0 Khinkali: S12 opens instead of the start popup.
3. Level start popup (S06): level number, goals (shape icon + number), moves, close X, Play.
4. Play → S07. No Khinkali is spent yet; the charge happens on fail or a costly quit (`m3-screens.md` §2).
5. After the board settles: all goals met → Win (F04); moves 0 with goals unmet → Fail (F05).
6. Close X on S06 or Back returns to the list/map at no cost.

```mermaid
flowchart TD
    A["List / Map"] --> B{"Level state"}
    B -->|"locked"| C["Toast: locked"]
    B -->|"open"| D{"Khinkali at least 1?"}
    D -->|"no"| E["S12 Out of Khinkali"]
    D -->|"yes"| F["S06 Level start popup"]
    F -->|"Close or Back"| A
    F -->|"Play"| G["S07 Gameplay"]
    G --> H{"After board settles"}
    H -->|"goals met"| I["F04 Win"]
    H -->|"moves 0, goals unmet"| J["F05 Fail"]
    H -->|"moves left"| G
    G -->|"Pause or Back"| K["F14 Pause"]
    I --> A
    J --> A
```

## F04 Level win — M1 (stars and score) / M2 / M4

1. Goals complete. The board settles; a "level complete" banner plays up to 1 s, skippable by tap.
2. Win screen (S10): score vs target, stars 1–3 as shapes **and** the text `[ui.stars] n/3` (Q38: kept, no rewards tied to stars).
3. Reward rows (M2 booster, M4 album item) appear one by one; tap skips; with reduce motion all show at once. A new collectible opens the reveal sheet S26 (M4).
4. Buttons: **Next level** (primary, 56 pt) · **Map** (secondary) · **Replay** (tertiary, only when stars < 3).
5. A replayed level pays out only improvements; the screen says so in text (`[ui.win.no_new_rewards]`).
6. Last level of a region: F08 continues from here (M4).

## F05 Level fail — M3

Full spec: `m3-screens.md` §2. Summary: moves reach 0 with goals unmet → S11 **state A** (rewarded +5 moves ad, once per round; skipped to state B when no ad is available). Leaving state A without the ad ends the round and costs 1 Golden Khinkali, shown in **state B**. State B: Retry (at 0 Khinkali opens S12) or Back to map. No paid continue, no coins.

```mermaid
flowchart TD
    A["Moves 0, goals unmet"] --> B{"Ad offer unused and available?"}
    B -->|"yes"| C["S11 state A: watch ad for +5 moves"]
    B -->|"no"| E
    C -->|"ad rewarded"| D["+5 moves, play on"]
    C -->|"no thanks or X"| E["Khinkali minus 1, S11 state B"]
    E -->|"Retry, Khinkali at least 1"| F["S07 new attempt"]
    E -->|"Retry, Khinkali 0"| G["S12 out of Khinkali"]
    E -->|"Back to map or X"| H["List / Map"]
```

## F06 Golden Khinkali — M3

Full spec: `m3-screens.md` §1 and §3. Summary: 3 Golden Khinkali (solid = held, dashed = empty) with a `mm:ss` countdown to the next (+1 per 20 min, computed from timestamps, runs while closed). −1 on every failed round; winning is free. At 0, a rewarded ad gives +1 (max 5 a day) on S12; Back to map is always available. No coins, refill or shop.

```mermaid
flowchart TD
    A["Tap level"] --> B{"Khinkali at least 1?"}
    B -->|"yes"| C["S06 Level start"]
    B -->|"no"| D["S12 Out of Khinkali"]
    D -->|"Watch ad, rewarded"| E["+1 Khinkali, Play now"]
    D -->|"Back to map"| F["List / Map, countdown continues"]
    D -.->|"countdown reaches 0"| E
```

## F08 Region progression — M4 (future)

Launch regions: Kakheti, Kartli, Mtskheta-Mtianeti (11 cities). Other regions: the "coming soon" band only.

1. The Map (S04) is one vertical journey, bottom to top, divided into regions, each with a header band and a gate node at its end.
2. A gate shows what is needed to pass (`ASSUMPTION`: game designer decides) as progress text and a bar, e.g. `[ui.gate.progress] 34/45`.
3. Tap a locked gate → bottom sheet S28: requirement, progress, **Go to level X**, close X.
4. Finishing a region's last level → **Region complete** (S05): recipes x/y, garments y/z, **Continue**.
5. Continue → travel transition (jump with reduce motion), then a region intro card.
6. Regions not built end in a "Coming soon" band, never a dead end.
7. Georgia overview (optional S04b): within Georgia's internationally recognised borders (project rule 8); border decisions go to the owner first.

```mermaid
flowchart TD
    A["S04 Map, last level of region cleared"] --> B["S05 Region complete"]
    B --> C["Continue"]
    C --> D{"Next region built?"}
    D -->|"yes"| E["Travel transition"]
    E --> F["Region intro card"]
    F --> G["S04 Map in new region"]
    D -->|"no"| H["Coming soon band on Map"]
    A2["Tap locked gate"] --> I["S28 sheet: requirement and progress"]
    I -->|"Go to level X"| J["S06 Level start"]
    I -->|"Close"| A
```

## F09 Album — M4 (future)

One page per region (3 launch regions), each with Dishes (3) and Attire (3) cards; no Recipes/Wardrobe sub-tabs.

1. Tab bar → Album (S14), a pager of region pages.
2. Collected: full art and name. Not collected: dashed silhouette + lock icon + text hint (`[ui.collection.locked_hint]`). Never a blank hole.
3. New items carry a "New" label (text plus dot) until opened; the tab shows a numeric badge.
4. Tap a card → item detail (S15): art, name, region, short fact (UNVERIFIED until reviewed), where it was earned. Back returns to the same scroll position.
5. Empty state `ui.album.empty`: all silhouettes, one line, **Play** button to the Map.
6. Detail text scrolls, never truncates, and respects Text size.

```mermaid
flowchart TD
    A["Tab: Album S14"] --> D{"Any collected?"}
    D -->|"no"| E["Silhouettes plus Play button"]
    E --> M["S04 Map"]
    D -->|"yes"| F["Tap card"]
    F --> G{"Collected?"}
    G -->|"yes"| H["S15 Item detail"]
    G -->|"no"| I["Locked hint with Go to level"]
    H -->|"Back"| A
```

## F12 Settings — M3

Full spec: `m3-screens.md` §4. Entry: gear on the list/map top bar, or the Settings button in the pause popup (Back returns to the pause popup). Rows: sound effects, music, haptics, reduce motion, text size (optional), assist switch. No language, account, purchase or notification rows. About / licences (S23) is planned (the OFL texts for the embedded fonts must be reachable before release, M6).

## F14 Pause, interruption, back button — M3

Full spec: `m3-screens.md` §2 (pause captions).

1. Pause button in the HUD opens the pause popup (S08): **Resume** (primary), **Settings**, **Leave level**. **No Retry, no Restart.** Close X = Resume.
2. **Before the first move:** caption `ui.pause.quit_free`; Leave acts at once, no confirm, no Khinkali change.
3. **After the first move:** caption `ui.pause.quit_costs`; Leave opens the S27 confirm (`ui.quit.confirm_title`, buttons `ui.quit_level` and `ui.resume`). Confirming spends 1 Khinkali, returns to the list, toast `ui.fail.khinkali_lost`. Back / X in the confirm means "stay".
4. Android Back or iOS back-swipe during play opens Pause, never quits.
5. Interruptions (call, app switch): on return the pause popup is open; no auto-resume. App killed: F02 resume.

```mermaid
flowchart TD
    A["S07 Gameplay"] -->|"Pause button or Back"| B["S08 Pause popup"]
    A -.->|"App backgrounded"| B
    B -->|"Resume or X"| A
    B -->|"Leave, before first move"| F["List / Map, free"]
    B -->|"Leave, after first move"| E["S27 confirm: costs 1 Khinkali"]
    E -->|"Leave level"| F2["Khinkali -1, List / Map"]
    E -->|"Resume, Back or X"| B
    B -->|"Settings"| G["S13 Settings, Back returns to S08"]
```

## F15 Offline and errors — M3

Principles: the core loop never depends on the network; errors say what happened, what is safe and what to do; no raw codes in front of players.

1. **Offline** costs nothing in M3: Khinkali timer uses the device clock; the only network features are the two rewarded ads. S12: ad button disabled with `ui.offline.short` under it. S11: state A is skipped, no dead-end button.
2. **Toast** (non-blocking, 3 s, above the bottom bar): confirmations and minor failures (`ui.error.save_retry`, `ui.error.generic`). Important information is never toast-only.
3. **Save failure:** no new round starts until a save works, so a fail cannot be dodged (decision L3); the toast says it will retry.
4. **Corrupt save:** recovery screen S25-REC with **Restore from backup** and **Start over** (confirm, states the loss).
5. **Boot failure:** full-screen `ui.error.boot` with **Try again**.
6. Retry policy: manual Try again; background retries never show UI.
7. Force update / maintenance (S25-FU): only if a backend ever exists (parked).

## F16 Consent and privacy — M5/M6 (future)

Concerns rewarded ads only.

1. Not shown before the first win.
2. If ads need consent: a plain pre-prompt with one **Continue**, then the consent choice where **Accept** and **Decline** have equal size, weight and prominence; no pre-ticked boxes. iOS: the system ATT prompt only if tracking is used.
3. Choices stored locally and changeable in Settings (privacy row added at M5/M6).
4. Age handling depends on the target-audience decision (owner); if the game is directed at children, ad rules change substantially.

---

## UX decision log

Entries for removed features (currency, language picker, account, consent-on-launch variants) were dropped; see git history.

| # | Decision | Why |
|---|---|---|
| UX-1 | Portrait only; reference 390×844 pt; Godot stretch `canvas_items`, aspect `expand`; wide screens use a centred ≤ 430 pt column. | One layout to test; tablets stay playable. |
| UX-2 | Thumb-zone rule: tap targets in the bottom 40 %; pause and boosters in the bottom bar; top bar is read-only. | One-handed play. |
| UX-3 | Both drag-swap and tap-tap-swap supported. | Motor accessibility. |
| UX-4 | The Khinkali is spent when a round is lost or a started round is quit, never at level start, so a crash or backgrounding never costs one. | Fairness. |
| UX-6 | Close X on every offer from frame one; no urgency timers except the real Khinkali countdown. | Honest monetisation. |
| UX-9 | No all-caps and no letter-spacing for Georgian. | Mtavruli exists only for all-caps typography; Georgian text is already longer. |
| UX-10 | Tutorial is play-based (level 1 opens directly, coach marks, skippable). | Fastest time to first match. |
| UX-11 | Fail screen reports how close the player was; the Khinkali cost is stated before it happens (two-state popup, L4). | Fairness and trust. |
| UX-12 | Album items are cosmetic only. `ASSUMPTION` for game designer. | Keeps the album a cultural layer. |
| UX-14 | Mid-level state is saved per move so a kill offers resume (M3, built). | Mobile reality; deterministic logic makes it cheap. |

## Open questions

Answered or obsolete ones were removed. Still open:

1. **Target audience and age rating** (owner): affects ad consent and ad rules (F16).
2. **Reading the OS "reduce motion" and font-scale settings from Godot** on iOS and Android needs a native plugin or engine support (game-developer).
3. **Georgian overview map** and region borders: owner sign-off before any map art (project rule 8).
4. **Final copy** for all `[ui.*]` keys, with ka text-length measurements, from cultural-lead; layouts allow +40 % growth until then.
5. Questions specific to M3 screens: `m3-screens.md` §8.
