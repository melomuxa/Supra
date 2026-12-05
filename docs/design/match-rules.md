# Match rules — spec v0.3

Status: **current** (as built through M3, 2026-12-05; rules.json `rules_version` 0.2). Reconciled with the owner spec (`owner-spec.md`, 2026-12-03); implementable. v0.3 adds the launch obstacles and the ingredient-drop goal: rule ids `R-2xx` in [`obstacles.md`](obstacles.md) (Clay Qvevri, River Cobblestone/ingredients, Grapevine); everything below stays valid and unchanged unless a row says so. Owner: `game-designer`. Consumers: `game-developer` (implements), `qa-tester` (tests), `animator` (times the event list), `ux-ui-designer` (HUD).

**How to read this.** Every rule has an id `R-nnn`; cite it in code comments, tests and bugs. Numbers live in [`client/data/rules.json`](../../client/data/rules.json) and are written here as `snake_case` keys. A reference implementation ([`tools/sim.py`](tools/sim.py), Python) follows this spec line by line; the executable acceptance cases ([`tools/test_rules.py`](tools/test_rules.py), ids `T-nnn`, run with `python3 docs/design/tools/test_rules.py`) are listed in §15 and should be ported 1:1 to GDScript. If spec and sim disagree, the spec wins — file a bug against the sim.

**Vocabulary.** *Cell* `(x, y)`, origin top-left, `x` right, `y` **down**; gravity pulls towards +y. *Piece* = thing in a cell (tile, special, crate). *Tile* = normal piece with a kind 1..6. *Special* = `line_h`, `line_v`, `bomb`, `color_burst`, `falcon`. *Run*, *group*, *step*, *wave*, *turn*, *segment* are defined where first used. Tile kinds are region-agnostic **slots** 1..6; [`client/data/tiles.json`](../../client/data/tiles.json) maps a slot to the region's item. Internal English ids only; every player-facing text is Georgian and comes from the string table.

**Owner-spec names (display only, from the cultural lead) → ids.** 4-in-a-row special "Arrow" (ისარი) → `line_h`/`line_v`; 2×2 special "Falcon" → `falcon`; L/T special "Qvevri Bomb" → `bomb`; 5-in-a-row "Feast Tamada" → `color_burst`; helper boosters Chokha Whip → `whip`, Mountain Wind → `wind`.

## 0. Scope by milestone

| milestone | rules in scope |
|---|---|
| **M1 core** (`rules.json` `features.specials = false`) | §1 board, §2 RNG, §3 initial board, §4 swap, §5 runs ≥3 (shapes are classified but no special is created), §6 turns, gravity, weighted refill, cascades, §7 scoring, §10 goals (the **score** goal; collect goals are exercised by tests), win/lose, R-127 ad +5 moves, §11 shuffle and the **hint** (R-145). 2×2 squares are **not** matches in M1. |
| **M2** (`features.specials / boosters / blockers = true`) | squares + Falcon, all specials and combos (§8), boosters Whip and Wind (§12), blockers (§9 primitives; the launch obstacles Qvevri, River Cobblestone and Grapevine are specified in [`obstacles.md`](obstacles.md) R-2xx), ingredient drops (`drop_ingredient`, obstacles.md §2), goal-aware bias. Rows tagged **(M2)** below. |
| **M3** (built 2026-12-05) | the assist A0–A3 and the vetted run-seed pool (m2-specs.md §3, R-320..R-329), spawn bias live (R-310..R-318), resume by command replay (D-310). Lives are the meta layer (economy.md), not rules. |

The Python reference implements everything; `Game(level, specials=False)` reproduces M1 and `bot.py --specials off|on|both` measures both.

---

## 1. Board

| id | rule |
|---|---|
| R-001 | Board is `cols × rows`, `cols` 4..`max_cols` (**8**), `rows` 4..`max_rows` (**9**) — owner decision Q15. A level may mask any cells out as holes (R-002). Shipping layouts: 7×8, 8×8, 8×9 and masked shapes. |
| R-002 | Cells are *playable* or *holes*. A hole never holds anything, is skipped by gravity and refill, cannot be swapped, and is ignored by effects (a line effect passes over holes; a bomb square simply has no cell there). |
| R-003 | A playable cell holds at most one *piece* and optionally a *floor layer* beneath it (hp 1..`floor_max_hp`). A floor layer never moves; pieces fall over it. |
| R-004 | Piece fields: `id` (unique int; assigned from 1 in creation order — initial board in row-major order, later pieces in the order they are created), `kind` (1..6; 0 for `color_burst` and crates), `special` (none / `line_h` / `line_v` / `bomb` / `color_burst` / `falcon`), `hp` (crates, 1..`crate_max_hp`), `locked` (bool; plain tiles only), `ingredient` (0 or item 1..3, v3), `vine` (bool; plain tiles only, v3). |
| R-005 | *Matchable* pieces: plain tiles (locked or not), `line_h`, `line_v`, `bomb`, `falcon` — each matches by its `kind`. **Not** matchable: `color_burst`, crates, **ingredients** (obstacles.md R-211) and **vined tiles** (R-236). |
| R-006 | A *segment* is a maximal vertical run of consecutive playable cells in one column. Gravity and refill work inside a segment; a piece never crosses a hole. The top cell of a segment is its spawn edge. |
| R-007 | The board is *stable* when every playable cell holds a piece and no match exists (a *match* = a run ≥3, or, with `features.specials`, a 2×2 square). The logic accepts player commands only when stable and the level is `playing`. |
| R-008 | The level's `tile_pool` (3..6 kinds, order as written in the level file) is the set of kinds that may appear on the board. Specials and refills never introduce a kind outside it. |

