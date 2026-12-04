---
id: 007
title: "HUD shows obstacle goals as bare numbers (cur/target); the UX spec wants a shape icon plus the remaining count"
status: open
severity: S4
priority: P3
component: ui
owner: game-developer
reported_by: qa-tester
reported_on: 2026-12-04
related: [docs/ux/screens.md goal strip, docs/ux/ui-kit.md goal chip, docs/ux/accessibility-and-typography.md A-08, client/src/ui/game_screen.gd]
---

# 007: Obstacle goals have no icon in the HUD

## Build and environment
M2 client tree 2026-12-04, reading `client/src/ui/game_screen.gd` (goal text builder, comment "numbers only, a PLACEHOLDER_ until the UX goal strip with goal icons lands"). Not seen on a device; the code and its own comment are the evidence.

## Steps to reproduce
1. Start a level with a non-score goal (kakheti.sagarejo.07 vine + tiles, kartli.kaspi.07 Qvevri, mtskheta_mtianeti.dusheti.04 ingredient drop).
2. Read the goal area of the HUD.

## Expected result
`docs/ux/screens.md` (goal strip, M2): up to 4 goal chips, each a shape icon (32 pt) plus the remaining count; a completed goal swaps its number for a check. `ui-kit.md` goal chip, A-08: goal icons reuse the tile silhouettes; "not colour alone".

## Actual result
Goals appear as `current/target` numbers with no icon, so the player cannot tell which number is the vines, the Qvevri or the dropped items. (Code comment confirms this is a known placeholder.)

## Impact and workaround
Comprehension, not play: the first obstacle level needs the level-start popup or experiment to learn the goal. No data or progress effect. Workaround: none needed for M2 testing.

## Severity and priority rationale
S4 as filed by the Team Lead's brief; QA notes it is close to S3 for the first-time player (goal unreadable), so the Team Lead may raise it if the level-start popup also lacks icons. P3 until the UX goal strip is scheduled (before M5 art).

## History
| Date | Who | Change |
|---|---|---|
| 2026-12-04 | qa-tester | opened |
