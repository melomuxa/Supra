# Technical plan — "Tastes & Colors of Georgia"

**Source of truth for the game:** [`docs/design/owner-spec.md`](design/owner-spec.md) (owner, 2026-12-03). Where any other doc disagrees, the owner spec wins; gaps are filled by the team and listed in [`OPEN_QUESTIONS.md`](OPEN_QUESTIONS.md).
**Engine:** Godot 4.7 (GDScript, static typing), portrait, iOS + Android, offline.
**Player-facing language:** Georgian only (owner, 2026-12-03).
**Last updated:** 2026-12-05 — v1.4: M1–M3 built (status blocks under §7). 2026-12-03 — v1.3: §2a controlled randomness (5 grid-controller systems, DDA guardrails). v1.2: Georgian-only player text. (v1.1: launch with 3 regions, 12 boss hosts, album, boosters earned, board 8×9.)

---

## 1. Scope in numbers

| Item | Count | Notes |
|---|---|---|
| Regions | 12 | Kakheti (start) … Svaneti, Tbilisi (final) |
| Cities / districts | 43 | 4+4+3+4+4+3+3+4+4+4+3+3 |
| Levels (rounds) | **430** | 10 per city; round 10 is a boss level → 43 boss levels |
| Tile designs | 72 | 6 per region (3 dishes + 3 attire/cultural items); Tbilisi reuses tiles |
| Regional obstacles | 11 + Tbilisi mix | each with 1–3 visual states |
| Special pieces | 4 | Dagger, Falcon, Qvevri Bomb, Feast Tamada |
| Helper boosters | 2 | Chokha Whip, Mountain Wind — free of moves |
| Goal types | 4 | score · ingredient drop · clear obstacles · boss "order" (multi-goal) |
| Map | 1 map, 43 route nodes | fog of war, one landmark revealed per city |
| Boss hosts | 12 | one per region, a different order in each city (owner, Q25) |

**Launch scope (owner, Q30): the first 3 regions — Kakheti, Kartli, Mtskheta-Mtianeti — 11 cities, ~110 levels**, 18 tiles, 3 obstacles (Grapevine, Clay Qvevri, River Cobblestone), 3 boss hosts, 11 landmarks. The other 9 regions come as updates (M7). The map shows all 12 regions from day one; regions not yet released are marked "coming soon". Levels still come from a generator plus bot balancing, and art from briefs and placeholders, so later regions are cheap to add.

## 2. Architecture

```
client/                         Godot project (res://)
├── project.godot
├── addons/gut/                 GUT 9.7.1 — headless tests (QA recommendation)
├── src/
│   ├── core/                   PURE LOGIC — no Node, no timers, no rendering
│   │   ├── rng.gd              xorshift32, two streams (match-rules R-010..R-014)
│   │   ├── board.gd  cell.gd  piece.gd
│   │   ├── match_finder.gd     runs → groups → shape (line3/4/5, L/T, 2×2)
│   │   ├── resolver.gd         turn = steps: detect → clear/chain → obstacles → specials → score → gravity → refill
│   │   ├── specials.gd         Dagger, Falcon, Qvevri Bomb, Tamada + combo table
│   │   ├── obstacles/          one behaviour component set, configured per obstacle (§3)
│   │   ├── goals.gd            score, drop, clear, collect, multi-goal orders
│   │   ├── boosters.gd         Chokha Whip, Mountain Wind (no move cost)
│   │   └── events.gd           the logic event list (match-rules §14)
│   ├── view/                   BoardView, TileView, EventPlayer (plays events with motion.json timings), SwipeInput
│   ├── meta/                   progress.gd (region/city/round pointer), lives.gd (Golden Khinkali), map/
│   ├── services/               save_service.gd, clock.gd, ads_service.gd (stub → AdMob), backend_service.gd (stub)
│   └── ui/                     HUD, popups, screens
├── data/                       DATA — owned by the role named, read by code
│   ├── levels/<region>/<city>/round_NN.json   game-designer
│   ├── regions.json  tiles.json  obstacles.json  rules.json  economy.json   game-designer
│   ├── motion.json                                                         animator
│   └── i18n/strings.csv (ka shown; en internal)                                           cultural-lead
├── assets/                     PLACEHOLDER_ shapes now → final art in M5; fonts (Noto Sans Georgian)
└── tests/                      unit/ (developer), sim/ (bot harness), qa/ (QA)
```

