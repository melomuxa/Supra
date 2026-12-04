# UX flows — v1 (M1 update to the owner's decisions)

## Changelog v0 → v1 (2026-12-03)

A delta, not a rewrite. Where a flow below still says otherwise, the **"v1 override"** note under its heading wins. Milestone tags **M1–M4** replace the old P1–P4 tags (M1 core gameplay, M2 specials/boosters/obstacles, M3 Golden Khinkali lives + saving, M4 map + launch levels + album, M5 art/audio/ads).

- **Georgian only.** Language screen (S02) and the language setting are removed. All prototype text is the `ka` column of `client/data/i18n/strings.csv`; keys not yet in the table show as dotted `[key]` and are listed in `screens.md` ("Keys requested"). Georgian is never uppercased; no all-caps styles anywhere.
- **Title სუფრა** (`title`). Splash shows it.
- **No currency, no shop, no purchases.** Removed: coins, shop tab, buy sheets, purchase confirm/pending/failed, restore purchases, paid continue, pre-level booster purchase, wardrobe/dress-up (Q4 obsolete), account and cloud save (backend parked). Tabs are now **Map · Album**.
- **Lives = 3 Golden Khinkali** in the Map top bar (M3). −1 only on a fail. Quitting is free before the first move; after it, it counts as a fail. +1 per 20 min (runs while closed). At 0, a rewarded ad gives +1 (S12).
- **Boosters** are **Chokha Whip** (tap a tile to remove it) and **Mountain Wind** (shuffle), both cost no move; the bar has 2 slots, earned only (city completion, boss wins, one free at each tutorial). No "+" on empty slots; an empty slot is disabled (M2).
- **+5 moves rewarded ad**, once per round, offered when moves run out (new S29, M5 ads; the prototype fakes the ad).
- **Board up to 8 columns × 9 rows** (was 7 × 8). At 360 pt wide a tile is about 41 pt, under the 44 pt target; see S07.
- **Album**: one page per region (3 dishes + 3 attire, locked silhouettes) replaces Collection + Wardrobe (M4).
- 4-in-a-row special is **ისარი** (`special.line`); the Kartli tile stays ხანჯალი.
- **Score and target** replace stars as the level result (M1). Stars are removed from HUD, win and map nodes.

| Piece | Milestone |
|---|---|
| HUD with level, score/target, moves, pause; win / fail with retry; dev level list | **M1** |
| Goal chips, boosters, tile-symbol toggle, specials | M2 |
| Golden Khinkali bar, fail cost, quit rule, out-of-lives ad, save/resume | M3 |
| Map, region/city flow, album, +5 moves and +1 Khinkali ads (real) | M4 / M5 |

Owner: ux-ui-designer. Status: draft for Team Lead review. Placeholder text keys appear as `[ui.something]`; final copy comes from `cultural-lead` (docs/content/). Screen IDs (`S01`…) refer to `docs/ux/screens.md`. The clickable prototype is `docs/ux/prototype/index.html`.

## 0. How to read this document

- Each flow has numbered steps, then a Mermaid flowchart of the same flow (render with any Mermaid viewer or GitHub).
- Phase tag per flow: **P1** = in the P1 prototype (core loop only: map → level → win/fail → map, plus settings), **P2** = vertical slice, **P3** = production, **P4** = soft launch. A flow can have a P1 slice and a later remainder; the table below says which parts.
- `ASSUMPTION` marks something that belongs to another role (game designer, backend). I decided it so work can continue; the owner of that area may overrule it.

### Flow index and phase map

| ID | Flow | M1 | Later |
|---|---|---|---|
| F01 | First launch and FTUE | splash → tutorial level 1 (no language step) → dev list | M2/M4: guided levels 1-3, free booster, map |
| F02 | Returning launch | splash → dev level list | M3 resume + saved progress; M4 map |
| F03 | Core loop: map → level start → play → end | dev list → start → play → end → dev list | M4 map |
| F04 | Level win and rewards | score + retry/next | M2 booster earned; M4 album reveal |
| F05 | Level fail, retry | retry / back; points short | M3 Khinkali cost; M5 +5 moves ad (S29) |
| F06 | Lives (Golden Khinkali) | No | M3 (+ ad M5) |
| F07 | Boosters | No | M2 |
| F08 | Region progression | No | M4 |
| F09 | Album | No | M4 |
| F10 | Wardrobe / dress-up | **Removed** (Q4 obsolete) | — |
| F11 | Shop and purchase | **Removed** (Q20, Q23) | — |
| F12 | Settings | sound, music, haptics, reduce motion, text size, version | — |
| F13 | Account linking and cloud save | **Parked** (no backend) | — |
| F14 | Pause, interruption, back button | Yes (quit-free / quit-costs rule from M3) | — |
| F15 | Offline and errors | save-corruption recovery, generic error | M3/M5 ad unavailable offline |
| F16 | Consent and privacy | No | M5/M6 (ads consent) |

### Global navigation rules (apply to every flow)

