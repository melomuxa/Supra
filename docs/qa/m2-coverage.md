# M2 coverage map — match-rules / obstacles rule ID to test

Status: **historical** (M2 map, 2026-12-04; still accurate for M2 rules). Paths are under `client/`.

Date 2026-12-04 · Build: client tree of this date (`rules.json` `rules_version` v0.3, `features.specials/boosters/blockers` ON, 14 levels) · Author: `qa-tester`. Extends `m1-coverage.md` (M1 rules are not repeated).

Legend. **U** = `client/tests/unit/` (developer GUT port; test names `test_Txxx_...` are the Python ids kept 1:1) · **Q2** = `client/tests/qa/test_qa_m2.gd` (new, gap tests G-01..G-21) · **QS** = `client/tests/qa/test_qa_m2_soak.gd` (QA soak: 14 levels x 20 seeds x 70 commands, 280 games, invariants after every command) · **S2** = `client/tests/unit/test_m2_soak.gd` (14 levels, invariants after every command, seeded replay) · **G2** = golden fixture `client/tests/fixtures/golden_replays_m2.json` (25 replays, GDScript vs Python event for event, `test_parity.gd`) · **Py** = `docs/design/tools/test_rules.py` (100 cases; every spec id `T-nnn` of match-rules §15 and obstacles §8 exists both in Py and as a GUT port: checked by script, 0 missing either way).

## 1. Rule to test