**Core principles**
1. **Deterministic core.** Same level + seed + moves ⇒ same board and same event list. Everything balance-related (bot, replays, bug repro) depends on it.
2. **Events drive the view.** The core returns an ordered event list per turn, and the view only animates it. Motion timings live in `motion.json`, so animation can be tuned without touching logic.
3. **Obstacles are data + behaviour components**, not 11 hand-written classes (see §3). New regions mostly need data, not code.
4. **One rules implementation in production.** The designer's Python simulator (`docs/design/tools/`) is the reference used to validate the spec. The GDScript core must match it on the shared test vectors. The Godot core is the shipped truth, and the bot harness runs it headless (`godot --headless`).
5. **Offline first.** Save is local (`user://save.json`, versioned). No backend is needed for the owner's roadmap (§7).
6. **Georgian only** (owner, 2026-12-03). Every player-facing text is Georgian: UI, tutorials, tile/obstacle/special/booster names, boss orders, album facts, notifications and the game title. The locale is fixed to `ka` with no language switch; the `en` column in the string table is an internal reference only. Keys only, never hardcoded strings. Never auto-uppercase Georgian (Mtavruli glyph gaps). Font: Noto Sans Georgian + Noto Sans for digits/Latin fallback (OFL). Outside the game, what we control is Georgian too: app name, iOS permission texts, Android strings. Screens owned by others (ad videos, store purchase sheets, OS dialogs) follow the phone's language.

## 2a. Controlled randomness — the grid controller's 5 systems

Nothing in the game uses unseeded randomness. Every random choice draws from two seeded xorshift32 streams (`fill` for tiles, `misc` for shuffles and tie-breaks — match-rules R-010–R-014), and the view never draws from them. Boards look random but are controlled and reproducible: same level + seed + assist level + moves ⇒ same game. The bot, replays and bug reports all rely on this.

| # | System | Status | Where / how | Still to engineer | Milestone |
|---|---|---|---|---|---|
| 1 | No initial matches | ✅ Specified; tested in the Python reference | R-021–R-023: row-major fill that only picks kinds which don't complete a 3-run; a board is accepted only with **no match and ≥ 1 valid move**; up to 100 attempts; the level validator rejects levels that can't produce a board | GDScript port that reproduces the reference boards in `level-format.md` | M1 |
| 2 | Deadlock detection + auto-shuffle | ✅ Specified | R-124 ③, R-140–R-144: checked once the whole cascade chain has settled (mid-chain boards are temporary); seeded Fisher–Yates over movable pieces, up to 20 tries, then a re-roll fallback; the result has no match and ≥ 1 valid move; free (no move, no score); crates and locked tiles stay put | GDScript port; Mountain Wind reuses the same shuffle; **add a hint** (highlight a valid move after ~5 s idle) using the same move finder | M1 |
| 3 | Weighted tile spawning | ⚠️ Partial | Today: uniform draw from the level's tile pool, plus an optional `safe` refill that avoids accidental cascades (R-060, R-061) | A level `spawn` block: static per-kind weights (M1); goal-aware bias — capped extra weight for kinds a goal needs (M2); **ingredient spawning** for owner rounds 4–6 (when, where, how many) (M2) | M1 / M2 — **M2:** ingredient spawning ✅ built (`obstacles.md` R-210..R-219); goal-aware bias specified (`m2-specs.md` §2, cap +20 pp) — **M3: built ✅** in the Python reference and the GDScript core (R-310..R-318, used by the assist); authored `goal_bias` values per level come with the M4 tuning |
| 4 | Dynamic difficulty adjustment (DDA) | ❌ Not included — the designer's draft ruled it out (`economy.md`: no difficulty change tied to fail streaks; D-014 replays the same seed) | — | Help-only assist driven by the fail streak — guardrails below | **spec ✅ M2** (`m2-specs.md` §3: levels A0–A3 after 2/3/5 fails, frozen per attempt, owner Q41) · **built ✅ M3** (`AssistPolicy`, core plan API, seed pools for the 14 levels, Settings switch "მცირე დახმარება"; GDScript = Python reference) · tune M4 (bot pass rates at every assist level; `sagarejo.07` is an accepted exception, D-319) |
| 5 | Data-driven levels | ✅ Specified | `level-format.md` v1 + JSON Schema + validator: grid with holes (cutouts and shapes), fixed tiles, crates, floor layers, locks, goals, moves, seed, tile pool, refill mode | Extend for the owner spec: launch obstacles, ingredients, boss orders, `spawn` block, assist fields, `data/levels/<region>/<city>/round_NN.json`. Stays JSON (not Godot resources) so the Python sim, bot and generator read the same files | M1 / M2 — **format v3 ✅** (launch obstacles, ingredients, vine goals; boss orders specified in `m2-specs.md` §1, built with M4) |

