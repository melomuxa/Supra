---
id: 018
title: "Screenshot mode --notch=59 is applied after the level list is built: 00_level_list.png is byte-identical with and without the notch and shows the bar inside the island band"
status: fixed (2026-12-05; the QA layout audit in test_qa_m3_ui.gd passes with no known-defect exemption; Simulator re-check pending)
severity: S4
priority: P3
component: tools
owner: game-developer
reported_by: qa-tester
reported_on: 2026-12-05
duplicate_of:
related: [bug 017]
---

# 018: Screenshot mode --notch=59 is applied after the level list is built: 00_level_list.png is byte-identical with and without the notch and shows the bar inside the island band

## Build and environment
Worktree `claude/start-wave-10447f` (5295ae3 + uncommitted M3 wave A/B2), Godot 4.7.2, GUT 9.7.1, macOS desktop: SubViewport layout tests and the screenshot mode. No phone. Georgian UI.

## Steps to reproduce
`godot --path client -- --screenshots=<dir>` and again with `--notch=59`; `cmp` the two 00_level_list.png: identical. In `04_list_khinkali_partial.png` of the notch run the glyphs are still at y = 25..55.

## Expected result
The override is read before any screen is built.

## Actual result
`ScreenshotMode.run` sets `SafeArea.override` after `Main._build()`; list margins are computed at build. Later screens (board, popups, settings) do differ.

## Evidence
`cmp` result and the screenshot.

## Impact and workaround
Misleading evidence for reviewers. Players unaffected.

## Suspected cause
Order of operations in the tool.

## Severity and priority rationale
S4 dev tool, P3. Parse `--notch` in `Main._ready()` before `_build()`, or call `list.rebuild()` after setting the override.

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
