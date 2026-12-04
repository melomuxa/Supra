---
id: 006
title: "Placeholder Grapevine overlay was drawn as a crossing X, which the cultural rule forbids (St Nino's cross)"
status: verified
severity: S2
priority: P1
component: content
owner: game-developer
reported_by: qa-tester
reported_on: 2026-12-04
related: [client/data/i18n/strings.csv obstacle.grapevine, docs/content/owner-spec-review.md, docs/content/sensitivities.md 3.1, R-230]
---

# 006: Grapevine overlay drawn as an X

Filed retroactively by QA: found by the Team Lead on the iOS Simulator (iPhone 18 Pro) on 2026-12-04, fixed the same day, verified by QA by reading the code and running the suite (below).

## Build and environment
| Field | Value |
|---|---|
| Build | M2 client tree, 2026-12-04 (uncommitted in this worktree; no version tag) |
| Platform | iOS Simulator (found); headless Godot 4.7.2 (verified) |
| Level | kakheti.sagarejo.07 (Grapevine) |

## Steps to reproduce
1. Open Kakheti > Sagarejo > level 7 (a vined tile is on the board from the start).
2. Look at a vined tile.

## Expected result
`obstacle.grapevine` string note and `docs/content/owner-spec-review.md`: leaves and tendrils are fine, **no cross-shaped vine** (St Nino's cross is made of vine, `sensitivities.md` 3.1). Even a placeholder must not show it, because the placeholder is what testers and the owner see.

## Actual result
The placeholder overlay was drawn as two crossed strokes (an X).

## Impact and workaround
Content that must not ship. A placeholder only, but it reached the simulator build. Workaround: none needed after the fix.

## Severity and priority rationale
S2 by the bug README rule (culturally sensitive content that must not ship), P1 because it appeared in a build shown to the owner. Frequency is irrelevant.

## Fix (filled by the developer)
| Field | Value |
|---|---|
| Fixed by | game-developer, 2026-12-04 |
| Commit / build containing the fix | **none yet** (uncommitted worktree `simulator-installed-72736e`) |
| What was changed | `client/src/view/tile_view.gd` `_draw_vine` / `_build_vine`: one S-curved stem up the left side ending in a spiral curl, 3 teardrop leaves on its right side; no crossing strokes. `vine_strokes_cross()` added. |
| Regression test added (path) | `client/tests/unit/test_view.gd` (assert `not t.vine_strokes_cross()`) |

## Verification (filled by QA only)
| Field | Value |
|---|---|
| Verified on build | working tree 2026-12-04 (uncommitted) |
| Date | 2026-12-04 |
| Device(s) / environment | headless Godot 4.7.2, macOS. **Not** re-run on the iOS Simulator or a device |
| Steps re-run exactly as written above | no: verified by reading `tile_view.gd` (stem = one polyline, spiral curl whose radius shrinks so it cannot self-cross, 3 leaves hanging off the stem, no second stroke across it) and by running `test_view.gd` (214/214 GUT pass, the cross test included) |
| Result | pass (code and test); visual check pending |
| Adjacent areas re-tested | the other placeholders (lock, Qvevri crate, ingredient) were not re-reviewed for shape rules; only the vine was checked |
| Not tested (and why) | how it looks at 41-42 pt on a real screen; no screenshot taken of the new overlay. The test checks that strokes do not cross each other; it does not test a leaf crossing the stem (leaves start on the stem by design) |

## Regression coverage
`test_view.gd` `vine_strokes_cross()` assertion. To move to `closed`: the fix must be in a commit on the integration branch, and a screenshot of the new overlay should be attached (QA can take one with `--screenshots` once a Sagarejo 7 mode exists).

## History
| Date | Who | Change |
|---|---|---|
| 2026-12-04 | qa-tester | opened (retroactive, from the Team Lead's finding in PROGRESS) as fixed |
| 2026-12-04 | qa-tester | verified by code reading + GUT 214/214; stays `verified`, not `closed` until committed |
| 2026-12-04 | team-lead | looked at a windowed Godot screenshot of kakheti.sagarejo.07 after the fix (`evidence/006/vine_after_fix_sagarejo7.png`, 390x844): vines are a curved stem with three leaves, no crossing strokes, readable on every tile colour. Still not seen on a device |