| Rule | GUT | Py | Golden / soak | Gap |
|---|---|---|---|---|
| R-080 activation (match, chain, combo, Whip) | U `T030` `T031` `T034`, `R054_each_special_activates_once_per_step` | T-030 T-031 T-034 | G2: line, bomb, falcon each seen with triggers match / special / booster / combo; burst with special and booster | none |
| R-081 burst kind (swap / chain) | U `T034`, `T040` | T-034 T-040 | G2 `burst+tile` x11, burst by chain x1 | chain-burst seen once only |
| R-082 specials match by kind | U `T030` | T-030 | G2 | none |
| R-083 effects hit locks, crates | U `T050` `T055` | T-050 T-055 | G2 | none |
| R-0F1 Falcon targeting steps 1, 1b, 2, 3 | U `T104` `T105` `R0F1_falcon_lock_and_floor_goals` `T106` `T219` `T241` | T-104..T-106 T-219 T-241 | G2 (measured by instrumenting the reference over the fixture): step 3 seeded x36, step 2 goal tile x31, 1 vine x8, 1b ingredient x8, 1 floor x7, 1 crate x1; **step 1 lock x0** | Q2 `falcon_with_no_targets_hits_nothing` (G-04), `falcon_pick_is_seeded_and_never_the_falcon_itself` (G-05). Step 1 on a **lock** goal only in U |
| R-0F2 Falcon hit, `targets` | U `T104` `T106`, Q2 G-04 | T-104 T-106 | G2 (68 activations, 1 target each; **no activation with `targets: []`**) | empty-target case covered only by Q2 G-04 (client) — not by the reference/golden |
| R-090 burst + tile | U `T040` | T-040 | G2 x11 | none |
| R-091 line + line | U `T041`, Q2 G-02 (edge) | T-041 | G2 x1 | none |
| R-092 line + bomb | U `T042` | T-042 | G2 x5 | none |
| R-093 bomb + bomb | U `T043`, Q2 G-01 (corner clip) | T-043 | G2 x2 | none |
| R-094 burst + line (orientation draw) | U `T045` `R094_conversion_orientation_draws_misc_row_major` | T-045 | G2 x2 | none |
| R-095 burst + bomb | U `T046` | T-046 | G2 x1 | none |
| R-096 burst + burst | U `T044`, Q2 G-18 | T-044 | G2 x1 | none |
| R-097 combo consumes both swapped pieces | U `R097_combo_pieces_consumed_without_individual_activation` | (in T-04x) | G2 | none |
| R-098 falcon + falcon (3 distinct targets) | U `T107`, `R098_falcon_falcon_targets_are_distinct_goal_tiles` | T-107 | G2 x4 | none |
| R-099a falcon + line | U `T107` | T-107 | G2 x8 | none |
| R-099b falcon + bomb | U `T107` | T-107 | G2 x3 | none |
| R-099c burst + falcon | U `T107`, Q2 G-17 (3-kind board, 5 seeds) | T-107 | G2 x1 | none |
| R-033/R-034 swaps with specials | U `T047` `T048` `T108` , Q2 G-03 (edge, no match) | T-047 T-048 T-108 | G2 (25 `swap_rejected`) | none |
| R-040b / R-042 squares, shape priority | U `T100` `T101` `T102` | T-100..T-102 | G2 shapes: line3 814, line4 110, square 90, cross 59, line5 14 | none |
| R-043..R-048 spawn cells, one special per group | U `T021..T029`, `R047` | T-021..T-029 | G2 `special_created` x277 (match 273, combo 4) | none |
| R-054 FIFO queue, once per piece | U `R054`, `T030` | T-030 T-034 | G2 | none |
| R-055 clip to playable cells | U `T032` `T033`, Q2 G-01/G-02 | T-032 T-033 | G2 (holes in demo falcon / blockers boards) | none |
| R-058 crate damage once per step | U `T050` `T051` `T201` `T202`, Q2 G-15 | T-050 T-051 T-201 T-202 | G2 `blocker_damaged crate` x26 | none |
| R-0F1 + R-100 floor | U `T054`, `R100_floor_ignores_lock_removal` | T-054 | G2 floor cleared x16 | none |
| R-101 crate | U `T050..T053`, `R101_crate_is_not_damaged_by_a_match_hit_only_adjacency` | T-050..T-053 | G2 crate destroyed x15 | none |
| R-102 lock | U `T055` `T057` `R102_lock_not_converted_by_burst_line` | T-055 T-057 | G2 lock cleared x6 | none |
| R-103 static primitives | (statement) | | | n/a |
| R-104 / R-210..R-219 ingredients | U `T210..T219` (all ten) | T-210..T-219 | G2 `ingredient_dropped` x5 (obstacles demo only); S2 asserts no ingredient on a bottom cell after any command | Q2 G-12 (ingredient on the bottom row at start), G-13 (Whip rejected), G-14 (Whip below, drop + win in one turn) |
| R-105 / R-230..R-246 vines | U `T230..T243` (all fourteen), `vine_limit_progress_is_uncapped_and_not_sticky` | T-230..T-243 | G2: telegraph x49, spread x24, void telegraph x12, vine cut x39, **cap reached x1**, Whip on a vine x5 | Q2 G-06..G-11 (see section 3) |
| R-123 / R-121b goals incl. vine, drop, `vine_limit` | U `T213` `T215` `T242` `T243` | same | G2 (`goal_progress` x638, multi-goal demo levels) | none |
| R-124 end-of-turn order (+ vine step) | U `T061` `T062` `T066`, `R124_*` | T-061 T-062 T-066 | G2 | Q2 G-19..G-21: win / lose on the last move on a Grapevine level skips the vine step |
| R-131 / R-142 shuffle relative to the on-screen board | U `T131_shuffled_event_is_relative_to_the_on_screen_board` | T-131 | G2 `shuffled` x37 (permute 17, reroll 20) | none |
| R-142 / R-144 shuffle keeps crates, locks, vines, ingredients | U `T072` `T216` `T240` | T-072 T-216 T-240 | S2 | Q2 G-16 (all four fixed types together, 8 seeds) |
| R-143 reroll fallback | U `T084` | T-084 | G2 reroll x20 | board with a single swappable piece: see risk R-1 in the report |
| R-150 boosters: gate, rejection, no move cost | U `R150_*`, `R151_whip_event_order_and_no_move_cost` | T-052 | G2 `booster_used` x114, `booster_rejected` x50 | none |
| R-151 Whip (tile, special, crate, lock, vine) | U `T052` `T057` `T239`, `T031` | T-031 T-052 T-057 T-239 | G2 Whip targets: plain 36, falcon 22, bomb 13, line 22, vined 5, crate 3, burst 1, **locked tile 0** | Q2 G-15 (Whip on a locked tile cuts the neighbour vine and hits the neighbour crate once) |
| R-152 Wind | U `T130`, `T130_wind_costs_no_move_and_shuffles` | T-130 | G2 `wind` x62 | Q2 G-16 |
| R-200..R-203 Qvevri | U `T200..T202`, `T051` | T-200..T-202 | G2 (`b` cells in blockers + obstacles demos) | none |
| R-204 / S-24..S-30 validator rules | `validate_levels.py` (14/14) | | | no negative-data tests of the validator in `tests/` (designer tool) |
| §14 events incl. v3 (`vine_*`, `ingredient_dropped`) | G2 compares every event type; U `test_view.gd` event player | | 26 of 27 event types appear in G2; **`no_moves` never** (Wind shuffles carry none; no natural deadlock in 25 games) | `no_moves` order covered by U `T070`, Q `deadlock_*`, Q2 G-18 |