1. Portrait only. One-handed: primary actions sit in the bottom 40 % of the screen; the top 20 % is read-only status (see `ui-kit.md`).
2. Main tabs (bottom tab bar): **Map · Album** (M4; in M1 the dev level list stands in for the map). Settings is a gear at the top right of the Map screen and a row inside the pause menu. During play there is no tab bar.
3. Android system Back / iOS back-swipe: closes the topmost popup → otherwise goes one level up → on the Map root it backgrounds the app (no "are you sure" dialog) → during play it opens Pause (F14).
4. One popup at a time, except that a confirm dialog (S27) may sit on top of the menu that opened it. If several want to appear, the order is: system error → reward reveal → region unlock → everything else. Offers are never shown on launch, during play, or in the first 3 levels. An offer is only shown after the player taps something that leads to it (shop, empty booster, out of lives).
5. Every popup, sheet and offer has a visible close button (≥ 44 pt, top right) from the first frame, plus Back behaviour as above.
6. Nothing in the core loop requires the network or an account. Features that need it are shown disabled with a reason, never hidden (F15).
7. All state changes in Settings apply immediately; there is no Save button. There is no language setting (Georgian only).
8. No timers or urgency except real ones the player can verify (the life-regeneration countdown).

### Navigation overview

```mermaid
flowchart TD
    S01["S01 Splash (სუფრა)"] --> Q{"First launch?"}
    Q -->|"yes"| T1["Tutorial level 1 on S07"]
    T1 --> S10a["S10 Win"]
    S10a --> S04["S04 Map (M4) / dev list (M1)"]
    Q -->|"no"| S04
    S04 --> S06["S06 Level start popup"]
    S06 -->|"0 khinkali (M3)"| S12["S12 Out of khinkali: ad +1"]
    S06 --> S07["S07 Gameplay HUD"]
    S07 --> S08["S08 Pause"]
    S08 --> S07
    S07 --> S10["S10 Win"]
    S07 -->|"out of moves, first time"| S29["S29 +5 moves ad"]
    S29 --> S07
    S29 --> S11["S11 Fail"]
    S07 --> S11
    S10 --> S04
    S11 --> S06
    S11 --> S04
    S04 --> S13["S13 Settings"]
    S04 --> S14["S14 Album (M4)"]
    S14 --> S15["S15 Album item detail"]
```

---

## F01 First launch and FTUE — P1 (lite) / P2 (full)

> **v1 override:** no language step. First launch = splash → short welcome (`ui.welcome`) → tutorial level 1 with the free first booster (M2). No account prompt.

Goal: the player is making their first match within 30 seconds of the first launch, in their own language, with no sign-up, no permission prompts and no offers.

1. App starts: native launch image → Godot splash (S01). No progress bar unless loading exceeds 1.5 s.
2. App finds no save → first launch.
3. Language picker (S02): two large buttons, each labelled in its own language (`[lang.ka.endonym]`, `[lang.en.endonym]`). The device locale is pre-selected, one tap on Continue confirms. Shown even if the device locale is ka or en, because Georgian is a first-class language and the device locale is not always the player's choice.
4. The choice is saved; the UI re-renders at once. It can be changed later in Settings (F12).
5. Tutorial level 1 (S07 in tutorial mode) starts directly, without the map and without the level-start popup. A coach-mark overlay (S03) highlights one thing at a time: swap two adjacent tiles → make a 3-match → watch the goal counter. Tap-to-swap and drag both work. Level 1 is a scripted win. `ASSUMPTION` (game designer owns the level).
6. Win screen (S10), then the Map (S04) with the first region revealed and level 2 as the current node.
7. New mechanics are introduced by a one-time coach mark the first time they appear on a board (tracked as `hints_seen`). Hints can be replayed from Settings → How to play.
8. Not in the FTUE, by design: account prompt (first offered after level 10, F13), notification and tracking prompts (after the first win, P4, F16), any store offer.
9. Skip: coach marks have a visible Skip control; skipping marks the hints as seen.

```mermaid
flowchart TD
    A["Launch"] --> B["S01 Splash"]
    B --> C{"Save found?"}
    C -->|"no"| D["S02 Language picker"]
    C -->|"yes"| R["F02 Returning launch"]
    D --> E["Save language and re-render"]
    E --> F["Tutorial level 1 with coach marks S03"]
    F --> G{"Skip tapped?"}
    G -->|"yes"| H["Mark hints seen"]
    G -->|"no"| I["Complete scripted 3-match"]
    H --> I
    I --> J["S10 Win"]
    J --> K["S04 Map, level 2 current"]
    K --> L["P4: F16 Consent after first win"]
```

## F02 Returning launch — P1 / P2

1. Splash (S01); the local save loads (offline-first).
2. If an account is linked and the network is up: sync in the background, no spinner, no blocking (P2, F13). A conflict is shown only after the player is on the Map, never over the splash.
3. Check pending purchases and restore (P3/P4). Silent unless something finished, then a toast.
4. If a level was interrupted (app killed or crashed mid-level), show "Resume level?" (P2). Resume restores the board from the saved seed and move log. Leave counts as quit (F14).
5. Otherwise land on the Map (S04), scrolled to the current level node. No "welcome back" popup, no daily-reward popup.
6. Lives that regenerated while away are simply shown in the top bar (F06).

