---
id: 012
title: "Loading a syntactically valid save with a null / array leaf value raises a script error (int(null)) in five meta loaders, so every launch breaks"
status: closed (2026-12-05)
severity: S3
priority: P3
component: save
owner: game-developer
reported_by: qa-tester
reported_on: 2026-12-05
duplicate_of:
related: [INT-E03, docs/tech/meta-layer.md "Every value is clamped on load"]
---

# 012: Meta loaders crash on null / wrong-typed leaves of valid JSON

## Build and environment
| Field | Value |
|---|---|
| Game version / build number | n/a (no UI yet), meta layer wave A |
| Commit / tag | 5295ae3 + uncommitted worktree `claude/start-wave-10447f` |
| Godot version / export template | 4.7.2 (debug build, headless) |
| Export preset | headless |
| Platform | desktop macOS |
| Language | n/a |
| Network | n/a |
| Account / save state | hand-edited or damaged save |
| Seed and level | n/a |

## Reproducibility
Deterministic, 5 of 5 loaders.

## Steps to reproduce
1. Write `user://save.json` = `{"save_version":1,"saved_at":1,"lives":{"lives":null},"progress":{},"settings":{},"boosters":{}}` (valid JSON, all four blocks present, so `SaveService._well_formed` accepts it).
2. `Meta.load_from()`.
Other leaves: `progress.levels.<id>.stars = null`, `boosters.counts.whip = null`, `attempt.swaps = null`, `attempt.commands[].from = 5`.
Probe script output (each line is a separate GDScript error):
```
LivesService.load_dict (lives_service.gd:49)       Invalid call. Nonexistent 'int' constructor.
ProgressState.load_dict (progress_state.gd:159)    Invalid call. Nonexistent 'int' constructor.
BoosterInventory.load_dict (booster_inventory.gd:74) Invalid call. Nonexistent 'int' constructor.
AttemptService._normalise_attempt (attempt_service.gd:217) Invalid call. Nonexistent 'int' constructor.
AttemptService._cell (attempt_service.gd:210)      Invalid access to property or key '0' on a base object of type 'int'
```

## Expected result
"Every value is clamped on load" (meta-layer.md); INT-E03: damaged save falls back to `.bak` or fresh with a message, never a crash.

## Actual result
The statement that fails aborts the loader (debug: script error; release: the function returns early), leaving the meta half-loaded. The next launch reads the same file, so it repeats until the file is deleted.

## Evidence
Opt-in test `test_qa_m3_meta.gd::test_E_hostile_null_leaf_values_in_valid_json` (run with `QA_PROBE_BUGS=1`; by default `pending`, because GUT counts engine errors as failures). Probe script and output reproduced in this file.

## Impact and workaround
Needs a corrupted-but-parseable file (disk damage mostly yields unparseable JSON; a hand edit, a future build writing `null`, or a sync merge bug could produce it). Workaround: delete the save (loses progress).

## Suspected cause (optional, hypothesis)
`int(x)` on `Variant` without a type guard; only strings and numbers convert.

## Severity and priority rationale
S3: data-dependent crash with a workaround, very unlikely today; P3, but cheap (one `_as_int(v, default)` helper), and a prerequisite for the cloud-sync path in the technical plan.

---
## Fix (filled by the developer)
| Field | Value |
|---|---|
| Fixed by | game-developer |
| Commit / build containing the fix | worktree `claude/start-wave-10447f` on 5295ae3, uncommitted (2026-12-05) |
| What was changed | New `SafeRead` (typed readers for untrusted JSON leaves); all five loaders and `AttemptService._cell/_normalise_attempt` use it: null, wrong type, NaN/huge numbers give the fallback instead of a script error. |
| Regression test added (path) | `tests/unit/test_meta_fixes.gd`; `tests/qa/test_qa_m3_meta.gd::test_E_hostile_*` (now unconditional); `tests/qa/test_qa_m3_retest.gd::test_012_fuzz_*` |

## Verification (filled by QA only)
| Field | Value |
|---|---|
| Verified on build | worktree `claude/start-wave-10447f`, 5295ae3 + uncommitted wave A/B2 |
| Date | 2026-12-05 |
| Device(s) / environment | Godot 4.7.2 headless on macOS (FakeClock); no phone |
| Steps re-run exactly as written above | yes: the original tests in `test_qa_m3_meta.gd` (now hard assertions) plus `test_qa_m3_retest.gd` |
| Result | PASS. Fuzz: every node (containers and leaves, first 3 array items) of two real saves (playing attempt with swap + whip + wind, and a fail-screen attempt) replaced by 13 hostile values (null, string, number string, float, negative, +-1e300, bool, [], [1,2], {}, {"a":null}, [null]): 1742 loads, no script error (GUT fails on any engine error), lives always in 0..3, and `lives_now`, `seconds_to_next_life`, `plan_attempt`, `resume_attempt`, `quit_attempt`, `save` and a reload all work. |
| Adjacent areas re-tested | Save faults (truncated, newer version), X3 save-failure refusal (`start_attempt` returns `save_failed`, no attempt opened, round starts again once saving works: `test_012_x3_*`). |
| Not tested (and why, e.g. no physical device available) | Disk-level corruption on a device (low storage), iOS data protection. |

## Regression coverage (filled by QA before closing)
The opt-in test above; once fixed make it unconditional.

## History
| Date | Who | Change |
|---|---|---|
| 2026-12-05 | qa-tester | opened |
| 2026-12-05 | qa-tester | verified headless (1742 mutated loads) |
| 2026-12-05 | qa-tester | closed: change committed in 29e1d99, regression tests in client/tests/qa/test_qa_m3_retest.gd (suite 476 tests, 0 fail) |
