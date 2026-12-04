# Design decisions

Format: **decision · why · alternatives considered.** Genre-standard first; novelty is spent on theme. Numbers have a home in a data file (`client/data/rules.json`, `economy.csv`/`economy.json`, `regions.json`, level files) and the reason is on the row here. Status: rows D-001..D-063 are the P0 draft; those marked **SUPERSEDED** were replaced by the owner spec (see the v0.2 section, which comes first in force). Open questions are at the end.

## Core rules (match-rules.md)

| id | decision | why | alternatives |
|---|---|---|---|
| D-001 ~~SUPERSEDED by D-100~~ | Board up to **9×9**, 4..9 per side, any cells maskable as holes; typical 7×7–9×9. | 9 columns on a 360 dp phone gives ~40 dp tiles, the genre norm; masks give level variety for free. | Fixed 8×8; 7×9 portrait-only; hex grid. |
| D-002 | Origin top-left, y down; gravity only downwards. | Simplest spec and fewest cascade surprises; matches every reference game. | Multi-direction gravity, sideways flow (later "twist" levels). |
| D-003 | Tile kinds are **region-agnostic slots 1..6**; the region theme maps slot → dish. | One rules set for every region; logic never knows about culture; content/art can change without touching levels. | Per-region enums; string ids in level files. |
| D-004 | **Swap-to-match** only; invalid swaps bounce back for free; specials are not tap-activated. | Genre-standard and what the target audience already knows. | Tap-to-blast (Toon Blast); free swaps that cost a move. |
| D-005 ~~SUPERSEDED by D-101~~ | 4-line → line piece **perpendicular** to the run; L/T/+ → bomb; 5+ line → colour burst; priority burst > bomb > line; max one special per group; no 2×2 piece. | Candy-Crush conventions, learnable in 3 levels; the priority order resolves every overlap. | Royal-Match style (rocket/propeller/2×2 piece); several specials per big group. |
| D-006 ~~SUPERSEDED by D-102~~ | **Bomb clears 5×5 once** (`bomb_radius` 2). | One-shot is far simpler to specify, animate and test than "3×3, fall, 3×3 again"; the Royal-Match TNT proves 5×5 is satisfying. | Wrapped-candy double 3×3; radius 1. |
| D-007 ~~SUPERSEDED by D-103~~ | Seven combos: burst+tile, line+line (cross), line+bomb (3-wide cross), bomb+bomb (7×7), burst+line, burst+bomb (convert then fire), burst+burst (board). | Each pair has a distinct, learnable payoff; tunable via `line_bomb_half_width`, `bomb_bomb_radius`. | Fewer, vaguer combos ("everything bigger"). |
| D-008 | A burst triggered by chain targets the **most frequent kind** (ties lowest id), not a random one. | Deterministic and testable; random target would need another RNG draw and makes replays fragile. | Random via misc stream; largest cluster. |
| D-009 | A crate takes **at most 1 damage per step**, from adjacent clears or a direct special hit. | Predictable for players ("work next to it"), trivial to test, immune to a huge bomb removing a crate in one step. | Damage per adjacent cell; per direct hit only. |
| D-010 | P1 blockers: **floor layer** (under a cell, hp 1–3), **crate** (piece, hp 1–3), **lock** (overlay, optional stretch). All static level data. | None needs diagonal-slide or portal gravity; each adds a distinct goal pressure (breadth / local pressure / precision). Names stay generic until `cultural-lead` themes them. | Immovable stones (need diagonal gravity), spreading blockers, drop-down "ingredient" goals (candidate for P2). |
| D-011 | Crates fall with gravity like any piece. | Keeps every segment contiguous; no special gravity rules. | Fixed crates. |
| D-012 | Holes split columns into **segments**; pieces never cross a hole; each segment has its own spawn edge. | Simple, deterministic, easy to test. | Portals; spawn only at the top row with pass-through; diagonal slide. |
| D-013 | RNG is **xorshift32** written out in the spec, two streams (fill, misc) per level run, test vectors included. | Python tools, GDScript and QA must produce identical boards; engine RNGs are not guaranteed stable across versions. | Godot `RandomNumberGenerator` (PCG); Mersenne Twister. |
| D-014 ~~SUPERSEDED by D-111~~ | The level file carries a fixed `seed`; a retry replays the same opening board. | Reproducible bugs, fair retries, easy QA. Perturbing per attempt stays possible (Q-03). | Random seed per attempt. |
| D-015 | Initial board: row-major fill with an anti-match candidate filter, accepted only if it has ≥1 valid move; tutorials use fully authored boards. | No pre-existing matches, never a dead start, deterministic. | Fill randomly then repair; always handcraft. |
| D-016 | `refill: "safe"` option (refill never completes a 3-run) for tutorial/easy levels. | Random cascades in the first minute teach the wrong lesson; a tuning knob for fairness. | Always random; "luck-free" everywhere. |
| D-017 | Win/lose is evaluated after the board settles; a goal met mid-cascade does not cut the cascade. | No truncated animations, scores stay fair. | Instant win. |
| D-018 ~~SUPERSEDED by D-104~~ | Leftover moves add `leftover_move` (100) score each on a win; P1 is score only. | Cheap, rewards efficiency, feeds star thresholds. | "Moves become specials" show (P2 presentation). |
| D-019 | No valid move ⇒ automatic, free shuffle (Fisher–Yates over movable pieces; crates/locks fixed; retry; re-roll fallback). | Players never see a dead board; deterministic. | Ask the player; cost a move; always re-roll. |
| D-020 | A move is charged when a valid swap is accepted; boosters cost no move. | Standard; keeps boosters from feeling like a trap. | Boosters cost a move. |
| D-021 ~~SUPERSEDED by D-105~~ | Score: 10 per piece, cascade multiplier +50% per step capped at 300%, flat bonuses for crates/floor/locks. | Simple to read; stars come from bot-measured percentiles. | Per-shape bonuses; exponential combos. |
| D-022 | Logic is synchronous and returns an **ordered event list with step/wave ids**; the view replays it. | The animator can time ripples per wave; replays and QA hashes are trivial. | Per-action callbacks; state diffs. |
| D-023 | A combo/booster *replaces* the match clear in step 1; matches made by the swap are re-detected in step 2 if they survive. | Removes double-resolution ambiguity. | Resolve both together. |

