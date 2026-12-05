---
id: 009
title: "A Khinkali lost while the phone clock is ahead freezes regeneration for the size of the later correction (1 day ahead = 24 h 20 min wait)"
status: closed (2026-12-05)
severity: S3
priority: P2
component: economy
owner: game-developer
reported_by: qa-tester
reported_on: 2026-12-05
duplicate_of:
related: [INT-F02, INT-F03, INT-F11, Q14, docs/tech/meta-layer.md]
---

# 009: Honest clock correction after a loss freezes the Khinkali timer

## Build and environment
| Field | Value |
|---|---|
| Game version / build number | n/a (no UI yet), meta layer wave A |
| Commit / tag | 5295ae3 + uncommitted worktree `claude/start-wave-10447f` |
| Godot version / export template | 4.7.2, GUT 9.7.1 |
| Export preset | headless |
| Platform | desktop macOS (logic only, FakeClock) |
| Language | n/a |
| Network | n/a (the real trigger is a network time sync) |
| Account / save state | fresh |
| Seed and level | any |

## Reproducibility
Deterministic, 1 of 1. First seen: wave A. Regression? no.

## Steps to reproduce
1. Fresh `Meta` (3 Khinkali), `FakeClock` at T0.
2. Clock `T0 + 86400` (phone clock one day ahead, wrongly set or timezone mistake).
3. Fail one round (`start_attempt`, `record_command`, `level_lost`, `leave_fail_screen`): lives 2, anchor = T0 + 86400.
4. Clock back to T0 (automatic network time sync, or the player fixes it).
5. Read `seconds_to_next_life()`.

Automated: `test_qa_m3_meta.gd::test_F03b_honest_clock_correction_after_a_loss_does_not_freeze_regen_for_days` (`pending` until fixed).

## Expected result
INT-F02/F03 (interruption-tests.md): "no permanently stuck timer; a last-seen/anchor in the future must not freeze regen". The wait after a correction should stay near 20 min.

## Actual result
`seconds_to_next_life()` = 87 600 s (24 h 20 min). The anchor never moves back, so regeneration is zero until real time reaches the old (wrong) anchor, then one more interval. With a 1-year error the wait is 1 year. The meta-layer doc lists this as a known edge ("delays regen by the size of the correction"), but it hits an honest player (wrong date, DST/zone mistake, network sync) and no UI wording explains it.

## Evidence
`KNOWN DEFECT 009: wait after a 1-day clock correction is 87600 s (should be <= 1200 + slack)`. Code: `LivesService.lose_life` (`regen_anchor_ts = now` at max, no sanity bound) and `seconds_to_next_life` (`regen_s - elapsed` for negative elapsed).

## Impact and workaround
Any player whose clock was ahead when a life was lost and is later corrected: locked out of free regeneration for the size of the error; the +1 Khinkali ad still works (below max), which softens it. Workaround: the player sets the clock ahead again (an exploit path, which is why the rule needs a decision).

## Suspected cause (optional, hypothesis)
Anchor is an absolute wall-clock time with no upper sanity bound.

## Severity and priority rationale
S3: wrong behaviour, workaround exists (ad, wait). P2: honest-player impact and a store-review risk ("lives broken"). Proposed rule (owner / Team Lead decision, trade-off in `m3-test-report.md` section 4): when `anchor > now + regen_s`, treat it as a correction and clamp `anchor = now` (the wait becomes at most one interval). Cost: this equals the already accepted forward-clock limitation (clock back then forward gives time), so no new exploit class. Stronger fix needs a monotonic reference (OS uptime stored with the anchor) or a server time check (parked backend).

---
## Fix (filled by the developer)
| Field | Value |
|---|---|
| Fixed by | game-developer |
| Commit / build containing the fix | worktree `claude/start-wave-10447f` on 5295ae3, uncommitted (2026-12-05) |
| What was changed | `LivesService`: while lives < max an anchor in the future is re-anchored to `now` in `refresh`, `seconds_to_next_life`, `lose_life`; `lives_at` reads it as `now`. A backwards clock never grants a life and never freezes the timer for more than one interval. |
| Regression test added (path) | `tests/unit/test_meta_fixes.gd`; `tests/qa/test_qa_m3_meta.gd::test_F03b_...` (hard assertion); `tests/qa/test_qa_m3_retest.gd::test_009_*` (5) |

## Verification (filled by QA only)
| Field | Value |
|---|---|
| Verified on build | worktree `claude/start-wave-10447f`, 5295ae3 + uncommitted wave A/B2 |
| Date | 2026-12-05 |
| Device(s) / environment | Godot 4.7.2 headless on macOS (FakeClock); no phone |
| Steps re-run exactly as written above | yes: the original tests in `test_qa_m3_meta.gd` (now hard assertions) plus `test_qa_m3_retest.gd` |
| Result | PASS. 1 day ahead then corrected: wait 1200 s or less (was 87 600 s), one life exactly 1200 s after the re-anchor. Matrix of 8 back-step sizes (1 s to 400 days) x 3 losses x 5 elapsed values: the count never rises on a back-step and the wait is always <= 1200 s. |
| Adjacent areas re-tested | Back-step at 0 Khinkali and a one-year error; reload with the corrected clock before any read (grants nothing, wait <= 1200 s); an already earned life is kept after a small back-step; back-then-forward oscillation pays out only what a plain forward jump pays (accepted X1, never above max). |
| Not tested (and why, e.g. no physical device available) | Real clock / automatic-time sync on a phone (run-sheet case 11). |

## Regression coverage (filled by QA before closing)
`test_qa_m3_meta.gd::test_F03b_...` plus INT-F02/F03 on a device with automatic time switched off.

## History
| Date | Who | Change |
|---|---|---|
| 2026-12-05 | qa-tester | opened |
| 2026-12-05 | qa-tester | verified headless (tried: back 1 day then forward, back at 0 lives, reload before read, oscillation, 8 sizes x 3 x 5 matrix); device clock pass is run-sheet case 11 |
| 2026-12-05 | qa-tester | closed: change committed in 29e1d99, regression tests in client/tests/qa/test_qa_m3_retest.gd (suite 476 tests, 0 fail) |
