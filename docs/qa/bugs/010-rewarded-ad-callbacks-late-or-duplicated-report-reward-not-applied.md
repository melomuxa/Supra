---
id: 010
title: "Meta.request_rewarded: a late 'rewarded' callback (attempt already ended) or a second in-flight request reports success although no reward is applied"
status: closed (2026-12-05)
severity: S3
priority: P3
component: ads
owner: game-developer
reported_by: qa-tester
reported_on: 2026-12-05
duplicate_of:
related: [Q36, R-320, R-327, docs/tech/meta-layer.md]
---

# 010: Late or duplicated rewarded-ad callbacks

## Build and environment
| Field | Value |
|---|---|
| Game version / build number | n/a (no UI yet), meta layer wave A, `StubAdsService` is synchronous so only a deferred adapter shows it |
| Commit / tag | 5295ae3 + uncommitted worktree `claude/start-wave-10447f` |
| Godot version / export template | 4.7.2, GUT 9.7.1 |
| Export preset | headless |
| Platform | desktop macOS (logic only; real SDKs are asynchronous) |
| Language | n/a |
| Network | n/a |
| Account / save state | fresh |
| Seed and level | n/a |

## Reproducibility
Deterministic with `W.DeferredAds` (callback held by the test). 2 of 2 variants.

## Steps to reproduce
Variant A (late callback):
1. Fail screen showing (`level_lost`). `request_rewarded("extra_moves", cb)` with an adapter that answers later.
2. Player taps Leave: `leave_fail_screen()` (the fail is charged, attempt gone).
3. The ad finishes: adapter calls back `rewarded`.

Variant B (double tap):
1. Lives 2. `request_rewarded("free_life")` twice before the first ad finishes (no in-flight guard: both return true).
2. Both ads finish `rewarded`.

## Expected result
A: the reward is not applied (correct) AND the callback must not tell the UI "rewarded" for something that was not applied, because the UI then calls `Game.continue_level()` on a finished attempt. B: a second ad must not be started while one is in flight; the player must not watch an ad for nothing.

## Actual result
A: state unchanged (good), but `on_done(kind, "rewarded")` is still called. B: both requests are accepted; the second reward is dropped silently at max lives (a wasted ad).

## Evidence
`test_qa_m3_meta.gd::test_ad_late_extra_moves_callback_after_leaving_the_fail_screen_changes_nothing` and `test_ad_double_tap_on_free_life_wastes_the_second_ad`: `KNOWN DEFECT 010 ...` (pending). The state-unchanged half is asserted and passes.

## Impact and workaround
Rare (needs a slow ad plus a tap); wrong UI branch or a wasted ad. Workaround: UI must disable the buttons while an ad is in flight (not specified yet, flagged for wave B).

## Suspected cause (optional, hypothesis)
`request_rewarded` checks eligibility once, before the ad; `_on_ad_done` re-checks inside `apply_*` but ignores the result and always forwards `outcome`.

## Severity and priority rationale
S3 (wrong result, workaround in UI). P3 until a real adapter exists (M5). Proposed: `_ad_in_flight` flag in `Meta`; `_on_ad_done` forwards `"declined"`/a new `"not_applied"` outcome when `apply_*` returned false.

---
## Fix (filled by the developer)
| Field | Value |
|---|---|
| Fixed by | game-developer |
| Commit / build containing the fix | worktree `claude/start-wave-10447f` on 5295ae3, uncommitted (2026-12-05) |
| What was changed | `Meta`: one ad at a time (`_ad_pending`, `ad_in_flight()`), `cancel_pending_ad()` with a token so a late callback is ignored, `on_done` at most once, a rewarded ad whose reward cannot be applied is reported as `failed`, never `rewarded`. UI: both ad buttons disabled while in flight, 10 s timeout cancels. |
| Regression test added (path) | `tests/unit/test_meta_fixes.gd`; `tests/qa/test_qa_m3_meta.gd` (the 2 original tests, now hard); `tests/qa/test_qa_m3_retest.gd::test_010_*` (5); `tests/qa/test_qa_m3_ui.gd` (in-flight + Back, closed S12 + late reward, kill during the ad) |

## Verification (filled by QA only)
| Field | Value |
|---|---|
| Verified on build | worktree `claude/start-wave-10447f`, 5295ae3 + uncommitted wave A/B2 |
| Date | 2026-12-05 |
| Device(s) / environment | Godot 4.7.2 headless on macOS (FakeClock); no phone |
| Steps re-run exactly as written above | yes: the original tests in `test_qa_m3_meta.gd` (now hard assertions) plus `test_qa_m3_retest.gd` |
| Result | PASS. Variant A (late callback after leaving the fail screen): state unchanged and `failed` reported. Variant B (double request): refused while in flight. Extra: stale callback after cancel + new request is ignored and the live ad still works; an adapter that answers twice reports once; clock jump to max during the ad reports `failed` and uses no cap; declined / failed / offline leave the state byte-identical and free the flag; kill during an ad leaves no flag and no reward; UI Back during the +5 ad = one charge, late reward ignored; S12 closed during an ad then the reward arrives = +1 Khinkali once, no engine error. |
| Adjacent areas re-tested | Fail screen A/B transitions, S12 states, daily cap. |
| Not tested (and why, e.g. no physical device available) | Real ad SDK latency, backgrounding during an ad (M5; the build uses the stub, which answers at once). |

## Regression coverage (filled by QA before closing)
The two tests above become hard assertions once fixed.

## History
| Date | Who | Change |
|---|---|---|
| 2026-12-05 | qa-tester | opened |
| 2026-12-05 | qa-tester | verified headless; real async SDK behaviour is M5 |
| 2026-12-05 | qa-tester | closed: change committed in 29e1d99, regression tests in client/tests/qa/test_qa_m3_retest.gd (suite 476 tests, 0 fail) |