**DDA guardrails** (approved by the owner, Q33)
- **Help only, never harder.** The assist level comes only from consecutive fails on that level (kept in the save) and resets on a win. It is never tied to ads or anything else.
- **Small, capped steps,** for example: 2 fails → the next attempt opens with a friendlier board from a pool of bot-vetted seeds; 3+ fails → a little extra spawn weight for the kinds the goals need; 5+ fails → maximum assist. The exact numbers come from bot runs.
- **Deterministic.** The assist level is an input like the seed and is logged in `level_started`, so any game can be replayed exactly.
- **Measured.** The bot reports pass rates at every assist level. Tutorial levels can opt out in level data.
- **Retries:** instead of replaying the identical board, retries draw from the level's vetted seed pool (resolves the designer's Q-03).

## 3. Obstacles → behaviour components

Every obstacle is built from a few primitives: **hp/layers** · **kind** (piece that occupies the cell / overlay on a tile / floor under a tile) · **damaged by** (adjacent match, in-cell match, special effect, booster, specials only) · **moves with gravity?** · **size** (1×1 or 2×2) · **turn-end behaviour** (spread, shift, scorch) · **exit rule** (leaves at the bottom row).

| Obstacle (region) | Proposed rule (designer confirms, owner reviews) | Genre equivalent | Build risk |
|---|---|---|---|
| Clay Qvevri (Kartli) | piece, hp 2, damaged by adjacent matches and effects | crate | Low — exists in draft |
| Ham Barrel (Racha) | piece, hp 3 | crate hp 3 | Low — exists in draft |
| Rock Slab (Samtskhe-Javakheti) | overlay lock on a tile; adjacent match or a match including the tile opens it | lock | Low — exists in draft |
| Ice and Snow (Svaneti) | overlay, hp 3, the frozen tile can't move | multi-layer lock | Low |
| Cheese Layer (Imereti) | overlay, hp 1, "melts" when hit | frosting | Low |
| Mandarin Crate (Abkhazia) | piece, damaged **only** by specials / boosters | special-only blocker | Low code, **high balance risk** (levels must generate enough specials — bot checks) |
| River Cobblestone (Mtskheta-Mtianeti) | unbreakable piece, falls with gravity, removed on reaching the bottom row | ingredient | Medium — shares code with "ingredient drop" goals |
| Tea Bush (Guria) | 2×2 piece cleared in stages | big blocker | Medium — multi-cell |
| Grapevine (Kakheti) | spreads to one adjacent tile at the end of any turn in which no vine was cut | chocolate | Medium — turn-end hook |
| Chili Pepper (Samegrelo) | every 3 moves burns adjacent tiles; burnt tiles can't match until hit (direction approved, details for owner review — Q24) | — | Medium–High |
| Sea Wave (Adjara) | every 3 moves shifts tiles along a marked path (conveyor), then resolves any matches | conveyor | **High** — logic + animation + cascade interplay |

**Build order:** the **launch obstacles first** — Clay Qvevri (crate family), River Cobblestone (falls with gravity; shares code with ingredient drops), Grapevine (spreads at turn end) — together with the generic crate/lock/overlay primitives. The other 8 arrive with their region updates (M7). Chili Pepper and Sea Wave follow the Team Lead's proposals; the designer details them and the owner reviews before they're built (Q24).

## 4. Specials, combos, boosters (owner spec §4)