## Levels and difficulty (level-format.md)

| id | decision | why | alternatives |
|---|---|---|---|
| D-030 | One JSON file per level, grid encoded as strings (`.` `?` digits `a b c`), floor as a second grid, JSON Schema draft-07. | Readable, diffable, validated by tools, no code in levels. | Godot `.tres` (engine-locked, noisy diffs); CSV; tilemap editor. |
| D-031 ~~SUPERSEDED by D-112~~ | Regions have **30 levels** on a shared sawtooth template. | Enough to collect recipes/garments, small enough to bot-tune per region with a small team. | 15 (too short); 50+ (content cost). |
| D-032 ~~SUPERSEDED by D-113~~ | Six bands with human pass-rate targets and bot proxies (random / 70-30 mixed / greedy); calibrate to humans in the P1 playtest. | Numbers beat intuition; humans are not available yet. | Playtest-only; bot-only. |
| D-033 | Tune **moves** first, then goal counts, then blocker density; never with boosters. | Moves are the cheapest lever and can be live-tuned later without new art. | Tune goals first. |
| D-034 | Stars: `two` ≈ median and `three` ≈ 85th percentile of mixed-bot winning scores. | Average human lands near 2 stars. | Fixed multiples of goal. |
| D-035 ~~SUPERSEDED by D-113~~ | Seeds are picked so mixed-bot pass@seed matches the sweep (`level_020`: 2008 not 1020). | The shipped opening board must not be an outlier. | Ignore seed variance. |

## Meta layer (gdd.md)