```mermaid
flowchart TD
    A["Launch"] --> B["S01 Splash and load local save"]
    B --> C{"Account linked and online?"}
    C -->|"yes"| D["Background sync, non-blocking"]
    C -->|"no"| E{"Interrupted level saved?"}
    D --> E
    E -->|"yes"| F["Resume level dialog"]
    E -->|"no"| G["S04 Map at current level"]
    F -->|"Resume"| H["S07 Gameplay restored"]
    F -->|"Leave"| I["Treat as quit, F14"]
    I --> G
    D -.->|"conflict found"| J["S22 Conflict dialog after Map is shown"]
```

## F03 Core loop: map → level start → play → end — P1

1. Map (S04): the player taps a level node. Nodes are ≥ 56 pt; the current node is 64 pt. Locked nodes respond with a short "locked" shake-free feedback (icon swap + toast `[ui.map.locked]`), never silence.
2. Level start popup (S06): level number, goals (shape icon + number, not colour alone), move count, close button. In P3 also optional pre-level boosters. If lives = 0, F06 intercepts here.
3. Tap Play → Gameplay (S07). No life is spent yet (`ASSUMPTION`: a life is spent when the level ends in failure or the player quits, see F05 and F14).
4. The player makes moves. The HUD updates goals and moves live. Pause is reachable at the bottom left (F14).
5. End condition is evaluated after the board settles: all goals met → Win (F04); moves = 0 with goals unmet → Fail (F05).
6. Both end screens lead back to the Map (or straight on to the next level / a retry). The Map scrolls to the relevant node; with reduce motion it jumps.
7. Close X on the level start popup, or Back, returns to the Map at no cost.

```mermaid
flowchart TD
    A["S04 Map"] --> B{"Node state"}
    B -->|"locked"| C["Toast: locked, stay on map"]
    B -->|"unlocked or current"| D{"Lives available?"}
    D -->|"no"| E["S12 Out of lives, F06"]
    D -->|"yes, or P1"| F["S06 Level start popup"]
    F -->|"Close or Back"| A
    F -->|"Play"| G["S07 Gameplay"]
    G --> H{"After board settles"}
    H -->|"goals met"| I["F04 Win"]
    H -->|"moves 0, goals unmet"| J["F05 Fail"]
    H -->|"moves left"| G
    G -->|"Pause"| K["F14 Pause"]
    I --> A
    J --> A
```

## F04 Level win and rewards — P1 (stars only) / P2 / P3

> **v1 override:** result is score vs target, no stars and no coins. Reward rows: earned booster (M2), album item (M4). Buttons: next level, back to map, retry.

1. Goals complete. The board finishes settling; a "level complete" banner plays for up to 1 s and is skippable by tap.
2. Win screen (S10) shows stars. Stars are shown as filled/outlined star shapes **and** the text `[ui.stars] 2/3`, so the result is not colour-only.
3. Rewards appear one by one (P2+): coins, boosters, a collectible fragment. Tap skips to the end. With reduce motion all rewards show at once, without count-up animation.
4. If this win unlocked a recipe or garment (P3), a reward reveal sheet (S26) follows with **View in collection** and **Continue**.
5. Buttons: **Next level** (primary, bottom, 56 pt) · **Map** (secondary) · **Replay** (tertiary, only shown when stars < 3).
6. A replayed level pays out only improvements; the screen says so in text (`[ui.win.no_new_rewards]`), so the player is never confused about missing rewards.
7. If it was the last level of a region, F08 continues from here.

```mermaid
flowchart TD
    A["Goals complete"] --> B["Banner: level complete, skippable"]
    B --> C["S10 Win with stars"]
    C --> D{"Rewards to show?"}
    D -->|"yes"| E["Reward sequence, tap to skip"]
    D -->|"no"| G
    E --> F{"Collectible unlocked?"}
    F -->|"yes"| F2["S26 Reward reveal"]
    F -->|"no"| G["Buttons: Next, Map, Replay"]
    F2 --> G
    G -->|"Next level"| H["S06 for next level"]
    G -->|"Map"| I["S04 Map"]
    G -->|"Replay"| J["S07 same level"]
    G --> K{"Last level of region?"}
    K -->|"yes"| L["F08 Region complete"]
```

## F05 Level fail, continue, retry — P1 (retry / leave) / P3 (paid continue)

> **v1 override:** no paid continue. When moves run out and the +5 moves offer has not been used this round, show S29 (rewarded ad, once per round, close X = decline). Declined or already used → S11: points short, **Retry** (primary), **Back to map**. A fail costs 1 Golden Khinkali (M3).

1. Moves reach 0 with goals unmet. A 0.6 s beat shows the final board (skippable), then the fail screen (S11).
2. S11 states how close the player was, in text and numbers: `[ui.fail.goals_left]` with remaining counts. No guilt copy, no mocking.
3. Options, in this order from the bottom: **Try again** (primary; says in text that it costs 1 life, P2) · **+N moves for X coins** (P3, shown only if the player can afford it, otherwise shown disabled with the missing amount and a link to the Shop) · **Leave** (secondary, back to Map). The close X is the same as Leave.
4. `ASSUMPTION`: the life is spent at the moment S11 appears. Closing the screen does not cost more.
5. If lives reach 0, **Try again** is replaced by the out-of-lives popup (F06).
6. Try again restarts the same level immediately (skips S06) and keeps the same boosters preselected (P3).
7. After 3 failed attempts on one level the fail screen may add a single, text-only line offering a hint `[ui.fail.hint]` (P2). It never becomes a popup, and nothing is sold on this screen except the optional continue.