| Special | Made by | Effect | Draft today → change |
|---|---|---|---|
| **ისარი** (Arrow) — the Kartli tile keeps "Dagger" | 4 in a row | clears a full row or column | `line_h/line_v` ✅ (owner, Q29) |
| Falcon (Mimino) | 2×2 square | flies to the single most-needed tile for the goal and destroys it | **new** — draft says 2×2 is not a shape |
| Qvevri Bomb | 5 in an L/T | 3×3 blast | draft uses 5×5 → **radius 1** |
| Feast Tamada | 5 in a row | swap with a tile → removes every tile of that type | `color_burst` ✅ rename |

- **Shape priority** (draft order, plus the 2×2 shape): 5-line → L/T → 4-line → 2×2 → 3. Falcon targeting must be deterministic: goal obstacles → goal tiles → cells blocking ingredients, with seeded tie-breaks.
- **Special + special combos** aren't in the owner spec. The designer's genre-standard table (draft §8) is adapted, plus the Falcon combos, and goes to the owner for review.
- **Chokha Whip** = destroy 1 chosen tile; **Mountain Wind** = shuffle. Neither costs a move. An automatic free shuffle when no moves exist is still required (genre standard). **Boosters are earned only** — city completion, boss wins, one free at each tutorial; **no currency** in the game (owner, Q23).
- **Board:** max **8 columns × 9 rows**, with masks for shaped levels (owner, Q15).

## 5. Meta systems

- **Progress:** pointer `(region, city, round)` plus per-round stars/best score. Losing never moves the pointer back (owner §1). Saved after every round result; writes go to a temp file and then rename (QA: kill during save).
- **Resume (M3, D-310):** an attempt with at least one move is autosaved after every command as `(level id, run seed, assist, commands[])` (cap 300, plus a fingerprint of the level/rules data); a killed app replays the commands through the deterministic core and shows the same board — no Khinkali lost or dodged. A data update between kill and resume ends the attempt as a free quit.
- **Golden Khinkali (lives):** max 3; −1 only on fail; +1 every 20 min, computed from saved wall-clock timestamps so the timer runs while the app is closed. If the clock moves backwards, keep the earliest safe value (no free lives). Quitting is free before the first move and counts as a fail after it (owner, Q14b).
- **Rewarded ads:** +1 Khinkali when the player is out; +5 moves once per round near a loss. Behind `AdsService` — a stub until M5, then AdMob through a Godot 4 plugin, with UMP consent (EEA/UK) and the iOS tracking prompt only if ads are personalised.
- **Collection album** (owner, Q19): one page per region with its 3 dishes and 3 attire items, filled in by playing, with a short fact for each from the content bible. Built in M4.
- **Map:** 12 regions, 43 nodes along a route, a fog overlay removed per city with a landmark reveal. Georgia is shown within its internationally recognised borders (CLAUDE.md rule).

## 6. Level pipeline (430 levels)

1. **Templates per round band** (owner §3): rounds 1–3 score, 4–6 ingredient drop, 7–9 obstacle clearance, 10 boss order.
2. **Generator** (designer + developer): template + region (tile pool, obstacle) + difficulty knob → candidate level JSON.
3. **Bot balancing** (headless Godot): play each candidate N times; keep it if the pass rate is in the target band; reject levels with soft-locks or no special possible when Mandarin Crates are present.
4. **Hand polish:** boss levels and first-of-region levels are tuned by hand.
5. **Validation in tests:** every level file must validate against the schema and pass the bot gate.

## 7. Milestones (owner phases 1–5, plus release)

Model/effort per task follows the table in CLAUDE.md. Exit criteria are what QA checks.