| id | decision | why | alternatives |
|---|---|---|---|
| D-040 | Regions open **linearly** by clearing the previous finale; no star gate. | No soft paywall; stars never block the journey. | Star gates (monetisation pressure). |
| D-041 ~~SUPERSEDED by D-120~~ | 6 recipes per region, one per tile, unlocked at levels 5/10/15/20/25/30. | Ties the collection to the tiles you play with; first reveal at L5 is the FTUE payoff. | Random drops; tile-count thresholds; ingredient hunts. |
| D-042 ~~SUPERSEDED by D-120~~ | 5 garment pieces per region: 3 from progress (L10/20/30), 2 mastery pieces from stars (60/80 of 90). | Every finisher gets a wearable outfit; stars give a replay reason without gating progress. | All via stars (frustrating); all via progress (no replay); random drops (dark pattern); IAP. |
| D-043 | Garments and recipes are **cosmetic/content only and never sold**. | Cultural respect; no pay-to-win. | Garment packs; subscriptions. |
| D-044 ~~SUPERSEDED by D-120~~ | Default: garments may be mixed per slot across regions (pending `cultural-lead`, Q-04). | Dress-up fun; the set-completion bonus rewards authentic outfits. | Locked per-region outfits. |

## Economy and monetisation (economy.md)

| id | decision | why | alternatives |
|---|---|---|---|
| D-050 ~~SUPERSEDED by D-130~~ | One soft currency (**coins**); lives are a separate meter; stars are progress. | Transparent prices; removes the usual premium-currency obfuscation. | Gems + coins. |
| D-051 ~~SUPERSEDED by D-131~~ | 5 lives, +1 per 25 min; a life is lost on a failed attempt (not at level start); **L1–10 never cost a life**. | Fairer than charge-at-start; FTUE is pressure-free. 25 min ≈ standard 30 but slightly friendlier. | Charge at start; 30 min; infinite early lives. |
| D-052 ~~SUPERSEDED by D-132~~ | Rewarded ads only, always opt-in, none before L11; **no interstitials**; purchase offers from L15. | Pillars and no-dark-pattern rule; interstitials hurt ratings. | Interstitial every N levels (higher revenue, rejected for v0). |
| D-053 ~~SUPERSEDED by D-132~~ | Continue = +5 moves for 30 coins, 50 for a second, max 2 per attempt (or an ad once). | Gives a real second chance without an endless sink. | Escalating price; single continue. |
| D-054 ~~SUPERSEDED by D-133~~ | A visible assist: after 4 failed attempts a free Hammer is offered once per level. | Gentle and honest. Hidden dynamic difficulty is explicitly rejected. | Hidden rubber-banding. |
| D-055 ~~SUPERSEDED by D-132~~ | Daily login pauses on a missed day instead of resetting. | Anti-FOMO; no loss framing. | Streak reset. |
| D-056 ~~SUPERSEDED by D-130~~ | First-clear coins by band 5/10/10/15/25/60, stars +3/+5, recipe +20, region +150; boosters 40/50/60. | Free path ≈ 800 coins per region ≈ 19 per attempt; Hammer ≈ 2.7 medium clears (economy.md §3). First guesses. | — |
| D-057 ~~SUPERSEDED by D-130~~ | Starter pack at L15, one-time, no timer. | A fair value offer; no urgency pressure. | Limited-time bundles. |

## FTUE and scope

| id | decision | why | alternatives |
|---|---|---|---|
| D-060 ~~SUPERSEDED by D-140~~ | First 10 levels teach one thing each (swap · goals · match-4 · use it · bomb · floor · breather · burst · combo · challenge); authored boards and hints on L1–5; reward moments at L5 (recipe) and L10 (garment). | Learning by doing; two meta payoffs inside ten minutes. | Text-heavy tutorial; pop-up sequence. |
| D-061 ~~SUPERSEDED by D-140~~ | P1 prototype region = Kakheti (working), Hammer is the only booster, lock is stretch, lives stubbed. | Smallest slice that proves feel, specials, blockers and the non-swap command path. Fallback region Adjara if wine content is blocked (Q-01, Q-02). | Adjara first; no boosters; all blockers. |
| D-062 | Reference simulator, bot and 57 executable acceptance tests live in `docs/design/tools/` and are part of the spec. | Prose alone hides ambiguity; the developer ports the tests, QA reuses the bot. | Prose-only spec. |
| D-063 | All rule numbers in `rules-constants.json`; the validator falls back to a built-in JSON Schema subset if `jsonschema` is missing and refuses unknown keywords. | CLAUDE.md rule 3; no global installs. | Hardcode; require `pip install`. |


## v0.2 — owner decisions and reconciliation (2026-12-03; these win over the rows above)