## 2. RNG (deterministic, cross-language)

| id | rule | tests |
|---|---|---|
| R-010 | Generator is **xorshift32**: `x ^= (x << 13) & 0xFFFFFFFF; x ^= x >> 17; x ^= (x << 5) & 0xFFFFFFFF`. State is a uint32. Init: `state = seed & 0xFFFFFFFF`; if that is 0 use `zero_seed_replacement`; then discard `warmup_discards` (8) outputs. (Use only 32-bit-safe operations; GDScript ints are signed 64-bit so mask after each shift-left.) | T-001 T-002 |
| R-011 | `rand_int(n)` = `(next_u32() >> range_shift) % n`, `range_shift` = 8, n ≥ 1. | T-001 |
| R-012 | Two independent streams per level run: **fill** (init `seed`) and **misc** (init `seed XOR misc_seed_xor`). | T-001 |
| R-013 | Draw sites are exhaustive: *fill* — initial fill (R-021), refill (R-060, R-061), always through the weighted draw R-021b; *misc* — shuffle and Mountain Wind (R-142, R-143, R-152), burst+line orientation (R-094), the Falcon fallback pick (R-0F1 step 3). Nothing else, and never the view, may draw from these streams — in particular the **hint (R-145) draws nothing**. Same level + same seed + same command sequence ⇒ identical board and identical event list on every platform. | T-070 T-071 T-080 T-081 T-106 T-120 T-130 |
| R-014 | Vectors: seed 12345 → first four `next_u32()` after warm-up = `2359762552, 2188185676, 754225086, 492910303`. Seed 1 → `rand_int(6)` ×8 = `1,5,4,1,1,2,3,3`. Seed 0 behaves as seed 625341585. | T-001 |

## 3. Initial board

| id | rule | tests |
|---|---|---|
| R-020 | Build from `board.grid`: `.` hole; digit → fixed tile of that kind; `a`/`b`/`c` → crate hp 1/2/3 (`b` = Clay Qvevri, obstacles.md R-200); `i`/`j`/`k` → ingredient item 1/2/3 (v3, obstacles.md R-210); `?` → *pending*. Preset `pieces` (specials) replace their `?` cell (removing it from *pending*). Floor from `blockers.floor`; vines from `blockers.vines` are applied like locks (obstacles.md R-230). | |
| R-021 | Fill pending cells **row-major** (y then x). For each cell the candidates are the pool kinds (in pool order) that would **not** form a run ≥3 **nor a 2×2 square** with pieces already on the board (left, right, up, down — fixed tiles to the right/below count). The square filter applies in every milestone so a level opens with the same board in M1 and M2. Pick with the weighted draw R-021b. | T-080 T-082 |
| R-021b | **Weighted draw** `draw(cands)` from the fill stream: `w[k]` = the level's `spawn.weights` entry aligned with `tile_pool` (default all 1). `total = Σ w[k]` over `cands` (kept in pool order); `r = fill.rand_int(total)`; walk `cands` subtracting `w[k]`, return the first kind with `r < w[k]`. With default weights this equals `cands[rand_int(len(cands))]`. Vector: pool `[1,2,3]`, weights `[3,1,2]`, seed 1 → eight draws `1,3,3,1,1,1,2,2`. | T-110 T-111 |
| R-022 | If some cell has no candidate, the attempt fails. After a successful fill, apply `blockers.locks` (set `locked` on the tile in each listed cell). | |
| R-023 | Accept the board iff it has **no run, no square** and **at least one valid move** (R-140). Otherwise start a new attempt, continuing the same RNG stream (ids restart at 1). After `initial_board_max_attempts` (100) → the level is invalid (data error, `level_invalid`, caught by `validate_levels.py`). A grid with no `?` gets exactly one attempt. | T-080 |
| R-024 | First event of a run is `level_started` with the full initial piece list (§14). | |
| R-025 | `clear_blocker` goals without `count` take their target from the number of that blocker on the initial board. | T-054 |

## 4. Swap

| id | rule | tests |
|---|---|---|
| R-030 | Command `swap(from, to)`; `from` is the cell the player dragged, `to` the cell it was dragged onto. Logic is synchronous: it returns the complete ordered event list for the turn. The view plays it back and must not send further input until playback ends. | |
| R-031 | Rejection checks in this order; the first that applies gives `swap_rejected.reason`: `not_accepting_input` (level not `playing`) → `hole` (a cell is out of bounds or a hole) → `not_adjacent` (not orthogonal neighbours) → `immovable` (either piece is a crate, a locked tile or a vined tile) → `no_match` (R-033 fails). | T-010 T-011 T-012 T-013 T-014 |
| R-032 | Crates, locked tiles and vined tiles can neither be dragged nor be swapped with. Ingredients can (obstacles.md R-211: a swap with an ingredient is valid iff the other piece completes a match; Tamada + ingredient is `no_match`). | T-012 T-210 T-211 |
| R-033 | After exchanging the two pieces the swap is **valid iff** (a) either piece is `color_burst`; or (b) both pieces are specials; or (c) at least one run ≥3 — or, with `features.specials`, a 2×2 square — exists on the board (it must contain a swapped cell). | T-047 T-048 T-108 |
| R-034 | A line/bomb/falcon special swapped with a plain tile and forming no match is rejected (`no_match`). Specials are never activated by tapping. | T-048 |
| R-035 | A valid swap costs exactly 1 move, charged when accepted (before resolution). Events: `swapped`, `moves_changed`. The dragged piece ends on `to`, the other piece on `from`. | T-020 |
| R-036 | A rejected swap changes nothing: no move cost, no RNG draw, no state change. Event `swap_rejected {from, to, reason}`. The view animates swap-and-bounce-back. | T-011 |

