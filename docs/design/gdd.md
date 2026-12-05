# Game Design Document v0.2 — *Tastes & Colors of Georgia*

The owner's scenario [`owner-spec.md`](owner-spec.md) is the source of truth for story, map, regions, tiles, obstacles, round structure, specials, boosters, lives and ads; this file does **not** repeat it. It keeps only what the spec leaves open. Companion specs: [`match-rules.md`](match-rules.md) (rules v0.2), [`level-format.md`](level-format.md) (format v2), [`economy.md`](economy.md), [`decisions.md`](decisions.md). The game is **Georgian only**; this file uses internal English ids and names, and the cultural lead writes every player-facing text. Cultural content is UNVERIFIED until `cultural-lead` signs it off.

## 1. Core loop (what the spec implies, made explicit)
- **Seconds:** swap two adjacent pieces to make a line of 3+ (rules §4–§6); matches clear, pieces fall, refills come from the seeded stream, cascades multiply the score.
- **Round (1–3 min):** reach the round goal within the move limit. Win → next round of the city. Fail → −1 Golden Khinkali, progress stays (spec §1). One free +5-moves ad per round on a near-miss.
- **City / region:** 10 rounds clear a city (landmark appears on the map); a region's cities in order; the 12th "region" (Tbilisi) is the finale. Launch = Kakheti, Kartli, Mtskheta-Mtianeti, 11 cities, 110 rounds.

## 2. Round types (spec §3 → data)
| rounds | `round_type` | goal | M1/M2 |
|---|---|---|---|
| 1–3 | `score` | one score target in N moves | **M1** (10 levels built) |
| 4–6 | `drop` | bring ingredient items (e.g. Shoti bread, Chokha) to the bottom row | M2 (goal type, item piece, ingredient spawning) |
| 7–9 | `clear` | break all Qvevris / cut all Grapevines / drop all River Cobblestones | M2 |
| 10 | `boss` | the city host's order: 2–3 goals mixed (collect X, collect Y, break Z) in a move limit | M2 |

Difficulty rhythm per city: round 1 is the **breather** after the previous city's boss; 2–3 easy; 4–9 medium rising; 7–9 may spike; 10 finale. Human pass-rate targets and the bot workflow are in `level-format.md`.

## 3. Region progression
A region opens when the previous region's last city is complete (linear; no star gate, no ad gate). A city opens when the previous city's boss is beaten. Each region has: 6 tiles (3 dishes + 3 attire, `tiles.json`), one unique obstacle (`regions.json`), one boss host per region (a different order in each city; Q25), a landmark per city. Obstacle goals echo the culture (Grapevine in Kakheti, Qvevri in Kartli, River Cobblestone in Mtskheta-Mtianeti); their exact rules are the M2 spec. Theme ideas pass through `cultural-lead` before they are final.

## 4. Meta layer
- **Album** (Q19): per region one page, 3 dishes + 3 attire items with a short fact. An item's card unlocks when the player has matched that tile a cumulative number of times (proposal: 100) — "play with it, then learn it". Why the player cares: a completed page is the visible record of the journey, and the Festival in Tbilisi is built from the pages.
- **Festival of Georgia** (story goal): the finale at Tbilisi shows the collected dishes (supra table) and attire (parade); pages not completed stay as empty spots. Presentation is M4/M5.
- **Boosters** are the only tangible reward (economy.md §2). No dress-up screen (Q4 obsolete); recipes/garments are album content, never sold, no gameplay bonus (UX-12).

## 5. FTUE — first ~10 minutes (Sagarejo rounds 1–5; one idea at a time)
| t | step |
|---|---|
| 0:00 | Open straight into round 1 (no sign-in, no ads). 7×8 board, 4 tiles, hand hint (`tutorial.hint`), goal: score. Learn: swap, match-3, move counter. |
| 1:30 | Round 2: bigger board, 5 tiles; the idle **hint** (R-145) is demonstrated by waiting. Learn: cascades and score. |
| 3:00 | Round 3: guided 4-match → **Arrow**; then a guided 2×2 → **Falcon** (M2). |
| 5:00 | Round 4 (first drop round, M2): a guided ingredient; **free Chokha Whip** at its tutorial. |
| 6:30 | Round 5: **free Mountain Wind** at its tutorial (a staged dead board). |
| 8:00 | Rounds 6–7 consolidate; the first Grapevine appears in round 7. |
| 10:00 | Map: city 1 progress and fog; first Khinkali meter explanation (M3). |
In M1 only the first two rows exist. **Lives count from round 1** (owner Q35, 2026-12-04: no free fails). What protects a beginner instead: Sagarejo 1–3 carry a move buffer (26 / 20 / 22 moves, D-312), round 1 has `refill: safe`, a scripted hint and no assist, a loss can be rescued with the +5-moves ad, and the fail screen and the first 0-Khinkali screen show the ad and the 20-minute timer as equal choices (economy.md §4). The Khinkali meter is explained at the first fail, not at minute 10.

## 6. Monetisation
Rewarded ads only; rules, caps and the dark-pattern list in `economy.md` §5.

## 7. Scope per milestone
M1 core + 10 Kakheti score levels · M2 specials, combos, boosters, the 3 launch obstacles, drop and boss goals · M3 Khinkali, saving, DDA assist · M4 map, 110 launch levels · M5 art, audio, ads (TECHNICAL_PLAN §7).
