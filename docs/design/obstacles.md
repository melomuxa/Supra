# Obstacles — spec v0.3 (M2 wave 1)

Status: **current** (the three launch obstacles are built in the client, M2; Chili and Sea Wave are future, M7). Original note: implementable; reference implementation in [`tools/sim.py`](tools/sim.py), executable cases `T-2xx` in [`tools/test_rules.py`](tools/test_rules.py) (port 1:1 to GDScript, keep the ids). Owner: `game-designer`. Consumers: `game-developer`, `qa-tester`, `animator` (events), `ux-ui-designer` (telegraph, goal HUD). Extends [`match-rules.md`](match-rules.md) (rule ids `R-nnn`; this file owns `R-2xx`); data fields are in [`level-format.md`](level-format.md) **v3/v4** (v2 files keep working unchanged). Numbers live in `client/data/rules.json` under `obstacles` (read by the client since M2). Everything here is **gated by level content**: a level without the new fields behaves exactly as in match-rules v0.2.

**Names.** Internal ids only; player-facing names are Georgian string keys (cultural-lead). Theme names (owner spec §2) → primitives:

| owner obstacle | region | primitive | grid / data |
|---|---|---|---|
| Clay Qvevri | Kartli | **crate, hp 2** | grid `b` |
| River Cobblestone | Mtskheta-Mtianeti | **ingredient** (item art = a stone) | grid `i` `j` `k`, `spawn.ingredients` |
| Ingredient drop (rounds 4–6: Shoti bread, Chokha, …) | all regions | **ingredient** (item art = the item) | same |
| Grapevine | Kakheti | **vine overlay on a tile** | `blockers.vines`, `blockers.vine_cap` |
| Chili Pepper, Sea Wave | Samegrelo, Adjara | designed in [`m2-specs.md`](m2-specs.md) §4 as R-33x / R-34x (replaces the reserved R-26x / R-27x); approved Q39 / Q40; built in M7 only | — |

The three goals added: `drop_ingredient`, `clear_blocker` with `blocker: "vine"`, `vine_limit` (§4).

---

## 1. Clay Qvevri = crate hp 2 (R-200..R-205)

No new mechanics: the owner's "requires 2 adjacent matches/explosions to break" is the existing crate primitive (match-rules R-101, R-058) with `hp = 2`.

| id | rule | tests |
|---|---|---|
| R-200 | A Qvevri is a **crate with hp 2**, written `b` in `board.grid`. (`a` hp 1 and `c` hp 3 stay available for variety; the level, not the engine, decides which Kartli levels use which.) The two art states are keyed by hp: 2 = whole, 1 = cracked (`blocker_damaged.hp_after`). | T-200 |
| R-201 | **What counts as a hit** is R-058 unchanged: a Qvevri takes **exactly 1 damage per step** if (a) a special/combo effect hits its cell (the Whip is a booster, R-151: it deals `whip_crate_damage` = 3 directly), or (b) a piece in an **orthogonally adjacent** cell is removed in that step (match, special, combo — "vacated" cells). Several sources in one step still count once; the cascade steps of one turn count separately, so a long cascade beside a Qvevri can break it in one swap. A destroyed Qvevri does not damage other crates in the same step. | T-050 T-201 T-202 |
| R-202 | **Body.** Not matchable (R-005), immovable (R-032: neither dragged nor swapped with), **falls with gravity** like any piece (R-059/R-101), never spawned by refill (R-062), not a tile for tile goals, not converted or moved by shuffles (R-142). Destroyed: the cell empties (refilled as normal), its floor takes 1 damage, score `crate_destroyed` (100), `clear_blocker crate` +1. | T-051 T-053 |
| R-203 | Goal: `{"type":"clear_blocker","blocker":"crate"}`; omit `count` = every crate present at the start (R-025). | T-051 |
| R-204 | Validator S-24: every crate has at least one orthogonal neighbour cell that is playable and not itself a crate (a Qvevri can always be reached by a clear). | validator |

Design note: because gravity moves a Qvevri down as the tiles under it are cleared, Kartli levels put them in the middle rows; clearing under them is the main way they travel to where matches are easy.

---