## 5. Match detection

| id | rule | tests |
|---|---|---|
| R-040 | A *run* is a maximal sequence of ≥3 orthogonally consecutive matchable pieces of one kind in a row (horizontal run) or column (vertical run). All runs are found simultaneously on a snapshot of the board. | T-028 |
| R-040b | **(M2)** A *square* is a 2×2 block of four matchable pieces of one kind, found on the same snapshot as runs. Ignored in M1. | T-100 T-102 |
| R-041 | A *group* is a set of runs **and squares** connected through shared cells (transitively). The group's cells are the union of its runs' cells. Groups are ordered by their first cell in row-major order; `group_id` = index in that order. | T-027 |
| R-042 | Group classification, first match wins (**overlap resolution order**): **shape priority 5-line > L/T > 4-line > 2×2 > 3**: ① any run of length ≥5 → **line5** → `color_burst` (Tamada); ② a horizontal and a vertical run in the group (L, T, +) → **cross** → `bomb` (3×3); ③ a run of exactly 4 → **line4** → a line piece (Arrow), orientation **perpendicular** to the run (horizontal 4-run → `line_v`; vertical → `line_h`); ④ the group contains a square → **square** → `falcon`; ⑤ otherwise **line3**, no special. In M1 no special is created whatever the shape. | T-021 T-022 T-023 T-024 T-026 T-100 T-101 |
| R-043 | At most **one** special per group. Cells beyond the shape that decided the special (e.g. a 3-run crossing a 5-run) are cleared normally. | T-026 |
| R-044 | A created line/bomb/falcon keeps the group's `kind`; `color_burst` has kind 0. | T-021 T-024 |
| R-045 | **Spawn cell** when the group is formed by a swap (step 1): the first of `[to, from]` that is a cell of the group. | T-021 T-022 T-022b |
| R-046 | **Spawn cell** otherwise (cascade steps and any step after a booster; every step-1 group of a swap contains a swapped cell): *burst* → index `(len−1)//2` of the longest run ≥5 (ties: horizontal before vertical, then row-major start); *bomb* → the first cell, row-major, that lies in both a horizontal and a vertical run; *line* → index 1 of the 4-run; *falcon* → the top-left cell of the first square in row-major order. Run cells are ordered ascending in x (horizontal) or y (vertical). | T-025 |
| R-047 | If the preferred spawn cell holds a locked tile, use the group cell that is not locked and nearest by Manhattan distance (ties: row-major). If every cell is locked, no special is created. | T-029 |
| R-048 | The spawn cell's current piece is cleared with the rest of the group (counts for goals); the special is placed there **after** the step's clearing and activation chain have finished (R-056), so a new special is never hit by the step that created it. | T-035 |

## 6. Turn resolution

A **turn** is one accepted command (swap or booster). It consists of **steps**; step 1 is the command's own effect, later steps are cascades. A step is: *detect → clear + activation chain → crate damage → place new specials → score and goals → gravity → refill*.

