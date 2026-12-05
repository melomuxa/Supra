---
id: 016
title: "Popups taller than the screen are neither clamped nor scrollable: S12 Back to map is off-screen at 360x640; at extra large text on 375x667 Retry, No thanks, Back to map and the ad button are off-screen; the booster bar overlaps the home-indicator band at large text"
status: fixed (2026-12-05; the QA layout audit in test_qa_m3_ui.gd passes with no known-defect exemption; Simulator re-check pending)
severity: S3
priority: P2
component: ui
owner: game-developer
reported_by: qa-tester
reported_on: 2026-12-05
duplicate_of:
related: [UX m3-screens 2 and 3, device-matrix I2]
---

# 016: Popups taller than the screen are neither clamped nor scrollable: S12 Back to map is off-screen at 360x640; at extra large text on 375x667 Retry, No thanks, Back to map and the ad button are off-screen; the booster bar overlaps the home-indicator band at large text

## Build and environment
Worktree `claude/start-wave-10447f` (5295ae3 + uncommitted M3 wave A/B2), Godot 4.7.2, GUT 9.7.1, macOS desktop: SubViewport layout tests and the screenshot mode. No phone. Georgian UI.

## Steps to reproduce
1. 360 x 640, normal text, 0 Khinkali, open S12: look for რუკაზე დაბრუნება.
2. 375 x 667 with ძალიან დიდი: fail a level (states A and B), open S12.
3. 390 x 844 with insets 59/34, text დიდი: look at the booster buttons.
Automated: `off-screen vertically` and `notch / home-indicator band` findings of `test_qa_m3_ui.gd::test_audit_*` (KNOWN DEFECT 016).

## Expected result
Every popup action reachable at every size (Retry never disappears; S12 never blocks leaving); nothing in the home-indicator band.

## Actual result
`PopupFrame` centres the panel with no scroll or max height (token `popupMaxHeightRatio` 0.8 exists, unused). 360x640 normal: S12 Back to map below the screen. 375x667 xlarge: fail A No thanks, fail B Retry and Back to map, S12 ad button, left-today line and Back to map below the screen. 390x844 large with insets: booster buttons end at y = 818, home band starts at 810. The X (close) stays reachable everywhere.

## Evidence
`375/xlarge fail B | Retry [S: (294.0, 61.0)] is off-screen vertically`, `360x640/normal S12 offline | BackToMap ... off-screen vertically`, `390/large/notch HUD | BoosterWhip ... sits in the notch / home-indicator band`.

## Impact and workaround
SE-class and small Android phones lose a button; the X is the workaround.

## Suspected cause
No ScrollContainer / max height in the popup frame; the booster bar grows with the font.

## Severity and priority rationale
S3 (action unreachable, a way out exists), P2: I2 (SE) is in the device matrix.

---
## Fix (filled by the developer)
| Field | Value |
|---|---|
| Fixed by | |
| Commit / build containing the fix | |
| What was changed | |
| Regression test added (path) | |

## Verification (filled by QA only)
| Field | Value |
|---|---|
| Verified on build | |
| Date | |
| Device(s) / environment | |
| Result | |
| Not tested | |

## History
| Date | Who | Change |
|---|---|---|
| 2026-12-05 | qa-tester | opened |
| 2026-12-05 | game-developer | fixed; QA layout audit in client/tests/qa/test_qa_m3_ui.gd passes with no known-defect exemption; stays `fixed` until the Simulator re-check (QA has not run it) |
