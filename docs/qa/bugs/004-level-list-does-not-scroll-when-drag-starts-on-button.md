---
id: 004
title: "Level list does not scroll on touch when the drag starts on a level button"
status: open
severity: S4
priority: P3
component: ui
owner: game-developer
reported_by: team-lead
reported_on: 2026-12-04
related: [M4 map replaces this list]
---

# 004: Level list drag starting on a button does not scroll

## Build and environment
iOS Simulator (iPhone 18 Pro, iOS 27.2), Godot 4.7.2 arm64 simulator template, GL compatibility renderer, build of 2026-12-04 (`docs/tech/mobile-builds.md`).

## Steps to reproduce
1. Launch the app; the level list shows 10 Kakheti levels, the last ones below the fold.
2. Drag upward starting on a level button (`touch_path`, 50 ms samples).
3. Repeat starting on the gap between two buttons.

## Expected result
The list scrolls in both cases; a tap (no movement) opens the level.

## Actual result
Starting on a button the list does not scroll (the button takes the touch). Starting between buttons it scrolls.

## Impact and workaround
Cosmetic for M1: the list is a temporary developer screen; a player can still reach every level by dragging from a gap. It will be replaced by the map of Georgia in M4, so this is recorded only so it is not rediscovered. If the list survives into M4, set the buttons' `ScrollContainer` pass-through (`mouse_filter` PASS or scroll deadzone) or use a `ScrollContainer.scroll_deadzone`.

## Severity and priority rationale
S4 cosmetic/P3: no effect on the intended path, screen is temporary.
