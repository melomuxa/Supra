---
id: 015
title: "When an update drops the open level (dropped_updated / dropped_too_long) the toast is the generic error რაღაც შეცდომა მოხდა. სცადე თავიდან., which is wrong for a free, harmless quit"
status: open
severity: S4
priority: P3
component: ui/content
owner: game-developer
reported_by: qa-tester
reported_on: 2026-12-05
duplicate_of:
related: [UX m3-screens 5]
---

# 015: When an update drops the open level (dropped_updated / dropped_too_long) the toast is the generic error რაღაც შეცდომა მოხდა. სცადე თავიდან., which is wrong for a free, harmless quit

## Build and environment
Worktree `claude/start-wave-10447f` (5295ae3 + uncommitted M3 wave A/B2), Godot 4.7.2, GUT 9.7.1, macOS desktop: SubViewport layout tests and the screenshot mode. No phone. Georgian UI.

## Steps to reproduce
Make one move in a level, force-quit, change the level data (or `attempt.data_hash` in the save), relaunch. Automated: `test_qa_m3_ui.gd::test_dropped_attempt_toast_is_not_the_generic_error_text` (pending); the developer's `test_ui_m3_resume.gd` asserts the current text.

## Expected result
A message saying the level was updated and nothing was lost; nothing to retry.

## Actual result
Toast = `ui.error.generic` (Something went wrong. Please try again.). `Main.resume_from_save` ignores `resume_note`; both drop reasons share the text.

## Evidence
Test output: `KNOWN DEFECT 015 ... 'რაღაც შეცდომა მოხდა. სცადე თავიდან.'`

## Impact and workaround
Rare (update while a level is open); may make the player think a Khinkali was lost. No data loss.

## Suspected cause
No dedicated string key (UX section 5 itself lists the generic key).

## Severity and priority rationale
S4 copy, P3. Needs a new key (for example `ui.resume.dropped`): cultural-lead writes the Georgian, UX confirms, developer wires it.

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
