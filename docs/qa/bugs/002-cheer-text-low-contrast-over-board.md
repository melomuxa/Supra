---
id: 002
title: "Cheer text 'გემრიელია!' is drawn over the board in dark text with low contrast against tiles"
status: open
severity: S4
priority: P3
component: ui
owner: game-developer
reported_by: qa-tester
reported_on: 2026-12-04
related: [ux specs, accessibility]
---

# 002: Cascade cheer text overlaps tiles with poor contrast

## Build and environment
Screenshot mode, Godot 4.7.2, desktop Metal, 390x844 logical viewport, language ka, level kakheti.gurjaani.02 (seed 1012).

## Steps to reproduce
1. `godot --path client -- --screenshots=<dir>`
2. Open `02_mid_cascade.png`.

## Expected result
Transient cheer text readable on any tile colour (contrast >= 4.5:1 for text, or an outline/plate behind it). No UX contrast rule was checked against a spec number: UX token/spec for the cheer label not reviewed in this pass.

## Actual result
Black label centred over rows 3-4 of the board; letters cross the green/yellow/orange tiles and part of the "+60" floating score underneath is faint (grey, ~50% alpha) and overlaps an orange tile. Legible on white cells, hard to read on dark-green and orange tiles.

## Evidence
`/private/tmp/claude-501/s/571086649026/scratchpad/shots/02_mid_cascade.png` (scratchpad; regenerate with the command above).

## Impact and workaround
Cosmetic, transient (<1 s). Colour-blind or low-vision players are affected more. No workaround needed for play.

## Severity and priority rationale
S4 cosmetic. Placeholder styling may be replaced in M5; recorded so it is not forgotten.
