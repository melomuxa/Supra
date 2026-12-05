---
id: 014
title: "The level title in the game HUD is cut with an ellipsis at normal text size on a 390 pt phone (გურჯაანი · დონ...), hiding the round number"
status: fixed (2026-12-05; the QA layout audit in test_qa_m3_ui.gd passes with no known-defect exemption; Simulator re-check pending)
severity: S3
priority: P3
component: ui
owner: game-developer
reported_by: qa-tester
reported_on: 2026-12-05
duplicate_of:
related: [UX m3-screens 1 (HUD fallback)]
---

# 014: The level title in the game HUD is cut with an ellipsis at normal text size on a 390 pt phone (გურჯაანი · დონ...), hiding the round number

## Build and environment
Worktree `claude/start-wave-10447f` (5295ae3 + uncommitted M3 wave A/B2), Godot 4.7.2, GUT 9.7.1, macOS desktop: SubViewport layout tests and the screenshot mode. No phone. Georgian UI.

## Steps to reproduce
Start any level at 390 x 844, normal text; read the title next to პაუზა. Automated: the `text clipped` findings in `test_qa_m3_ui.gd::test_audit_*` (KNOWN DEFECT 014). Screenshot `01_board.png` from the screenshot mode.

## Expected result
No truncation of Georgian text; UX offers the fallback of dropping the compact Khinkali bar from the HUD when crowded.

## Actual result
Title label 155 pt wide at 390, 140 at 375, 125 at 360, 98 at xlarge/360; ends with an ellipsis, the round number is cut.

## Evidence
`390/normal HUD | text clipped/truncated: 'საგარეჯო · დონე 1' ((155.0, 23.0))`.

## Impact and workaround
The player sees the city but not the round. Playable.

## Suspected cause
The compact Khinkali bar added to the HUD top bar leaves too little width.

## Severity and priority rationale
S3 (truncation), P3. Options: wrap to two lines, show only the round number, or drop the HUD bar (UX fallback).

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