### M1 — Core gameplay with placeholders (owner Phase 1)
| Task | Role | Model / effort |
|---|---|---|
| Reconcile match rules, level format and GDD with the owner spec (§3–4 above); add the level `spawn` block (static weights) and the hint rule (§2a); copy UX decisions into `decisions.md` | game-designer | sonnet / medium |
| Review the owner-spec tile items and obstacles for accuracy; propose fixes (Krimanchuli horn, Wine goblet replacement); propose the **Georgian game title** and the new name for the 4-in-a-row special; write the **Georgian names** of the launch tiles, specials, boosters, obstacles and all M1 UI strings | cultural-lead | opus / medium (final Georgian text) |
| Godot project, GUT, core logic (seeded RNG, no-initial-match fill, swap, match, gravity, weighted refill, cascades, score, moves, deadlock check + auto-shuffle, hint), placeholder shapes, swipe input, HUD, win/lose, JSON level loader | game-developer | opus / high |
| Motion spec v0 + `motion.json` (swap, fall, clear, cascade) | animator | sonnet / medium |
| Test cases from match rules; review the developer's tests; bot run on M1 levels | qa-tester | sonnet / medium |
| HUD delta for the owner spec (Khinkali bar, booster bar, +5-moves offer); remove the language screen and switch (Georgian only) | ux-ui-designer | sonnet / low |

**Exit:** 10 Kakheti score levels playable on the Mac (Godot) — the iOS Simulator check was done early on 2026-12-04 (Xcode installed, T2 ✅; `docs/tech/mobile-builds.md`); all core rule tests pass headless; the GDScript core matches the Python test vectors; the bot finds no soft-locks.

### M2 — Specials and obstacles (owner Phase 2)
- Designer: final special/combo table, rules for the 3 launch obstacles, detailed Chili Pepper and Sea Wave proposals for owner review, ingredient-drop and boss-order goals, goal-aware spawn bias, ingredient spawning, DDA assist spec (sonnet / medium).
- Developer: specials, combos, Falcon targeting, both boosters, the obstacle component system and the 3 launch obstacles (opus / high).
- QA: tests per rule, bot soak per obstacle (sonnet / medium). Animator: special/obstacle VFX spec (sonnet / medium).

**Exit:** each special and obstacle has tests and one demo level; no unwinnable demo level in bot runs.

**Status (2026-12-04):** specials, 11 combos, Falcon targeting, Chokha Whip, Mountain Wind, floor/crate/lock and the three launch obstacles are built in the GDScript core with placeholder visuals; the three `features` flags are ON; **193 GUT tests**, GDScript matches the Python reference event for event (11,013 golden events), 100 Python rule tests, 14 valid levels (10 M1 retuned for specials on + 4 obstacle demos). Specs for boss orders, spawn bias, assist and the Chili/Sea Wave proposals are written (`docs/design/m2-specs.md`). Left: QA pass and bot soak per obstacle, VFX spec (animator), owner review (Q34, Q39–Q43).

### M3 — Golden Khinkali and saving (owner Phase 3)
- Developer: lives + timer, save/load, resume at round, fail streak + DDA assist (§2a), ads stub flows (sonnet / medium; opus / high for the assist logic). **Export pipeline:** iOS Simulator preset ✅ (2026-12-04, custom arm64 simulator template — `docs/tech/mobile-builds.md`); still to do: iOS device preset with real bundle id/signing, Android preset (needs Android Studio, T3), first run on the owner's phones. Spike: AdMob plugin maturity on Godot 4.7, research only (sonnet / low).
- UX: lives, out-of-lives and +5-moves screens (sonnet / low). QA: interruption tests (kill during save, clock changes) (sonnet / medium).

**Exit:** progress and lives survive kill/restart and clock changes; tests green.

**Status (2026-12-05) — built.** `client/src/meta/` (Clock, SaveService with atomic writes + `.bak`, LivesService, ProgressState, AttemptService with the attempt log and command-replay resume, AssistPolicy, SettingsState, AdsService + stub, BoosterInventory, `Meta` facade, `DataFingerprint`) — API and rules in `docs/tech/meta-layer.md`. Assist + spawn bias are in the core (`Match3Game.start(level, seed, plan)`), parity-tested against the Python reference (`golden_replays_m3.json`). UI: Khinkali bar, two-state fail popup, pause + quit confirm, S12 out of Khinkali, Settings (incl. the assist switch), cold-start resume, `SafeArea` helper; debug builds have DEV buttons (unlock all, +2 Whip +2 Wind) because no booster-tutorial level exists before M4. **Exit criteria met** headless (kill / restart, clock moves both ways, fault-injected saves, 330-event random walks with 100+ verified resumes) and by touch on the iOS Simulator (kill mid-round → same board, no Khinkali lost; countdown keeps running while closed). **Still open for M3's "done":** the owner's phone run-sheet (`docs/qa/m3-device-runsheet.md`), Android preset (T3), the iOS device preset (bundle id + Apple ID, T4), AdMob (M5; spike `docs/tech/ads-spike.md`), bug 015 (dropped-attempt toast text).