```mermaid
flowchart TD
    A["Moves 0, goals unmet"] --> B["Beat: show final board"]
    B --> C["Spend 1 life, P2"]
    C --> D["S11 Fail with goals left"]
    D --> E{"Choice"}
    E -->|"Try again"| F{"Lives left?"}
    F -->|"yes"| G["S07 restart same level"]
    F -->|"no"| H["S12 Out of lives, F06"]
    E -->|"+N moves, P3"| I{"Enough coins?"}
    I -->|"yes"| J["Spend coins, add moves, S07 continues"]
    I -->|"no"| K["F11 Shop, then return to S11"]
    E -->|"Leave or X"| L["S04 Map"]
```

## F06 Lives — P2

> **v1 override:** 3 Golden Khinkali in the Map top bar. −1 only on fail (winning is free). Quitting is free before the first move; after it, it is a fail. +1 per 20 min, timer continues while closed (store the target timestamp, show `ui.khinkali.next_in`). At 0, Play and Retry open S12 with a rewarded ad for +1; close X is always present. Real countdown only.

Values (max lives, regeneration interval, refill price) live in the economy data owned by the game designer; the UI reads them.

1. The map top bar always shows lives as a heart icon plus a number (`3/5`). Below the maximum, the real time to the next life is shown as text (`mm:ss`), updated live. At the maximum the text is `[ui.lives.full]`.
2. A life is spent when a level fails or the player confirms Quit (F05, F14). Not at level start.
3. With 0 lives, tapping a level node opens the Out-of-lives popup (S12) instead of the level start popup.
4. S12 shows: the real countdown to the next life; **Close** (wait); **Refill for N coins** (P3); **Watch an ad for 1 life** (P4, optional, only if the owner approves ads). There is no fake discount, no timer on the offer.
5. Time is taken from a trusted source when online and from a monotonic clock offline. A device clock moved backwards never costs the player anything; moved forwards never gives lives while offline (`ASSUMPTION`, backend and game designer to confirm).
6. Push notification "lives are full" is requested only in context, the first time S12 is shown (P4), as an opt-in with a plain explanation.

```mermaid
flowchart TD
    A["Tap level node"] --> B{"Lives greater than 0?"}
    B -->|"yes"| C["S06 Level start"]
    B -->|"no"| D["S12 Out of lives with real countdown"]
    D --> E{"Choice"}
    E -->|"Close"| F["Back to S04, countdown continues"]
    E -->|"Refill with coins, P3"| G{"Enough coins?"}
    G -->|"yes"| H["Lives set to max, S06"]
    G -->|"no"| I["F11 Shop, return to S12"]
    E -->|"Watch ad, P4"| J["Rewarded ad, then plus 1 life"]
    D -.->|"countdown reaches 0"| K["Popup updates in place: Play now"]
```

## F07 Boosters — P2 (in level) / P3 (buy, pre-level)

> **v1 override:** two boosters, **Chokha Whip** (tap-target, then tap a tile) and **Mountain Wind** (instant shuffle); neither costs a move. Earned only; no purchase, no "+" slot, no pre-level boosters. An empty slot is disabled with a count of 0 and a text hint on tap.

1. In level: three booster slots sit in the bottom bar (S07), each ≥ 56 pt, showing icon plus a numeric count badge.
2. Tap a slot with count > 0. **Targeted boosters** enter target mode: a banner `[ui.booster.pick_target]` appears, the board dims lightly, the slot shows a thick outline (selected cue is thickness, not colour). Tap a tile to apply; tap the slot again, the banner's Cancel, or Back to cancel with no cost. **Untargeted boosters** apply on tap.
3. Applying decrements the count. Whether it also costs a move is a game-designer rule (`ASSUMPTION`: it does not).
4. A slot with count 0 shows a plus sign. Tap opens a compact buy sheet (S18-compact): item, quantity, price in coins, **Buy** and a close X. Not enough coins → the sheet shows the shortfall and a **Go to shop** button; the level stays paused underneath.
5. Pre-level boosters (P3): on S06 the player may toggle up to N boosters before Play; a toggled booster shows a check icon and the count is reserved, released again if the player closes the popup.
6. Boosters earned as rewards show a "+1" on the slot (static with reduce motion).

```mermaid
flowchart TD
    A["S07 Tap booster slot"] --> B{"Count above 0?"}
    B -->|"no"| C["Compact buy sheet"]
    C --> D{"Enough coins?"}
    D -->|"yes"| E["Buy, count plus 1, back to S07"]
    D -->|"no"| F["Show shortfall and Go to shop"]
    B -->|"yes"| G{"Needs a target?"}
    G -->|"yes"| H["Target mode banner and Cancel"]
    H -->|"tap tile"| I["Apply booster"]
    H -->|"cancel or Back"| A2["Back to S07 normal"]
    G -->|"no"| I
    I --> J["Count minus 1, resolve board"]
```

## F08 Region progression — P1 (stub) / P2 / P3

> **v1 override:** launch regions are Kakheti, Kartli, Mtskheta-Mtianeti (11 cities, M4). Other regions: the "coming soon" band only.

