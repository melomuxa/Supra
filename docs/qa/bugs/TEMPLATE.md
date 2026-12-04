---
id: NNN
title: "One-line summary - what is wrong and where (never just 'doesn't work')"
status: open            # open | fixed | verified | closed | reopened | needs-info | cannot-reproduce | duplicate | wontfix
severity: S3            # S1 crash / data loss / money | S2 blocks progress | S3 wrong but workaround | S4 cosmetic
priority: P2            # P1 | P2 | P3 (QA proposes; Team Lead decides)
component: rules        # rules | level-data | ui | animation | audio | save | sync | iap | ads | economy | localization | accessibility | performance | build | spec | content
owner: unassigned       # role agent responsible for the fix (game-developer, backend-developer, game-designer, ...)
reported_by: qa-tester
reported_on: YYYY-MM-DD
duplicate_of:           # NNN if status is duplicate
related: []             # other bug ids, rule ids (R-xxx), test case ids (TC-xxx), spec sections
---

<!--
Copy to docs/qa/bugs/NNN-short-kebab-title.md (NNN = next free 3-digit number, see README.md).
Fill every field. Write "n/a" or "not tested" instead of leaving a field blank.
Facts and evidence only. No guesses presented as facts: put suspicions under "Suspected cause".
Delete this comment block in the real report.
-->

# NNN: Title

## Build and environment
| Field | Value |
|---|---|
| Game version / build number | e.g. 0.1.0 (12) |
| Commit / tag | |
| Godot version / export template | e.g. 4.7.2 release template |
| Export preset | `qa` / `release` / editor / headless |
| Platform | iOS / Android / desktop / simulator / emulator |
| Device model, OS version | e.g. Redmi 12C 3 GB, Android 13 (see `device-matrix.md` id A1) |
| Language | en / ka |
| Network | online / offline / airplane mode / throttled |
| Account / save state | fresh install / upgraded from build X / account id (test accounts only) |
| Seed and level | level id, seed (if deterministic) |

## Reproducibility
Reproduced N of M attempts. First seen in build: ____ . Last known good build: ____ (or "unknown").
Regression? yes / no / unknown.

## Steps to reproduce
Numbered, from a clean known state. Include exact inputs (swap coordinates, taps, timing).
1.
2.
3.

**Deterministic repro, if the bug is in game logic:** attach `evidence/NNN/repro.replay.json` (seed + move list from the bot/fuzz run or the QA menu "export replay") and the command:
`tests/run_all.sh replay --file docs/qa/bugs/evidence/NNN/repro.replay.json`

## Expected result
What should happen, and **where that is specified** (R-xxx in `docs/design/match-rules.md`, UX spec section, content bible entry, store policy). If no spec covers it, say so and set `component: spec`.

## Actual result
What happened, factually.

## Evidence
Paths under `docs/qa/bugs/evidence/NNN/` (keep files small; link large videos).
- [ ] Screenshot / screen recording
- [ ] Log excerpt (`adb logcat`, Xcode console, Godot output, `user://qa_report.json`)
- [ ] Crash report or stack trace (symbolicated if possible)
- [ ] Replay file / save file (if relevant, scrubbed of personal data)
- [ ] Network trace (for sync/IAP, tokens removed)

## Impact and workaround
Who is affected and how often (all players, one device class, one locale). Money or data involved?
Workaround: none / describe.

## Suspected cause (optional, clearly labelled as a hypothesis)

## Severity and priority rationale
Severity S_ because ____. Proposed priority P_ because ____.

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
| Steps re-run exactly as written above | yes / no |
| Result | pass / fail (then set status `reopened`) |
| Adjacent areas re-tested | |
| Not tested (and why, e.g. no physical device available) | |

## Regression coverage (filled by QA before closing)
Automated test or test-case id that now covers this: ____ . If none is possible, justify: ____ .

## History
| Date | Who | Change |
|---|---|---|
| YYYY-MM-DD | qa-tester | opened |
