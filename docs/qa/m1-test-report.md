# M1 test report — core gameplay

Status: **historical** (dated record, 2026-12-04; counts below are as of that run; the latest full run is in `test-strategy.md` section 0). Bugs 001-003 are tracked in `bugs/README.md`.

Date 2026-12-04 · Tester `qa-tester` · Godot 4.7.2 (macOS, Apple M5, headless + Metal window), GUT 9.7.1, Python 3.9 (reference sim) · Client tree as found on 2026-12-04 (no version tag). Coverage map: `m1-coverage.md`.

## 1. Results

| Run | Command | Result |
|---|---|---|
| Developer suite (as documented) | `godot --headless --path client --import && godot --headless --path client -s addons/gut/gut_cmdln.gd -gconfig=res://.gutconfig.json` | 10 scripts, **79/79 pass**, 7 479 asserts, 4.6 s, exit 0 |
| QA tests only | same, plus `-gdir=res://tests/qa -gexit` | 2 scripts, **20/20 pass** (18 edge tests + 2 soak tests) |
| Combined | same, plus `-gdir=res://tests/unit,res://tests/qa` | 12 scripts, **99/99 pass**, 8 196 asserts, 42.6 s |
| Soak (`client/tests/qa/test_soak.gd`) | included above | 10 levels x 40 games (shipped seed + 39 others) = 400 games, **8 849 turns**, 374 wins; invariants checked after every turn, 0 violations; replay of the recorded move list reproduced the event-list hash in 30 of them (game index 0-2 per level); 150 small 4x4 six-kind games, 1 397 shuffles, 0 violations. Runtime 31 s |
| Bot (`docs/design/tools/bot.py --specials off`, 10 levels, 4 policies) | see section 3 | no soft-lock; 2 minor band deviations (bug 003) |
| Screenshot mode | `godot --path client -- --screenshots=<dir>` | 4 PNGs reviewed, 1 cosmetic bug (002) |

Not run by default: the QA tests are not in `.gutconfig.json` (bug 001), so the documented command still reports 79 tests.

Soak invariants (every turn): all playable cells filled, holes empty, no run, ids unique, no kind outside the pool, no special/crate in M1, `moves_left >= 0`, score never decreases, if `playing` then `has_valid_move()` and the turn ends with `input_ready`, `no_moves` always followed by `shuffled`, no `input_ready` after the end, event `seq` increasing, win/lose consistent with the goals, rejected swaps (random pairs) change nothing.

QA edge tests: holes and gravity through a real swap, swap into/across holes, 60 turns on a corner-masked 8x8, crafted deadlock boards (5 seeds, plain and with a hole) shuffle to a no-match board with a valid move and cost nothing, hint draws nothing and changes nothing on all 10 levels, hint tie-break, weighted draw within +-2 points over 20 000 draws, weighted refill reproducible and skewed in a real game, win on the last move (no bonus, no `input_ready`, further swaps refused), lose on last move, leftover bonus, `continue_level()` adds exactly 5 moves and keeps score/board and replays identically, continue refused after win, continue into a deadlock shuffles, rejected swap draws no RNG.

## 2. Findings

| id | severity | title |
|---|---|---|
| 001 | S4 | `.gutconfig.json` only scans `client/tests/unit/`; QA tests and the soak are not in the documented suite / CI |
| 002 | S4 | Cheer text over the board is low-contrast (mid-cascade screenshot) |
| 003 | S4 | gurjaani.03 casual 94 % (band 84-93) and sighnaghi.02 pass@seed 99 % vs sweep 90 % (limit +-8) |

No S1, S2 or S3 found. Nothing is "fixed" yet, so nothing was re-tested.

## 3. Bot pass rates (sweep, casual = the primary proxy)

gurjaani.01 .89 · .02 .91 · .03 **.94** · sagarejo.01 .94 · .02 .85 · .03 .85 · sighnaghi.01 .94 · .02 .90 · .03 .92 · telavi.01 .87. Mixed and greedy bots 1.00 on every level (bands require >= .98 / 1.00); random bot 0.57-0.79 (bands 40-80 %, tutorial >= 60 %): all in band. Casual pass@seed .84-.99. The bot does not print a soft-lock counter; "no soft-lock" rests on every bot game finishing with won/lost (a completed pass-rate table for all policies) plus the GDScript soak above (never `playing` without a valid move).

## 4. Visual review (screenshots, 390x844 logical)

- Georgian text renders with no missing glyphs: title სუფრა, region კახეთი, all 10 level names, HUD labels (ქულა, მიზანი, სვლები), win dialog (დონე გავლილია!, შემდეგი დონე, კიდევ სცადე, უკან). No clipping or overflow at 390 pt. The last list row (თელავი) is cut by the scroll edge, as expected for a scrolling list.
- Tiles are distinguished by shape as well as colour (triangle, square, circle, hexagon, diamond): good for colour-blind players. Not checked with a colour-blind simulator.
- **Tile size:** the board is about 366 logical px for 8 columns, 45.8 px per tile at 390 pt. At 360 pt it is about 42 pt, under the 44 pt iOS touch guideline and well under Android's 48 dp; this is the known risk. Needs a real-device check of mis-swipes.
- Screenshot mode has no option for another width; the PNG is always the 390 logical viewport, so the HUD at 320-360 pt could not be reviewed. Not verified.
- Win dialog small text ("ყოჩაღ!", "ქულა: 4430") is about 14 px; acceptable, noted only.
- Big empty band (~100 px) between the HUD and the board on 8-row masked levels; layout polish, not a bug.

## 5. M1 exit criteria

| Exit criterion (TECHNICAL_PLAN §7 M1) | Verdict | Evidence |
|---|---|---|
| 10 Kakheti score levels playable in the editor | **Partially verified** | All 10 load and play to completion in the headless core (soak, 400 games); level list shows all 10; screenshot mode drove the real game screen on gurjaani.02 (swap, cascade, win dialog). Swipe/tap input covered by `test_view.gd`. No human played each level in the editor. |
| ... and in the iOS Simulator | **Not verified** | Not run (out of scope for this pass). |
| All core rule tests pass headless | **Pass** | 99/99 (79 developer + 20 QA); exit code 0 (see bug 001 for the default command) |
| GDScript core matches the Python test vectors | **Pass** | `test_parity.gd`: initial boards of all 10 levels and golden replays (one full game per level, every M1 event) equal the Python reference; RNG vectors T-001/T-002/T-110/T-111. Limit: one golden game per level; the soak checks self-consistency only. |
| The bot finds no soft-locks | **Pass** (with the caveat in section 3) | Python bot: all 10 levels x 4 policies complete; GDScript soak: 8 849 turns on shipped levels plus up to 6 000 on small boards, never a playing board with no valid move. |

## 6. Risks and not tested

- Physical devices, iOS Simulator, interruptions (background, call, kill during save), perf on a ~3 GB Android: not tested.
- Hint idle timer (5 s), "hint stays until board changes", and restart on input: view logic, no automated test.
- Cross-platform determinism (same hashes on iOS/Android) not verified; only macOS.
- No shipped level uses `spawn.weights`, multiple goals, floors, locks or crates in M1.
- Natural deadlocks never occurred in 400 shipped-level games; the shuffle is proven on crafted boards.
- Bot is the Python sim, not a GDScript bot; parity relies on the golden fixtures.
- 8-column tile size at 360 pt (about 42 pt).

## 7. Next step
Apply bug 001 (one line) so CI runs the QA tests; Team Lead to schedule the iOS Simulator run and the first real-device touch-size check; add a view test for the hint timer.