1. The Map (S04) is one vertical journey, bottom to top, divided into regions (seed: Kakheti → Adjara → Svaneti). Each region has a header band with its name (ka and en keys) and a gate node at its end.
2. A gate shows what is needed to pass (`ASSUMPTION`: all levels cleared, optionally N stars, game designer decides) as progress text and a bar, e.g. `[ui.gate.progress] 34/45`.
3. Tap a locked gate → bottom sheet: requirement, current progress, and a **Go to level X** shortcut to the nearest unfinished level that helps. Close X present.
4. Finishing the last level of a region → **Region complete** screen (S05): recipes collected x/y, garments collected y/z, **Continue**. Optional share image (P3+).
5. Continue → travel transition: the map moves to the next region (jump with reduce motion), then a short region intro card (name, one line of intro text, one dish and one garment illustration), dismissed by tap or Close.
6. Regions not built yet end in a "Coming soon" band (`[ui.map.coming_soon]`), never a dead end or a broken node. This is the P1 end state.
7. Georgia overview (P3, optional S04b): a stylised map of all regions, drawn with Georgia within its internationally recognised borders (project rule 8). Any content decision touching those borders goes to the owner before it is drawn.

```mermaid
flowchart TD
    A["S04 Map, last level of region cleared"] --> B["S05 Region complete"]
    B --> C["Continue"]
    C --> D{"Next region built?"}
    D -->|"yes"| E["Travel transition"]
    E --> F["Region intro card"]
    F --> G["S04 Map in new region"]
    D -->|"no"| H["Coming soon band on Map"]
    A2["Tap locked gate"] --> I["Bottom sheet: requirement and progress"]
    I -->|"Go to level X"| J["S06 Level start"]
    I -->|"Close"| A
```

## F09 Collection: recipes — P3 (placeholder screen in P1 prototype)

> **v1 override:** this is the **Album** (M4): one page per region, 3 dishes + 3 attire with a short fact each; locked = dashed silhouette plus text.

1. Tab bar → Collection (S14). Sub-tabs: **Recipes · Wardrobe**; the last used sub-tab is remembered.
2. Recipes are grouped by region. Collected: full art and name. Not yet collected: silhouette and a hint of how to get it (`[ui.collection.locked_hint]` with the level or region). Never a blank hole.
3. New items carry a "New" label (text plus dot) until opened. The tab icon shows a numeric badge with the count of new items.
4. Tap a card → Recipe detail (S15): art, name (ka and en), region, short story and ingredients from `cultural-lead`, and where it was earned. Close/Back returns to the same scroll position.
5. Empty state (nothing collected): the grid shows all silhouettes with a one-line explanation and a **Play** button to the Map.
6. Text on this screen is the longest in the game. Detail text scrolls, never truncates, and respects Text size (F12).

```mermaid
flowchart TD
    A["Tab: Collection S14"] --> B{"Sub-tab"}
    B -->|"Recipes"| C["Grid grouped by region"]
    B -->|"Wardrobe"| W["F10 Wardrobe"]
    C --> D{"Any collected?"}
    D -->|"no"| E["Silhouettes plus Play button"]
    E --> M["S04 Map"]
    D -->|"yes"| F["Tap card"]
    F --> G{"Collected?"}
    G -->|"yes"| H["S15 Recipe detail"]
    G -->|"no"| I["Locked hint sheet with Go to level"]
    H -->|"Back"| C
```

## F10 Wardrobe / dress-up — P3 (placeholder screen in P1 prototype)

> **v1:** REMOVED. The owner spec has no dress-up screen (Q4 obsolete).

1. Collection → Wardrobe (S16). Layout: a large character preview on top (≥ 40 % of the screen height), slot tabs below (placeholder slots: Head · Body · Belt · Accessory — final slots from `cultural-lead` and `painter`), and a garment grid at the bottom in the thumb zone.
2. Tap an owned garment: it is applied to the preview immediately. Tap it again to remove. There is no Save button; the outfit saves automatically. A **Reset** button restores the default look.
3. Tap an unowned garment: an info sheet (S17) shows the silhouette, where it is unlocked (region and level or recipe goal), and a close X. Garments are earned by progress, never bought with real money in v1 (`ASSUMPTION`: cosmetic only, no gameplay effect; owner to confirm).
4. Owned garment: S17 also shows region, the cultural note (UNVERIFIED until reviewed), and **Wear**.
5. Regional sets show progress (`3/5`) and a complete-set mark in text and icon.
6. Optional (later): share a picture of the outfit through the OS share sheet. No account needed.
7. No idle animation of the character with reduce motion on.

```mermaid
flowchart TD
    A["S16 Wardrobe"] --> B["Pick slot tab"]
    B --> C["Garment grid"]
    C --> D{"Owned?"}
    D -->|"yes"| E["Apply to preview now"]
    E --> F["Auto-save outfit"]
    E -->|"tap again"| G["Remove from preview"]
    D -->|"no"| H["S17 Info sheet with unlock hint"]
    H -->|"Close"| C
    C -->|"long press or info icon"| I["S17 Garment detail"]
    A --> J["Reset button, confirm"]
    A --> K["Back to S14"]
```

## F11 Shop and purchase — P3 (soft currency) / P4 (real money)

