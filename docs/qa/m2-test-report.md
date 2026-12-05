# M2 test report — specials, combos, boosters, blockers, launch obstacles

Status: **historical** (dated record, 2026-12-04; counts below are as of that run; the latest full run is in `test-strategy.md` section 0). Bugs 005-007 are tracked in `bugs/README.md`.

Date 2026-12-04 · Tester `qa-tester` · Godot 4.7.2 (macOS, headless), GUT 9.7.1, Python 3.9 reference sim · Build: client tree of this date, uncommitted worktree `simulator-installed-72736e`, `features.specials/boosters/blockers` ON, 14 levels. Coverage map: `m2-coverage.md`.

## 1. What was run

| Run | Result |
|---|---|
| Full suite, documented command (`godot --headless --path client --import && godot --headless --path client -s addons/gut/gut_cmdln.gd -gconfig=res://.gutconfig.json`) | **20 scripts, 215/215 pass**, 14 716 asserts, 99 s on a loaded machine (73 s unloaded), exit 0. Before my additions: 193 developer tests; the 22 new ones are mine |
| New `client/tests/qa/test_qa_m2.gd` | 21 tests (G-01..G-21): specials and combos at edges/corners, Falcon with no target, Grapevine cap / no free cell / special on the marked cell / marks a cell not a tile / last neighbour cut, ingredient on the bottom row, Whip on and below an ingredient, Whip on a locked tile, Wind with vine + lock + crate + ingredient (8 seeds), burst + falcon on a 3-kind pool (5 seeds), shuffle after a combo, win and lose on the last move with a Grapevine. **21/21 pass, no defect found** |
| New `client/tests/qa/test_qa_m2_soak.gd` | 14 levels x 20 seeds, up to 70 random commands (swaps, 10 % Whip, 8 % Wind): **280 games, 5 818 commands, 0 invariant violations**, 28 s. Hit: 66 vine spreads, 204 vine cuts, 109 ingredient exits, 83 combos, 596 Whips, 470 Winds, 471 shuffles, 177 won / 103 lost / 0 unfinished. Invariants after every command: board stable (runs and squares), ids unique, kinds in pool, vines <= cap and only on plain tiles, no ingredient on a bottom cell, playing implies a valid move (no soft-lock), cascade guard never tripped |
| Developer `test_m2_soak.gd` | 42 games, 1/1 pass, **6.0 s** alone |
| Python rule tests / validator | not re-run by me (Team Lead: 100 / 14 of 14). I checked by script that every spec id T-nnn (match-rules §15, obstacles §8) exists in `test_rules.py` **and** as a GUT port: 0 missing |
| Golden M2 fixture | 25 replays, all 11 combos, Falcon steps 1 (crate, vine, floor), 1b, 2, 3, Grapevine telegraph/spread/void/cap, ingredient exit, Whip on crate/vine, Wind: covered. **Not** in it: Falcon on a lock goal, Whip on a locked tile, Falcon with no target, `no_moves` (all covered by GUT instead). Details in `m2-coverage.md` section 2 |

## 2. Bot soak (`bot.py --specials on`, 100 trials per policy, 4 policies, all 14 levels; one process per level)

All 56 level/policy runs finished with won/lost; no level is unwinnable (greedy >= 0.98 everywhere; the lowest is kaspi.07 at 0.98 sweep). The bot prints no soft-lock counter, so "no soft-lock" rests on that plus the GDScript soak above (0 violations of "playing without a valid move").

Casual sweep / pass@seed (band): gurjaani.01 .90/.95 (breather 86-94) · .02 .93/.90 · .03 .90/.98 (easy 84-93; gap 8 points, at the limit) · sagarejo.01 .95/.89 (tutorial 90-96) · .02 .85/.90 · .03 .93/.98 · **.07 .75/.70 (medium 65-78, vines)** · sighnaghi.01 .90/.95 · .02 .84/.84 · .03 .85/.80 · telavi.01 .93/.93 · **kaspi.07 .77/.69 (Qvevri)** · **dusheti.04 .67/.72 (ingredient)** · **dusheti.07 .70/.72**. Random, mixed and greedy are inside their bands on every level **except kaspi.07 mixed 0.87 (band >= 0.90): bug 005**. Mixed on dusheti.07 is 0.90 (sweep) and 0.89 at the seed: on the line.

## 3. Bugs

New: **005** (S4, kaspi.07 mixed bot 3 points under its band, level-data), **006** (S2/P1, placeholder Grapevine overlay drawn as a cross; filed as fixed, **verified** by reading `tile_view.gd` + `test_view.gd` assertion, not yet seen on screen), **007** (S4, HUD shows obstacle goals as `cur/target` numbers, no icons). Status changes: **001 verified** (default config now runs `tests/qa`: 215 tests), **003 verified** (gurjaani.03 and sighnaghi.02 are now in band with specials on; no automated band check exists). Nothing is `closed`: the tree is uncommitted. No S1 or S3 found. Open from M1: 002, 004.

## 4. Risks and what was not tested

- **BLOCKED-NEEDS-DEVICE:** touch size at 41-42 pt (360 pt wide, 8 columns) with vines/Qvevri on board; vine overlay and the one-turn telegraph readability (cultural overlay shape, colour-blind, contrast); performance with many specials/cascades on a ~3 GB Android; swipe behaviour next to immovable pieces (rejected swap bounce).
- Never run on a simulator or device by QA in this pass; cross-platform determinism not verified (macOS only).
- Degenerate board: a board with only one swappable piece (all others locked/crates) makes the shuffle report `push_error "shuffle failed (implementation error, R-143)"`. No shipped level can reach it (validator S-24..S-30 keep 75 %+ of cells free), so it is a note for the designer, not a bug.
- Mixed-bot pass rate on dusheti.07 (0.90) and gurjaani.03 pass@seed gap (8) sit exactly on their limits: any tuning change can tip them.
- Bands rest on bot proxies only; the human playtest (D-113) is still the real calibration. No test in the repo checks the bands automatically.
- Falcon `targets: []`, Whip on a locked tile and `no_moves` are not in the Python-vs-GDScript golden fixture (suggest 3 opening commands in `gen_golden.py`, developer-owned).

## 5. GO / NO-GO for "M2 done" (logic and data)

**GO for the rules layer**: every M2 rule has a test, 215/215 green, 280 soak games with 0 violations, all 14 levels winnable, no S1/S2/S3 open (006 is verified). **Conditions:** (1) commit the tree so 001/006 can move to `closed`; (2) the owner or Team Lead accepts 005/007 as S4/P3 or sends them to the designer/developer; (3) the device checks above stay open and block only the *playable-on-device* claim and M5, not M2's rule completeness.

## 6. Next step
Commit; take a Simulator screenshot of the new vine overlay on Sagarejo 7 for bug 006; designer adds 1 move to Kaspi 7 and re-runs the bot; schedule the first physical-device touch-size run.
