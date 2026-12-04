---
id: 003
title: "Two M1 levels are slightly outside the level-format.md difficulty bands / pass@seed rule (gurjaani.03, sighnaghi.02)"
status: verified
severity: S4
priority: P3
component: level-data
owner: game-designer
reported_by: qa-tester
reported_on: 2026-12-04
related: [docs/design/level-format.md Difficulty bands]
---

# 003: Level bands

## Build and environment
`python3 docs/design/tools/bot.py --specials off client/data/levels/kakheti/*/*.json` (default trials), 2026-12-04, Python 3.9 reference sim.

## Expected result
Casual-bot pass@sweep inside the band (easy 84-93 %, breather 86-94 %, tutorial 90-96 %) and pass@seed within +-8 points of pass@sweep (level-format.md).

## Actual result
| level | band | casual sweep | casual @seed | issue |
|---|---|---|---|---|
| kakheti.gurjaani.03 | easy 84-93 | **0.94** | 0.89 | 1 point above the band |
| kakheti.sighnaghi.02 | easy 84-93 | 0.90 | **0.99** | seed is 9 points easier than the sweep (limit 8) |
| kakheti.sagarejo.02 / sighnaghi.03 | easy | 0.85 / 0.92 | 0.93 / 0.84 | exactly 8 points: borderline |

All other level/policy cells are inside their bands (random, mixed, greedy all in band for all 10 levels). Sampling noise at the default trial count is not known; a re-run with more trials could clear the first row.

## Impact and workaround
Tuning only. A player on sighnaghi.02 gets a shipped opening board that is easier than average. Workaround: designer picks another `seed` or nudges `moves` by 1.

## Severity and priority rationale
S4, tuning drift within noise. The real calibration is the human M1 playtest (D-113).

## Fix (filled by the game-designer, via the Team Lead)
| Field | Value |
|---|---|
| Fixed by | game-designer, M2 wave 1 (level-format.md "M1 level set ... retuned for specials ON (D-218)") |
| Commit / build containing the fix | none yet (uncommitted worktree) |
| What was changed | all 10 Kakheti levels retuned for specials ON: moves -3..-5, seeds changed for gurjaani.02 (1012 -> 1103), sagarejo.02 (1004 -> 1107), sighnaghi.02 (1024 -> 1027) |
| Regression test added (path) | none: the bands are checked by running the Python bot by hand |

## Verification (filled by QA only)
| Field | Value |
|---|---|
| Verified on build | working tree 2026-12-04, 14 levels |
| Date | 2026-12-04 |
| Device(s) / environment | reference sim, `bot.py --specials on`, 100 trials per policy, one process per level |
| Steps re-run exactly as written above | no: the original run was specials OFF (M1 rules); the retuned levels ship with specials ON, so the re-test uses ON (the M1 numbers no longer apply) |
| Result | pass for both named levels |
| Adjacent areas re-tested | all 10 Kakheti levels against their bands, see below |
| Not tested (and why) | specials-off numbers (level-format.md lists them: casual 0.43-0.77, intentionally below the bands) |

Re-run result (casual sweep / casual pass@seed): gurjaani.03 0.90 / 0.98 (band 84-93, pass@seed gap 8 points: at the limit, not over) · sighnaghi.02 0.84 / 0.84 (gap 0). The other Kakheti levels: gurjaani.01 .90/.95, gurjaani.02 .93/.90, sagarejo.01 (tutorial) .95/.89, sagarejo.02 .85/.90, sagarejo.03 .93/.98, sighnaghi.01 .90/.95, sighnaghi.03 .85/.80, telavi.01 .93/.93 — all in band, all gaps <= 8 points. Random, mixed, greedy in band everywhere.

## Regression coverage
None automated: no test in the repo checks bot bands. Suggested: a script `tests/bot_bands.py` (QA drafted one; it was outside the write scope of the M2 task, so it is **not** in the tree) or a designer-owned check in `validate_levels.py`. `closed` waits for a commit and that check, or a Team Lead decision that the manual run is enough.

## History addendum
| Date | Who | Change |
|---|---|---|
| 2026-12-04 | qa-tester | verified on the 14-level tree with specials on; not closed (no commit, no automated regression) |
