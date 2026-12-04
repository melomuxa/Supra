# Test strategy — Georgian Match-3 (working title *Supra Match*)

| | |
|---|---|
| Version | v0.1 (P0 Kickoff draft) |
| Date | 2026-12-03 |
| Owner | `qa-tester` |
| Status | Draft for Team Lead review. Numbers marked *proposed* are calibrated at P1/P2 and changed only with Team Lead approval. |
| Related | `device-matrix.md` · `release-checklist.md` · `interruption-tests.md` · `bugs/README.md` |

Facts I could not verify, or that depend on a decision not yet made, are marked **UNVERIFIED** or listed in section 17.

---

## 1. Scope and principles

1. **Independent.** QA tests what was built against what was specified (`docs/design/match-rules.md` R-xxx, UX specs, content bible). QA does not fix product code.
2. **Evidence over impressions.** Every result is a command, an output, a replay file, a log or a screenshot. "Not run" is a legitimate result and is never rounded up to "pass".
3. **Agents cannot touch physical devices** (CLAUDE.md). QA therefore (a) maximises what is proven headless and on simulators/emulators, (b) writes device run-sheets and an on-device self-test build so the owner or a hired tester needs minutes, not hours, per device, and (c) marks every hardware-only item `BLOCKED-NEEDS-DEVICE` until someone reports back.
4. **Deterministic core, thin view.** The biggest testability win is an architecture one: match logic is a pure simulation, the scene tree only plays back events (section 6). Requested of `game-developer` in section 15.
5. **Numbers live in data files** (CLAUDE.md rule 3): bot thresholds, perf budgets and device lists are in `tests/**/*.json`, not hard-coded in test scripts.
6. **Fix = re-tested by QA.** A bug is `fixed` by a developer and `verified` only by QA (see `bugs/README.md`).

## 2. Test levels and owners

| Level | What | Owner | Tooling | Runs | Starts |
|---|---|---|---|---|---|
| **L0 Static + data validation** | GDScript parse/lint/format, static-typing warnings as errors, level/economy/string-table schema checks, ka/en key parity and placeholder parity, `PLACEHOLDER_`/`UNVERIFIED` scans | Developer (lint config); **QA** (data validators) | `godot --headless --check-only`, gdtoolkit (`gdlint`/`gdformat`), Python validators in `tests/tools/` | every commit | P1 |
| **L1 Unit** | one class/function: board ops, match finder, gravity, scoring, booster effects, save serializer, economy math | **Developer** | GUT | every commit | P1 |
| **L2 Module integration** | rules engine end-to-end on fixtures: "this board + this swap = exactly this result" for each R-xxx | **QA** (cases from rules), developer may add | GUT, fixtures in `tests/logic/` | every commit | P1 |
| **L3 Deterministic replay + property/fuzz** | golden replays, seeded fuzz invariants (section 6) | **QA** | GUT + custom runner | commit (small), nightly (large) | P1 |
| **L4 Bot simulation** | bot playthrough of every level; unwinnable / soft-lock / pass-rate report (section 7) | **QA** | headless `SceneTree` script | PR (smoke), nightly (full) | P1 (v1), P3 (full) |
| **L5 Save/load + sync** | schema migration, corruption, kill-during-save, offline to online reconcile (section 8) | **QA** (serializer unit tests by developer) | GUT + fake backend + fault injection | commit / nightly | P1 save, P2 sync |
| **L6 Scene/UI automated** | real scenes with simulated touch: board swipe, menus, dialogs, state-machine soft-locks, screenshot checks (layout, localization, contrast) | **QA**, needs developer test hooks | GUT (or gdUnit4 scene runner, see 4.4), display or `xvfb` | nightly | P2 |
| **L7 On-device self-test** | in-app QA scene: replay-hash check on device, perf capture, soak, memory | **QA writes**; **owner/device-farm runs** | `qa` export preset | per milestone build | P2 |
| **L8 Manual exploratory + interruption** | charters (section 12), `interruption-tests.md`, device matrix passes | QA on simulators/emulators; **owner/tester on physical** | simulators, devices, run-sheets | per milestone | P2 (sim), P4 (full) |
| **L9 Release regression** | full gate list in `release-checklist.md` | QA, sign-off Team Lead | all of the above | each RC | P4 |

Rule of thumb for what goes where: if it can be decided without pixels, it belongs at L1–L5 and runs in seconds. L6+ are expensive and are reserved for what only a real scene, GPU, OS or human can show.

## 3. Environments and build types

| Build | Purpose | Contents |
|---|---|---|
| Editor / `--headless` desktop | L0–L5 | debug templates |
| **`qa` export preset** | L7, perf, soak, device passes | **release** export templates plus custom feature tag `qa` (Godot export presets support custom feature tags; check with `OS.has_feature("qa")`): QA menu, seed/level override, time scale, clock injection, safe-area override, perf logger. Perf is **never** measured on debug templates or in the editor. |
| **`release` export preset** | RC and store builds | **no** QA hooks, no cheat menu, no tests/addons in the PCK. A smoke pass is run on this exact artifact (gate RC-S-06, RC-S-07). |
| Backends | local fake backend (P1+), staging (P2+), production (P4) | owned by `backend-developer`; QA needs a staging environment with resettable test accounts |