> **v1:** REMOVED. No currency, shop or purchases (Q20, Q23). The honest-monetization rules now apply only to the two rewarded ads: say what the ad gives, label it as an ad, close X always visible, no fake timers.

Honest monetisation rules for this flow: the real price in local currency is always visible on the button; there is one soft currency (coins) in the UI and no second premium currency; no countdown timers, no struck-through fake "was" prices, no pre-ticked extras; every offer has a close X from the first frame.

1. Entry: tab bar → Shop (S18), or from an empty-booster sheet (F07), the fail screen (F05) or Out of lives (F06). When entered from another flow, Back returns to that flow, not to the Map.
2. Product cards: item art, quantity, price. Real-money prices come from the store SDK as already formatted strings; the game never computes or converts them.
3. Tap Buy → confirmation sheet (S19): what you get, what it costs, **Buy** and **Cancel**. Real-money purchases then use the system store sheet.
4. Pending (slow network, "ask to buy", deferred): a non-blocking banner `[ui.purchase.pending]`; the card shows "pending"; the player keeps playing. On resolution a toast and a reward reveal (S26).
5. Failed: user-cancelled → silent return. Network → dialog with **Try again**. Store error → dialog with **Try again** and **Contact support**. Nothing is charged until the store says so, and the dialog says that in text.
6. Success: reward reveal (S26), balance updates in the top bar.
7. **Restore purchases** is in the Shop footer and in Settings.
8. Offline: the Shop shows the cached catalogue dimmed, Buy buttons disabled, and a banner explaining why (`[ui.offline.shop]`). Never an empty screen.
9. Server-side receipt validation and refunds are a backend decision (open question).

```mermaid
flowchart TD
    A["S18 Shop"] --> B{"Online?"}
    B -->|"no"| C["Cached catalogue, Buy disabled, offline banner"]
    B -->|"yes"| D["Tap Buy"]
    D --> E["S19 Confirm sheet with real price"]
    E -->|"Cancel or X"| A
    E -->|"Buy"| F["Store or coin payment"]
    F --> G{"Result"}
    G -->|"success"| H["S26 Reward reveal, balance updates"]
    G -->|"pending"| I["Banner: pending, keep playing"]
    I -.->|"resolved"| H
    G -->|"cancelled"| A
    G -->|"failed"| J["Error dialog: Try again or Contact support"]
    J -->|"Try again"| E
    J -->|"Close"| A
```

## F12 Settings — P1

> **v1 override:** no language row; no account, restore-purchases or cloud rows.

Entry: gear on the Map top bar (S04), or the Settings row in the pause menu (S08, in-level shortcuts only: sound, haptics, language).

1. Settings (S13) is one scrolling list of grouped rows. Each row ≥ 56 pt tall; toggles have a 48 pt hit area.
2. **Language** (P1): segmented choice `ქართული | English` (endonyms). Tapping applies immediately; the screen re-lays itself out in place. No restart, no confirmation.
3. **Sound** (P1): music toggle (+ volume slider P2), effects toggle. **Haptics** (P1): toggle.
4. **Accessibility** (P1): *Reduce motion* toggle (default taken from the OS setting where readable, see accessibility doc), *Text size* Normal / Large / Extra large with a live preview line, *Tile symbols* toggle (P2: adds a small symbol badge to each tile type on top of the always-distinct shapes).
5. **Account** (P2): link status and F13.
6. **Notifications** (P4), **Privacy** (P4, F16), **Restore purchases** (P3/P4), **How to play** (replays hints, P2), **Help** (P2).
7. **About** (S23, P1): version, credits, open-source licences (the OFL texts for the embedded fonts), terms and privacy links.
8. **Delete my data / account** (P4): requires a confirmation dialog stating what is removed and that it cannot be undone. Apple requires in-app account deletion when accounts can be created in the app.

```mermaid
flowchart TD
    A["S04 Map gear icon"] --> S["S13 Settings"]
    P["S08 Pause: Settings row"] --> S
    S --> L["Language: tap ka or en"]
    L --> L2["Re-render in place, saved"]
    S --> M["Sound and haptics toggles, saved"]
    S --> N["Reduce motion toggle, saved"]
    S --> O["Text size: Normal, Large, Extra large"]
    O --> O2["Live preview and re-layout"]
    S --> AC["Account row, F13, P2"]
    S --> AB["S23 About and licences"]
    S --> X["Back to caller"]
```

## F13 Account linking and cloud save — P2

> **v1:** PARKED. Backend is parked (TECHNICAL_PLAN §7); progress is local.

Principle: playing never needs an account. Linking only protects progress and moves it between devices.

1. Entry points: Settings → Account → **Link account**; and a single dismissible card on the Map after level 10 (`[ui.account.card]`, buttons **Link** and **Not now**). After **Not now** the card does not return by itself.
2. Provider choice (S21): providers decided by the backend ADR. Rule: if any third-party sign-in is offered on iOS, Sign in with Apple must be offered too.
3. System auth sheet. Cancel → return silently to S21.
4. Success: the app compares the cloud save with the local save.
   - No cloud save: upload local; toast `[ui.account.protected]`.
   - Cloud save is the same or older: upload; toast.
   - Both differ: **Conflict dialog** (S22). Two cards (This device / Cloud), each showing region, level, stars, collection count, last played. The card with more progress is labelled **More progress** in text. Nothing is pre-selected. The player picks one and confirms; the other is kept as a backup for the period set by the backend.
