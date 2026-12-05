# M3 coverage map — meta layer rule / INT case to test

Status: **historical** (M3 map, 2026-12-05). Counts in section 5 are as of wave B2 (476 tests, 469 pass); latest full run is 475 pass, 0 fail, 1 pending (bug 015). Paths are under `client/`.

Date 2026-12-05 · Build: worktree `claude/start-wave-10447f` on top of 5295ae3 (uncommitted meta layer wave A, `economy.json` M3 numbers, `rules.json` assist) · Author `qa-tester`. Contract under test: `docs/tech/meta-layer.md`. No UI exists, so everything below is logic (headless).

Legend. **D1** `client/tests/unit/test_meta_save_lives.gd` (26) · **D2** `test_meta_progress_attempts.gd` (19) · **D3** `test_meta_facade.gd` (20) · **D4** `test_meta_assist.gd` (20): the developer's 85 tests. **QM** `client/tests/qa/test_qa_m3_meta.gd` (63 deterministic adversarial tests) · **QS** `client/tests/qa/test_qa_m3_soak.gd` (1 seeded random walk: 8 walks x 330 events, invariants after every event, real core, ~13 s). Helper `client/tests/qa/m3_qa_world.gd`. `pending` = known defect (bug id), becomes a hard assertion when fixed.

## 1. Owner rules

| Rule | Developer tests | QA tests | Gap / note |
|---|---|---|---|
| 3 Golden Khinkali max (Q14) | D1 `starts_full_and_fail_costs_one`, `max_never_exceeded_by_load`, `many_missed_intervals_capped_at_max` | QM `F01_forward_jumps...` (up to 4e12 s), `F07b` (120 reads), `E_hostile_but_parseable_values_are_clamped` (99 -> 3); QS lives in [0,3] after every event | none |
| -1 only on a fail, every failed round, no free fails (Q35) | D2 `quit_after_first_move_is_a_fail`, `fail_screen_charges_only_on_leaving` | QM `free_fails_are_off_round_one_fail_costs_a_life_Q35`, `no_start_without_a_life...`; QS per-event lives delta (leave = exactly -1, win = 0, move = 0) | none |
| +1 per 20 min, also while closed | D1 `regen_across_closed_time`, `partial_progress_kept` | QM `F07_exactly_one_life_per_interval_boundary` (1199 s / 1200 s / 2399 / 2400), `F07b`, `F02` restore; QS regen bound `gain <= span/1200 + 1` per clock event and in total | none |
| Quit before first move free, after it a fail (Q14b) | D2 `quit_before_first_move_is_free`, `..._after_first_move_is_a_fail` | QM `quit_before_first_move_is_free_even_after_a_booster_and_repeated`, `kill_before_first_move_is_free`, `booster_only_attempt_resumes_and_quit_is_still_free`; QS `quit` expectation from the model (swaps > 0 or fail screen) | a booster before the first swap is stored and spent but the quit stays free: by design |
| +1 Khinkali ad only below max, <= 5/day (Q36) | D1 `ad_life_only_below_max`, `ad_daily_cap_and_rollover`, `ad_cap_resets_at_local_midnight`; D3 `free_life_ad_rules`, `free_life_daily_cap_through_meta` | QM `ad_free_life_*` (4), `F10_ad_cap_midnight_local_boundary_and_zone_change`, `E_ad_cap_survives_clock_moved_back...`; **`E_ad_cap_per_day_when_clock_goes_forward_then_back` pending: bug 008**; QS per clock-day counter (<= 5 unless a later day was used first) | bug 008 |
| +5 moves ad once per round | D2 `extra_moves_ad_once_then_win_resets_streak`; D3 `extra_moves_ad_once_per_round` | QM `ad_extra_moves_once_per_round_and_only_on_the_fail_screen`, `win_after_extra_moves_ad_is_a_win...`; QS ad then `continue_level` on live and shadow game | late / duplicate callback: bug 010 |
| Assist reads only the per-level streak and the player's switch, never ads (Q41, R-327) | D4 `t320..t329`, D3 `t326_ads_never_touch_the_assist` | QM `assist_level_and_plan_are_monotone...` (streak 0..39 + both ad kinds), `assist_streak_input_is_the_level_streak_only...`, `assist_switch_persists_and_is_frozen...`, `tutorial_level_ignores...`; QS plan of every level compared before / after every ad; level of each start checked against `AssistPolicy` with the model streak | none |
| Killed app resumes by replay, no life lost or dodged | D3 `kill_mid_level_resumes_without_charge`, `kill_on_fail_screen_does_not_dodge_the_charge`, D2 `resume_record_roundtrip` | QM `resume_replay_equals_uninterrupted_play_for_every_level_file` (6 real level files, assist retry seeds, boosters), `kill_on_the_fail_screen_then_extra_moves_ad...`, `kill_after_the_last_move_before_level_lost...`, `kill_after_the_winning_move_before_win_attempt...`, `kill_after_a_move_resumes_and_quit_then_costs_exactly_one`; QS 104 verified resumes: replay == live == uninterrupted shadow, board + score + moves + status | UI-side contract risks in the report section 5 |

