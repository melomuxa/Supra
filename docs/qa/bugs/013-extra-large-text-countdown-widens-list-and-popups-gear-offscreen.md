---
id: 013
title: "At text size ძალიან დიდი (extra large) the unwrapped Khinkali countdown widens the level list and the pause popup past the screen; the Settings gear is off-screen on phones narrower than about 445 pt"
status: fixed (2026-12-05; the QA layout audit in test_qa_m3_ui.gd passes with no known-defect exemption; Simulator re-check pending)
severity: S3
priority: P2
component: ui
owner: game-developer
reported_by: qa-tester
reported_on: 2026-12-05
duplicate_of:
related: [UX m3-screens 1 and 4]
---

# 013: At text size ძალიან დიდი (extra large) the unwrapped Khinkali countdown widens the level list and the pause popup past the screen; the Settings gear is off-screen on phones narrower than about 445 pt

## Build and environment
Worktree `claude/start-wave-10447f` (5295ae3 + uncommitted M3 wave A/B2), Godot 4.7.2, GUT 9.7.1, macOS desktop: SubViewport layout tests and the screenshot mode. No phone. Georgian UI.

## Steps to reproduce
1. Settings, text size ძალიან დიდი (or `meta.set_setting("text_size","xlarge")`).
2. Level list on a 390 / 375 / 360 pt phone: look at the top bar.
3. Start a level, tap პაუზა.
Automated: `client/tests/qa/test_qa_m3_ui.gd::test_audit_360_xlarge` and `test_audit_375_xlarge_iphone_se_3` (pending, KNOWN DEFECT 013).

## Expected result
UX m3-screens 1: the countdown line wraps below the glyphs when longer than the free width; section 4: rows grow, nothing leaves the screen at any text size.

## Actual result
`KhinkaliBar`'s countdown label is AUTOWRAP_OFF; at 1.5x the line ყველა ოქროს ხინკალი შენთანაა is 361 pt wide, so the list column's minimum width becomes 413 pt. At 360 and 375 pt the gear is at x = 381..429, fully off-screen; list rows and the DEV row are cut on the right. The pause popup (embeds a full bar) is 361 pt wide: right edge at 385 on a 360 screen, so გაგრძელება / პარამეტრები / დონის დატოვება are cut. At დიდი (large) the list is 5 pt too wide at 390. Settings at 360 xlarge is 11 pt too wide.

## Evidence
55 findings at 360x740, 54 at 375x667, e.g. `360/xlarge list full | Settings outside viewport [P: (381.0, 31.0), S: (48.0, 48.0)]`.

## Impact and workaround
Players who choose the accessibility size on most phones cannot reach Settings from the list, so they cannot undo it there. Workaround: pause menu (also cut) or clear app data.

## Suspected cause
Countdown label does not wrap and an HFlowContainer cannot shrink below its widest child.

## Severity and priority rationale
S3: wrong layout with a workaround. P2: the accessibility option breaks navigation on typical phones; cheap fix (autowrap the countdown).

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
