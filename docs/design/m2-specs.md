# M2 wave 2 specs — boss orders, goal-aware spawn bias, DDA assist, Chili Pepper and Sea Wave

Status: **partly superseded / mixed.** §2 spawn bias and §3 assist are **current and built** (Python reference and client, M3). §1 boss orders are **future (M4, level authoring)**; §4 Chili and Sea Wave are **approved, future (M7, built only in the Samegrelo / Adjara updates)**. Detail: **§2 spawn bias and §3 assist are implemented in the Python reference** (M3 wave A, 2026-12-05: `sim.py`, `validate_levels.py` S-38/S-39, `bot.py`, tests T-310..T-316 and T-320..T-329 in `test_rules.py`, `rules.json` blocks, level format v4). §1 boss, §4 Chili and Sea Wave remain **SPEC ONLY**. Owner: `game-designer`. Extends [`match-rules.md`](match-rules.md) (`R-0xx`/`R-1xx`), [`obstacles.md`](obstacles.md) (`R-2xx`) and [`level-format.md`](level-format.md) v4. This file owns **`R-3xx`** (§1 R-300.., §2 R-310.., §3 R-320.., §4 Chili R-330.., Sea Wave R-340..) and **`T-3xx`**. The obstacle ids `R-26x`/`R-27x` that `obstacles.md` reserved are superseded by R-33x/R-34x here, so the families do not collide with `R-2xx`.

Conventions: every number is a key in the **proposed `rules.json` block** at the end of each section (merge into `client/data/rules.json` when implemented); player text is string keys only (cultural-lead writes the Georgian); cultural items marked UNVERIFIED until the accuracy check. A feature is **gated by level content** (a level without the new fields behaves exactly as today).

Plain-language summaries for the owner are marked **For the owner** (§4, both approved: Q39, Q40). §1–§3 are for the developer and QA.

---

## 1. Boss orders (round 10, "the City Host") — FUTURE, M4

A boss order is **not a new goal type**. It is a level with `round_type: "boss"`, **2 or 3 goals from the existing set** (R-123 already allows 1..3), plus presentation metadata for the host. All goals must be complete to win, in any order.

### 1.1 Level JSON (additive, format v3)

```json
"round_type": "boss",
"band": "finale",
"boss": { "host": "kakheti", "order_key": "boss.kakheti.sagarejo.order" },
"goals": [
  {"type": "collect_tile", "kind": 1, "count": 24},
  {"type": "collect_tile", "kind": 4, "count": 16},
  {"type": "clear_blocker", "blocker": "vine"}
]
```

| field | meaning |
|---|---|
| `boss.host` | host id = the **region id** (Q25: one host per region, 12 in all). Keys the portrait and the string family `boss.<host>.name / .greet / .win / .lose` |
| `boss.order_key` | string key of the order sentence for **this city** (a different order in every city, Q25) |
| `goals[]` | the order lines, **in HUD order** = file order |

`boss` is runtime metadata only: no rule reads it except the HUD and the validator.

### 1.2 Rules

| id | rule | tests |
|---|---|---|
| R-300 | **A boss order is the level's goal list.** Win, lose and goal progress are exactly R-120..R-127; nothing changes in the logic. All goals complete at the R-124 ① check ⇒ win (reaching the last line with the last move wins); `moves_left == 0` with any line open ⇒ lose; the +5 moves ad (R-127) is offered as for any level. | T-300 T-301 T-302 |
| R-301 | **Order lines are independent and sticky** (R-123): finishing one line never regresses, and a line finished early stays done while the player works on the others. Exception inherited from R-243: a `vine_limit` line is a condition re-checked every step. | T-303 |
| R-302 | **Shape of an order** (validator S-31..S-35): 2 or 3 goals; **no `score` goal** (a score line adds no culture and double-counts the same moves; stars still come from `stars` thresholds); at least one `collect_tile` line (the host asks for food or attire) **and** at least one obstacle line (`clear_blocker`, `drop_ingredient`, `vine_limit`) of the **region's own obstacle** (Kakheti vine, Kartli crate/Qvevri, Mtskheta-Mtianeti `drop_ingredient` with the river stone); collect lines name **distinct** kinds that are in `tile_pool`; `moves` between `boss.moves_min` and `boss.moves_max`. | validator |
| R-303 | **Effort budget** (S-34): `Σ collect counts / moves ≤ boss.collect_per_move_max` (2.4). Why: one clean 3-match yields at most 3 tiles of one kind, and with a 5-kind pool only ~2/5 of all cleared tiles are on-order; the owner's example (30 + 20 tiles, 25 moves = 2.0/move) sits under the cap. | validator, bot |
| R-304 | **Difficulty target = the `finale` band** (level-format: casual bot 30–42 %, human 30–40 %), measured with the bot **at assist level 0** and bias at the authored value. Tune order: `moves` first, then counts, then pool size. After the boss comes round 1 of the next city (a `breather`): a boss never directly precedes another hard level. | bot |
| R-305 | **Within a region the orders grow slowly and differ.** Across a region's cities the total order effort (`Σ collect + 4 × obstacle units`) rises by at most `boss.city_growth_pct` (10 %) per city, and two cities of one region differ in **at least two** of: collected kinds, obstacle line type/size, board mask. Plan per city in §1.5. | review |
| R-306 | **Falcon and bias work unchanged** (R-0F1 picks goal blockers, then the most-needed goal tile; §2 bias uses the same "still needed"). With several lines open the Falcon still follows the **goal order** of the file, so the author puts the line that is hardest to progress by hand first. | T-304 |
| R-307 | **HUD needs** (for `ux-ui-designer`/`animator`, no new logic events): (a) **order card** on level start: host portrait + speech bubble (`order_key`) + one chip per line with icon and target, tap to start; (b) in play: the host portrait stays in the top bar, chips in file order with `current/target`, a done chip gets a tick and the host reacts (`goal_progress.completed`); (c) a `vine_limit` line shows `vines/max` and may un-tick; (d) the fail screen lists each line's `current/target` (already in `level_lost.goals`); (e) the win screen plays `boss.<host>.win`. No timer, no extra currency. | UX |
| R-308 | **Event additions:** `level_started` gains optional `boss {host, order_key}` (absent on ordinary levels). Nothing else. | T-305 |
| R-309 | **Never an unfair supply:** every `collect_tile` count must be reachable (S-35: `count ≤ cells × refills-bound`, same test as score levels, plus the kind must be ≥ 1 of the pool), every drop line obeys S-26/S-27, every vine/crate line obeys S-24/S-25. | validator |