## 2. Ingredient / River Cobblestone (R-210..R-219)

One primitive serves the drop rounds (rounds 4–6 of every city) and the Mtskheta-Mtianeti obstacle: a **falling, non-matchable piece that is removed when it reaches the bottom row** (owner: "cannot be broken; must be dropped all the way to the bottom").

| id | rule | tests |
|---|---|---|
| R-210 | An **ingredient** is a piece with `ingredient = item` (1..3), `kind 0`, no special, hp 0, never locked. The `item` selects the art (per region: `tiles.json` will list the items; Mtskheta-Mtianeti item art = river stones). Grid characters `i` `j` `k` = item 1 / 2 / 3. Piece id and creation order follow R-004. | T-210 |
| R-211 | **Not matchable** (R-005): it never joins runs or squares and no combo treats it as a tile. It **is swappable** like a tile (the player steers it sideways), and a swap with it is valid iff the *other* piece then completes a match at the cell it lands on (R-033c). A Tamada (`color_burst`) swapped with an ingredient is rejected `no_match` (it needs a tile to name a kind); a line/bomb/falcon swapped with an ingredient forms no combo (an ingredient is not a special) and so needs a match like a plain tile. | T-210 T-211 |
| R-212 | **Immune.** `hit()` on an ingredient does nothing for every cause (match, special, combo, burst+burst, bomb…); it is never a "vacated" cell, never damages a floor, never counts for a tile goal. The Whip is rejected (`booster_rejected`, no cost). Specials simply pass over it. | T-212 |
| R-213 | **Exit.** After a step's gravity (R-059), every ingredient resting on the **bottom cell of its segment** (R-006) is removed: event `ingredient_dropped {step, id, item, cell}`, then `goal_progress` for each matching `drop_ingredient` goal (R-218). An exit gives **no score** (the goal is the reward), is **not** a vacated cell (it hurts no crate, vine or floor) and does not stop or start a cascade by itself. | T-213 |
| R-214 | **Gravity loop.** After exits, gravity runs again (`tiles_fell`), then exits are checked again; repeat until no ingredient rests on a bottom cell (two stacked ingredients drop in one loop, T-214). Only then does refill (R-060) run. All of it belongs to the current step. | T-213 T-214 |
| R-215 | **Shuffle / Wind.** Ingredients never move in a shuffle (they are fixed like crates, R-142) and are excluded from the re-roll fallback (R-143). | T-216 |
| R-216 | **Initial placement:** the grid character fixes the item and cell; the cell is not "pending", and the initial fill's candidate filter (R-021) treats it as a non-matching piece. Validator S-26: no ingredient starts on a segment's bottom cell. | T-210, validator |
| R-217 | **Spawn schedule** (optional): `spawn.ingredients = {schedule:[{after_move, x, item}], max_on_board?}`. An entry is **due** once `after_move ≤ swaps made` (accepted swaps only: boosters and the +5-moves ad do not advance it). When column `x`'s segment is refilled (R-060) and an entry for `x` is due, not yet placed, and fewer than `max_on_board` (default `obstacles.ingredient_max_on_board_default` = 2) ingredients are on the board, the **topmost** new piece of that segment (the last one in the bottom-to-top refill order) is the ingredient instead of a tile; **no fill-stream draw is consumed for it**. The entry is then done. Entries are examined in file order; at most one per segment per refill; a blocked entry stays due. Event: `tiles_spawned.tiles[]` carries `ingredient: item`, `kind: 0`. Every scheduled column must be a single segment (S-26). | T-217 T-218 |
| R-218 | **Goal** `{"type":"drop_ingredient", "item"?, "count"?}`: +1 for every exit (R-213) of a matching item (omit `item` = any). Omit `count` = every matching ingredient that exists: initial ones **plus** scheduled ones. Validator S-27: the supply (initial + schedule) must be ≥ `count`, so a drop goal can never be unsatisfiable by supply; S-28: a `drop` round (4–6) has a `drop_ingredient` goal. | T-213 T-215 T-217 |
| R-219 | **Falcon step 1b** (the slot reserved in R-0F1): after step 1 (goal blockers) and before step 2 (goal tiles), for each incomplete `drop_ingredient` goal in goal order, take its matching ingredients on the board ordered **lowest on the board first (largest y), then leftmost**; for each, the candidate is the cell **directly below it**; skip it if that cell is empty, in `taken`, an ingredient, a locked tile, a vined tile, a Falcon, or a crate with hp > 1 (one hit would not free the ingredient). The first candidate wins; none → continue with step 2. | T-219 |

