---
id: 017
title: "Level list top bar (Khinkali bar with countdown, gear) was drawn under the Dynamic Island, hiding the countdown"
status: verified
severity: S3
priority: P2
component: ui
owner: game-developer
reported_by: qa-tester
reported_on: 2026-12-05
duplicate_of:
related: [iOS Simulator finding (developer), SafeArea]
---

# 017: Level list top bar (Khinkali bar with countdown, gear) was drawn under the Dynamic Island, hiding the countdown

## Build and environment
Worktree `claude/start-wave-10447f` (5295ae3 + uncommitted M3 wave A/B2), Godot 4.7.2, GUT 9.7.1, macOS desktop: SubViewport layout tests and the screenshot mode. No phone. Georgian UI.

## Steps to reproduce
Run on an iPhone with a Dynamic Island (iOS Simulator iPhone 17, as the developer did) or set `SafeArea.override = Vector2(59, 34)`; open the level list. Before the fix (5295ae3) `level_list.gd` used the token `safeTopMin + 16` instead of the device inset, so the 52 pt bar sat at about y = 40 and the countdown line inside the 59 pt island band.

## Expected result
Top bar starts below the safe-area inset on every notch device.

## Actual result
(before) countdown hidden. (now) `SafeArea.apply_margins` reads `DisplayServer.get_display_safe_area()` on mobile; list, Settings and S12 start below the inset.

## Evidence
`client/tests/unit/test_ui_safe_area.gd` (3 tests) and `test_qa_m3_ui.gd::test_audit_390_large_with_notch`: no label, button or Khinkali bar of the list, Settings or board HUD starts above y = 59 (0 top-band findings). Home-band findings are bug 016.

## Impact and workaround
Fixed.

## Suspected cause
Fixed value was a token minimum, not the device inset.

## Severity and priority rationale
S3 (key element hidden), P2.

---
## Fix (filled by the developer)
| Field | Value |
|---|---|
| Fixed by | game-developer |
| Commit / build | worktree `claude/start-wave-10447f`, uncommitted |
| What was changed | new `client/src/services/safe_area.gd`; list, Settings, S12 and popups use it |
| Regression test | `client/tests/unit/test_ui_safe_area.gd`, `client/tests/qa/test_qa_m3_ui.gd` |

## Verification (filled by QA only)
| Field | Value |
|---|---|
| Verified on build | worktree 5295ae3 + uncommitted |
| Date | 2026-12-05 |
| Environment | headless layout, 390x844, insets 59/34, 3 text sizes; the original failure was seen by the developer on the iOS Simulator |
| Result | PASS in layout. Screenshot mode `--notch=59` cannot be used as evidence for the list (bug 018) |
| Not tested | A real Dynamic Island phone or the Simulator after the fix (run-sheet case 12) |

## History
| Date | Who | Change |
|---|---|---|
| 2026-12-05 | qa-tester | opened as already fixed by the developer; verified in layout tests; device re-check pending |