5. Offline: **Link account** is disabled with the reason `[ui.offline.account]`.
6. Failure: dialog with **Try again** and **Close**; local progress is untouched.
7. Sign out (S21): explains that progress stays on this device. Delete account (P4): see F12.

```mermaid
flowchart TD
    A["Settings Account or Map card"] --> B{"Online?"}
    B -->|"no"| C["Disabled with reason"]
    B -->|"yes"| D["S21 Choose provider"]
    D --> E["System auth sheet"]
    E -->|"cancel"| D
    E -->|"error"| F["Error dialog: Try again or Close"]
    E -->|"ok"| G{"Cloud save exists?"}
    G -->|"no"| H["Upload local, toast: protected"]
    G -->|"yes, same or older"| H
    G -->|"yes, differs"| I["S22 Conflict dialog"]
    I -->|"Use this device"| J["Overwrite cloud, keep backup"]
    I -->|"Use cloud"| K["Replace local, keep backup"]
    I -->|"Close"| D
```

## F14 Pause, interruption, back button — P1

> **v1 override:** the Pause screen shows `ui.pause.quit_free` before the first move and `ui.pause.quit_costs` after it; the quit confirm repeats the same text. Restart is removed (retry = quit + play).

1. Pause button sits bottom left in the HUD (S07), reachable with the thumb; tap opens the Pause menu (S08). The game is turn-based, so pausing is free and nothing runs behind it.
2. S08 options: **Resume** (primary) · **Restart** (confirm dialog: states it costs 1 life, P2) · **Settings** (sound, haptics, language shortcuts) · **Quit to map** (confirm dialog: states it costs 1 life, P2). Close X = Resume.
3. Android Back or iOS back-swipe during play opens Pause (never exits the level directly).
4. Interruptions: phone call, notification shade, app switch → when the app returns, the Pause menu is open. No auto-resume; no animation is lost mid-cascade because the board resolves before pausing.
5. App killed or crashed mid-level: F02 offers Resume.
6. At P1, lives do not exist, so Restart and Quit carry no cost and the confirm dialogs only prevent accidental taps.

```mermaid
flowchart TD
    A["S07 Gameplay"] -->|"Pause button or Back"| B["S08 Pause menu"]
    A -.->|"App backgrounded"| B
    B -->|"Resume or X"| A
    B -->|"Restart"| C["Confirm: costs 1 life, P2"]
    C -->|"Confirm"| D["S07 new attempt"]
    C -->|"Cancel"| B
    B -->|"Quit to map"| E["Confirm: costs 1 life, P2"]
    E -->|"Confirm"| F["S04 Map"]
    E -->|"Cancel"| B
    B -->|"Settings"| G["S13 Settings, Back returns to S08"]
```

## F15 Offline and errors — P1 (partial) / P2 / P4

> **v1 override:** store and purchase states are removed. Added: rewarded ad unavailable or offline → the ad button is disabled with `ui.offline.short`, the close X stays.

Principles: the core loop never depends on the network; errors say what happened, what is safe, and what to do next; no raw error codes in front of players (codes go in a collapsible "details" line for support).

1. **Offline indicator**: a small cloud-off icon plus the text `[ui.offline.short]` in the Map top bar. Non-blocking. It disappears when the connection returns. No toast on every change.
2. **Disabled with reason**: Shop purchases, account linking, cloud sync, rewarded ads. Controls stay visible and are disabled with an adjacent text reason (`[ui.offline.needs_network]`), never hidden.
3. **Toast** (non-blocking, 3 s, bottom above the tab bar): confirmations and minor failures. Important information is never toast-only.
4. **Inline banner** (persistent until resolved): pending purchase, sync problem.
5. **Dialog** (blocking, with explicit buttons): purchase failed, conflict, destructive confirmations.
6. **Boot failure** (S01 → error): corrupt local save → recovery screen with **Restore from cloud** (if linked), **Restore from backup** (the previous save file is kept), **Start over** (confirmation, states the loss).
7. **Force update / maintenance** (S25-FU, P4): full-screen with a single **Update** button or **Try again**; shown only when the backend marks the build unsupported.
8. Retry policy: manual **Try again** buttons; background retries use exponential backoff and never show UI by themselves.

```mermaid
flowchart TD
    A["Network or storage problem"] --> B{"Blocks core loop?"}
    B -->|"no"| C{"Needs action?"}
    C -->|"no"| D["Toast or offline indicator"]
    C -->|"yes"| E["Inline banner or dialog with Try again"]
    B -->|"yes: save corrupt"| F["Recovery screen"]
    F -->|"Restore from cloud"| G["Download cloud save"]
    F -->|"Restore from backup"| H["Load previous save file"]
    F -->|"Start over"| I["Confirm data loss, then new save"]
    A --> J{"Build unsupported, P4?"}
    J -->|"yes"| K["Force update screen"]
```

## F16 Consent and privacy — P4

> **v1 override:** consent now concerns rewarded ads only (M5/M6).

