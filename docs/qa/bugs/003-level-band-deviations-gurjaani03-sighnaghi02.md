---
id: 003
title: "Two M1 levels are slightly outside the level-format.md difficulty bands / pass@seed rule (gurjaani.03, sighnaghi.02)"
status: open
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