## 2. Golden fixture coverage (`golden_replays_m2.json`)

25 replays: 14 level files, 5 crafted demo levels, 6 pair levels (the combos the policy rarely reaches). 423 swaps, 102 Whips, 62 Winds, 5 continues. Final status 21 won, 4 lost. Measured by a QA script (`scratchpad/qa_cov.py`, not committed) that wraps the reference `falcon_pick`, `whip`, `_vine_step` while regenerating the fixture in memory (fixture file untouched).

| Item | Seen | Count |
|---|---|---|
| combo classes (11) | all 11 | burst+tile 11, falcon+line 8, line+bomb 5, falcon+falcon 4, falcon+bomb 3, bomb+bomb 2, burst+line 2, burst+bomb 1, burst+burst 1, line+line 1, burst+falcon 1 |
| Falcon step 1 (blocker: crate / vine / floor) | yes | 1 / 8 / 7. Lock: **no** |
| Falcon step 1b (ingredient) | yes | 8 |
| Falcon step 2 (goal tile) | yes | 31 |
| Falcon step 3 (seeded misc pick) | yes | 36 |
| Falcon with no target | **no** | 0 |
| Grapevine telegraph / spread / void telegraph | yes | 49 / 24 / 12 |
| Grapevine cap reached | yes, once | 1 |
| Grapevine cut by adjacent clear / effect | yes | 39 `blocker_cleared vine` (not split by cause) |
| Ingredient exit | yes, thin | 5 (one demo level) |
| Scheduled ingredient spawn | yes | in the obstacles demo |
| Whip on crate / vined tile / special / plain | yes | 3 / 5 / 45 / 36 |
| Whip on a locked tile | **no** | 0 |
| Whip rejected | after the end only | 50 `booster_rejected` = the 2 post-end probes x 25 replays; rejection on an ingredient is in U `T212` and Q2 G-13 only |
| Wind | yes | 62 `wind`; 37 `shuffled` events (17 permute, 20 reroll) over the fixture, `no_moves` 0 |
| Squares / Falcon creation, 5-line burst, cross bomb | yes | 90 / 14 / 59 |

## 3. Gaps and what was done

| # | Gap | Resolution |
|---|---|---|
| G-01..G-03 | specials / combos at the board edge or corner | Q2, 3 tests, pass |
| G-04, G-05 | Falcon with no target; pick never the Falcon itself | Q2, 2 tests, pass |
| G-06..G-11 | Grapevine: cap, no free cell, special on the marked cell, marks a cell not a tile, last neighbour cut | Q2, 6 tests, pass |
| G-12..G-14 | ingredient at the bottom row at start; Whip on / below an ingredient | Q2, 3 tests, pass |
| G-15 | Whip on a locked tile next to a vine and a crate | Q2, pass |
| G-16 | Wind with vine + lock + crate + ingredient together | Q2, 8 seeds, pass |
| G-17 | burst + falcon on a 3-kind pool | Q2, 5 seeds, pass |
| G-18 | shuffle after a combo (burst+burst refill deadlocks) | Q2, pass |
| G-19..G-21 | win and lose on the last move on a Grapevine level; goal met with 0 moves left | Q2, 3 tests, pass |
| Open (not automated) | Falcon step 1 on a **lock** goal in the golden fixture; Whip on a locked tile and Falcon `targets: []` in the golden fixture; only one ingredient demo (5 exits) | suggest 3 extra opening commands in `gen_golden.py` (developer-owned) |
| Open (not automatable here) | Grapevine telegraph readability, overlay at 41-42 pt, hint with specials on screen | device / human, see the report |
| Open | the view's idle hint timer (carried from M1) | still manual |