| id | rule | tests |
|---|---|---|
| R-050 | Step 1: for a swap that is a special+special or burst swap → the combo (§8); for any other swap → the groups of the post-swap board (R-040..R-048); for a booster → its effect (§12). Step n ≥ 2: groups of the refilled board, preceded by event `cascade_step`. The turn ends when detection finds no group. A guard of `cascade_step_limit` (100) steps aborts the turn as an implementation error. | T-060 |
| R-051 | **Matches clear**: all cells of all groups are hit (R-053) in row-major order. This is *wave 0*. | T-020 |
| R-052 | **Combos and boosters** replace the match clear in step 1: matches created by the swap itself are not evaluated in step 1; if they survive the combo they are found by the step-2 detection like any cascade. | |
| R-053 | **Hit primitive** `hit(cell, cause)` — the only way anything is cleared. Empty cell: nothing. **Crate**: if `cause` is not `match`, mark it for damage (R-058); nothing else. **Ingredient**: nothing (immune, obstacles.md R-212). **Vined tile**: remove the vine (`blocker_cleared vine`), the tile **stays** (R-238). **Locked tile**: remove the lock (`blocker_cleared lock`), the tile **stays**; it does not count for tile goals, does not damage floor, does not mark neighbours. **Otherwise** the piece is removed: its cell's floor takes 1 damage (R-100), `collect_tile` goals of its kind +1, the cell is recorded as *vacated* (R-058), and if the piece is a special it is queued for activation (R-054). | T-020 T-055 T-063 |
| R-054 | **Activation queue** is FIFO. A special enters it when hit and removed (also by combo conversion, R-094/R-095); each piece id enters at most once per turn. Pop one: it is *wave n* (n = 1, 2, …); compute its targets from the **current** board (no gravity between waves) and its recorded cell; emit `special_activated`; hit every target (R-053, `cause = special`) in row-major order. Repeat until the queue is empty. Waves 1..n are the "ripple" the animator times. | T-030 T-034 |
| R-055 | Effects are clipped to playable cells and ignore holes. Pieces hit earlier in the same step are already gone; they are not hit twice. | T-033 |
| R-056 | New specials (R-048) are placed after the queue is empty and after crate damage. | T-035 |
| R-057 | Score and goals are updated once per step, after the chain (§9). | T-020 |
| R-058 | **Crate damage**, once per step, after the chain: let D = crates marked by R-053 (direct effect hits) ∪ crates orthogonally adjacent to a cell *vacated* this step. Every crate in D takes **exactly 1** damage (never 2 in a step, however many sources). At hp 0 it is destroyed: `blocker_cleared`, its cell's floor takes 1 damage, `clear_blocker crate` +1. Destroyed crates do not damage other crates in the same step. The same "vacated" set also cuts adjacent vines (obstacles.md R-238). Clay Qvevri = hp 2 (R-200..R-201). | T-050 T-051 T-201 T-202 |
| R-059 | **Gravity**: in each segment, process bottom to top; every piece (tiles, specials, crates, locked tiles, vined tiles, ingredients) falls to the lowest empty cell below it; relative order is kept. Event `tiles_fell` lists only pieces that moved. After gravity, ingredients on a segment's bottom cell exit and gravity runs again until none is left there (obstacles.md R-213, R-214); `tiles_fell` may therefore appear several times in one step. | T-020 T-053 T-056 |
| R-060 | After gravity all empty cells of a segment are at its top. **Refill** draws, in this order: columns left → right; within a column, segments top → bottom; within a segment, empty cells **bottom → top**. Each new tile gets the weighted draw R-021b over the whole pool, with the **effective weights `w'`** of the goal-aware spawn bias when the level or the assist asks for it (R-312..R-314, m2-specs.md §2: one need snapshot per refill, same number of draws, refills only). Event `tiles_spawned` carries, per tile, `from` = the virtual cell where it enters (stacked directly above the segment's top cell, same order as it will land). | T-020 T-056 T-110 T-111 |
| R-061 | Level option `refill: "safe"`: each draw instead uses the weighted draw over the candidates that would not complete a run ≥3 (or, with `features.specials`, a square) with pieces already placed (same filter as R-021); if there are none, fall back to the weighted draw over the whole pool. Gravity itself can still create cascades. | T-083 T-085 |
| R-062 | Refill spawns only normal tiles. Blockers never spawn here; the only non-tile a refill may create is a **scheduled ingredient** (obstacles.md R-217: the topmost new piece of the segment, no fill draw). | T-217 |
| R-063 | Test hook: implementations should allow injecting a scripted refill sequence (consumed instead of the RNG) so tests can force exact boards. Not exposed in release builds. | every case with scripted refill |

## 7. Scoring

| id | rule | tests |
|---|---|---|
| R-070 | `mult_pct(step) = min(100 + cascade_step_pct·(step−1), cascade_cap_pct)` → 100, 150, 200, 250, 300, 300… | T-060 |
| R-071 | Step score = `removed_pieces · piece · mult_pct // 100` (integer maths; `removed_pieces` counts every piece removed by R-053, including consumed combo pieces and the spawn-cell tile; locked-tile lock removals and crates do not count) **plus** un-multiplied bonuses: crate destroyed `crate_destroyed`, floor layer reaching 0 `floor_removed`, lock removed `lock_removed`. Event `score_changed` once per step if the delta is non-zero. | T-020 T-060 |
| R-072 | On win: `bonus_score = max(0, moves_left − assist_moves) · leftover_move` (`assist_moves` = the A3 bonus moves of m2-specs.md R-322, 0 otherwise) is added to the score before stars are computed (score only; a "leftover moves become specials" show is presentation, M5). | T-061 |
| R-073 | Stars: win = 1; `score ≥ stars.two` = 2; `score ≥ stars.three` = 3. | |

## 8. Special pieces and combos **(M2)**

| special | owner-spec name | made by (R-042) | effect when activated (targets, clipped to the board) |
|---|---|---|---|
| `line_h` | Arrow (ისარი) | vertical run of 4 | its whole row |
| `line_v` | Arrow | horizontal run of 4 | its whole column |
| `falcon` | Falcon (Mimino) | 2×2 square | flies to **one** target chosen by R-0F1 and destroys it |
| `bomb` | Qvevri Bomb | L / T / + shape | all cells with Chebyshev distance ≤ `bomb_radius` (1) → **3×3** |
| `color_burst` | Feast Tamada | run of 5 or more | every matchable piece of one kind *K* (see R-081) |

| id | rule | tests |
|---|---|---|
| R-080 | A special is **activated** when (a) it is cleared as part of a match, (b) it is hit by another special's effect or a booster (chain), (c) it takes part in a special swap (§ combos), or (d) Chokha Whip hits it. | T-030 T-031 T-034 |
| R-081 | `color_burst` target kind *K*: by swap with a plain tile → that tile's kind; by chain → the most frequent kind among matchable pieces currently on the board (specials and locked tiles count by kind), ties → lowest kind id; empty board → no targets. | T-034 T-040 |
| R-082 | Line/bomb/falcon are matchable by kind (R-005) and so can be part of runs/squares; being in a match they are cleared and therefore activated. | T-030 |
| R-083 | Effects hit locked tiles (lock removal only, R-053) and crates (damage, R-058). | T-050 T-055 |
| R-0F1 | **Falcon targeting** — deterministic, evaluated when the Falcon activates, on the current board (no gravity between waves). `taken` = cells already chosen by this combo plus crates already marked for damage this step. The Falcon's own cell and other Falcons are never targets. **(1) Goal blockers:** for each *incomplete* `clear_blocker` goal in goal order, candidates are that blocker's cells not in `taken` (crate: crate cells; lock: locked tiles; floor: cells with floor and a removable piece); if any, pick the **lowest hp**, ties row-major first. **(2) Goal tiles:** else, among incomplete `collect_tile` goals take the one with the **most still needed** (ties: lower goal index); candidates are its unlocked pieces of that kind; pick the **lowest row, then leftmost**. **(3) Otherwise** (score goal only, or no candidates above): candidates = plain unlocked non-special tiles in row-major order; pick `candidates[misc.rand_int(n)]`; none → no target. **(1b) Ingredients** (obstacles.md R-219): for an incomplete `drop_ingredient` goal, the cell directly below the lowest matching ingredient if one hit frees it. Vined tiles are step-1 candidates for an incomplete `clear_blocker vine` goal (R-241); ingredients and vined tiles are never step-2/3 candidates. | T-104 T-105 T-106 |
| R-0F2 | The Falcon hits its target with `cause = special` (a crate is marked for the once-per-step damage R-058). `special_activated.targets` = `[target]` or `[]`. Step (3) is the only random draw in Falcon targeting, from `misc`. | T-104 T-106 |

**Special + special swap (combo).** R-033 makes any swap of two specials valid; `color_burst` with *any* swappable neighbour is valid. Combos are unordered pairs. The **centre** is `to`.

| id | pair | result (targets) | tests |
|---|---|---|---|
| R-090 | burst + plain tile | all matchable pieces of the tile's kind; both swapped pieces consumed | T-040 |
| R-091 | line + line (any orientations) | centre's whole row **and** whole column (cross) | T-041 |
| R-092 | line + bomb | `line_bomb_half_width` (1) → 3 rows **and** 3 columns through the centre | T-042 |
| R-093 | bomb + bomb | square of radius `bomb_bomb_radius` (2) → **5×5** around the centre | T-043 |
| R-094 | burst + line | every plain, unlocked tile of the **line's kind** becomes a line special (orientation per tile in row-major order: `misc.rand_int(2)` 0 → `line_h`, 1 → `line_v`; event `special_created source=combo`); the burst is consumed; the swapped line piece and all converted pieces are queued (row-major) and activate as waves | T-045 |
| R-095 | burst + bomb | same as R-094 but converted pieces become `bomb` | T-046 |
| R-096 | burst + burst | every playable cell is hit (crates take 1 damage) | T-044 |
| R-098 | falcon + falcon | `falcon_falcon_targets` (3) distinct targets, each chosen in turn by R-0F1 (`taken` grows) | T-107 |
| R-099a | falcon + line | one target *T* by R-0F1; the whole row (`line_h`) or column (`line_v`) through *T* is hit | T-107 |
| R-099b | falcon + bomb | one target *T* by R-0F1; the 3×3 square around *T* is hit | T-107 |
| R-099c | burst + falcon | like R-094, but the converted pieces (plain unlocked tiles of the falcon's kind) become `falcon`; no `misc` draw; each falcon picks its own target when its wave runs | T-107 |

R-097: combos consume both swapped pieces **without** activating them individually (except the R-094/R-095/R-099c partner, which is queued); everything they hit chains normally (R-054). Scoring is the normal R-071. The combo table is genre-standard and not in the owner spec; the owner approved it as is (Q34, 2026-12-04; strengths can still be tuned from playtests).

## 9. Blockers **(M2)** (generic primitives; the launch obstacles map onto them in [`obstacles.md`](obstacles.md): Qvevri = crate hp 2 (R-200), Grapevine = vine overlay that spreads (R-230), River Cobblestone and drop items = ingredient (R-210))

| id | blocker | rule | tests |
|---|---|---|---|
| R-100 | **Floor** (layer under a cell, hp 1..3) | Each time a piece is *removed* from its cell (match, effect, booster, crate destruction) the floor takes 1 damage; at 0 it disappears (`blocker_cleared floor`). A piece falling out of the cell, a lock removal and a crate *damage* do not hurt it. Floor never blocks movement, swaps or gravity. | T-054 |
| R-101 | **Crate** (a piece, hp 1..3) | Immovable by swaps, not matchable, falls with gravity like any piece, takes damage only by R-058. A destroyed crate leaves an empty cell (refilled normally). Whip: `whip_crate_damage` (3). | T-050 T-051 T-052 T-053 |
| R-102 | **Lock** (overlay on a plain tile) | Locked tile: cannot be swapped (R-032), is matchable, falls with gravity. Any hit by a match or effect removes the lock instead of the tile (R-053); the tile can be matched again later. Not converted by burst+line/bomb, not moved by shuffle. Chokha Whip removes lock and tile together. Created only from `blockers.locks`. | T-055 T-057 T-072 |
| R-103 | The primitives defined in this section are static level data: none spawn, spread or move on their own. The **Grapevine spread** (a telegraphed turn-end step, obstacles.md R-232..R-235) and **scheduled ingredient spawns** (R-217) are the only dynamic obstacle rules, and exist only in levels that declare them. | |
| R-104 | **Ingredient** (piece, item 1..3): not matchable, swappable, immune to every hit, falls; removed on the bottom cell of its segment (`ingredient_dropped`). Spec: obstacles.md R-210..R-219. | T-210..T-219 |
| R-105 | **Vine** (overlay on a plain tile, piece-bound): the tile is not matchable and not swappable; cut by adjacent clears or effect hits; spreads at turn end with a one-turn telegraph, capped. Spec: obstacles.md R-230..R-246. | T-230..T-243 |

## 10. Goals, win, lose

| id | rule | tests |
|---|---|---|
| R-120 | `collect_tile {kind, count}`: +1 for every piece of that kind removed by R-053 — any cause, including specials of that kind and the spawn-cell tile consumed into a new special. | T-063 |
| R-121 | `clear_blocker {blocker, count?}`: floor → +1 per cell whose floor reaches 0; crate → +1 per crate destroyed; lock → +1 per lock removed. No `count` ⇒ all that were present at the start (R-025). | T-051 T-054 |
| R-121b | `clear_blocker vine` (v3): complete when no vine is on the board; the target grows with each spread (obstacles.md R-242). `drop_ingredient {item?, count?}`: +1 per matching ingredient exit; omit `count` = initial + scheduled ingredients (R-218). `vine_limit {max}`: a condition, complete while vines on board ≤ max, **not sticky** (R-243). | T-213 T-215 T-242 T-243 |
| R-122 | `score {target}`: complete when the current score ≥ target (checked at R-124 ①, before the leftover bonus). | T-064 |
| R-123 | A level has 1..3 goals; **all** must be complete to win. A completed goal stays completed (the only exception is `vine_limit`, R-243). `goal_progress` is emitted at most once per goal per step, when its value changed (turn-end updates after a vine spread carry `step: 0`); `current` is capped at `target`. | T-020 |
| R-124 | **End-of-turn order**, evaluated only after the cascade chain has fully settled (a goal completed mid-chain does not stop the chain): ① all goals complete → **win**; ② else `moves_left == 0` → **lose**; ②b after a swap turn of a level with Grapevine: the **vine step** (obstacles.md R-232/R-233); ③ else no valid move → **shuffle** (§11); ④ if still `playing` emit `input_ready`. | T-061 T-062 T-066 |
| R-125 | **Win**: R-072 bonus, stars R-073, event `level_won`, status `won`; further input → `not_accepting_input`. Reaching the goal with the last move wins. | T-061 |
| R-126 | **Lose**: event `level_lost {reason: "out_of_moves"}`, status `lost`. Lives are the meta layer's business (economy.md). | T-062 |
| R-127 | **Ad: +5 moves, once per round.** `ad_extra_moves()` (the meta layer calls it after a rewarded ad, following `level_lost`) is valid only in status `lost` and only if not used in this round: adds `ad_extra_moves` (5) moves, emits `moves_changed reason=ad_extra_moves`, status `playing`, then R-124 ③④. A second call is refused (no events). Goals/score/board are untouched. `level_lost` itself does **not** charge a Golden Khinkali; the meta layer charges it when the player leaves the fail screen without using the offer (economy.md). | T-065 |

## 11. No valid moves, shuffle and hint

| id | rule | tests |
|---|---|---|
| R-140 | **Valid-move test:** a valid move exists iff some orthogonally adjacent pair of cells satisfies R-033 (including combo and burst swaps). Implementations may test by simulating each swap (≤ 2·cols·rows pairs). | T-047 T-070 |
| R-141 | If, at R-124 ③, no valid move exists: emit `no_moves`, then shuffle, then `shuffled`. A shuffle costs no move and changes no score, goal, floor, crate or lock. | T-070 |
| R-142 | **Permute shuffle** (attempt 1..`shuffle_max_attempts`=20): take all cells whose piece is swappable (not a crate, not locked, **not an ingredient, not vined**) in row-major order; permute the pieces over those cells by Fisher–Yates with `misc`: `for i = n−1 down to 1: j = misc.rand_int(i+1); swap(p[i], p[j])`. Specials move with the others; ids are kept. Accept iff the result has no run and ≥1 valid move; otherwise permute the current arrangement again. The `shuffled` event always describes the change **from the board the player saw before attempt 1** to the final board (`moves` = pieces whose cell differs from that board), never from a failed attempt. | T-070 T-071 T-131 |
| R-143 | **Re-roll fallback** if all permute attempts fail: clear the kinds of all plain unlocked non-special, non-ingredient, unvined tiles, refill them row-major with the R-021 candidate filter using `misc` (up to `initial_board_max_attempts`). The re-roll starts from the on-screen arrangement (pieces return to their pre-shuffle cells; nothing moves, only kinds change) and `changes` lists the cells whose kind differs from the on-screen board. Event `shuffled mode=reroll`. Failure here is an implementation error. | T-084 |
| R-145 | **Hint (M1).** When the board is stable, status is `playing` and the player has made no input for `hint_idle_ms` (5000), the view highlights one valid move from `hint()`: enumerate valid swaps in R-140 order (cells row-major, for each the right neighbour, then the one below); value of a swap = **1000** if it is a combo/burst swap, else *number of distinct cells in the step-1 groups of the swapped board* **+ 3** per group that would create a special; pick the **maximum value, first in enumeration order on ties**. It is a pure function of the board: **no draw from `fill` or `misc`, no state change, no move cost.** The view restarts the idle timer after any input or `input_ready`; the same hint stays until the board changes. Tutorial levels may override the first hint with `tutorial.hint`. | T-120 T-121 |
| R-144 | The post-shuffle board satisfies R-007 (no match) and R-140 (≥1 valid move). Crates, locked tiles, vined tiles and ingredients never move in a shuffle. | T-070 T-072 |

## 12. Boosters **(M2; rule path)**

Owner decisions: only **Chokha Whip** and **Mountain Wind**; both cost **no move** and are **earned only** (no currency; grants in `economy.md`).

| id | rule | tests |
|---|---|---|
| R-150 | Boosters are commands like `swap` but cost **no move**; accepted only when stable and `playing`. Each ends with the normal R-124 evaluation. Event `booster_used` first, `booster_rejected {booster, cell}` if invalid. The inventory is the meta layer's business; the logic does not know it. | T-052 |
| R-151 | **Chokha Whip** `whip(cell)`: the cell must be playable and non-empty. Plain tile or special → removed whatever its lock state (specials activate, R-054); crate → takes `whip_crate_damage` (3) directly. Then wave/gravity/refill/cascade proceed as for any step 1. | T-031 T-052 T-057 |
| R-152 | **Mountain Wind** `wind()`: runs the permute shuffle R-142 (with the R-143 fallback) **even if valid moves exist**; the result has no match and ≥1 valid move (R-144); `misc` only; no move, no score; emits `booster_used`, `shuffled`, `input_ready`. The automatic shuffle of R-141 is the same procedure. | T-130 |

## 13. Level lifecycle

States: `playing` → `won` | `lost`; `lost` → `playing` via R-127 (once). The logic is a pure function of (level file, seed, command list). The seed is the level's `seed` field; the replay key is `(level id, run seed, assist, commands)`; a retry may take another vetted seed from the level's `assist.seeds` pool (m2-specs.md §3, `sim.select_run_seed`, built in M3; M1 replayed the file seed). `level_started.moves` is the effective move count (assist bonus included).

## 14. Logic event list

Envelope on every event: `type`, `seq` (monotonic int from 1 per run), `turn` (0 for `level_started`, then +1 per accepted command). Cells are `[x, y]`. Events are **logical and instantaneous**; the view/animator decides durations. Events with the same `step` and `wave` happen together; waves ripple outward in order. Ids refer to piece ids (R-004).

| event | payload | when |
|---|---|---|
| `level_started` | `level_id, seed (the run seed), base_seed (the file seed), assist (0..3), bias_extra (R-315), cols, rows, moves, goals[{type, kind?/blocker?, count?/target?, progress, done}], pieces[{id, cell, kind, special, hp, locked, ingredient?, vine?}], floor[[x, y, hp]]` (the optional keys exist only when set) | once, first |
| `swap_rejected` | `from, to, reason` ∈ `not_accepting_input, hole, not_adjacent, immovable, no_match` | R-031 |
| `swapped` | `from, to, ids[dragged_id, other_id], moves_left` | valid swap (R-035) |
| `moves_changed` | `moves_left, delta, reason` ∈ `swap, ad_extra_moves` | HUD |
| `booster_used` / `booster_rejected` | `booster` ∈ `whip, wind`, `cell` (null for wind) | R-150 |
| `cascade_step` | `step (≥2), multiplier_pct` | before the step's first event |
| `combo_activated` | `step, combo` ∈ `burst+tile, line+line, line+bomb, bomb+bomb, burst+line, burst+bomb, burst+burst, falcon+falcon, falcon+line, falcon+bomb, burst+falcon`; `ids[2], center, kind?, targets[cells]` | step 1 of a combo |
| `matched` | `step, groups[{group_id, kind, shape ∈ line3/line4/line5/cross/square, cells[], creates (special or null), spawn (cell or null)}]` | before the clear |
| `tiles_cleared` | `step, wave, cause ∈ match/special/combo/booster, source_id (activating special or null), tiles[{id, cell, kind, special, cause}]` | each wave with removals |
| `special_activated` | `step, wave, id, special, kind, cell, target_kind (burst) or null, trigger ∈ match/special/combo/booster (what removed it), targets[cells]` | start of wave n≥1 |
| `blocker_damaged` | `step, wave (or null), blocker ∈ floor/crate, cell, hp_after, id?` | R-100, R-058 |
| `blocker_cleared` | `step, wave?, blocker ∈ floor/crate/lock/vine, cell, id?` (`vine` = a cut, R-238) | R-053, R-058, R-100 |
| `ingredient_dropped` | `step, id, item, cell` | obstacles.md R-213 (between `tiles_fell` passes) |
| `vine_telegraph` | `cell` (`[x, y]` or `null` = void) | obstacles.md R-233, turn end |
| `vine_spread` | `cell, id, vines` | obstacles.md R-233, turn end |
| `special_created` | `step, source ∈ match/combo, group_id (or null), pieces[{id, cell, special, kind}]` | after the chain; for combos right after `combo_activated` |
| `score_changed` | `step, delta, score` | R-071 |
| `goal_progress` | `step, goal_index, goal_type, current, target, completed` | R-123 |
| `tiles_fell` | `step, moves[{id, from, to}]` | R-059 |
| `tiles_spawned` | `step, tiles[{id, kind, cell, from, ingredient?}]` (`ingredient` = item for a scheduled spawn, `kind` 0) | R-060, R-217 |
| `no_moves` | `turn` | R-141 |
| `shuffled` | `mode:"permute", attempt, moves[{id, from, to}]` or `mode:"reroll", attempt, changes[{id, cell, kind}]` (both relative to the on-screen board before the first attempt) | R-142/143 |
| `level_won` | `score, stars, moves_left, bonus_score` | R-125 |
| `level_lost` | `reason:"out_of_moves", score, goals[{type, current, target}]` | R-126 |
| `input_ready` | `moves_left, score` | R-124 ④ |

**Order inside a turn:** `swapped, moves_changed` (or `booster_used`) → for each step: [`cascade_step`] → [`combo_activated`, `special_created`(combo)] **or** [`matched`] → wave 0 `tiles_cleared` (+ its `blocker_*`) → per activation: `special_activated`, `tiles_cleared`, `blocker_*` → crate `blocker_*` → `special_created`(match) → `score_changed` → `goal_progress`* → `tiles_fell` → `tiles_spawned` → next step … → `level_won` / `level_lost` **or** [`vine_spread`, `goal_progress`*, `vine_telegraph`] → [`no_moves`, `shuffled`] → `input_ready` (only while `playing`). Inside a step's gravity: `tiles_fell` → [`ingredient_dropped`, `goal_progress`]* → `tiles_fell` … → `tiles_spawned`. Timing hints for the animator: pieces cleared in one wave share a pop time; `special_activated.targets` is the area for the effect; `tiles_spawned.from` is the entry cell (new tiles in a segment below a hole enter at that segment's top edge — clip them to the mask).

## 15. Acceptance cases

Run `python3 docs/design/tools/test_rules.py` (117 cases). Ports to GDScript should keep the ids.

| area | ids |
|---|---|
| RNG | T-001 vectors · T-002 independent implementation cross-check |
| swap | T-010 not adjacent · T-011 no-match rejected, no state change · T-012 crate/lock immovable · T-013 hole/out of bounds · T-014 input refused after the level ended |
| detection | T-020 match-3, gravity, scripted refill, event order · T-021 match-4 → perpendicular line at `to` · T-022 vertical 4 → `line_h` · T-022b fallback spawn at `from` · T-023 match-5 → burst · T-024 L → bomb at the intersection · T-025 deterministic spawn cells · T-026 priority burst > bomb > line · T-027 two groups in one swap · T-028 crate and burst are not matchable · T-029 locked spawn cell falls back |
| specials | T-030 line in a match clears row + chain · T-031 bomb 3×3 · T-032 bomb clipped at the edge · T-033 line crosses holes · T-034 burst hit by a chain · T-035 new special survives its own step |
| combos | T-040 burst+tile · T-041 line+line · T-042 line+bomb · T-043 bomb+bomb · T-044 burst+burst · T-045 burst+line · T-046 burst+bomb · T-047 special swaps always valid · T-048 special + plain tile needs a match |
| blockers | T-050 crate max 1 damage/step · T-051 crate destroyed counts the goal · T-052 whip on crate · T-053 crate falls · T-054 floor layers · T-055 lock absorbs a clear · T-056 gravity in segments across holes · T-057 whip ignores lock |
| scoring / end | T-060 cascade multiplier · T-061 win · T-062 lose · T-063 collect counts chain clears · T-064 score goal · T-065 continue · T-066 goal met mid-cascade |
| v0.2 | T-100 square → Falcon · T-101 shape priority incl. 2×2 · T-102 M1 gate (squares/specials off) · T-103 no squares on initial boards · T-104–T-106 Falcon targeting (goal tile, blocker, seeded) · T-107 Falcon combos · T-108 swaps with a Falcon · T-110/T-111 weighted draw · T-120/T-121 hint · T-130 Mountain Wind |
| obstacles (v0.3) | T-200..T-202 Qvevri · T-210..T-219 ingredients and drop goal · T-230..T-243 Grapevine — listed in obstacles.md §8 |
| shuffle / init | T-070 shuffle when stuck · T-071 deterministic · T-072 crates and locks fixed · T-080 300 seeds clean and playable · T-081 deterministic · T-082 3-kind 9×9 · T-083 safe refill keeps boards stable · T-084 reroll fallback · T-085 safe-refill filter |

QA additions wanted: soak test = bot plays every level file with random seeds for N turns and asserts after every turn: board stable (R-007), ids unique, no kind outside the pool, `moves_left` never negative, event list replays to the same board; seeded replay test = same seed and moves ⇒ identical event list hash on every platform.
