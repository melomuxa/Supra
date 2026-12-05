---
id: 011
title: "A stored mid-level attempt carries no fingerprint of the level/rules data: after an app update its command replay silently produces a different game"
status: closed (2026-12-05)
severity: S3
priority: P2
component: save
owner: game-developer
reported_by: qa-tester
reported_on: 2026-12-05
duplicate_of:
related: [INT-A10, INT-A11, INT-J02, docs/tech/meta-layer.md "Resume after a kill"]
---

# 011: No content fingerprint in the resumable attempt

## Build and environment
| Field | Value |
|---|---|
| Game version / build number | n/a (no UI yet), meta layer wave A |
| Commit / tag | 5295ae3 + uncommitted worktree `claude/start-wave-10447f` |
| Godot version / export template | 4.7.2, GUT 9.7.1 |
| Export preset | headless |
| Platform | desktop macOS (logic only) |
| Language | n/a |
| Network | n/a |
| Account / save state | attempt with 4 commands stored |
| Seed and level | `data/levels/kakheti/gurjaani/round_02.json` relabelled a.x.02, run seed from the plan |

## Reproducibility
Deterministic, 1 of 1.

## Steps to reproduce
1. Start an attempt, play 4 commands with the real core, kill, read `resume_attempt()`.
2. Replay the stored commands onto the level as it would be after an update (here: another board file under the same id).
3. Compare with the uninterrupted game.

## Expected result
The resume must either reproduce the game the player left, or detect that it cannot and take a defined, fair path (documented: `drop_unreplayable()` only "if the level can no longer be loaded").

## Actual result
The stored attempt keys are `attempt_no, fail_streak, assist, run_seed, base_seed, effective_moves, bias_extra, assist_moves, hint_idle_ms, swaps, ad_extra_moves, level_id, state, ad_life_used, commands`: no data/rules/core version or hash. A changed grid, pool, weights, goals or `rules.json` replays the swaps onto a different board (swaps may be rejected, the score and goal differ) and the player continues a game they never played. `run_seed` and `effective_moves` are stored, so a changed seed or move count alone is harmless.

## Evidence
`test_qa_m3_meta.gd::test_DESIGN_the_stored_attempt_has_no_fingerprint_of_the_level_data` (`KNOWN DEFECT 011`, pending; the setup assertion proves the replay really differs).

## Impact and workaround
Players who update the app while a level is paused (or whose app is OS-killed and then updated). Designer data edits during live-ops (M7 region updates) make it likely. Workaround: none; unfair outcome is possible (the loss is charged on a game they did not play).

## Suspected cause (optional, hypothesis)
Resume designed for the same build only.

## Severity and priority rationale
S3 (wrong, rare, no data loss). P2 because it is cheap to prevent now and expensive after launch. Proposed rule: store `data_hash` (hash of the level JSON + `rules.json` + core version) in the attempt; on mismatch call `drop_unreplayable()` = free quit, no charge (documented as an accepted dodge, only after an update). Wave B must also handle a replay that ends in a terminal status while meta still says "playing" (see test report, contract risks).

---
## Fix (filled by the developer)
| Field | Value |
|---|---|
| Fixed by | game-developer |
| Commit / build containing the fix | worktree `claude/start-wave-10447f` on 5295ae3, uncommitted (2026-12-05) |
| What was changed | New `DataFingerprint.of(level, rules)` (16 hex): level content + the rules values the core reads (incl. `spawn_bias`); excludes the level `assist` block and rules `assist`/`hint_idle`. Stored as `data_hash`; `Meta.resume_attempt(lv)` mismatch = free quit `{"status":"dropped_updated"}`; stored `commands` over 300 = `dropped_too_long`; `record_command` refuses the 301st. |
| Regression test added (path) | `tests/unit/test_spawn_bias_assist.gd`, `tests/unit/test_ui_m3_resume.gd`; `tests/qa/test_qa_m3_meta.gd::test_DESIGN_...` (hard); `tests/qa/test_qa_m3_retest.gd::test_011_*` (8) |

## Verification (filled by QA only)
| Field | Value |
|---|---|
| Verified on build | worktree `claude/start-wave-10447f`, 5295ae3 + uncommitted wave A/B2 |
| Date | 2026-12-05 |
| Device(s) / environment | Godot 4.7.2 headless on macOS (FakeClock); no phone |
| Steps re-run exactly as written above | yes: the original tests in `test_qa_m3_meta.gd` (now hard assertions) plus `test_qa_m3_retest.gd` |
| Result | PASS. Tried to break: changed move count, changed tile pool, changed goal, changed grid row, changed level seed: each drops the attempt as a free quit (lives and streak unchanged, persisted, reported once, level restartable). Seed-pool-only change (assist block re-measured): NOT dropped and the replay with the stored plan equals the live game. Tutorial / assist fields of the level and view-only rules (hint delay, assist numbers): same hash. Rules the core reads (spawn_bias x3, score, cascade, ad_extra_moves, whip damage, shuffle): hash changes. Data change while on the fail screen: free drop. 301 stored commands: `dropped_too_long`, once, free; exactly 300 still resumes. |
| Adjacent areas re-tested | Resume on the fail screen, ad state, assist retry seeds. |
| Not tested (and why, e.g. no physical device available) | Residual (documented): an attempt stored by a build without the hash (empty `data_hash`) is not checked; irrelevant once wave A has shipped nowhere. The hash is conservative: it also drops attempts for any change of `rules_version` / level `seed` / star thresholds (a free quit, never a charge). |

## Regression coverage (filled by QA before closing)
The DESIGN test above.

## History
| Date | Who | Change |
|---|---|---|
| 2026-12-05 | qa-tester | opened |
| 2026-12-05 | qa-tester | verified headless |
| 2026-12-05 | qa-tester | closed: change committed in 29e1d99, regression tests in client/tests/qa/test_qa_m3_retest.gd (suite 476 tests, 0 fail) |