QA options are delivered by a `user://qa_config.json` read by the QA menu, not by command-line arguments, because that works identically on iOS and Android (intent extras and launch args do not).

## 4. Tooling: GUT vs gdUnit4

### 4.1 What I checked (as of 2026-12-03)

| | **GUT** | **gdUnit4** |
|---|---|---|
| Current versions | 9.7.1 (Godot 4.7.x, `godot_4_7` branch), 9.6.1 (4.6.x), 9.5.0 (4.5.x), 9.4.0 (4.3-4.4) ([README](https://github.com/bitwes/Gut)). GitHub's "Latest" badge points to 9.6.1, so for Godot 4.7 **install 9.7.1 explicitly** ([releases](https://github.com/bitwes/Gut/releases)). | 6.2.x for Godot 4.5-4.7.1; `master` (7.0.0) for 4.7/4.7.1/4.8.dev7; 6.2.3 is "Latest" ([README compat table](https://github.com/MikeSchulze/gdUnit4), [releases](https://github.com/MikeSchulze/gdUnit4/releases)). Release-page years are not shown; I infer 2026 from the Godot 4.7 timeline. |
| Headless CLI | `godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://test -gexit` ([GUT CLI docs](https://gut.readthedocs.io/en/latest/Command-Line.html)). Since 9.6.0 headless runs ignore `pause_before_teardown` and exit when done ([releases](https://github.com/bitwes/Gut/releases)). | `./addons/gdUnit4/runtest.sh -a res://test` ([docs](https://godot-gdunit-labs.github.io/gdUnit4/latest/advanced_testing/cmd/)). A third-party test on Godot 4.7.2 reports 6.2.3 **refuses `--headless` (exit 103)** unless `--ignoreHeadlessMode` is passed, because Godot does not transport `InputEvent`s headless ([ziva.sh, 7 Nov 2026](https://ziva.sh/blogs/godot-gut-gdunit4-simulate-input)). Single source; re-verify at P1. |
| Exit codes | 0 all pass, 1 any fail; pending does not affect it ([docs](https://gut.readthedocs.io/en/latest/Command-Line.html)) | 0 pass, 100 failures, 101 warnings ([docs](https://godot-gdunit-labs.github.io/gdUnit4/latest/advanced_testing/cmd/)); CI example treats 101 as warning ([FAQ](https://godot-gdunit-labs.github.io/gdUnit4/latest/faq/ci/)) |
| Reports | `-gjunit_xml_file=<path>` JUnit XML | HTML (`index.htm`) + JUnit (`results.xml`) |
| Mocking | doubles (full/partial), stubs, spies, parameterized tests ([README](https://github.com/bitwes/Gut)) | mocks, spies, argument matchers, scene mocks, parameterized tests ([README](https://github.com/MikeSchulze/gdUnit4)) |
| Input simulation | Available (the ziva post exercises it) but not a headline feature | First-class scene runner: mouse, keyboard, **touch screen**, actions, signal/await helpers |
| Ready-made CI | none; plain CLI | `gdUnit4-action` for GitHub Actions ([FAQ](https://godot-gdunit-labs.github.io/gdUnit4/latest/faq/ci/)) |
| Version coupling | Tight (9.7.0 had breaking changes for Godot 4.7's stricter return-type checks) | Tight and faster-moving (5.x, 6.x, 7.0 master within about a year; each pinned to a Godot range) |
| Licence | MIT ([README](https://github.com/bitwes/Gut)) | MIT (not re-verified) |

Both support parameterized tests, JUnit XML and Godot 4.7. Neither needs C#.

### 4.2 Recommendation: **GUT 9.x**, pinned to the Godot patch version

Why:
1. **Headless works without caveats.** Almost everything we need to prove (rules, determinism, save/load, bots, economy, data) is logic. It runs with no display, with a documented one-line CLI and a two-value exit code that any shell or CI understands.
2. **Fewer moving parts for an agent-driven team.** One addon, one config (`.gutconfig.json`), one command. No `--ignoreHeadlessMode` flag to remember, no renderer assumptions.
3. **The bot harness, replay runner and fuzz tests are not framework features.** They are plain `SceneTree` scripts. The framework only has to run asserts and emit JUnit, and GUT does that.
4. **Lower churn.** GUT's compatibility story is "one release per Godot minor", which we handle by pinning anyway.

What we give up: gdUnit4's touch-screen scene runner and ready-made GitHub Action. Mitigation: L6 UI tests are few (about 30 to 40 cases), run on a display (`xvfb-run` on Linux CI, or the owner's Mac), and can use GUT's `InputSender` or direct `Input.parse_input_event(InputEventScreenTouch/Drag)` from our own helper.

**Reversal trigger.** Re-evaluate at the start of P2: if L6 grows past about 60 cases, or touch-simulation helpers in our code exceed about 300 lines, trial gdUnit4 7.x scene runner (reported to run headless on `master`, same ziva post) in a branch. **Do not mix both frameworks in one test tree.**

### 4.3 Pinning rule
Engine and test addon are upgraded together, only at a phase boundary, with the full suite re-run and golden replays compared. Pin file: `client/.tool-versions` (or equivalent) lists Godot (proposal: **4.7.2 or the newest 4.7.x patch at P1 start**; [Godot 4.7 release](https://godotengine.org/releases/4.7/)), GUT 9.7.1, gdtoolkit version, export-template version. Verified Godot binary checksum is part of the CI setup.

### 4.4 Directory and invocation convention (needs `game-developer` agreement)
- `client/` is the Godot project root; `client/addons/gut/` is installed by the developer; developer unit tests live in `client/test/unit/`.
- QA tests live in repo-root `tests/` and are mounted into the project as `res://qa/` (proposal: symlink `client/qa -> ../tests`; if symlinks are unwelcome, a copy step in `tests/run_all.sh`). **Spike in P1 week 1** because the Godot project cannot `load()` outside `res://`.
- Single entry point `tests/run_all.sh [stage]` with stages `check`, `unit`, `replay`, `bots-smoke`, `nightly`, `loc`, `export-smoke`; each prints a one-line PASS/FAIL summary and returns non-zero on failure.
- Tests declare coverage with a tag comment `## covers: R-012, R-013` so `tests/tools/trace.py` can fail the build when any R-xxx in `match-rules.md` has no test.

### 4.5 CI
No CI host is decided (the folder is not yet a git repository). **P1:** `tests/run_all.sh` runs locally on any machine with the pinned Godot binary. **When a repo host exists** (owner decision, paid CI needs owner OK): Linux runner for L0-L5 and bots (headless, cheap), macOS runner only for iOS export smoke at P4. Godot is installed from the official download with a pinned version and checksum.

Headless limits to remember: the headless display server uses a dummy renderer, so **no screenshots, no real input delivery to Controls**. L6 and the localization overflow checks therefore need a window (macOS, or Linux under `xvfb-run` with software GL). iOS/Android simulators are not available on Linux runners.

No Godot, adb or gdtoolkit is installed on the machine where this document was written (checked 2026-12-03), so **nothing in this strategy has been executed yet**.

## 5. Test-case derivation

- Every rule `R-nnn` in `docs/design/match-rules.md` gets at least one L2 case: normal, boundary, and (where the rule has a tie-break, priority or interaction) one adversarial case. IDs: `TC-<area>-<nnn>` with `covers: R-nnn`.
- Every UX screen **state** (default, loading, empty, error, offline, disabled, success, in-progress purchase) gets an L6 or manual case.
- Every level data field gets a schema validator rule (L0); every level gets bot coverage (L4).
- Rules that are ambiguous or contradictory are filed as `docs/qa/bugs/NNN-*.md` with component `spec`, severity S3, and routed through the Team Lead to `game-designer`.
- Case documents (next phase): `docs/qa/test-cases/<area>.md`; machine-readable fixtures in `tests/logic/fixtures/*.json` (board as ASCII grid, swap, expected board/events/score).

## 6. Seeded replay and determinism tests

### 6.1 Contract the architecture must satisfy (requested of `game-developer`; QA verifies)
| # | Requirement | Why |
|---|---|---|
| D1 | Rules engine is a pure simulation (`RefCounted`, no `Node`, tween, `await`, `Time`, `OS`) taking `(level_data, seed, move)` and returning an ordered **event list** (swap, match, clear, gravity, refill, cascade n, score, shuffle, goal progress, end state). The view only plays events. | Testable headless and fast; view cannot change outcomes |
| D2 | One `RandomNumberGenerator` per session, explicitly seeded; separate RNG streams for spawn, shuffle, booster randomness, and cosmetic effects. Never use the global RNG (`randi()`, `Array.shuffle()`, `pick_random()`) in logic. | Cosmetic randomness must not consume logic randomness |
| D3 | RNG `seed` **and** `state` are saved with mid-level saves. | Resume yields the same refills as uninterrupted play |
| D4 | Logic uses integers; no floating-point in decisions or scores. Iteration by index, not by unordered structures; tie-breaks are written into the rules (e.g. which match resolves first, where a booster spawns). | Same result on ARM and x86 and across versions |
| D5 | A canonical `state_hash(state)` (stable serialisation, then `HashingContext` SHA-256 or a documented 64-bit hash). | Cheap step-by-step comparison |
| D6 | All time goes through one `GameClock` interface (injectable). | Life/timer tests (section 8, `interruption-tests.md`) |

### 6.2 Replay file (`tests/replays/*.replay.json`)
```
{ "format": 1, "rules_version": "...", "level_id": "...", "level_data_hash": "...",
  "seed": 123456789, "moves": [ {"type":"swap","a":[r,c],"b":[r,c]}, {"type":"booster","id":"...","at":[r,c]} ],
  "checkpoints": [ {"after_move": 3, "hash": "..."} ],
  "final": { "result": "win|lose", "score": 0, "moves_used": 0, "hash": "..." } }
```
- **Golden replays**: at least one per rule family, one per booster, one per obstacle type, one long cascade, one shuffle event, one win and one lose per region sample. Checked in; `level_data_hash` makes stale replays fail loudly instead of silently passing.
- **Check**: replay twice in the same process and across two processes; hashes must match each other and the golden.
- **Intentional change**: `tests/run_all.sh replay --rebless` regenerates goldens and prints a diff; a rebless must cite the design decision (`docs/design/decisions.md`) in the commit. Unintended hash changes fail CI.
- **Frame-rate independence (L6)**: play the same moves through the real scene at animation speed x1 and x10 and compare the final state hash to the headless result. A mismatch means the view leaked into logic (for example input accepted mid-cascade).
- **Cross-platform (L7)**: the on-device self-test replays the golden set and writes `user://qa_report.json` with per-replay hashes. Desktop vs iOS arm64 vs Android arm64 (and armv7 if shipped) must agree. Default severity of a mismatch is S2 (S1 if seeds are ever shared or validated server-side, for example daily challenges).
- **Failure capture**: any bot or fuzz failure writes its `seed` + move list as a replay, so a developer reproduces it with one command.

### 6.3 Property/fuzz invariants (L3)
For seeds 1..500 (commit) and 1..50 000 (nightly), random legal moves on every level, assert after each settled move:
- no matches on the board; board full (no holes except designed holes); no floating tiles;
- at least one valid move exists, or a shuffle was triggered and the post-shuffle board satisfies the same invariants;
- tile counts and goal counters are consistent with the event list; score never decreases; goal progress monotonic;
- cascade terminates within N steps (N from data, proposal 200) and no board hash repeats within one move;
- save then load at any point gives a state with identical hash; continuing both gives identical final hashes.

## 7. Bot playthrough harness

**Where:** `tests/bots/` (GDScript, `extends SceneTree`), run as
`godot --headless --path client -s res://qa/bots/run_bots.gd -- --levels all --runs 1000 --bots random,greedy,goal,mcts --shard 1/4 --out reports/`.
Plays the L1 simulation directly (no scene), so a level takes milliseconds per run. Budget (proposed, measured in P1): full set under 30 minutes on one machine, shardable.

### 7.1 Bots
| Bot | Behaviour | Use |
|---|---|---|
| random | uniform over valid moves | floor; "trivial level" detector |
| greedy | best immediate score or goal progress | cheap difficulty proxy |
| goal-aware | prioritises goal tiles/obstacles; keeps boosters for goals | "reasonable casual player" proxy |
| search (beam/MCTS, limited rollouts) | best-effort solver | proves winnability on deterministic-spawn levels; upper bound otherwise |

### 7.2 What it flags
| Finding | Detection | Severity |
|---|---|---|
| **No valid move at start** | start board generation yields zero valid moves and no shuffle rule fires | S2 |
| **Statically infeasible goal** | goal count exceeds what the spawn table + board + move cap can produce; goal tile type absent from spawn weights; goal obstacle unreachable | S2 |
| **Suspected unwinnable** | zero wins from random + greedy + goal-aware over K runs (K=2000) **and** search bot fails (500 runs). Statistical, **not a proof** except for deterministic-spawn levels where exhaustive/beam search is conclusive. | S2 |
| **Soft-lock: dead board** | no valid move after a settle and shuffle either not defined or looping | S2 |
| **Soft-lock: stuck state** | remaining tiles/obstacles cannot be cleared by any sequence of moves (e.g. locked blocker with no adjacent matchable tile) | S2 |
| **Runaway cascade / loop** | cascade steps > N or repeated board hash within one move | S2 |
| **Watchdog** | one move exceeds step or wall-time budget | S2 |
| **Pass rate off target** | win rate of a reference bot outside `target_pass_rate +/- tolerance` (Wilson 95% interval, so noise is not flagged) | S3/info, goes to `game-designer` |
| **Trivial** | random bot win rate >= 90% | info |
| **Difficulty spike** | win rate drops by more than 2 sigma versus rolling neighbours | info |
| **Economy soft-lock** (P3) | economy simulator reaches a state where the player cannot progress offline (no lives, no currency, no free source) | S2 |

Thresholds live in `tests/bots/thresholds.json`. Designer supplies `target_pass_rate` (or band) per level in the level format. **Caveat I will state in every report:** a bot's win rate is not a human win rate. Until calibrated against playtests (P2/P3 playtests, P4 soft-launch telemetry), bot rates are used only for *relative* checks (curve smoothness, outliers) and *hard* failures (0% and 100%).

### 7.2.1 Report
Outputs `reports/bots-<date>-<build>.{json,csv,md}`:
```
level | target | random | greedy | goal | search | avg moves left | p10-p90 moves used | verdict (OK, TRIVIAL, TOO_HARD?, UNWINNABLE?, NO_START_MOVE, SOFTLOCK, OFF_TARGET)
```
plus a pass/fail summary and a delta against `tests/bots/baselines/<release>.json`: a win-rate change greater than a significance threshold after a code or data change flags accidental balance changes. CI fails on any S2 finding; S3/info is reported, not failing.

### 7.3 UI monkey bot (L6/L7, P2)
A QA-menu mode feeds random taps and swipes (including on menus, dialogs, store, settings) through the real input pipeline for 30-60 minutes. Catches crashes, memory growth, and UI soft-locks (a dialog that cannot be dismissed, back-stack loops, a screen with no exit). Output: crash log, final memory delta, count of screens visited, last N events (a replay of the input trail).

## 8. Save/load, offline to online sync

### 8.1 Save/load (P1)
- **Schema versioning**: every save has `schema_version`; golden fixtures `tests/fixtures/saves/vN.json` are kept for every shipped version; the loader must migrate **every** old fixture to current on every build.
- **Round trip (property test)**: random state to save to load, deep-equal; mid-level save to resume gives the same final hash as uninterrupted play (needs D3).
- **Atomic write**: write temp, flush, rename, keep `.bak`. Fault injection hook `crash_at("save:after_tmp_write")` etc. at each stage; after "restart", the loader must return **either** old **or** new state, never empty/corrupt.
- **Corruption**: truncated at 100 sampled offsets, zero-length, random byte flips, wrong checksum, unknown extra fields (ignored), missing required fields (defaults or fallback to `.bak`), future schema version (refuse with message, do not overwrite).
- **Kill during save on device** (L8): loop `adb shell am force-stop` or Xcode stop while the game saves every 100 ms in the QA menu, 100 iterations; verify after each restart.
- **Low storage / read-only**: write failure is surfaced, no crash, progress retained in memory, retry later.
- **Upgrade/downgrade**: v(n-1) install updated in place keeps progress; old build over new save refuses cleanly.

### 8.2 Offline to online sync (P2, depends on the backend ADR in `docs/tech/`)
The conflict policy is the backend ADR's decision; QA tests whatever it is, against these properties:
- **Progress never decreases** after a merge (levels reached, collectibles are a union, stars max).
- **Idempotent**: the same upload applied twice (retry, duplicate delivery) does not double-credit currency or items.
- **Device clock is not trusted for ordering**: use server revision counters; skewed device clocks (+/- years) do not win conflicts.
- **Resumable**: network dropped mid-upload/download leaves the local save valid and the next sync converges.
- **Two devices diverge offline**, then sync in both orders: both converge to the same state.
- **New device restore** and **reinstall restore**; **account deletion** removes local and cloud data (store requirement, see release checklist).
- **Server newer than client**: client blocks sync and shows an update prompt; never overwrites newer data.
- **Faults** through a fake backend with injectable delay, drop, duplicate, reorder, 5xx, 429, TLS error and a captive-portal 200-with-HTML; plus network shaping on devices (Network Link Conditioner on iOS, emulator network profiles on Android, a local proxy such as mitmproxy for fault injection).
- **Offline is first-class**: the whole game is playable with the network off; sync is background and never blocks play.

Harness: `tests/fakes/fake_backend.gd` implements the API contract (`docs/tech/`) in-process for headless runs; a scripted two-client scenario suite runs against staging from P2.

## 9. Performance checks

All measured on **`qa` export (release templates)** on real devices; simulators/emulators are only used for functional checks. Targets are *proposed*, to be baselined on the first prototype on the matrix devices and then locked.

| Metric | Low tier (3-4 GB Android, iPhone X/8 class) | Mid tier | High tier | How measured |
|---|---|---|---|---|
| Frame rate in play and cascades | >= 30 fps; p95 frame <= 33.3 ms; p99 <= 50 ms | 60 fps; p95 <= 16.7 ms (tolerate 18); p99 <= 25 ms | 60 fps cap (battery; refresh-rate decision is the developer's) | in-app perf logger (`Performance` monitors, frame deltas) to CSV in `user://`; cross-check with `adb shell dumpsys gfxinfo <pkg> framestats` and Xcode Instruments |
| Hitches (frame > 100 ms) | 0 per 5-min session | 0 | 0 | same |
| Heaviest scene | same targets with the largest board, max particles, longest booster chain on the heaviest region | same | same | scripted replay of "worst cascade" |
| Touch to visual response | <= 100 ms | <= 66 ms | <= 50 ms | 240 fps slow-motion video or timestamp compare |
| Cold start to interactive menu | <= 4.0 s | <= 2.5 s | <= 2.0 s | log marks plus stopwatch, 5 runs, median |
| Resume (process alive) to responsive | <= 1.5 s | <= 1.0 s | <= 1.0 s | same |
| Play tap to board interactive | <= 1.5 s | <= 1.0 s | <= 1.0 s | same |
| Peak memory (Android PSS / iOS footprint) | <= 350 MB | <= 500 MB | <= 600 MB | `dumpsys meminfo`, Xcode memory gauge, in-app `OS.get_static_memory_usage()` |
| Memory growth in 30-min soak | <= 20 MB or <= 5% between minute 5 and 30 | same | same | soak mode in QA menu; also 200 level-start/quit cycles |
| Thermal / battery (30 min play, 50% brightness) | thermal state never `serious` (iOS) / not `SEVERE` (Android); drain <= 10% | same | same | Xcode energy gauge, `dumpsys battery/thermalservice` |
| Download size | <= 100 MB target, hard gate <= 150 MB for v0 | | | AAB/IPA analysis (check current store limits at P4; **UNVERIFIED**) |
| Save write | < 50 ms, never blocks a frame | | | logger |
| Logic step cost (desktop, headless) | regression guard: one fully resolved move within +20% of baseline on the reference machine | | | L3 timing test, relative not absolute |

Other perf items: GPU driver quirks on low-end Android (Mali/PowerVR) for particles, shaders and 2D batching; renderer choice (Vulkan vs Compatibility) is the developer's, but whichever ships is tested on every low-tier device. Android 16 KB page-size compliance and the target API level are checked on the final AAB (see release checklist; [Godot forum thread on the 16 KB policy](https://forum.godotengine.org/t/godot-and-google-play-policy-warning-about-16-kb-memory-page-size/120934); whether Godot 4.7 handles it by default is **UNVERIFIED**).

## 10. Localization QA (ka + en)

Georgian is a first-class language (pillar 1), so this is a gated area, not a polish pass.

**10.1 Glyph coverage (automated, L0/L6, P2)**
- `tests/tools/glyph_coverage.py` (Python `fontTools`): collect every code point used by all `ka` strings and `en` strings (from the string tables in `docs/content/`), and check each against `getBestCmap()` of every bundled font **and** its fallback chain, per weight/style file (bold and regular are different files). Fail on any missing code point.
- Godot-side check (GUT, headless-capable): for the theme's actual fonts, `font.has_char(codepoint)` for every used character.
- Ranges to cover: Georgian U+10A0-10FF (Mkhedruli letters are U+10D0-10FA, U+10FC-10FF), Georgian Extended U+1C90-1CBF (Mtavruli, capitals), plus punctuation used in strings (e.g. Georgian quotation marks), digits, and the **lari sign U+20BE (GEL)**, which older fonts lack and which appears in prices.
- Smoke string: the 33 modern Mkhedruli letters, rendered in a "typography gallery" scene at every text style.
- Do not rely on OS fallback fonts: embed fonts; test on a device with Georgian absent from system fonts (emulator image or font removed).

**10.2 Overflow and truncation (L6 on a window, plus devices)**
- **String gallery scene** (developer-provided hook): instantiates every screen/dialog with every string in both languages, and in a pseudo-locale (en expanded ~40%, with accents and `[!!! ... !!!]` markers) at each synthetic viewport in the device matrix. Screenshot per combination; automated check compares measured text size (`font.get_string_size`) against the Control rect, and flags clipped/ellipsised text, overlap and neighbouring-widget collisions.
- Georgian text is typically wider than English, and Mkhedruli has tall ascenders and descenders: check line-height clipping with `clip_text`, autowrap, outlines and shadows.
- `to_upper()` on `ka` strings: confirm intended behaviour (Mkhedruli vs Mtavruli) and that no label silently shows tofu or wrong case; UX decides the typographic rule.
- Minimum text size on the smallest screen (iPhone SE class) is checked from the UI tokens.

**10.3 Correctness and terminology**
- Parity script (L0): every key in `en` exists in `ka` and vice versa; placeholders (`{count}`, `{name}`) match by name; no raw key ever displayed; missing translation falls back to `en` without error.
- Names (dishes, garments, places) are compared with the glossary in `docs/content/`; anything the cultural lead marks `UNVERIFIED` blocks release (RC-C-03). QA does not judge Georgian linguistic correctness; the cultural lead and owner (native review) do. QA reports mismatches against the glossary only.
- Language selection: default from OS locale (`ka`, `ka-GE`, `ka_GE` map to `ka`; others to `en`), persisted, switchable at runtime with immediate re-layout (see `interruption-tests.md` INT-G).
- Georgian keyboard input if any text field exists (player name); sorting/collation in `ka` lists; number/date formats.
- OS-level Georgian UI language availability differs between iOS and Android (**UNVERIFIED**); where unavailable, `ka` is tested through the in-app setting.

## 11. Accessibility QA

| Area | Check | Method | Starts |
|---|---|---|---|
| Colour-blind readability | every pair of tile types is distinguishable for protanopia, deuteranopia, tritanopia and in greyscale by **silhouette or luminance**, not hue alone; same for boosters, obstacles, hint and selection highlights, goal icons | automated: apply Machado simulation matrices to board screenshots and per-tile sprites, compute pairwise CIEDE2000 on mean colours and a silhouette-overlap score, thresholds in data; plus manual review. If the art cannot pass, request an optional pattern/symbol overlay (UX/painter decision) | P1 placeholder tiles, P2 final art |
| Contrast | text 4.5:1 (3:1 for large text, UI components and graphics 3:1), measured from design tokens and sampled from screenshots for text on illustrated backgrounds (WCAG 2.1 AA) | script reading `docs/ux/tokens.json`, screenshot sampling | P2 |
| Touch targets | every interactive control >= 44x44 pt (Apple HIG) / 48x48 dp (Material) | gallery scene walk over buttons; flags rect size in physical px / DPI | P2 |
| Reduce motion | in-app **Reduce Motion** toggle (and OS flag if exposed): no screen shake, no full-screen flashes, bursts and parallax reduced; game fully playable | manual + frame capture | P2 |
| Photosensitivity | no more than 3 flashes per second, no large saturated-red flashes (WCAG 2.3.1) during cascades and boosters | record 60 fps video of the worst cascades, ffmpeg + script for luminance flash counting | P3 |
| Screen readers | menus, settings, store reachable with VoiceOver/TalkBack; board is inherently visual, decision on scope is a design call. Godot has AccessKit-based screen-reader support since 4.5; mobile coverage in 4.7 is **UNVERIFIED** | spike on device | P2 spike, P4 gate on menus |
| Text size | in-app larger text option (if any) does not overflow; OS font scale 100-200% on Android does not break layout (Godot does not follow OS font scale by default) | gallery at x1.0/x1.3/x2.0 | P2 |
| Audio | game respects silent switch / ringer mode and OS mute; meaning is never conveyed by sound alone; haptics are optional | device | P2 |
| One-handed | primary actions in lower half; swipes near screen edges do not trigger OS gestures (home indicator, Android gesture nav, back gesture) | device | P2 |

## 12. Manual exploratory charters (initial set)
1. **Board feel**: swipe accuracy, edge tiles, diagonal swipes, rapid inputs, multi-touch, input during cascade.
2. **Booster combos** and interaction with obstacles; every pair at least once.
3. **First-time user**: install to first win on a clean device, no prior knowledge, tutorial skip/replay.
4. **Offline traveller**: play for days with airplane mode, then reconnect.
5. **Economy exploiter**: clock changes, reinstall, restore, double-tap purchase, refund.
6. **Bilingual**: play the whole first region in ka, switch en, switch back.
7. **Long session**: 60 minutes, backgrounding every 5 minutes.
8. **Region transition**: unlock a new region, collectible/dress-up screens with all items.
Each charter: 60-90 minutes, notes in `docs/qa/runs/`, bugs filed as `bugs/NNN-*.md`.

## 13. IAP and ads sandbox testing plan (P4; plugin and backend choices by developers)

Everything that touches money is **S1** by default (wrong charge, no delivery, double delivery, lost purchase).

**13.1 Scenarios (every product type: consumable, non-consumable such as "remove ads", subscription if any)**
success; user cancels; payment declined; **pending** (Ask to Buy / slow payment); already owned; network lost mid-purchase; **app killed mid-purchase** (the transaction is delivered at next launch and credited **exactly once**); background mid-purchase; repeated rapid taps; purchase while offline (clear message, nothing charged); **Restore Purchases** (required button for non-consumables on iOS; test fresh install and new device); refund/revocation (iOS notification or `Transaction` revocation; Google voided purchase) removes the entitlement; **acknowledge/consume within 3 days on Google Play or the purchase is refunded automatically (UNVERIFIED, check current rule)**; forged or replayed receipt rejected by the server; localized price shown from the store string (check that the font renders the currency symbol, especially U+20BE); parental restrictions (Screen Time purchase restriction, Google Play parental controls); device with **no Google Play Services** degrades gracefully (no crash, store disabled).

**13.2 Apple**
1. **StoreKit testing in Xcode**: a local `.storekit` configuration file attached to the exported project's scheme. No App Store Connect setup needed, supports transaction failure/interruption, refunds, Ask to Buy and subscription time acceleration. Fast loop at L8 on the simulator.
2. **Sandbox**: sandbox Apple Accounts created in App Store Connect; TestFlight builds purchase in the sandbox with no real charge. Products must exist in App Store Connect. Use for server receipt validation and notification testing.
3. Verify which StoreKit API generation the chosen Godot plugin uses and that it works with the `.storekit` file (**UNVERIFIED** until the plugin is chosen).

**13.3 Google Play**
1. **License testers** (Play Console, Settings, License testing) and test payment methods (always approves, always declines, slow/pending).
2. The build must be installed **from Play** (internal testing track) with the same signing key; sideloaded builds cannot do billing. Products must be active.
3. Play Billing Lab (Google tool) to simulate other countries and prices (**check availability**), to cover GEL pricing and other currencies.
4. Check the minimum Play Billing Library version required at submission time (**UNVERIFIED**, changes yearly).

**13.4 Server side**: purchase verification via App Store Server API / Google Play Developer API, and refund/revocation notifications, are the backend ADR's scope; QA writes the replay/forge/duplicate test scripts against staging.

**13.5 Ads (if included in v0)**: test ad units and test-device IDs only, never tap live ads; consent (UMP in the EEA), App Tracking Transparency prompt only if tracking, reward granted exactly once, no-fill and offline behaviour, ad volume and audio focus. Randomised paid rewards (loot-box-style) need odds disclosure on Apple; flag to `game-designer` if any exist.

## 14. Crash, stability and telemetry for QA
- Crash-free rate can only be measured if a crash reporter is in the build. Godot has no built-in mobile crash reporting; baseline sources that need no SDK are **Android vitals in Play Console** and **Xcode Organizer / App Store Connect crash data** (opt-in users only), supplemented by the backend/analytics choice. Raised as a risk (section 16).
- Android vitals "bad behaviour" thresholds (about 1.09% user-perceived crash rate, 0.47% ANR overall; **UNVERIFIED**, check Play Console help) are the outer limit; our targets in the release checklist are stricter.
- Release builds must upload debug symbols (iOS dSYM, Android native symbols/mapping) and a forced test crash in the RC must appear symbolicated in the dashboard (RC-S-05).

## 15. Requests to other roles (relayed by the Team Lead)
| To | Request | Needed by |
|---|---|---|
| `game-developer` | D1-D6 (section 6.1); `client/` as project root; `res://qa/` mount; `qa` export preset with QA menu (seed/level override, time scale, clock injection, safe-area override, perf logger, replay verifier, monkey mode); string-gallery scene; `SafeArea` provider; atomic save with `.bak`; fault-injection hooks; no `OS.get_unix_time` outside `GameClock`; test addons and `res://qa/` excluded from release export | P1 |
| `game-designer` | match-rules.md with numbered R-xxx, tie-breaks stated; per-level `target_pass_rate`; shuffle/dead-board rule; economy rules for lives/timers and which clock is authoritative; "no valid move" behaviour; booster interaction table | P1 |
| `backend-developer` | API contract with idempotency keys and revision counters; staging environment with resettable test accounts; conflict policy ADR; account-deletion endpoint | P2 |
| `ux-ui-designer` | state inventory per screen; tokens (already present in `docs/ux/tokens.json`); minimum text sizes; reduce-motion behaviour; language-switch location; Mtavruli/uppercase rule | P1-P2 |
| `cultural-lead` | string tables in a parseable format (CSV/PO/JSON) with stable keys; glossary of names; `UNVERIFIED` markers machine-detectable | P2 |
| `painter`/`animator` | tile silhouettes distinguishable in greyscale; flash and shake budgets in the motion spec | P2 |
| `audio-designer` | silent-switch and audio-focus behaviour; licence provenance per track | P2 |

## 16. Top risks (QA view)
1. **Determinism breaks if logic is entangled with the scene tree** (tweens, `await`, global RNG, floats). Retrofits are expensive; ask for D1-D6 now.
2. **Physical-device coverage depends on the owner**; agents cannot run devices. Mitigation: on-device self-test build, run-sheets, optional device farm (needs owner OK).
3. **Low-end Android GPU/driver and memory behaviour** with Godot 4 renderer choice, particles and shaders; aggressive OEM task killing (Xiaomi) stressing save/resume.
4. **Georgian rendering and layout**: missing glyphs (including the lari sign), line-height clipping, longer strings, uppercase handling; plus `UNVERIFIED` cultural content leaking to release.
5. **Money, sync and clock**: IAP edge cases, double credits, and life timers vs device clock; no crash reporter means no crash-free measurement; new Google Play personal accounts require a 12-tester, 14-day closed test before production ([Play help](https://support.google.com/googleplay/android-developer/answer/14151465)), a calendar risk for P4.

## 17. Open questions (decided provisionally; confirm)
1. Minimum OS floor (proposal iOS 16, Android 9/API 28): owner/dev, from Georgian market data (unverified). Affects the device matrix.
2. Crash reporter / analytics SDK (Crashlytics, Sentry, or none): backend/dev ADR plus owner (account needed, rule 7).
3. Target audience and age rating (general vs children): drives ads, privacy and store policy.
4. Do accounts exist at v0 (cloud save sign-in)? If yes, account deletion is mandatory (release checklist).
5. Lives/timers in the economy? Which clock is authoritative offline? (Platform monotonic clocks differ in whether they count device sleep; verify which one Godot's `Time.get_ticks_msec()` uses before relying on it.)
6. Who executes physical-device runs, and is a device farm allowed (paid or free-tier accounts)?
7. Repo host and CI (not a git repo yet).
8. Which StoreKit/Play Billing plugins (developer), and whether iPad is a supported target (universal) at v0.

## 18. Phase plan

| Phase | QA deliverables |
|---|---|
| **P0 Kickoff** (now) | this strategy, device matrix, bug process, release checklist, interruption list |
| **P1 Prototype** | GUT installed + `run_all.sh`; D1-D6 verified; L2 cases for all R-xxx; golden replays + fuzz invariants; save/load schema v1 + corruption tests; bot harness v1 (random/greedy/goal-aware) over ~20 levels; data validators (levels, strings parity); desktop perf baseline; test-case docs and traceability |
| **P2 Vertical slice** | L6 UI automation; `qa` export + on-device self-test; **first physical-device smoke on T1 devices**; interruption tests (simulator/emulator first); localization CI (glyph coverage, string gallery, pseudo-locale); accessibility checks v1 (colour-blind, contrast, touch targets, reduce motion); cloud-save/sync tests with fake and staging backend; perf baseline on devices; search bot |
| **P3 Production** | nightly full bot runs on all levels per region batch; economy simulation; difficulty-curve and baseline delta reporting; soak/leak runs; photosensitivity capture; regression passes per content batch; collection/dress-up screen cases |
| **P4 Soft launch** | full device matrix; IAP/ads sandbox pass; store-compliance checks; crash-free measurement; RC regression with `release-checklist.md`; licence audit; sign-off |
