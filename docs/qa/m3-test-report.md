# M3 test report — meta layer wave A (Golden Khinkali, save, progress, attempts, assist, ads stub, boosters)

Status: **historical** (dated record, 2026-12-05). Two reports in one file: the wave A report and the wave B2 final report. Counts are as of those runs. Since then: bugs 009-012 closed, 013 / 014 / 016 / 018 fixed (layout audit passes, Simulator re-check pending), 015 open; latest full run 34 scripts, 476 tests, 475 pass, 0 fail, 1 pending (bug 015), 21 434 asserts, 133 s. The NO-GO for large text and small phones in the final verdict is superseded by those fixes at layout level only.

Date 2026-12-05 · Tester `qa-tester` · Godot 4.7.2 (macOS, headless), GUT 9.7.1 · Build: worktree `claude/start-wave-10447f` on 5295ae3, uncommitted (`client/src/meta/*`, `economy.json`, `rules.json`; the designer was editing level and rules data in parallel). Contract: `docs/tech/meta-layer.md`. Coverage map: `m3-coverage.md`. Logic only: there is no UI and nothing was run on a device.

## 1. What was run

| Run | Result |
|---|---|
| Full suite, documented command (`--import`, then `-gconfig=res://.gutconfig.json`) | 26 scripts, **364 tests: 356 pass, 6 pending (known defects, below), 2 FAIL**, 105 s. Before: 300/300 (85 of them the developer's meta tests). My additions: **64 tests** (63 + 1 soak) |
| The 2 failures | `client/tests/unit/test_parity.gd::test_golden_replays_match_python_reference` and `test_golden_replays_m2_specials_boosters_blockers`: golden replays of `kakheti.sagarejo.01..03` no longer match (moves 21 -> 26 / 18 -> 20 / 20 -> 22, boards differ). Cause: `client/data/levels/kakheti/sagarejo/round_01..03.json` are modified in the worktree (designer, parallel edit) and `client/tests/fixtures/golden_replays*.json` were not regenerated. **Not filed as a bug and not caused by the meta layer**; the designer/developer must re-run `tests/tools/gen_golden.py` after the level edit |
| `client/tests/qa/test_qa_m3_meta.gd` | 63 tests: 57 pass, 6 pending. Lives and clock (INT-F01..F07, F10), +1 Khinkali ad (cap, outcomes, async), +5 moves ad, attempts and charges (double leave, kill in the charge save, kill on the fail screen), pointer / stars / best score, assist (monotone, ads never read, frozen in a running attempt, switch persists, tutorial), settings, save faults (truncated, empty, garbage, binary, wrong block types, stale temp, newer version, read-only directory, crash at both save stages, command + booster in one save, hostile values, 100 cold starts, 700 attempts), boosters (grants once, cap, replayed boss), resume with the real core (6 level files) |
| `client/tests/qa/test_qa_m3_soak.gd` | 1 test: 8 walks x 330 events, seed fixed, **0 invariant violations**, 12.6 s. Exercised: 125 starts, 707 commands, 27 wins, 28 charged fails, 46 charged quits, 4 free quits, 95 free kills, 199 kills, **104 resumes compared to an uninterrupted shadow game (0 differences)**, 22 ad lives, 3 +5-moves ads, 287 clock events (forward, back, DST, zone, midnight, +-1 year, +40 years), 159 faults (72 `.bak` fallbacks, 42 crashes inside a save, 25 stale temp files, 17 newer-version files), 6 double-taps on Leave |
| Mutation check (by hand, reverted) | quit not charged -> soak fails at step 24; read-only guard removed -> soak fails; ad cap removed -> soak does not notice but 4 deterministic tests fail. Product files restored byte for byte |
| Bug 001 check | `.gutconfig.json` already scans `client/tests/qa/`; my files are picked up by the default command (26 scripts). **Finding for CI:** a test script with a parse error is skipped by GUT with only a warning (I hit this while drafting); CI should fail on `Ignoring script` |

## 2. Verdict per owner rule

All owner rules hold in code. 3 max: yes. -1 only on a fail, no free fails: yes, including round 1. +1 per 20 min, closed time counts, partial progress kept, exactly one life at the boundary: yes. Quit before the first move free, after it a fail: yes (a booster alone does not make it a fail). +1 ad only below max, 5 a day: yes except bug 008. +5 moves once per round: yes (bug 010 for a late callback). Assist reads only the per-level streak and the switch: yes, plans of every level are identical before and after any ad. A killed attempt resumes by replay with no life lost or dodged: yes (also on the fail screen, after the last losing move, after the winning move, and when the process dies inside the charge save).

## 3. Bugs filed (in `docs/qa/bugs/`)

| Id | Title | Sev / Pri |
|---|---|---|
| 009 | Regen frozen for the size of a clock correction after a loss (1 day ahead = 24 h 20 min wait) | S3 / P2 |
| 011 | Stored attempt has no level-data fingerprint: replay after an update silently differs | S3 / P2 |
| 010 | Late or duplicated rewarded-ad callbacks report a reward that was not applied | S3 / P3 |
| 012 | Five loaders raise script errors on null / wrong-typed leaves of valid JSON | S3 / P3 |
| 008 | Ad-life daily cap exceeded after clock forward then back (one day slot) | S4 / P3 |

No S1 or S2. Each has a `pending` test that turns into a hard assertion once fixed.

## 4. Design probes: exploits and unfairness

| # | Finding | Sev | Reproduction | Proposed rule |
|---|---|---|---|---|
| X1 | Clock forward refills Khinkali and resets the ad day | S3, accepted by the developer | lose 3, clock +1 h: 3 lives (QM `F01`) | Accept for an offline game whose lives are not sold (no IAP). If it matters later: server time check when online (backend parked); until then no code change |
| X2 | Force-quit at the last move | none | kill after the last losing swap: replay reaches the loss, Leave charges once (QM `kill_after_the_last_move...`, QS) | Holds. Residual: a kill between the core accepting a swap and `record_command` loses that swap (a free undo / peek). Wave B contract: call `record_command` in the same frame as the accepted swap, before any animation |
| X3 | Failed save = dodgeable charge | S3 | write fails (full / read-only): the fail is charged in memory only; kill -> uncharged. Same in `newer_version` read-only mode: nothing persists | Wave B: when `last_save_ok` is false, show a message and refuse to start a new attempt (or keep the fail screen until a save succeeds) |
| X4 | Clock correction backwards after a network sync | S3 | bug 009 | Clamp `anchor = now` when `anchor > now + regen_s`. Same exposure as X1 (back-then-forward), so no new exploit class; the stricter alternative is an uptime reference stored with the anchor. **Owner / Team Lead decision** |
| X5 | App update changes level or rules data while an attempt is stored | S3 | bug 011 | `data_hash` in the attempt; mismatch = `drop_unreplayable()`, a free quit (accepted dodge limited to updates) |
| X6 | Save-file growth | none | 700 attempts: 42 KB (log capped at 200); 300 commands in one attempt: < 40 KB; 100 cold starts: byte-identical | `commands[]` is uncapped on load: cap at e.g. 300 and drop a longer list as `unreplayable` |
| X7 | Two rapid saves | none | `.bak` = the previous save; corrupting main returns exactly one save earlier (QM `two_rapid_saves...`); a charged fail can come back as the fail screen and is charged once again | Behaves as documented |
| X8 | Old save restored by OS backup (iCloud, Android Auto Backup) or manual copy | S3 | not run (needs a device): an old file refills lives and undoes fails | Exclude `user://save.json*` from auto backup, or accept (cloud sync is parked) |
| X9 | Time-zone travel moves the ad-cap day | S4 | clock offset +14 h: a new local day starts mid-day (QM `F10`) | Accept, or key the cap on the UTC day |
| X10 | Free scouting by quit-before-first-move | none | same seed each time at streak 0; the board is visible anyway; Wind / Whip spent before quitting are lost | Holds |
| X11 | `LivesService.ads_used_today` depends on `utc_offset_s`, which only `Meta.ad_eligible/_on_ad_done` set | S4 | a new `Meta` has offset 0 until the first ad call: a UI label "ads left today" read earlier would use the UTC day | Wave B: set the offset in `Meta` on load, or expose `ads_left_today()` on `Meta` |
| X12 | Regeneration is persisted by the next save, not by the read | S4 | clock forward (3 lives shown), back, kill: reload shows fewer lives (never more) | Safe side; no change needed |

## 5. Contract risks for wave B (UI wiring), none is a defect today

1. After a resume, the replay can end in `won` or `lost` while the stored state is still `playing` (kill between the last `record_command` and `win_attempt` / `level_lost`). The UI must check the status after replay and call them. If it does not, an attempt that was already won stays open, blocks starting any level, and `quit` charges a fail for a won game (QM `kill_after_the_winning_move...`).
2. An attempt that is started but has no command stays open in memory; Back/Home must call `quit_attempt()`, otherwise `start_attempt` is refused for every level until restart.
3. The core has no input for `bias_extra` or `effective_moves`; QA set `moves_left` after `start()`. The wave B adapter must apply the plan identically on start and on replay, or the replay diverges.
4. `request_rewarded` has no in-flight guard (bug 010): disable both ad buttons while an ad is showing.
5. The booster spend and the command are one atomic save (verified at both crash stages), but nothing restores a spent booster if the replay later fails: acceptable, noted.

## 6. Risks and what was not tested

- **Needs a device or the UI:** real clock / DST / automatic-time changes, airplane mode during an ad, OS process eviction and background timing, low storage, backup/restore of the save file (X8), iOS data protection, Georgian text of the "newer save" / "save failed" messages, ad SDK behaviour (M5), accessibility of the fail screen, the screen-level cases of INT-A.
- INT-F06 / F11 (server time) not testable until a backend exists; INT-E09 (migration) not testable until save v2.
- Level data was being edited by the designer during the run; my level-based tests only use level files as board sources (relabelled ids), they do not depend on goals or moves, but a changed file changes the boards they replay.
- The soak models the rules independently but shares the developer's `AssistPolicy` for the expected plan (checks level and seed set, not the exact retry-seed pick; D4 covers that).

## 7. GO / NO-GO

**GO for the meta layer logic (wave A), conditional.** Every owner rule is enforced and no S1/S2 was found in 364 tests, 330-event random walks with real-core resume, and fault injection at every save stage. Conditions before wave B is called done: (1) decide X4 / bug 009 and X5 / bug 011 (both P2, cheap now); (2) wave B honours section 5 items 1, 2 and 3 and the X3 save-failure message; (3) regenerate the sagarejo golden fixtures (the 2 red tests are data drift, not the meta layer) so the suite is green; (4) a device pass for the items in section 6 before M3 exit.

## 8. Next step
Developer: bugs 009, 011, 012 and the in-flight guard of 010. Designer/developer: regenerate golden replays after the Sagarejo level edit. Team Lead: rule on X4, X8, X9. QA: re-test the five bugs when fixed, then write UI test cases for the lives, fail and settings screens once `docs/ux/m3-screens.md` is wired.

---

# Final M3 report (wave B2: UI layer, bug re-tests) — 2026-12-05

Build: worktree `claude/start-wave-10447f`, 5295ae3 + uncommitted meta layer and UI. Godot 4.7.2 headless, GUT 9.7.1. No phone, no iOS Simulator run by QA.

## Runs
| Run | Result |
|---|---|
| Full suite, documented command, idle machine | 34 scripts, **476 tests: 469 pass, 7 tests pending (known defects 013-016, 14 pending notes), 0 FAIL**, 131 s. The earlier sagarejo golden-replay failures are gone (fixtures regenerated by the developer) |
| New: `client/tests/qa/test_qa_m3_retest.gd` | 21 tests, all pass: bugs 008-012 attacked (see below) |
| New: `client/tests/qa/test_qa_m3_ui.gd` | 17 tests: 10 pass, 7 pending. Layout audit of every state of every M3 screen at 390x844 normal, 390 large + 59 pt notch, 375x667 normal and xlarge, 360x740 xlarge, 360x640 normal; flows: Android Back in every fail state, double taps, kill on the fail screen twice then decline (one charge), kill on state B, ad in flight + Back, kill during the +5 ad, S12 closed during an ad, settings applied after a cold start, DEV row follows `OS.is_debug_build()`, no Latin letters in the 158 ka strings |
| Soak flake | `test_qa_m3_soak.gd` no longer asserts 25 s: only a 180 s hang guard, runtime printed (counts of events and resumes stay the bound). Other qa soaks already have no tight budget (`test_soak.gd` guard 300 s, `test_qa_m2_soak.gd` none). Wrote nothing to product code |

## Bug re-tests
| Bug | Result | Tried to break it |
|---|---|---|
| 009 regen freeze | **verified** | back 1 day then forward; back at 0 lives and 1 year; reload before any read; 8 back-step sizes x 3 losses x 5 elapsed: count never rises, wait <= 1200 s. Back-then-forward oscillation pays what a forward jump pays (accepted X1) |
| 010 ad callbacks | **verified** | stale callback after cancel, adapter answering twice, clock jump to max during an ad (reported `failed`, no cap used), kill during an ad, UI Back during the ad, S12 closed during an ad |
| 011 data fingerprint | **verified** | changed moves / pool / goal / grid / seed drop free; seed-pool-only change keeps the attempt and replays identically; tutorial, assist and view-only rules do not drop; rules the core reads do; drop on the fail screen; 301 commands `dropped_too_long`, 300 resume. Residual: a stored attempt with no hash is not checked (pre-fix saves only) |
| 012 null leaves | **verified** | 1742 loads of saves with every node replaced by 13 hostile values, no script error |
| X3 save failure | verified | `start_attempt` returns `save_failed`, no attempt opened, recovers |
| 008 ad cap | **accepted** | correction: the exposure is one extra partial cap **per clock round trip** (3 trips = 12 extra ad lives), not one in total; each needs a lost Khinkali |

## UI layer: findings (new bugs 013-018)
| Id | Sev | Finding |
|---|---|---|
| 013 | S3 P2 | extra large text: unwrapped countdown widens the list and pause popup; Settings gear off-screen below ~445 pt width |
| 016 | S3 P2 | popups not clamped: S12 Back to map off-screen at 360x640; Retry / No thanks / ad button off-screen at xlarge on 375x667; booster bar in the home band at large text |
| 014 | S3 P3 | HUD level title truncated (round number hidden) at 390 normal |
| 015 | S4 P3 | dropped-attempt toast = generic error text (needs a new string) |
| 018 | S4 P3 | screenshot mode `--notch` does not reach the first list screenshot |
| 017 | S3 P2, **verified** | list top bar under the Dynamic Island: fixed by `SafeArea`; layout-verified, Simulator / phone re-check pending |

Contract (UX m3-screens + QA section 5) checked and **holding**: record_command before animation; replay end closed via `finish_if_replay_ended`; no attempt left open after Back / Home / Android Back (and a safety net in `show_list`); Android Back never quits from a board and does nothing mid-animation; fail charge once across two kills on the fail screen, a kill on state B, double taps on Leave / No thanks; ad buttons disabled in flight, Back cancels the ad and a late reward is ignored; settings persist and are applied on a cold start; touch targets >= 44 pt everywhere (0 findings); Georgian never uppercased (0); no Latin text in player strings; DEV buttons gated by `OS.is_debug_build()` (a Release export has none; an Xcode Debug run does). Observations, not defects: Android Back on the list does nothing (cannot exit with Back); the UI reads the safe area only at build, so a live status-bar change (call / hotspot bar) is untested; the screens use the stub ad adapter, which a release build must not ship (M5 / release-checklist gate).

## Final verdict (GO / NO-GO per area)
| Area | Verdict |
|---|---|
| Meta layer logic (lives, attempts, saves, assist, ads, boosters) | **GO**: 0 open S1/S2/S3, 5 bugs closed or accepted, 330-event soak clean |
| Resume / fail / pause / S12 flows | **GO** headless; device kill and interruption cases in the run-sheet |
| Default-size UI on normal phones (>= 375 pt, 667+ tall) | **GO** except bug 014 (cosmetic-level) |
| Accessibility text size ძალიან დიდი / small 16:9 phones | **NO-GO** until bugs 013 and 016 are fixed (P2) |
| Real ads, real clock, Dynamic Island, interruptions | **NOT TESTED**: need the owner's phone (`m3-device-runsheet.md`, 17 cases, 10 phone-only) |

M3 can exit when 013 and 016 are fixed and re-tested, and the run-sheet comes back.
