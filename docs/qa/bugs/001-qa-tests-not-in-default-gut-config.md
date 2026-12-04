---
id: 001
title: "Default GUT config (.gutconfig.json) only scans res://tests/unit/, so client/tests/qa/ is not run by the documented suite command or CI"
status: open
severity: S4
priority: P3
component: build
owner: game-developer
reported_by: qa-tester
reported_on: 2026-12-04
related: [client/.gutconfig.json, client/README.md]
---

# 001: QA tests are not picked up by the standard suite command

## Build and environment
Godot 4.7.2 headless, GUT 9.7.1, client tree of 2026-12-04, desktop macOS.

## Steps to reproduce
1. `godot --headless --path client -s addons/gut/gut_cmdln.gd -gconfig=res://.gutconfig.json`
2. Read the totals.

## Expected result
Every GUT test in the repo runs (QA writes in `client/tests/qa/`, CLAUDE.md folder ownership).

## Actual result
79 tests, 10 scripts: only `tests/unit/`. `.gutconfig.json` has `"dirs": ["res://tests/unit/"]`. The 20 QA tests (incl. the ~30 s soak) are skipped unless `-gdir=res://tests/unit,res://tests/qa` is added; verified: the command-line `-gdir` overrides the config and then 99 tests run, all pass.

## Evidence
`.gutconfig.json` line 2. Run outputs in `docs/qa/m1-test-report.md`.

## Impact and workaround
CI (`.github/workflows/tests.yml`) would not run QA tests or the soak. Workaround: add the `-gdir` flag. QA cannot edit `client/.gutconfig.json` (not a QA-owned folder).

## Proposed fix
Set `"dirs": ["res://tests/unit/", "res://tests/qa/"]`. Consider a separate nightly job for `test_soak.gd` if CI time matters (~30-40 s).

## Severity and priority rationale
S4: no product behaviour affected; a test-coverage hole. P3, but cheap, and needed before the M1 gate is considered automated.

## Verification
Not yet verified (open).