## 2. Invariants (task item 1)

| Invariant | Where |
|---|---|
| lives in [0,3]; wait >= 0, 0 only at max | QS `_check` every event |
| lives rise only with elapsed time or a permitted ad | QS: delta per event type; QM `F02`, `F03` |
| ad lives <= 5 per clock day | QS + QM (bug 008 for forward-then-back) |
| progress pointer never moves back; stars / best score never decrease | QS `_check`; QM `pointer_and_best_results_never_go_back`; fallback to `.bak` rebases the baseline on purpose (one save earlier) |
| reload = state before kill | QS every kill (199 kills): persisted doc + computed lives/wait/ad counter identical. Only exception: a regenerated life shown but not yet saved is lost if the clock then moved back (fewer lives, never more) |
| resume replay = uninterrupted play | QS (shadow game) and QM (6 levels) |
| a fail is charged exactly once | QM `double_tap_leave...`, `reload_during_the_fail_screen...`, `kill_inside_the_charge_save...` (both crash stages); QS delta check + double-leave event (6x) |
| quit before first move costs nothing | QM x3, QS (4 free quits, 95 free kills) |
| settings and assist toggle persist | QM `settings_roundtrip...`, `assist_switch_persists...`; QS toggles + kills |
| assist level monotone in the streak, ads do not matter | QM, QS |

## 3. INT cases that apply to the logic layer

| Case | Test | Result |
|---|---|---|
| INT-A10 resume after long background / process kill | QM resume tests, QS kills | logic pass; real OS eviction needs a device |
| INT-A11 swipe-away mid-cascade: no free life, moves not double-counted | QM `kill_after_a_move...quit_costs_exactly_one`, `kill_after_the_last_move...`; QS `kill_before_terminal` (25x) | pass |
| INT-E01 kill during save (stress) | QS 42 injected crashes + 199 kills; D1 `many_cycles_stable` | pass; the 100 ms OS-level stress needs a device |
| INT-E02 crash at each atomic-save stage | QM `E02_...`, `E02b_the_command_and_its_booster_spend_land_in_the_same_save`, `kill_inside_the_charge_save`; QS `save_crashes` | pass |
| INT-E03 truncated / zero-length / garbage save | QM `E03_...` (6 variants), `E03b`; QS 72 fallback loads | pass; **bug 012** for valid JSON with null leaves |
| INT-E05 low storage during play | not testable headless; QM `E07` (read-only directory) covers "cannot write": no crash, `save_failed`, play continues | partial; see exploit X3 |
| INT-E07 save directory unwritable | QM `E07_unwritable_directory...` (chmod 555) | pass |
| INT-E08 downgrade (newer save) | QM `E08`, `E08b`; QS `newer_version` (17x) | pass: never overwritten, `.bak` untouched, `save_failed` reported |
| INT-E09 upgrade from every previous release | `SaveService._migrate_step` is empty (v1 is the first schema) | n/a until v2 |
| INT-F01 forward +1 h / 1 d / 1 y | QM `F01` | pass (refills, never above max; accepted limitation) |
| INT-F02 backwards -1 d / year 2000 | QM `F02` | pass |
| INT-F03 2099 then back | QM `F03` (no loss in between: harmless), `F03b` (loss while ahead) | **bug 009** |
| INT-F04 zone change, DST | QM `F04`, `F10`; QS clock kinds 4, 5 | pass |
| INT-F07 +-1 s at the regen boundary | QM `F07` | pass |
| INT-F06 / F11 server time reconciliation | needs the (parked) backend | not testable |
| INT-F09 device asleep longer than the interval | QM `F07b` (reads every 30 s) and any jump | pass |
| INT-J05 100 cold starts: save and log do not grow | QM `J05_hundred_cold_starts...`, `J05b` (700 attempts: 42 KB, log capped at 200) | pass |
| INT-J02 update over a previous build | D1 + `_migrate_step` only; level-data change **bug 011** | open |

