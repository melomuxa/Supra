# M1 coverage map — match-rules rule ID to test

Status: **historical** (M1 map, 2026-12-04; still accurate for M1 rules). Paths are under `client/`.

Date 2026-12-04 · Build: client tree as of this date (rules.json `rules_version` v0.2, features.specials = false) · Author: `qa-tester`.
Scope = the M1 row of `docs/design/match-rules.md` §0. Rules tagged (M2) in the spec are out of scope; where the M1 code already contains the primitive (crates, locks, floors) that is noted but not a gate.

Legend. **U** = `client/tests/unit/` (developer) · **Q** = `client/tests/qa/test_qa_edges.gd` · **S** = `client/tests/qa/test_soak.gd` · **G** = golden replay (`test_parity.gd`, 10 levels, GDScript vs Python event for event) · **Py** = `docs/design/tools/test_rules.py` (reference, not the shipped code).

| Rule | Covered by | Gap / note |
|---|---|---|
| R-001 board size 4..8 x 4..9 | U `test_data.test_all_level_files_valid`; level validator | Boundary levels (4x4, 8x9) only partly: S uses 4x4; no negative test for 9 cols / 10 rows |
| R-002 holes | U `T056`, `R060`; Q `holes_gravity_through_real_swap`, `swap_into_hole...`, `masked_levels_stay_clean`; S (levels with masks: gurjaani 2/3, sagarejo 3, sighnaghi 2/3, telavi 1) | none |
| R-003 floor layer | G (no shipped level has a floor) | M2 content; no M1 test, accepted |
| R-004 piece ids | U `R004_initial_ids_row_major_from_1`; S (unique ids after every turn) | creation order of *refill* ids covered only via G |
| R-005 matchable | U `T028` | none |
| R-006 segments | U `T056`, `R060`; Q holes test | gravity across two holes in one column not tested |
| R-007 stable board | U `R144_board_stable_after_every_turn`; S (every turn, 8 849 turns) | none |
| R-008 pool | S (kind in pool after every turn); U `T111` | no assertion for refill never leaving pool with weights (S covers unweighted levels only) |
| R-010 xorshift32 | U `T001`, `T002`, `values_stay_within_32_bits` | none |
| R-011 rand_int | U `T001` | none |
| R-012 two streams | U `R012_two_independent_streams`, `R142_shuffle_draws_only_misc`; Q `hint_draws_nothing`, `rejected_swap_draws_no_rng` | none |
| R-013 draw sites / determinism | U `determinism` (3 tests), G; S (replay of the recorded move list reproduces the event-list hash, incl. rejected swaps and continue); Q `continue_level...replays_deterministically` | Cross-platform (device) determinism **not verified** |
| R-014 vectors | U `T001` | none |
| R-020 build from grid | U `R021_fixed_tiles_count_in_the_filter`, `G` | `a/b/c` crates and `!` locks in a level file: M2, not exercised |
| R-021 / R-021b initial fill, weighted draw | U `T080`, `T081`, `T082`, `T110`, `T111`, `T103`; Q `weighted_draw_follows_weights_over_many_draws` (20 000 draws, +-2 pts), `weighted_refill_in_real_game_skews...` | **No shipped level uses `spawn.weights`** (all 10 `spawn` = absent): weighted path is tested synthetically only |
| R-022 locks after fill | U `T055` (hand-built board) | not through a level file |
| R-023 accept iff no run and >=1 move; 100 attempts | U `T080`, `R023_impossible_board_is_invalid`, `test_all_level_files_valid` | none |
| R-024 first event level_started | U `T020b`; G | none |
| R-025 clear_blocker default count | none in M1 (M2) | gap, accepted |
| R-030 swap returns events | U `swap`, `T020` | none |
| R-031 rejection order | U `R031_rejection_order_hole_before_not_adjacent`, `T010/T010b/T012/T013/T014`; Q `swap_into_hole_and_across_hole_rejected` | `immovable` before `no_match` order not asserted |
| R-032 crate/lock immovable | U `T012` | none |
| R-033 valid iff run >=3 (squares/specials off) | U `T011`, `T102`; S (hint/legal swaps all accepted) | none |
| R-034 special + plain | M2 | n/a |
| R-035 swap costs 1 move | U `R035`; Q `win_on_last_move...` | none |
| R-036 rejected swap changes nothing | U `T011`; Q `rejected_swap_draws_no_rng_and_costs_nothing`; S (random pairs, state compared) | none |
| R-040 runs | U `T020`, `M1_shapes`, `T028` | none |
| R-041 groups ordering | U `T027` | none |
| R-042 classification (M1: no special created) | U `M1_shapes_line4_line5_cross`, `T026`, `T101`, `T102`; S (asserts no special piece ever exists) | none |
| R-043..R-048 specials/spawn | M2 | n/a |
| R-050 steps, cascade guard | U `T060`; S | `cascade_step_limit` abort path not tested |
| R-051 clear order | U `T020` | none |
| R-053 hit primitive (tile, lock) | U `T055`, `T063` | crate hit M2 |
| R-054..R-058 activation, crates | M2 | n/a |
| R-059 gravity | U `T020`, `T020c`, `T056`; Q holes test; S | none |
| R-060 refill order, `from` cells | U `R060`, `T020c` | none |
| R-061 safe refill | U `T083`, `T085` ; sagarejo.01 uses it | none |
| R-062 refill spawns normal tiles only | S (no special/crate appears) | none |
| R-063 scripted refill hook | U (used everywhere) | none |
| R-070 multiplier | U `T060`, `R070_multiplier_table` | none |
| R-071 step score | U `T020`, `T060` | none |
| R-072 leftover bonus | U `T061`; Q `leftover_moves_bonus_added_before_stars` | none |
| R-073 stars | U `R073_stars`; Q `win_on_last_move` (stars option) | boundary exactly = stars.two / .three tested by U only partly |
| R-120 collect_tile | U `T063`, `T066` | none |
| R-121 clear_blocker | M2 | n/a |
| R-122 score goal | U `T064`, `R122` | none |
| R-123 goal_progress once per step, capped | U `R122`; G | no multi-goal level (all 10 levels: one score goal) |
| R-124 end-of-turn order | U `T061`, `T062`, `T066`, `R124_win_beats_lose_on_last_move`; Q `lose_when_last_move_misses_goal`, `continue_into_deadlock_shuffles`; S (input_ready only while playing) | none |
| R-125 win, input refused | U `T014`, `T061`; Q `win_on_last_move_has_no_leftover_bonus_and_stops_input` | none |
| R-126 lose | U `T062`; Q | none |
| R-127 +5 moves once | U `T065`, `R127_continue_refused_while_playing_or_won`; Q `continue_level_adds_exactly_five_moves...`, `continue_refused_after_win` | UI flow (rewarded ad stub) is M3 |
| R-140 valid-move test | U `T070`; S (>=1 valid move every turn) | none |
| R-141 no_moves, shuffle, free | U `T070`; Q `deadlock_board_shuffles_into_playable_board` (5 seeds; score and moves unchanged) | **In 400 soak games on the 10 shipped levels no natural deadlock occurred**; shuffles are exercised by crafted boards and by 150 small 4x4/6-kind games (1 397 shuffles) |
| R-142 permute shuffle | U `T070`, `T071`, `R142_*`, `T072`; Q `shuffle_event_matches_board_and_ids_preserved`, `deadlock_with_holes...` | none |
| R-143 re-roll fallback | U `T084` | none |
| R-144 post-shuffle board | U `T070`; Q; S small boards | none |
| R-145 hint | U `T120`, `T121`, `R145`, `hint_does_not_change_the_replay`; Q `hint_draws_nothing_on_every_level`, `hint_empty_when_game_over`, `hint_tie_break...` | **Idle timer (`hint_idle_ms` 5000), restart on input, "same hint stays until the board changes" is view logic: not covered by any automated test** (manual case MC-HINT-1 in the plan). `tutorial.hint` override: U `test_tutorial_hint_is_a_valid_move` |
| §14 events | G (every M1 event type compared with Python); S (seq increasing, ends with input_ready) | none |

Summary: every M1-scope rule has at least one automated test. Open gaps, in priority order: (1) hint idle-timer behaviour (view, manual only); (2) no shipped level uses `spawn.weights` or more than one goal; (3) only one golden game per level against the Python reference (the soak checks self-consistency, not Python parity, on other seeds); (4) device / cross-platform determinism.