| id | decision | why / source | alternatives |
|---|---|---|---|
| D-100 | Board max **8 columns × 9 rows** (min 4); masks allowed. Supersedes D-001 and the UX 7-column cap (UX open question 3). | Owner Q15. 8 columns on a 390 pt phone ≈ 44 pt tiles in the 430 pt content column. | 9×9 (rejected by owner); 7 columns (UX proposal). |
| D-101 | Special shapes, priority **5-line > L/T > 4-line > 2×2 > 3**: 4-line → `line_h/line_v` (display name **Arrow / ისარი**, ids unchanged), **2×2 → `falcon`**, L/T → `bomb`, 5-line → `color_burst` (Tamada). | Owner spec §4; Q29 rename; owner message on the Arrow name. | Falcon above 4-line (rejected: genre order keeps longer lines stronger). |
| D-102 | `bomb_radius` **1** (3×3). Supersedes D-006. | Owner spec §4. | 5×5. |
| D-103 | Combos kept genre-standard, bomb+bomb 5×5 (`bomb_bomb_radius` 2) because the bomb shrank; added Falcon combos: falcon+falcon = 3 targets, falcon+line = line through the target, falcon+bomb = 3×3 at the target, burst+falcon = all tiles of its kind become Falcons. | Not in the owner spec → **needs owner review in M2**. Mirrors the Homescapes plane family. | Falcon combos giving only "bigger Falcon". |
| D-104 | Falcon targeting is deterministic: goal blockers (lowest hp) → goal tiles (most needed, lowest row) → seeded `misc` pick. Only the last step draws. | TECHNICAL_PLAN §4; keeps replays/bots reproducible. | Pure random; always the most frequent tile. |
| D-105 | Score per piece **20** (3-match = 60, Candy-Crush scale), crate 100, floor 40, lock 30, leftover move 100, cascade +50 % cap 300 %. Supersedes D-021 numbers. | Bot runs: at 30–50 per piece the owner's example (3,500 in 20 moves) is trivial; at 20 it lands in the easy band with 5 tiles. | 10 (3,500 unreachable). |
| D-106 | Weighted spawn: level `spawn.weights` (integers 1..20, aligned with `tile_pool`, default uniform); draw `rand_int(Σw)` then walk the candidates (R-021b). Goal-aware bias, ingredient spawning, assist level are **reserved fields** (S-19), specified in M2. | TECHNICAL_PLAN §2a system 3. | Float weights (platform drift); a separate RNG stream. |
| D-107 | **Hint**: after 5 s idle highlight the best-valued valid move (combo 1000, else cells in step-1 groups + 3 per special created; first in enumeration order); pure, no RNG draw. | TECHNICAL_PLAN §2a system 2; draws would break replays. | Random valid move (needs RNG); hint on a timer that repeats animations. |
| D-108 | Initial fill avoids 2×2 squares in every milestone (not only when Falcon is on). | A level then opens with the same board in M1 and M2; reference boards stay valid. | Filter only in M2 (boards would change). |
| D-109 | `rules.json` `features.specials/boosters/blockers` gate M2 content; M1 = all false. Squares are not matches in M1. | The developer builds M1 without specials; pass rates are tuned for what ships. | One build with everything on. |
| D-110 | Boosters: **Chokha Whip** (= Hammer, any 1 piece, crate −3) and **Mountain Wind** (= manual shuffle R-142, even with moves left); no move cost; earned only. | Owner spec §4, Q23. | Keep the P0 five boosters (cut). |
| D-111 | Retries: M1 replays the same seed; from M3 retries draw from the level's vetted seed pool (assist input). Resolves Q-03. | TECHNICAL_PLAN §2a. | Random seed per attempt. |
| D-112 | Levels are per **city round**: `client/data/levels/<region>/<city>/round_NN.json`, id `<region>.<city>.<NN>`, `round_type` score/drop/clear/boss, 10 rounds per city, defined in `regions.json`. Supersedes D-031. | Owner spec §1/§3. | Global numbering. |
| D-113 | Bot proxies: random, **casual** (new: 75 % biggest step-1 match, no cascade foresight), mixed (70 % greedy), greedy (sees the cascade). The **casual** bot is the primary human proxy for score rounds; greedy/mixed are ceilings (they are far too optimistic because they simulate refills). Pass@seed must be within ±8 pts of the sweep. | Measured: on the same level casual passes 70–95 % while mixed passes 100 %. | Tune on mixed (levels would be unwinnable for humans). |
| D-114 | Scoring rounds 1–3: one score goal, no blockers; stars from casual-bot winning scores (median / 85th percentile). Sagarejo 1 is a `tutorial` (safe refill, 25 moves, 3,500); round 1 of every later city is a `breather` after the previous boss. | Owner §3 warm-up; band table. | Fixed 20 moves for all. |
| D-120 | Meta: album per region (3 dishes + 3 attire), cards unlock by cumulative matches of the tile (proposal 100); recipes/garments never sold, no dress-up screen. Supersedes D-041–D-044. | Owner Q19, Q4. | Unlock by city. |
| D-130 | **No currency, no coins, no IAP.** Supersedes D-050, D-053, D-056, D-057 and UX-5. | Owner Q20/Q23. | Coins (cut). |
| D-131 | **3 Golden Khinkali**, +1 per 20 min (timer runs while closed), −1 only on a fail; winning free; quitting free before the first move, a fail after it. Supersedes D-051 (no 10-round grace). | Owner spec §5, Q14, Q14b. | 5 lives / 25 min. |
| D-132 | Rewarded ads only: +1 Khinkali when out; **+5 moves once per round** on the fail screen. No interstitials; nothing required. | Owner spec §5, Q2. | Continue for coins (cut). |
| D-133 | Help-only DDA is approved; spec in M2 (guardrails in TECHNICAL_PLAN §2a). Supersedes D-054's "hidden difficulty explicitly rejected" in favour of a capped, deterministic, never-ads-linked assist. | Owner Q33. | None. |
| D-140 | M1 = 10 Kakheti score levels: Sagarejo 1–3, Gurjaani 1–3, Sighnaghi 1–3, Telavi 1. | Team Lead task. | — |