## 4. Not covered (and why)

- Real wall clock, OS time-zone / DST changes, automatic time toggle (INT-F05): only the injectable `FakeClock` is exercised; `Clock.utc_offset_s()` was read once on this Mac (+4 h = 14400 s, sign correct) but not on iOS/Android.
- Real ad SDK timing, interstitial lifecycle, airplane mode during an ad (M5).
- Android Auto Backup / iCloud restoring an old save (exploit X8), file protection classes, real low-storage behaviour.
- Wave B wiring: core hook for `bias_extra` / effective moves (the core does not take them yet; QA applied `moves_left` by hand), the UI contract (section 5 of the report).
- The adversarial soak does not hammer the 5-ads-a-day cap (a walk rarely reaches 5 in one day); the cap is covered by QM unit-level cases.
- Mutation check done by hand (not kept in the repo): breaking the quit charge and the read-only guard made QS fail within one walk; removing the daily cap was NOT caught by QS but is caught by QM `ad_free_life_five_per_day...`.

## 5. Wave B2 additions (UI layer and bug re-tests), 2026-12-05

New suites: **QR** `client/tests/qa/test_qa_m3_retest.gd` (21) and **QU** `client/tests/qa/test_qa_m3_ui.gd` (17, 7 pending on bugs 013-016). Full suite 476 tests, 469 pass, 0 fail.

| Item | Test |
|---|---|
| Bug 008 (accepted), per-round-trip bound | QR `test_008_*` |
| Bug 009 | QR `test_009_*` (5) + QM `F03b` |
| Bug 010 | QR `test_010_*` (5) + QM ad tests + QU in-flight / Back / closed S12 / kill during ad |
| Bug 011 and X5, X6 | QR `test_011_*` (8) |
| Bug 012 and X3 | QR `test_012_fuzz_*` (1742 loads), `test_012_x3_*` |
| UI contract 1-7, QA report section 5 | developer `test_ui_m3_*` + QU flows (Back in all fail states, double taps, kill on fail A twice / B, +5 ad kill, settings cold start, DEV gating) |
| UX screens: touch >= 44, uppercase, Latin, viewport, clipping, safe area | QU audits at 6 viewport / text-size / notch combinations |
| UX S12 / fail A-B / pause / confirm / settings / resume states | QU tour (all states at each viewport) |
| Not covered | real clock, ads, Dynamic Island, interruptions, status-bar change while running: run-sheet `m3-device-runsheet.md` |
Mutation sanity not repeated for QR / QU. Test caveat: `W.rules()` is a cached object shared by all scripts; mutate a private copy (`DataLoader.load_rules()`).