1. Not shown before the first win. The player must have enjoyed the game once before being asked for anything.
2. Pre-prompt screen: plain explanation of what is asked and why, one **Continue** button. (Only if ads or tracking exist; otherwise skipped.)
3. iOS only, if tracking is used: the system App Tracking Transparency prompt.
4. Analytics / ads consent (GDPR/UK where required): a choice screen where **Accept** and **Decline** have equal size, weight and prominence. No pre-ticked boxes, no hidden decline link.
5. Choices are stored and changeable at any time in Settings → Privacy.
6. Age handling: depends on the target audience decision (open question); if the game is directed at children, ads and IAP rules change substantially.

```mermaid
flowchart TD
    A["First win completed"] --> B{"Ads or tracking enabled?"}
    B -->|"no"| Z["Nothing shown"]
    B -->|"yes"| C["Pre-prompt explanation"]
    C --> D{"iOS and tracking?"}
    D -->|"yes"| E["System ATT prompt"]
    D -->|"no"| F["Consent screen"]
    E --> F
    F -->|"Accept"| G["Store choice"]
    F -->|"Decline"| G
    G --> H["Settings Privacy can change later"]
```

---

## UX decision log

| # | Decision | Why | Alternatives considered |
|---|---|---|---|
| UX-1 | Portrait only; reference 390×844 pt; Godot stretch `canvas_items`, aspect `expand`; on wide screens content sits in a centred ≤ 430 pt column, backgrounds full bleed. | One layout to test; tablets stay playable without a second design. | Separate tablet layout (cost); `keep_width` (tablet would get less height than a phone). |
| UX-2 | Thumb-zone rule: tap targets in the bottom 40 %; pause and boosters in a bottom bar; top bar is read-only. | One-handed play (role requirement). | Pause top-left (genre habit, but out of thumb reach). |
| UX-3 | Both drag-swap and tap-tap-swap supported. | Motor accessibility, mis-drag forgiveness. | Drag only. |
| UX-4 | Life spent on fail/quit, not at level start. `ASSUMPTION` for game designer. | Less punishing; a crash or backgrounding never costs a life. | Spend at start (common). |
| UX-5 | One soft currency (coins) visible in UI; real prices shown as store-formatted strings; no premium-currency conversion layer. Proposal for game designer / owner. | "No confusing currency conversions". | Dual currency (coins + gems). |
| UX-6 | Close X on every offer from frame one; no urgency timers except real life regen; no offers before level 4 or on launch. | Honest monetisation rule. | Delayed close buttons (dark pattern, rejected). |
| UX-7 | Account is optional and never blocks play; first prompt after level 10; conflicts are resolved by the player with nothing pre-selected. | Offline-first pillar; protects against silent data loss. | Auto-pick newest. |
| UX-8 | Language picker is shown once on first launch (device locale pre-selected); switching in Settings is instant, no restart. | Georgian is first-class; Georgians often have English devices. | Follow device locale silently. |
| UX-9 | No all-caps and no letter-spacing for ka. | Mtavruli exists only for all-caps typography and font support is uneven; Georgian text is already longer. | CSS-style uppercase transform. |
| UX-10 | Tutorial is play-based (level 1 opens directly, coach marks, skippable, replayable). | Fastest time to first match. | Slide-deck tutorial. |
| UX-11 | Fail screen reports how close the player was; continue offers are text-priced in coins and never pushed on early levels. | Fairness and trust. | Generic "Out of moves!" |
| UX-12 | Collection items are cosmetic only (no gameplay bonuses). `ASSUMPTION` for game designer. | Avoids pay-to-win and keeps the collection a cultural layer. | Set bonuses. |
| UX-13 | Consent and notification prompts come after the first win and in context, never at launch. | Higher trust, better opt-in. | Prompt on first launch. |
| UX-14 | Mid-level state is saved per move so a kill/crash offers Resume (P2). | Mobile reality; deterministic logic makes it cheap. | Treat as quit. |

## Open questions (for Team Lead / owner)

1. **Target audience and age rating.** If children are a target, ads, IAP, consent and account rules change (COPPA / Families). Needed before P3 monetisation screens.
2. **Currencies and lives numbers** (game designer): max lives, regeneration time, coin sources, continue price, whether stars gate regions. Screens read these from data; the UX assumes one soft currency.
3. **Board size.** At 360 pt width, ≥ 44 pt tile pitch caps the board at 7 columns. The prototype uses 7×8. Does the GDD agree?
4. **Account providers and receipt validation** (backend ADR): Apple + Google? email? Sign in with Apple is mandatory on iOS if any other third-party sign-in is offered.
5. **Character in the wardrobe** (owner, painter, cultural-lead): one fixed character, or choices? Traditional dress is gendered; how is that presented respectfully? Slots and garment list per region (cultural-lead).
6. **Ads**: yes or no at P4? Rewarded only? Affects F06, F11, F16.
7. **Georgian overview map** and region borders: owner sign-off before any map art (project rule 8).
8. **Reading the OS "reduce motion" and font-scale settings from Godot** on iOS and Android needs a native plugin or engine support (game-developer to confirm).
9. **Share-outfit / share-recipe image**: wanted at all? (No account needed; OS share sheet.)
10. **Final copy** for all `[ui.*]` keys, including ka text-length measurements, from cultural-lead; layouts are designed for +40 % growth until then.