### 1.3 Proposed `rules.json` block (future, M4: not yet merged)

```json
"boss": {
  "min_goals": 2, "max_goals": 3,
  "collect_per_move_max": 2.4,
  "moves_min": 18, "moves_max": 30,
  "city_growth_pct": 10
}
```

### 1.4 Worked examples (one per launch region; **starting values, the bot tunes them**)

Kinds are `tile_pool` slots (`tiles.json`): Kakheti 1 Churchkhela, 4 Kantsi; Kartli 1 Khabizgina, 6 Dagger; Mtskheta-Mtianeti 1 Khinkali, 4 Shield. Hosts are proposals for **cultural-lead** (UNVERIFIED).

| | Kakheti — `kakheti.sagarejo.10` | Kartli — `kartli.kaspi.10` | Mtskheta-Mtianeti — `mtskheta_mtianeti.dusheti.10` |
|---|---|---|---|
| host | Tamada (owner's example) | a Qvevri master (potter) | a Khevsur elder |
| pool | [1,2,3,4,5] | [1,2,3,4,6] | [1,2,3,4,5] |
| moves | 24 | 24 | 24 |
| goal 1 | `collect_tile` kind 1 × 24 | `collect_tile` kind 1 × 22 | `collect_tile` kind 1 × 22 |
| goal 2 | `collect_tile` kind 4 × 16 | `collect_tile` kind 6 × 14 | `collect_tile` kind 4 × 14 |
| goal 3 | `clear_blocker` `vine` (all; 4 start vines, `vine_cap` 8) | `clear_blocker` `crate` (all; 8 Qvevri `b`, mid rows) | `drop_ingredient` item 1 × 3 (river stones; 2 on the board at start, 1 scheduled `after_move` 8) |
| Σ collect / moves | 40 / 24 = 1.67 | 36 / 24 = 1.50 | 36 / 24 = 1.50 |
| refill | `random` | `random` | `random` |
| order key | `boss.kakheti.sagarejo.order` | `boss.kartli.kaspi.order` | `boss.mtskheta_mtianeti.dusheti.order` |

The owner's literal order (30 Churchkhela + 20 Kantsi + 10 Qvevri in 25 moves, 2.0/move) mixes Kakheti items with the Kartli obstacle; in the game each region's boss uses **its own** obstacle (R-302). The 30/20/10 scale is the **ceiling** for a late city (e.g. Mtskheta in Kartli), not the first one.

### 1.5 Variety plan (R-305)

`C` = collect line, kinds are slots. Obstacle line varies as shown. (Counts per city come from the tuning pass.)

| region | city | order shape |
|---|---|---|
| Kakheti | Sagarejo | C1 + C4 + cut all vines |
| | Gurjaani | C3 + C6 + `vine_limit` ≤ 3 |
| | Sighnaghi | C1 + C2 + C5, plus vines (3 lines, vines in the long-run board mask) — collect lines smaller |
| | Telavi | C4 + C5 + cut all vines on a tight mask |
| Kartli | Kaspi | C1 + C6 + break all Qvevri (hp 2) |
| | Gori | C3 + C5 + Qvevri (mixed `a`/`b`) |
| | Khashuri | C2 + C4 + Qvevri + 1 drop item |
| | Mtskheta | the 30/20/10 order (ceiling) |
| Mtskheta-Mtianeti | Dusheti | C1 + C4 + drop 3 river stones |
| | Tianeti | C3 + C6 + drop 4 river stones |
| | Stepantsminda | C2 + C5 + drop 4 stones with narrow columns |

### 1.6 Tests

| id | case |
|---|---|
| T-300 | the three worked boss files validate (S-31..S-35) and play to a win in the bot |
| T-301 | a board with one line open and `moves_left` 0 loses; `level_lost.goals` lists every line |
| T-302 | the last line completed by the last move wins (R-125) |
| T-303 | lines done in any order give the same win; a done line does not regress when later steps change the board |
| T-304 | Falcon with two open lines targets in file-goal order (R-0F1) |
| T-305 | `level_started.boss` present on a boss level and absent on a score level |
| T-306 | validator rejects: 1 goal; 4 goals; a `score` goal; two lines of one kind; a kind not in the pool; no obstacle line; `Σ collect / moves > 2.4` |

---

## 2. Goal-aware spawn bias

Defines `spawn.goal_bias` (live since M3, level format v4). It gives refills a **small, capped, deterministic** lean toward the kinds the open `collect_tile` goals still need. It is a nudge that reduces dead refills, never a delivery.

### 2.1 Rules

| id | rule | tests |
|---|---|---|
| R-310 | **Data:** `spawn.goal_bias = {"extra": 0..3}` (optional; omitted = 0 = off). `extra` is the author's bonus weight. The validator rejects it on `tutorial` levels (S-38) and when the level has no `collect_tile` goal. | T-310 |
| R-311 | **Where it applies:** **refills only** (R-060, R-061). **Never** the initial fill (the opening board stays a pure function of seed and weights, so the pass-rate sweep, the assist seed pool and the reference boards keep their meaning) and never a shuffle or re-roll (R-142/143). Scheduled ingredient spawns (R-217) consume no draw and are not affected. | T-311 |
| R-312 | **Need snapshot.** At the start of each refill (after the step's `goal_progress`, before the first `tiles_spawned`), for every kind `k` with an incomplete `collect_tile` goal: `need[k] = target − current`. A kind is **biased** iff `need[k] ≥ spawn_bias.min_need` (4). One snapshot serves all draws of that refill (the draw order of R-060 does not change the weights mid-refill). | T-312 |
| R-313 | **Effective weight:** `w'[k] = min(w[k] + e, weights.max)` for each biased `k` that is in the pool, else `w[k]`, with `w[k]` the static `spawn.weights` entry (default 1) and `e` the **effective extra** (R-314, R-315). The draw is R-021b with `w'` instead of `w`: one `fill.rand_int(Σw')` per tile — **the number of draws per refill is unchanged**; only the values differ. Under `safe` refill (R-061) the same `w'` is used in the weighted draw **over the candidate list**; a biased kind that is not a candidate simply has no effect, and the whole-pool fallback uses `w'` too. | T-110(extended) T-313 T-314 |
| R-314 | **Lift cap (anti-trivial).** Let `N` = the biased kinds. If `Σ_{k∈N} w'[k] / Σ w'  −  Σ_{k∈N} w[k] / Σ w  >  spawn_bias.max_lift_pp / 100`, lower `e` by 1 and re-check, until the inequality holds or `e = 0` (compare by cross-multiplication in integers, never floats). So the on-order kinds can gain at most **20 percentage points** of draw probability. Example: 5 equal kinds, one biased: `e = 1` lifts 20 % → 33.3 % (+13.3, allowed), `e = 2` → 42.9 % (+22.9, reduced to 1). | T-314 |
| R-315 | **Effective extra** `e = min(spawn_bias.extra_max, author_extra + assist_extra)`, where `assist_extra` comes from the DDA assist level (§3, R-323). `extra_max` = 3 (then R-314 may reduce it). | T-315 |
| R-316 | **Auto-off:** a kind stops being biased when its goal completes (`need ≤ 0`) or its need falls below `min_need`; a level with all collect lines complete has `e` irrelevant. Bias never looks at the board (no look-ahead), never creates or avoids a specific match, and never touches `ingredient`/obstacle goals. | T-312 |
| R-317 | **Guardrails against trivial levels** (design process, checked by the bot, not by rules): (a) the bot sweep with bias on must stay within the level's band: casual pass rate ≤ band top **+ 5 points**; if not, cut moves, not the bias; (b) a level's author `extra` ≤ 1 by default; 2–3 only through the assist (§3); (c) bias is off on `tutorial` and `breather` rounds by validator; (d) the bot reports pass rate at `e` = 0 and at the authored `e`, and the difference must be ≤ 8 points. | bot |
| R-318 | **Replay:** `level_started` carries the effective `bias_extra` (with `assist`, R-324). Same level + seed + assist + commands ⇒ same boards. | T-316 |

### 2.2 Interaction summary

| other feature | interaction |
|---|---|
| `spawn.weights` (static) | additive: `w' = w + e` on needed kinds, clamped to 20; an author can make a kind rarer *and* needed — the sum is what draws use |
| `refill: "safe"` | filter first, weights second (as today); bias only reweights surviving candidates |
| ingredient schedule | untouched (no draw) |
| Falcon | independent: Falcon picks from the board, bias from the refill |
| boss orders | works per line; a vine/crate/drop line has no kind to bias |
| DDA | adds `assist_extra`, still limited by R-314 |

### 2.3 `rules.json` block (merged, live)

```json
"spawn_bias": { "extra_max": 3, "min_need": 4, "max_lift_pp": 20 }
```

### 2.4 Tests

| id | case |
|---|---|
| T-310 | `goal_bias` absent or `extra` 0 ⇒ boards identical to today (golden fixtures unchanged) |
| T-311 | initial board identical with and without bias; a shuffle does not read bias |
| T-312 | snapshot uses `target − current`; a kind with need 3 is not biased; a completed goal switches its bias off |
| T-313 | **vector:** pool `[1,2,3]`, uniform weights, kind 1 needed, `e = 1` ⇒ weights `[2,1,1]`, seed 1, eight draws = `1,3,2,3,3,1,3,1` (the uniform vector stays `2,3,2,2,2,3,1,1`; weights `[3,1,2]` stay `1,3,3,1,1,1,2,2`) |
| T-314 | cap: 5 equal kinds, one biased, `e = 2` is reduced to 1; two biased, `e = 2` is reduced to 1; integer compare |
| T-315 | author 1 + assist 2 = 3, capped by `extra_max` and then by R-314 |
| T-316 | same level + seed + assist + commands twice ⇒ identical event lists |

---

## 3. DDA assist (help-only, deterministic)

Reconciles TECHNICAL_PLAN §2a / Q33 / D-133 with the replay rule D-014/D-111. **Built in M3; tuning of the pools and `bias_extra` is M4 (D-319).** Principle: the assist is a **pure function of data the save already holds**; nothing random, never harder, never linked to ads, always logged.

### 3.1 Rules

| id | rule | tests |
|---|---|---|
| R-320 | **Input:** `fail_streak` = the number of **consecutive fails on this level** (stored per level in the save; +1 on a fail as economy.md defines it — leaving the fail screen without using the +5 offer, or quitting after the first move; reset to 0 on a **win**, including a win after the +5 ad). Nothing else is an input: not ads watched or declined, not time played, not purchases (there are none), not other levels. | T-320 T-326 |
| R-321 | **Assist level** `A = 0..3`, decided **once, when an attempt starts**, from `fail_streak`: `0–1 fails → A0`; `2 → A1`; `3–4 → A2`; `≥5 → A3` (`assist.thresholds`). Frozen for the attempt (no change mid-run, even after the +5 ad). Monotone: `A(n+1) ≥ A(n)` for every streak. | T-320 T-321 |
| R-322 | **What each level adds (cumulative, help only):** **A1** a friendlier opening board (R-325); **A2** + `assist_extra` = 1 on the spawn bias (§2) and the hint shows sooner (`hint_idle_ms` 3000, a view-only constant, R-145 stays pure); **A3** + `assist_extra` = 2, + `assist.extra_moves` bonus moves (below), hint after 1500 ms. **Extra moves** (A3 only): `ceil(moves × assist.extra_moves_pct / 100)` capped at `assist.extra_moves_cap` (3), added to the starting `moves`; the leftover-move bonus (R-072) counts only `moves_left − assist_moves` (min 0), so assist cannot buy stars. Stars thresholds are unchanged. | T-322 T-323 T-324 |
| R-323 | **Mapping to bias:** `assist_extra = assist.bias_extra[A]` = `[0, 0, 1, 2]`; the combined `e` is capped by R-315 and R-314. | T-315 |
| R-324 | **Replay fields.** `level_started.assist` becomes the level `0..3` and gains `seed` (the **run seed actually used**), `base_seed` (file seed), `bias_extra` (effective `e`) and `moves` (effective). Replays and bug reports are therefore `(level id, run seed, assist, commands)`; the **file `seed` never changes**, and the logic never reads `fail_streak` directly. | T-325 |
| R-325 | **Seed selection (retries).** `assist.seeds` in level data = list of `{seed, rate}` with `rate` = casual-bot pass rate measured offline for that seed (the bot's seed sweep). Attempt 1 uses the file `seed`. For a **retry**, eligible = seeds with `rate` within ±4 points of the level's median rate (**neutral**, used at A0) or ≥ median + 5 points (**friendly**, used at A1–A3); choose `eligible[(fail_streak − 1) mod len(eligible)]` in file order — no RNG. A level with no `assist.seeds` keeps its file seed at every level (this resolves Q-03: retries differ, deterministically). `assist: {"enabled": false}` disables everything for that level (**required on `tutorial` levels**, optional elsewhere). | T-327 |
| R-326 | **Caps and monotonic proof (bot, M4).** The bot reports casual pass rate at A0..A3; required: `rate(A(n+1)) ≥ rate(A(n))` and `rate(A3) ≤ rate(A0) + 25 points`. A level that breaks either is a data error (fix the seeds/moves), not a rules change. | bot |
| R-327 | **Never tied to ads or money.** The assist is not unlocked, boosted, delayed or removed by any ad action; the fail-screen offers (+5 moves, +1 Khinkali) do not read `A` and `A` does not read them (R-320). | T-326 |
| R-328 | **What is logged** (local attempt log in the save; analytics only if the owner approves a backend): `level_id, attempt_no, fail_streak, assist, run_seed, effective_moves, bias_extra, result (won/lost/quit), moves_used, stars, ad_extra_moves_used (bool), ad_life_used (bool)`. The last two are **recorded for QA, never read** by the assist. | T-328 |
| R-329 | **Transparency / dark-pattern check:** no "easy mode" wording, no shaming, stars not reduced, nothing locked; a Settings switch **"assist off"** (`assist.player_toggle`, default **on**) gives pure `seed`, A0 forever for that player (owner approved, Q41). | T-329 |

Rejected options: free boosters on streaks (boosters are earned-only, D-110), lowering goal targets (would make the same level mean different things in the album/stars), changing the board mid-attempt.

### 3.2 `rules.json` block (merged, live)

```json
"assist": {
  "thresholds": [0, 2, 3, 5],
  "bias_extra": [0, 0, 1, 2],
  "extra_moves_pct": 10, "extra_moves_cap": 3,
  "hint_idle_ms_by_level": [5000, 5000, 3000, 1500],
  "friendly_min_lift_pts": 5, "neutral_band_pts": 4,
  "max_total_lift_pts": 25,
  "player_toggle": true
}
```
`thresholds[i]` = the minimum `fail_streak` for level `i`.

### 3.3 Tests

| id | case |
|---|---|
| T-320 | table: streak 0,1 → A0; 2 → A1; 3,4 → A2; 5,9 → A3; same input twice → same output |
| T-321 | monotone over streak 0..20 |
| T-322 | A3 on a 24-move level: +3 moves (10 % = 3, cap 3); on 18 moves: +2; `level_started.moves` shows it |
| T-323 | win with assist moves: leftover bonus excludes assist moves; stars thresholds unchanged |
| T-324 | A2/A3 give `bias_extra` 1/2 and respect R-314 |
| T-325 | `level_started` carries `assist, seed, base_seed, bias_extra, moves`; a replay of those values reproduces the event list |
| T-326 | watching, declining or skipping an ad does not change `fail_streak` or `A`; a win after the +5 ad resets it |
| T-327 | retry seeds: no pool → file seed; with pool, streak 1 (neutral), streak 2 (friendly) pick as formula; wrap-around |
| T-328 | log record complete after a lost attempt |
| T-329 | assist toggle off ⇒ file seed, A0, identical to the no-assist run |

---

### 3.4 Reference-implementation notes (M3, binding for ports)

- **R-315 / R-324:** `level_started.bias_extra` is `min(extra_max, author + assist_extra)`; the R-314 lift cap is applied **per refill** from the live need snapshot and is not part of the field. A replay is `(level, run seed, assist, commands)`; `bias_extra` and `moves` in `level_started` are redundant checks, and the reference accepts them as overrides for tests (`Game(..., bias_extra=, bonus_moves=)`).
- **R-314 base:** the lift is computed over the **whole pool** (`Σ w` of every pool kind), also under `refill: "safe"`; the safe filter only restricts the candidate list of the draw.
- **R-320 fail:** a *fail* ends an attempt that did not win and was not quit before the first move: the fail screen is left without taking the +5 offer, **or the round is lost again after the +5 ad** (the ad is a second chance, not insurance), or the player quits after the first move. At most one fail (one Khinkali, one streak step) per attempt. `sim.next_fail_streak(streak, outcome)`.
- **R-325 exact:** `streak 0` or assist off or `assist.enabled: false` or no pool → file seed. Otherwise eligible = pool seeds of the class of `A(streak)` (A0 neutral, A1..A3 friendly), compared in integer units `round(rate · 10000)`; neutral = `|r − median| ≤ 4 pts`, friendly = `r − median ≥ 5 pts`; median = the middle value, or the mean of the two middle values for an even count (compare against `2·median` to stay integral); result `eligible[(streak − 1) mod len]`. **Empty class:** if the friendly class is empty (easy levels saturate near 100 %, so no seed can be +5 points better) A1..A3 use the neutral class (never a harder seed than A0 — otherwise A1 would fall back to a possibly harder file seed and break R-326); if that is empty too → file seed. Because A0 covers streaks 0 and 1 only, the neutral class is read at streak 1 only (its first entry).
- **R-322:** `effective_moves = moves + min(extra_moves_cap, ceil(moves · pct / 100))` at A3, integer maths `(moves · pct + 99) // 100`. The R-072 bonus is `max(0, moves_left − assist_moves)`.
- **R-326 tooling:** `bot.py assist-check`; the casual bot cannot see the hint, so the hint constants are not measured.

## 4. Chili Pepper Barrier (Samegrelo) and Sea Wave (Adjara) — APPROVED by the owner (Q39, Q40); FUTURE, M7

Both come **after launch** (M7). Region check against the owner spec §2: Chili Pepper Barrier = **Samegrelo** ("scorches neighbouring tiles until cleared"), Sea Wave = **Adjara** ("shifts tile positions across the board every 3 moves"). Approved 2026-12-04 (Q39, Q40); built only in the Samegrelo and Adjara updates (M7), not before.

### 4.1 Chili Pepper Barrier (Samegrelo) — R-330..R-339

**For the owner (plain language).**
- A Chili is a fixed pepper-string on the board. You cannot move it or match it; you break it by clearing tiles next to it or hitting it with a special (it takes **2 hits**, like a Qvevri).
- Every **3rd move** every Chili on the board scorches up to **3** tiles next to it. A scorched tile gets a charred mark: you can no longer swap it, but it is still a normal tile in a match, and a match that includes it clears the char first.
- You are **warned a full move ahead**: after your 2nd move the tiles that will burn glow with a heat shimmer, and a small counter (3, 2, 1) sits on the HUD.
- Burning never destroys your specials, crates, ingredients or vines and never costs a move. Scorched tiles are capped (at most about one in five tiles), so the board can never be choked.
- Goal: **break all the Chilies** (the Samegrelian boss order combines that with collecting food).
- Cheap to build: a Chili is a Qvevri with 2 hits plus a ticking timer; the charred tile reuses the existing "locked tile" (new art only).
- Owner approved (Q39/Q40). Risks: the burn can feel unfair if the warning is not noticed; and scorched tiles near the goal food can be annoying (both capped, see below).

**Rules.**

| id | rule | tests |
|---|---|---|
| R-330 | **Chili** = crate-class piece, grid character `h` (`hp 2`), `blockers`/grid exactly like crates: immovable, unmatchable, falls with gravity, never spawned by refill, not converted/moved by shuffle (R-101/R-142), 1 damage per step from an adjacent clear or an effect hit (R-058), Whip = `whip_crate_damage` (kills it). Destroyed: `blocker_cleared blocker:"chili"`, score `crate_destroyed` (100). Validator: S-24 reachability like crates. | T-330 T-331 |
| R-331 | **Scorch** = the existing **lock** overlay (R-102) with `variant: "scorch"` for art only: the tile cannot be swapped, is matchable, falls, is not converted by burst effects, does not move in a shuffle; a hit by a match or effect removes the scorch and leaves the tile; Whip removes both. A scorch does **not** count for a `clear_blocker lock` goal (it is not "present at the start", R-025); removing it scores `lock_removed` (30) and emits `blocker_cleared {blocker:"lock", variant:"scorch"}`. | T-332 |
| R-332 | **Clock.** `chili_in` starts at `chili.period` (3) and drops by 1 at the end of every accepted **swap** turn (not boosters, not the ad), in the turn-end order of R-124 **after** the vine step: ① win → ② lose → ②b vine → **②c chili step** → ③ shuffle → ④ `input_ready`. A won/lost turn has no step. With no Chili on the board nothing happens. | T-333 |
| R-333 | **Telegraph (when `chili_in` becomes 1).** Candidate cells = every cell orthogonally next to a Chili that holds a **plain tile** (no special, not already scorched, not vined, not a crate/ingredient/Chili). `n` = candidates, `m = min(n, chili.burn_max)` (3). If `n > m`, choose `m` by `m` draws from `misc`: `i = misc.rand_int(len)`, take it and remove it from the list (row-major order list). Event `chili_telegraph {cells[]}` (empty = none). The marked **cells** burn whatever plain tile sits there at the burn. | T-334 T-335 |
| R-334 | **Burn (when `chili_in` reaches 0).** Each marked cell that still holds a plain tile and while the board holds fewer than `chili.scorch_cap_pct` (20 %) of playable cells scorched becomes scorched (`tile_scorched {cell, id}`); cells that are no longer plain, or whose Chili is gone, are skipped. Then `chili_in` = 3 again. A burn is **free**: no move, no score, no goal progress, no cascade (a scorched tile is not removed); the shuffle check ③ runs after it. | T-336 T-337 |
| R-335 | **Goal** `{"type":"clear_blocker","blocker":"chili"}` (omit `count` = all present at start). Falcon (R-0F1 step 1) treats Chili like a crate (lowest hp first). | T-338 |
| R-336 | **Never unwinnable:** burns ≤ 3 per 3 moves, cap 20 % scorched, specials/crates/ingredients immune, a Chili is reachable (S-24), scorched tiles stay matchable, shuffle keeps working (≥ 60 % of cells movable, validator S-36). | soak |
| R-337 | **RNG:** `misc` only, at most `m` draws per telegraph. Same level+seed+commands ⇒ same burns. | T-335 |
| R-338 | **Interactions.** Special/combo hits on a Chili: 1 damage per step; on a scorched tile: scorch removed, tile stays; a Tamada kind-sweep hits scorched tiles (they are matchable) and, as for any lock, removes only the scorch (R-053). Gravity: Chili and scorched tiles fall; **the telegraph marks cells, so a marked tile that falls away is replaced by the tile above** (documented, as for the vine). Shuffle: Chili and scorched tiles fixed, excluded from the re-roll. Ingredients immune, may sit next to a Chili. | T-339 |
| R-339 | **Player info:** the HUD shows the `chili_in` counter while a Chili is on the board; marked cells shimmer from the telegraph until the burn; counter turns neutral (no red, no guilt). Not a rule input. | UX |

Events: `chili_telegraph {cells[]}`, `tile_scorched {cell, id}` (ids are piece ids); turn-end order: … `level_won/lost` → (`vine_*`) → (`chili_telegraph` | `tile_scorched`) → (`no_moves`, `shuffled`) → `input_ready`.

**Risks.** (1) *Unfairness feel:* the player may miss the one-move telegraph; mitigate with the shimmer plus counter and by never touching rewards; the validator also caps a level at 3 burns per period. (2) *Scorch clutter near goals:* a burn may lock the very food tiles a goal needs; mitigated by the 20 % cap, matchability of scorched tiles (a match using them is still a match) and the `burn_max` of 3 per period.

`rules.json` block:

```json
"chili": { "period": 3, "burn_max": 3, "scorch_cap_pct": 20, "min_movable_pct": 60 }
```

Tests: T-330 `h` is a hp-2 crate-class piece · T-331 two separate steps break it · T-332 scorch = lock behaviour, no `clear_blocker lock` credit · T-333 `chili_in` 3→2→1→0→3, boosters/ad do not tick, no step on a win · T-334 telegraph at 1 with the right candidate list · T-335 deterministic `misc` picks (n > 3) · T-336 burn skips a non-plain cell · T-337 cap stops the burn · T-338 Falcon targets a Chili · T-339 shuffle and gravity interactions.

### 4.2 Sea Wave (Adjara) — R-340..R-349

**For the owner (plain language).**
- Some cells form a marked **water lane** (a loop or a strip) drawn with **arrows**. The lane is part of the board; you play on it like on any cell.
- Every **3rd move** the whole lane moves one step along the arrows: every piece in the lane shifts one cell, and the last piece wraps round to the front. It is like a conveyor.
- The shift is **exactly predictable**: the arrows are always visible, a counter (3, 2, 1) shows when it comes, and one move before it, a ghost preview shows where each piece will land. There is no randomness at all.
- The wave only moves things. It destroys nothing, costs no move, and if a shift happens to make a match, that match clears for free and counts.
- Goals are the ordinary ones (collect food, drop ingredients, score); the lane can carry an ingredient toward the bottom, which makes Adjara's drop levels feel different.
- Owner approved (Q39/Q40). Risks: it can disturb a move the player planned (hence the preview), and many pieces moving at once must stay readable (hence short lanes, at most 12 cells).

**Rules.**

| id | rule | tests |
|---|---|---|
| R-340 | **Lane** = `blockers.wave = {"path": [[x,y],...], "loop": true, "period": 3}`: an ordered list of 3..12 **adjacent** playable cells (each next to the previous; a loop also closes last→first), no cell repeated. Direction = list order. `loop:false` = a strip where the last piece wraps to the first (a conveyor). Validator S-37: cells playable, consecutive cells orthogonal, length 3..12, and at most one lane per level. | validator T-340 |
| R-341 | **Clock.** `wave_in` starts at `wave.period` (3, default) and falls by 1 at the end of every accepted swap turn (not boosters/ad). Turn-end order: ① win → ② lose → ②b vine → ②c chili → **②d wave step** → ③ shuffle → ④ `input_ready`. A won or lost turn has no wave step. `wave_in` is shown on the HUD (`wave_countdown {in}`). | T-341 |
| R-342 | **Shift.** When `wave_in` reaches 0 and the level is still `playing`: let `L` = path cells whose piece is **swappable-by-the-wave** (plain tiles, specials, ingredients; crates, scorched/locked tiles, vined tiles, Chilies are *fixed stations*). Each fixed station keeps its place and is skipped; the pieces over `L` rotate by one position along the path order (the piece on the last movable cell goes to the first). Ids are kept; event `wave_shift {moves[{id, from, to}]}`. Then `wave_in` = 3. No score, no move cost, no RNG. | T-342 T-343 |
| R-343 | **After the shift** the board is treated like after gravity: ingredients resting on a bottom cell exit (R-213/R-214 loop, ingredient exits count), then matches are looked for. If there are matches they resolve as an **ordinary cascade** with `step` restarting at 1 (**no cascade multiplier carried over**), `cause: match`; goals progress normally; then the R-124 ① win check runs again (a wave can win the level; it cannot lose it, since the ② check already passed), then ③ shuffle if no moves. | T-344 T-345 |
| R-344 | **Telegraph.** The arrows are always drawn on the lane cells. At `wave_in == 1` (the next swap triggers the shift) the view shows a **ghost preview** of every piece's landing cell, computed by the same R-342 function (the view may call the logic `preview_wave()`; it is a pure function of the board, draws nothing). | T-346 |
| R-345 | **Goals.** Ordinary goals only (collect, score, `drop_ingredient`); no `clear_blocker` for the wave (it has no hp). A level with a lane should have ≥ 1 swap-relevant piece on the lane at the start (validator S-37b: at least 3 movable cells). | validator |
| R-346 | **Interactions.** Specials ride the lane unchanged (never activated by the shift). Ingredients ride it (they may reach the bottom row by the lane; R-343). Gravity: runs as usual; the shift runs only on a settled board after the cascade chain. Shuffle/Wind: the lane is unaffected; `wave_in` does not change on a shuffle. Hint (R-145) ignores the wave; the view may add a note later. Whip on a lane cell works as anywhere; removed pieces are refilled normally before the next shift. Falcon, Tamada: no change. | T-347 T-348 |
| R-347 | **Determinism:** no random draw at all; same level + seed + commands ⇒ same shifts. | T-349 |
| R-348 | **Never unwinnable:** the lane never removes or creates anything; the shift is reversible bookkeeping; a stuck board is handled by shuffle (R-141). Validator S-37c: a lane cannot be the only matchable region (≥ 60 % of playable cells outside it). | soak |
| R-349 | **Events:** `wave_countdown {in}` (turn end), `wave_shift {moves[]}`; the ensuing cascade uses the usual events. | T-342 |

**Risks.** (1) *Planning disruption:* a move the player prepared may be undone by the shift; the exact preview and the visible counter keep it a decision, not a surprise; if playtests dislike it, allow a longer `period` (4) on early levels. (2) *Readability and build cost:* many pieces move at once on a small phone screen; short lanes (≤ 12), a single lane, clear arrows and a 0.4 s shift animation (animator) keep it readable; it also needs the most UI work of the two.

`rules.json` block:

```json
"wave": { "period": 3, "path_min": 3, "path_max": 12, "min_outside_pct": 60 }
```

Tests: T-340 validator S-37 cases · T-341 `wave_in` 3→2→1→0→3, boosters/ad do not tick · T-342 shift moves each movable piece by one in path order, wrap-around · T-343 fixed stations skipped · T-344 shift-created match resolves at step 1, no multiplier · T-345 a wave cascade can win the level, cannot lose it · T-346 `preview_wave()` equals the real shift · T-347 shuffle leaves `wave_in` · T-348 ingredient on the lane exits at the bottom after a shift · T-349 identical event lists on replay.

### 4.3 Recommendation to the Team Lead

Both approved (Q39, Q40). Build order **Samegrelo (Chili) before Adjara (Wave)** (journey order), though the Wave needs no new pieces and no RNG while the Chili reuses crate and lock code. Neither changes the launch. Owner decisions: O-4, O-5 below.

---

## 5. Validator additions (S-38 and S-39 are implemented; S-31..S-37 and S-40 are future, M4 boss / M7 Chili and Wave)

| id | check |
|---|---|
| S-31 | boss: `round_type = boss` ⇒ 2..3 goals, no `score` goal, ≥ 1 `collect_tile`, ≥ 1 obstacle line |
| S-32 | boss: collect kinds distinct and in `tile_pool` |
| S-33 | boss: the obstacle line belongs to the region (Kakheti vine, Kartli crate, Mtskheta-Mtianeti drop item) |
| S-34 | boss: `Σ collect / moves ≤ boss.collect_per_move_max`; `moves` within `boss.moves_min..max` |
| S-35 | boss: every line reachable (S-24..S-27 for obstacle lines; collect count supply) |
| S-36 | Chili: `h` reachable (as S-24); ≥ 60 % of playable cells are movable |
| S-37 | Wave: lane 3..12 adjacent playable cells, one lane, ≥ 3 movable cells, ≥ 60 % of playable cells outside it |
| S-38 | `spawn.goal_bias` only with a `collect_tile` goal, not on tutorial/breather; `extra` 0..3 |
| S-39 | `assist.seeds` unique; `assist.enabled = false` on tutorial levels |
| S-40 | `boss.host` is a region id; `boss.order_key` string key exists in the string table |

## 6. Open items (details also in the report)

- O-1 Host characters per region (Kartli potter, Mtskheta-Mtianeti elder: approved as working ideas, Q42) and the order sentences — `cultural-lead` verifies in M4 (L5).
- O-2 Art: Chili pepper-string, scorch overlay, lane arrows, host portraits — `painter`/`animator`.
- O-3 / O-4 / O-5: answered by the owner (Q41 assist switch yes; Q39 Chili approved; Q40 Sea Wave approved).
- O-6 Mid-level resume: resolved by D-310 (the attempt stores run seed, assist level and commands).