### Player-text and naming
All player-facing text is Georgian and owned by `cultural-lead`; this folder uses internal English ids only. Special display names: Arrow/ისარი confirmed for `line_h/line_v`; others per the string table.

### UX decisions copied from `docs/ux/flows.md` (those that touch design)
| id | UX decision | status in design |
|---|---|---|
| UX-3 | Both drag-swap and tap-tap-swap | Compatible: rules take `swap(from, to)`; tap-tap sends the same command. |
| UX-4 | Life spent on fail/quit, not at level start | Matches owner Q14b; economy.md §1. |
| UX-5 | One soft currency | **Superseded** by D-130. |
| UX-6 | Close X on every offer from frame one; no urgency timers except real life regen | Adopted (economy.md §4). The "no offers before level 4" clause is void: the +5 moves ad is only offered on a fail. |
| UX-8 | Language picker | **Superseded**: Georgian only (Q32). |
| UX-9 | No all-caps / letter-spacing for ka | Adopted for all copy. |
| UX-10 | Play-based, skippable, replayable tutorial; round 1 opens directly | Adopted (gdd.md §5). |
| UX-11 | Fail screen reports how close the player was; continue offers never pushed early | Adopted; coin prices removed; the ad is the only offer. |
| UX-12 | Collection items cosmetic only | Adopted (D-120). |
| UX-14 | Mid-level state saved per move; kill/crash offers Resume | Compatible with the deterministic logic; M3. A resume is not a quit. |
| UX board cap | 7 columns at ≥44 pt | **Superseded** by D-100 (8×9); UX to re-check tile size. |

## Open questions
| id | question | needed by |
|---|---|---|
| Q-14 | Combo table incl. Falcon combos (D-103) — owner review. | M2 |
| Q-15 | Falcon destroys one tile (owner spec). Genre planes hit several; keep one? | M2 playtest |
| Q-16 | Is the +1 Khinkali ad uncapped per day (proposal) and is the +5-moves ad offered only near a win? | M3 |
| Q-17 | Album unlock rule (cumulative 100 matches) — owner / cultural lead. | M4 |
| Q-18 | Free-fail grace in rounds 1–3 of the first city (FTUE) — owner. | M3 |
| Q-19 | The bot-to-human mapping (casual bot) must be calibrated with real players before the pass-rate targets are trusted. | M1 playtest |