Fairness notes: ingredients cannot be destroyed or trapped for good — what sits below one (tiles, crates, locked tiles, vined tiles) can always be cleared, cut or unlocked; and the exit row is the board's bottom row (S-26 forbids holes splitting an ingredient column), so "reach the bottom" is always meaningful.

---

## 3. Grapevine (R-230..R-246)

The vine is an **overlay on a tile** (like a lock) that **spreads** at the end of turns unless the player cuts vines back, and it **telegraphs** the next spread one turn ahead. The model is the genre-proven "chocolate" rule (spread only if nothing was cut) plus a visible warning.

| id | rule | tests |
|---|---|---|
| R-230 | **Vine** = boolean overlay on a plain tile (`piece.vine`). Initial vines: `blockers.vines` = list of cells, each on a `?`/fixed-tile cell (S-25). `blockers.vine_cap` (1..24; default `obstacles.vine_cap_default` = 8) is the maximum number of vines on the board at any time. | T-230 |
| R-231 | The vine belongs to the **piece**, not the cell: the covered tile falls with gravity and keeps its vine (like a lock, R-102). | T-230 |
| R-232 | **Turn-end vine step.** After every accepted **swap** (not boosters, not the ad) and after the cascade chain has settled, in the end-of-turn order of R-124: ① win → ② lose → **②b vine step** → ③ shuffle → ④ `input_ready`. A won or lost turn has no vine step. A turn with no vine on the board does nothing. | T-231 |
| R-233 | **Telegraph and spread.** State: `sprout` (a cell or none), `cut_this_turn` (set by any cut, R-238, during this swap's turn; cleared at the start of each swap). The step: **(a)** if a `sprout` exists: if it is still spreadable (R-234) **and** a vine was cut this turn → the sprout stays and nothing spreads (postponed); else it is cleared and, if it was spreadable and vines < `vine_cap`, **the tile in that cell becomes vined** (`vine_spread`), exactly **one** cell per turn; if it was not spreadable or the cap is reached the telegraph is void (`vine_telegraph {cell:null}`). **(b)** if no `sprout` is set and vines on board ≥ 1 and < `vine_cap`: candidates = every spreadable cell in row-major order; if there is at least one, draw `i = misc.rand_int(n)` — the **only** random draw of the Grapevine, from `misc` — set `sprout = candidates[i]` and emit `vine_telegraph {cell}`. So the first telegraph appears at the end of the first swap, the first spread at the end of the second swap at the earliest, and the player always sees a spread one full move before it happens. The telegraph marks a **cell**, not a tile: whatever plain tile sits there when the spread happens is covered. | T-231 T-232 T-233 T-237 |
| R-234 | **Spreadable cell** = a playable cell holding a **plain tile** (no special, not locked, not already vined, not a crate, not an ingredient) with at least one **orthogonal neighbour that carries a vine**. Specials, crates, locks and ingredients are never covered (a spread never destroys a reward). | T-238 |
| R-235 | **Cap.** At `vine_cap` vines no spread happens and no telegraph is set. Validator S-25: `vine_cap` ≤ `obstacles.vine_cap_max_pct` (25 %) of the playable cells and ≥ the initial vine count. | T-236 |
| R-236 | **Covered tile.** A vined tile is not matchable (R-005: it breaks runs and squares like a crate), not swappable (R-032, `swap_rejected reason=immovable`), not a target of the Tamada's kind sweep (it is not matchable), not counted by tile goals while covered, and not converted by burst+line / burst+bomb / burst+falcon (R-094/095/099c). It falls (R-231). It does not move in a shuffle (R-142) and is excluded from the re-roll (R-143). | T-230 T-240 |
| R-237 | **Initial board:** vines are applied after the fill, like locks (R-022); the fill, the "no pre-existing match" test and the "≥ 1 valid move" test treat a vined tile as non-matchable. | validator S-10 |
| R-238 | **Cutting.** A vine is cut when, in a step, **(a)** a special/combo effect hits its cell (R-053 hit): the vine is removed, the **tile stays** (it does not count for tile goals, floor or neighbours — the same as a lock); or **(b)** a piece in an **orthogonally adjacent** cell is removed in that step (the "vacated" set of R-058: a match or any effect next to it). Cutting is once per vine per step. Each cut: event `blocker_cleared {blocker:"vine", cell, id, step, wave}`, score `obstacles.vine_cut_score` (30, un-multiplied), `clear_blocker vine` +1, and sets `cut_this_turn`. A destroyed Qvevri or an ingredient exit is **not** a vacated piece. | T-234 T-235 |
| R-239 | **Whip** on a vined tile removes the tile and the vine together (as for a lock, R-151) and counts as a cut. | T-239 |
| R-240 | **Specials** never become vined (R-234), and a special created by a match appears on an empty, vine-free cell. A Tamada's kind sweep (R-081, R-090) only targets matchable pieces, so vined tiles neither vote nor are hit by it; burst+burst (R-096) and any line/bomb that covers a vined cell only **cut** it (R-238a). | T-235 T-240 |
| R-241 | **Falcon (R-0F1 step 1)**: for an incomplete `clear_blocker vine` goal the candidates are the vined tiles; pick the one **orthogonally next to the current `sprout`** if any (so the strike also defuses the telegraph), else the first in row-major order. The Falcon's hit cuts the vine (R-238a). | T-241 |
| R-242 | **Goal "cut back all"** `{"type":"clear_blocker","blocker":"vine"}` (no `count`): complete when the board holds **no vine**. Its `target` is the number of vines that have ever existed (initial + spread), so it grows by 1 at each spread; `current` = vines cut; `goal_progress` is re-emitted at each spread with the new target (`step: 0`, the turn-end phase). With `count` n: cut n vines in total (spread ones included). Without a source vine nothing can spread, so a completed "all" goal can never regress. | T-234 T-242 |
| R-243 | **Goal "keep at most N"** `{"type":"vine_limit","max":N}` (1 ≤ N < `vine_cap`, S-30): a **condition**, not a counter: complete while the number of vines on the board is ≤ N. It is the one goal that is **not sticky** (R-123 exception): it is re-evaluated after every step and after each spread, `goal_progress.current` = vines on the board (not capped), and the level is won when **all** goals are complete at the R-124 ① check. | T-243 |
| R-244 | **Never unwinnable by spread.** (1) at most 25 % of the cells can be vined (S-25) and only plain tiles are covered, so ≥ 75 % of playable cells always stay free to match; (2) every vine has a tile neighbour at the start (S-25) and a spread only grows next to existing vines, so a cluster can always be peeled from its outside; (3) a cut needs only *any* piece next to it to be cleared, so no vine is out of reach while matches exist; (4) the spread postpones whenever anything is cut, so a player cutting once per move never loses ground; (5) shuffle keeps working (vines are fixed, ≥ 75 % of tiles are movable); if it ever fails, that is the same implementation error as R-143 and the soak test must catch it. | soak |
| R-245 | **RNG.** The Grapevine draws only from `misc` (R-012), once per new telegraph, never from `fill`. Same level + seed + commands ⇒ identical telegraphs and spreads. | T-232 |
| R-246 | **Player information.** The `sprout` cell is shown from the moment it is set until the spread resolves; the view may also show the vine count against the cap. The telegraph is a HUD fact, not an input: no rule depends on whether the player noticed it. | UX |

---

## 4. Goals added (summary)

| goal | fields | complete when | notes |
|---|---|---|---|
| `drop_ingredient` | `item?`, `count?` | matching exits ≥ `count` (default: all that exist) | sticky; no score (R-213) |
| `clear_blocker` + `blocker: "vine"` | `count?` | no vine on the board (default) / `count` cuts | target grows with spreads (R-242) |
| `vine_limit` | `max` | vines on board ≤ `max` | not sticky (R-243) |

Round shape (S-28/S-29): a `drop` round (4–6) has a `drop_ingredient` goal; a `clear` round (7–9) has a `clear_blocker`, `drop_ingredient` or `vine_limit` goal. Rounds may combine goals (the boss round of every city combines up to three).

## 5. Interaction matrix

| effect → | tile | special | Qvevri (crate) | locked tile | vined tile | ingredient |
|---|---|---|---|---|---|---|
| match clear (cells in the run/group) | removed | activated | — (not matchable) | — | — | — |
| clear in the neighbour cell (R-058 / R-238b) | — | — | 1 damage / step | — | cut | nothing |
| special / combo hits the cell | removed | chain | 1 damage / step | lock removed, tile stays | vine cut, tile stays | nothing |
| Whip | removed | activated | −3 | tile + lock removed | tile + vine removed (a cut) | rejected |
| shuffle / Wind | moves | moves | fixed | fixed | fixed | fixed |
| gravity | falls | falls | falls | falls | falls | falls, exits on the bottom cell |
| swap | yes | yes | no | no | no | yes (if the other piece matches) |

## 6. Events added (also in match-rules.md §14)

| event | payload | when |
|---|---|---|
| `ingredient_dropped` | `step, id, item, cell` | R-213, between two `tiles_fell` |
| `vine_telegraph` | `cell` (`[x,y]`, or `null` = void) | R-233, turn end |
| `vine_spread` | `cell, id, vines` | R-233, turn end |
| `blocker_cleared` (extended) | `blocker: "vine"` | R-238 (the "cut") |
| `goal_progress` (extended) | `step: 0` for turn-end updates; `vine_limit` current uncapped | R-242, R-243 |
| `tiles_spawned` / `level_started.pieces` (extended) | optional `ingredient`, `vine` keys, absent when unset | R-217, R-230 |

Turn-end order: … `level_won`/`level_lost` → (`vine_spread`, `goal_progress`*, `vine_telegraph`) → [`no_moves`, `shuffled`] → `input_ready`.

## 7. Constants (`client/data/rules.json` → `obstacles`)

| key | value | why |
|---|---|---|
| `vine_cap_default` | 8 | a vine level shows at most 8 vines unless it says otherwise |
| `vine_cap_max_pct` | 25 | R-244: keeps ≥ 75 % of the board matchable; validator S-25 |
| `vine_cut_score` | 30 | same as a lock (`lock_removed`) |
| `ingredient_max_on_board_default` | 2 | scheduled spawns never flood the top rows |

Not constants (deliberately fixed in the rules): one spread per turn, one-turn telegraph, qvevri hp 2.

## 8. Acceptance cases

| area | ids |
|---|---|
| Qvevri | T-200 grid `b` is a hp-2 crate · T-201 two separate steps · T-202 a swap-match beside it hits once |
| ingredient | T-210 not matchable, swappable · T-211 Tamada/special + ingredient · T-212 immune, Whip rejected · T-213 exit order and no score · T-214 stacked drop · T-215 goal by item · T-216 shuffle fixed · T-217 scheduled spawn · T-218 schedule waits / max · T-219 Falcon 1b |
| Grapevine | T-230 covered tile · T-231 telegraph then spread · T-232 misc-only RNG, deterministic · T-233 a cut postpones · T-234 adjacent cut, tile stays · T-235 effect cut · T-236 cap · T-237 void sprout · T-238 only plain tiles · T-239 Whip · T-240 shuffle/burst+line · T-241 Falcon · T-242 dynamic goal · T-243 `vine_limit` |

## 9. Reserved and open

- **Chili Pepper Barrier** (Samegrelo) and **Sea Wave** (Adjara): replaced by m2-specs.md §4 (R-330..R-349), approved by the owner (Q39, Q40), future (M7).
- Ingredient item art and names per region (`tiles.json` `ingredients`, string keys): `painter` + `cultural-lead`; all three launch regions need at least 2 items (rounds 4–6) and Mtskheta-Mtianeti needs a river stone.
- Whether the Grapevine telegraph is shown as a sprout on the cell or as a glow: `ux-ui-designer` / `animator`.