### M4 — Map of Georgia and the launch levels (owner Phase 4)
- UX + painter: map layout, fog, route, landmark placeholders, album screen (sonnet / medium).
- Developer: map scene, fog reveal, city unlocks, album, generator + bot harness in Godot (opus / high for the harness, sonnet / medium for map and album).
- Designer: templates, difficulty curves, boss orders; generate and tune the **~110 launch levels** (sonnet / medium).
- Cultural lead: research **Kartli and Mtskheta-Mtianeti** (launch regions not yet covered); the rest ahead of their updates (sonnet / medium; opus / high only for final Georgian copy).

**Exit:** the 3 launch regions are playable end to end with placeholders; the other 9 show as "coming soon"; bot pass rates are inside their bands at every assist level.

### M5 — Art, audio and ads (owner Phase 5)
- Painter: art bible, briefs + SVG for the **launch set** — 18 tiles, 3 obstacles, 4 specials, 11 landmarks, 3 hosts, the full map. Final art: an illustrator sets the style with key pieces, the rest is AI-tool-assisted and cleaned up (owner, Q26); production details fixed by M3.
- Animator: final VFX. Audio designer: audio bible, placeholder SFX, briefs for musicians (Q27).
- Developer: asset integration, AdMob rewarded + consent, performance on low-end Android.
- Cultural lead: final Georgian text for everything the player sees (opus / high); review all art.

**Exit:** content-complete build; ads work in test mode; performance targets met on the device matrix.

### M6 — Release preparation (added by the Team Lead)
QA device matrix and release checklist, store listings, age-rating questionnaire, privacy policy. Backend (cloud save, remote config; the 2026-12-03 ADR draft was deleted 2026-12-05 and is in git history) is **parked**: nothing in the owner's roadmap needs it. Revisit after soft launch.

### M7 — Region updates (after launch)
The other 9 regions, in batches, ending with Tbilisi as the finale. Each region: research → obstacle rules → ~30–40 levels → art → QA → store update.

## 8. Testing
- **Unit (developer):** every rule ID in `match-rules.md` → at least one GUT test; run with `godot --headless` from the CLI.
- **Cross-check:** the Python reference and GDScript core agree on the shared vectors (RNG, initial boards, scripted turns).
- **Bot (QA + designer):** pass-rate bands, soft-lock detection, Mandarin-Crate feasibility.
- **Device:** iOS Simulator by the agents; physical phones by the owner using QA run-sheets (owner, Q13). Minimum OS: iOS 16, Android 9 (owner, Q6).
- **CI:** ✅ private GitHub repo (owner, Q12) + `.github/workflows/tests.yml` runs the headless GUT suite and the Python rule tests on every push. M3 is committed locally on its branch and not pushed yet, so CI has not run on it.

## 9. Risks

| Risk | Impact | Mitigation |
|---|---|---|
| 430 levels to make and balance | schedule | launch with ~110 (owner, Q30); generator + bot gate |
| Complex obstacles (Sea Wave, Chili, Grapevine) | bugs, delays | only Grapevine is in the launch set; Sea Wave and Chili come with their region updates |
| Final art volume — agents can't paint finals | M5 blocked | launch set only (~40 pieces + map); artist + AI-tool mix chosen (Q26), details by M3; SVG placeholders meanwhile |
| Cultural errors in the item list | credibility | cultural-lead review in M1; native review of UNVERIFIED items (Q22) |
| Alcohol items (Kantsi, Wine goblet, Qvevri, Tamada) → PEGI 16 risk | audience reach | owner decided (Q1): keep as cultural objects, never show drinking, replace the Wine goblet; run the free IARC questionnaire early |
| Abkhazia as a playable region | some markets may object | owner's choice is recorded; markets decided in Q16 |
| Godot ads plugin maturity | M5 slip | spike in M3 |
| Lives timer vs device clock | exploits | timestamp rules in §5 + QA clock tests |
