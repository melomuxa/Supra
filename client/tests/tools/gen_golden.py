#!/usr/bin/env python3
"""Generate cross-language golden replays from the Python reference (docs/design/tools/sim.py).

Two fixtures (the GUT test test_parity.gd replays the same commands in GDScript and requires
identical events, final board, score, status and RNG states):

  m1  client/tests/fixtures/golden_replays.json
      Every M1 level file in client/data/levels (format v2, no blockers, no preset pieces) with
      M1 rules (specials off), choosing move index (turn * 7 + 3) % len(legal_swaps) each turn.
      A lost run uses the R-127 continue once.

  m2  client/tests/fixtures/golden_replays_m2.json
      Specials, combos, boosters and blockers ON: every level file again, plus the crafted demo
      boards below (preset specials, crates, floor, locks, holes, and obstacles.md: Qvevri,
      ingredients with a spawn schedule, Grapevine). The command policy prefers special/burst
      swaps on alternate turns, uses the Chokha Whip every 6th command (on a special / crate /
      lock / vine when there is one) and Mountain Wind every 11th. Each demo level dict is
      stored in the fixture, so the GDScript side never needs a level file for it.

  m3  client/tests/fixtures/golden_replays_m3.json
      M3 spawn bias (m2-specs.md section 2) and the DDA assist plan (section 3), same features
      and command policy as m2. Each replay carries a `plan`:
      - real level files at a fail streak: `streak` + the plan sim.plan_attempt / Game derive
        (assist, run_seed, bias_extra, moves). The GDScript side computes the plan with
        AssistPolicy.plan (must be equal) and starts the core with it;
      - crafted bias boards (`level_dict`): `run_seed` + `assist` (+ explicit `bias_extra` /
        `assist_moves` overrides in one case, like a replay of logged values).

Run from the repo root:  python3 client/tests/tools/gen_golden.py [m1|m2|m3|all]   (default: all)
Re-run whenever rules.json, a level file or the rules change, and review the diff.
"""
import glob
import json
import os
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "docs", "design", "tools"))
import sim  # noqa: E402

MOVES = 99  # commands per level: play to the end of the level (won or lost)
FIXTURES = os.path.join(ROOT, "client", "tests", "fixtures")
OUT_M1 = os.path.join(FIXTURES, "golden_replays.json")
OUT_M2 = os.path.join(FIXTURES, "golden_replays_m2.json")
OUT_M3 = os.path.join(FIXTURES, "golden_replays_m3.json")


def level_files():
    return sorted(glob.glob(os.path.join(ROOT, "client", "data", "levels", "*", "*", "round_*.json")))


def is_m1(path):
    """An M1 level: format v2 and nothing the M1 build refuses (S-20)."""
    lv = sim.load_level(path)
    grid_blockers = any(ch in "abcijk" for row in lv["board"]["grid"] for ch in row)
    return (lv["format_version"] == 2 and not lv.get("blockers") and not lv.get("pieces")
            and not grid_blockers)


def rel(path):
    return os.path.relpath(path, os.path.join(ROOT, "client")).replace(os.sep, "/")


def finish(g, start, turns, extra):
    out = {
        "level_started": start,
        "turns": turns,
        "final_board": g.ascii(),
        "final_score": g.score,
        "final_status": g.status,
        "fill_state": g.fill_rng.s,
        "misc_state": g.misc_rng.s,
    }
    out.update(extra)
    return out


# ------------------------------------------------------------------ M1
def play_m1(path):
    level = sim.load_level(path)
    g = sim.Game(level, specials=False)
    start = g._drain()
    turns = []
    for _ in range(MOVES):
        if g.status == "lost" and not g.extra_moves_used:
            # R-127: continue once after the first loss, then keep playing
            turns.append({"cmd": "continue", "events": g.ad_extra_moves()})
            continue
        if g.status != "playing":
            break
        legal = g.legal_swaps()
        a, b = legal[(g.turn * 7 + 3) % len(legal)]
        turns.append({"cmd": "swap", "from": list(a), "to": list(b), "events": g.swap(a, b)})
    # a rejected swap after the end: no state change, reason not_accepting_input
    turns.append({"cmd": "swap", "from": [0, 1], "to": [1, 1], "events": g.swap((0, 1), (1, 1))})
    return finish(g, start, turns, {"level": rel(path)})


# ------------------------------------------------------------------ M2
def _grid(cols, rows, holes=()):
    return ["".join("." if (x, y) in holes else "?" for x in range(cols)) for y in range(rows)]


def demo_levels():
    """Small crafted boards that put every M2 primitive on the board from turn 1."""
    combos = {
        "format_version": 2, "id": "demo.m2.combos", "seed": 4242, "refill": "random",
        "board": {"cols": 8, "rows": 8, "grid": _grid(8, 8)},
        "tile_pool": [1, 2, 3, 4], "moves": 30,
        "goals": [{"type": "score", "target": 999999}],
        "stars": {"two": 1000000, "three": 1000001},
        "pieces": [
            {"x": 1, "y": 1, "special": "line_h", "kind": 1}, {"x": 2, "y": 1, "special": "line_v", "kind": 2},
            {"x": 5, "y": 1, "special": "bomb", "kind": 3}, {"x": 6, "y": 1, "special": "bomb", "kind": 4},
            {"x": 1, "y": 4, "special": "color_burst"}, {"x": 2, "y": 4, "special": "line_h", "kind": 3},
            {"x": 5, "y": 4, "special": "falcon", "kind": 1}, {"x": 6, "y": 4, "special": "falcon", "kind": 2},
            {"x": 1, "y": 6, "special": "bomb", "kind": 2}, {"x": 2, "y": 6, "special": "line_v", "kind": 4},
            {"x": 5, "y": 6, "special": "color_burst"}, {"x": 6, "y": 6, "special": "falcon", "kind": 3},
        ],
    }
    blockers = {
        "format_version": 2, "id": "demo.m2.blockers", "seed": 777, "refill": "random",
        "board": {"cols": 8, "rows": 9, "grid": [
            "????????",
            "?a????b?",
            "????????",
            "??c??a??",
            "????????",
            "?b????a?",
            "????????",
            "???..???",
            "????????"]},
        "tile_pool": [1, 2, 3, 4, 5], "moves": 30,
        "goals": [{"type": "clear_blocker", "blocker": "crate"},
                  {"type": "clear_blocker", "blocker": "floor"},
                  {"type": "clear_blocker", "blocker": "lock"}],
        "stars": {"two": 5000, "three": 8000},
        "blockers": {
            "floor": ["........",
                      "........",
                      "..11....",
                      "..2222..",
                      "..1331..",
                      "........",
                      "1......1",
                      "11....11",
                      "........"],
            "locks": [{"x": 0, "y": 0}, {"x": 7, "y": 8}, {"x": 3, "y": 2}, {"x": 4, "y": 6}],
        },
        "pieces": [
            {"x": 2, "y": 6, "special": "falcon", "kind": 2}, {"x": 5, "y": 2, "special": "bomb", "kind": 3},
            {"x": 1, "y": 8, "special": "line_h", "kind": 1}, {"x": 6, "y": 0, "special": "color_burst"},
            {"x": 3, "y": 8, "special": "line_v", "kind": 4},
        ],
    }
    falcon = {
        "format_version": 2, "id": "demo.m2.falcon", "seed": 9001, "refill": "random",
        "board": {"cols": 7, "rows": 8, "grid": _grid(7, 8, holes={(0, 0), (6, 0)})},
        "tile_pool": [1, 2, 3, 4, 5], "moves": 25,
        "goals": [{"type": "collect_tile", "kind": 2, "count": 30},
                  {"type": "collect_tile", "kind": 4, "count": 30}],
        "stars": {"two": 6000, "three": 9000},
        "pieces": [
            {"x": 1, "y": 2, "special": "falcon", "kind": 1}, {"x": 2, "y": 2, "special": "falcon", "kind": 3},
            {"x": 4, "y": 5, "special": "falcon", "kind": 5}, {"x": 5, "y": 5, "special": "line_v", "kind": 1},
            {"x": 3, "y": 7, "special": "falcon", "kind": 2}, {"x": 4, "y": 7, "special": "bomb", "kind": 4},
        ],
    }
    obstacles = {
        "format_version": 3, "id": "demo.m2.obstacles", "seed": 5150, "refill": "random",
        "board": {"cols": 8, "rows": 9, "grid": [
            "?i????k?",
            "????????",
            "??b??b??",
            "????????",
            "????????",
            "?..?????",
            "????????",
            "????????",
            "????????"]},
        "tile_pool": [1, 2, 3, 4, 5], "moves": 30,
        "goals": [{"type": "drop_ingredient"},
                  {"type": "clear_blocker", "blocker": "vine"},
                  {"type": "clear_blocker", "blocker": "crate"}],
        "stars": {"two": 6000, "three": 9000},
        "blockers": {
            "vines": [{"x": 3, "y": 6}, {"x": 4, "y": 6}, {"x": 6, "y": 4}, {"x": 0, "y": 8}],
            "vine_cap": 10,
            "locks": [{"x": 5, "y": 7}, {"x": 2, "y": 3}],
        },
        "spawn": {"ingredients": {"schedule": [{"after_move": 2, "x": 4, "item": 2},
                                               {"after_move": 5, "x": 6, "item": 1}],
                                  "max_on_board": 3}},
        "pieces": [{"x": 3, "y": 3, "special": "bomb", "kind": 2},
                   {"x": 6, "y": 6, "special": "falcon", "kind": 4}],
    }
    vine_limit = {
        "format_version": 3, "id": "demo.m2.vine_limit", "seed": 6061, "refill": "random",
        "board": {"cols": 7, "rows": 8, "grid": _grid(7, 8)},
        "tile_pool": [1, 2, 3, 4, 5], "moves": 20,
        "goals": [{"type": "vine_limit", "max": 2}, {"type": "collect_tile", "kind": 3, "count": 18}],
        "stars": {"two": 3000, "three": 4000},
        "blockers": {"vines": [{"x": 1, "y": 3}, {"x": 5, "y": 3}, {"x": 3, "y": 5}, {"x": 3, "y": 1}],
                     "vine_cap": 9},
    }
    return [combos, blockers, falcon, obstacles, vine_limit]


# one board per combo the policy rarely reaches: the pair sits at (2,3)-(3,3), the first command
# swaps it, then the normal policy plays on
PAIRS = [("bomb", 1, "bomb", 2), ("color_burst", 0, "line_v", 3), ("color_burst", 0, "bomb", 4),
         ("color_burst", 0, "color_burst", 0), ("falcon", 2, "color_burst", 0), ("line_h", 1, "falcon", 4)]


def pair_levels():
    out = []
    for i, (sa, ka, sb, kb) in enumerate(PAIRS):
        pa = {"x": 2, "y": 3, "special": sa}
        pb = {"x": 3, "y": 3, "special": sb}
        if ka:
            pa["kind"] = ka
        if kb:
            pb["kind"] = kb
        out.append({
            "format_version": 2, "id": "demo.m2.pair%d" % (i + 1), "seed": 300 + i, "refill": "random",
            "board": {"cols": 6, "rows": 7, "grid": _grid(6, 7)},
            "tile_pool": [1, 2, 3, 4], "moves": 12,
            "goals": [{"type": "collect_tile", "kind": 1 + i % 4, "count": 40}],
            "stars": {"two": 4000, "three": 6000},
            "pieces": [pa, pb],
        })
    return out


def _whip_cell(g, i):
    cells = g.cells()
    pref = [c for c in cells if g.piece(c) and (g.piece(c).special or g.piece(c).is_crate
                                                 or g.piece(c).locked or g.piece(c).vine)]
    pool = pref or cells
    return pool[(i * 5 + 1) % len(pool)]


def play_m2(level, extra, opening=(), **game_kw):
    """game_kw: the M3 plan (seed = run seed, assist, bias_extra, bonus_moves), see gen_m3."""
    g = sim.Game(level, specials=True, **game_kw)
    start = g._drain()
    turns = []
    for a, b in opening:
        turns.append({"cmd": "swap", "from": list(a), "to": list(b), "events": g.swap(a, b)})
    for i in range(MOVES - len(opening)):
        if g.status == "lost" and not g.extra_moves_used:
            turns.append({"cmd": "continue", "events": g.ad_extra_moves()})
            continue
        if g.status != "playing":
            break
        if i % 6 == 4:
            c = _whip_cell(g, i)
            turns.append({"cmd": "whip", "cell": list(c), "events": g.whip(c)})
            continue
        if i % 11 == 7:
            turns.append({"cmd": "wind", "events": g.wind()})
            continue
        legal = g.legal_swaps()
        combos = [m for m in legal
                  if (g.piece(m[0]).special and g.piece(m[1]).special)
                  or "color_burst" in (g.piece(m[0]).special, g.piece(m[1]).special)]
        pool = combos if combos and i % 2 == 0 else legal
        a, b = pool[(g.turn * 7 + 3) % len(pool)]
        turns.append({"cmd": "swap", "from": list(a), "to": list(b), "events": g.swap(a, b)})
    # rejected commands after the end: no state change
    turns.append({"cmd": "swap", "from": [0, 1], "to": [1, 1], "events": g.swap((0, 1), (1, 1))})
    turns.append({"cmd": "whip", "cell": [1, 1], "events": g.whip((1, 1))})
    turns.append({"cmd": "wind", "events": g.wind()})
    return finish(g, start, turns, extra)


def gen_m1():
    data = {"generator": "client/tests/tools/gen_golden.py m1", "rules_version": sim.K["rules_version"],
            "moves_per_level": MOVES, "replays": [play_m1(f) for f in level_files() if is_m1(f)]}
    write(OUT_M1, data)


def gen_m2():
    replays = [play_m2(sim.load_level(f), {"level": rel(f)}) for f in level_files()]
    replays += [play_m2(lv, {"level_dict": lv}) for lv in demo_levels()]
    replays += [play_m2(lv, {"level_dict": lv}, opening=[((2, 3), (3, 3))]) for lv in pair_levels()]
    data = {"generator": "client/tests/tools/gen_golden.py m2", "rules_version": sim.K["rules_version"],
            "features": {"specials": True, "boosters": True, "blockers": True},
            "moves_per_level": MOVES, "replays": replays}
    write(OUT_M2, data)


# ------------------------------------------------------------------ M3
def _collect_level(lid, seed, pool, goals, moves, extra=0, refill="random", weights=None, cols=7, rows=8):
    lv = {"format_version": 2, "id": lid, "band": "medium", "seed": seed, "refill": refill,
          "board": {"cols": cols, "rows": rows, "grid": _grid(cols, rows)},
          "tile_pool": pool, "moves": moves, "goals": goals,
          "stars": {"two": 3000, "three": 5000}}
    spawn = {}
    if extra:
        spawn["goal_bias"] = {"extra": extra}
    if weights:
        spawn["weights"] = weights
    if spawn:
        lv["spawn"] = spawn
    return lv


def m3_demo_scenarios():
    """(level dict, plan) pairs. plan keys = Game kwargs under the client's names."""
    bias = _collect_level("demo.m3.bias", 4242, [1, 2, 3, 4, 5],
                          [{"type": "collect_tile", "kind": 2, "count": 40},
                           {"type": "collect_tile", "kind": 4, "count": 30}], 25, extra=1)
    safe = _collect_level("demo.m3.safe", 5353, [1, 2, 3, 4, 5],
                          [{"type": "collect_tile", "kind": 3, "count": 35},
                           {"type": "score", "target": 4000}], 22, extra=2, refill="safe",
                          weights=[3, 1, 2, 1, 1])
    clamp = _collect_level("demo.m3.clamp", 6464, [1, 2, 3, 4],
                           [{"type": "collect_tile", "kind": 1, "count": 90}], 18, extra=1,
                           weights=[19, 2, 1, 1], cols=6, rows=7)
    win = _collect_level("demo.m3.win", 7575, [1, 2, 3, 4],
                         [{"type": "collect_tile", "kind": 1, "count": 14}], 20, cols=6, rows=7)
    tight = _collect_level("demo.m3.tight", 8686, [1, 2, 3, 4, 5],
                           [{"type": "collect_tile", "kind": 5, "count": 24}], 14, cols=6, rows=7)
    return [
        (bias, {"run_seed": 4242, "assist": 0}),                     # author bias only
        (bias, {"run_seed": 777, "assist": 3}),                      # e = min(3, 1 + 2), +3 moves
        (safe, {"run_seed": 5353, "assist": 2}),                     # safe refill + weights, e = 3
        (clamp, {"run_seed": 6464, "assist": 3}),                    # w' clamped at weights.max
        (bias, {"run_seed": 9090, "assist": 3, "bias_extra": 1, "assist_moves": 2}),   # logged overrides
        (win, {"run_seed": 7575, "assist": 3}),                      # a win with assist moves (R-072)
        (tight, {"run_seed": 8686, "assist": 3}),                    # assist moves, harder goal
        (tight, {"run_seed": 8686, "assist": 2}),                    # A2: bias, no moves
    ]


# real level files: (file, fail streak); the plan comes from sim.plan_attempt (assist switch on)
M3_LEVEL_STREAKS = [
    ("kakheti/gurjaani/round_01.json", 1),        # A0 retry: neutral pool seed
    ("kakheti/sighnaghi/round_02.json", 2),       # A1: friendly pool seed
    ("kakheti/sagarejo/round_07.json", 3),        # A2: bias 1 on the collect goal
    ("kakheti/sagarejo/round_07.json", 5),        # A3: bias 2 (cut per refill) + 2 moves
    ("kakheti/telavi/round_01.json", 6),          # A3 on a score level: + 2 moves, R-072
    ("kartli/kaspi/round_07.json", 5),            # A3 on 12 moves: + 2
    ("mtskheta_mtianeti/dusheti/round_04.json", 4),   # A2 without a collect goal: nothing to bias
    ("kakheti/sagarejo/round_01.json", 5),        # assist off on the tutorial: file seed, A0
]


def _plan_fields(g):
    return {"assist": g.assist, "run_seed": g.seed, "bias_extra": g.bias_extra,
            "assist_moves": g.bonus_moves, "moves": g.level["moves"] + g.bonus_moves}


def gen_m3():
    replays = []
    for name, streak in M3_LEVEL_STREAKS:
        path = os.path.join(ROOT, "client", "data", "levels", name)
        lv = sim.load_level(path)
        a, seed = sim.plan_attempt(lv, streak, True)
        rp = play_m2(lv, {"level": rel(path), "streak": streak}, seed=seed, assist=a)
        g = sim.Game(lv, seed=seed, assist=a, record=False)
        rp["plan"] = _plan_fields(g)
        replays.append(rp)
    for lv, plan in m3_demo_scenarios():
        kw = {"seed": plan["run_seed"], "assist": plan["assist"]}
        if "bias_extra" in plan:
            kw["bias_extra"] = plan["bias_extra"]
        if "assist_moves" in plan:
            kw["bonus_moves"] = plan["assist_moves"]
        rp = play_m2(lv, {"level_dict": lv, "plan": plan}, **kw)
        replays.append(rp)
    data = {"generator": "client/tests/tools/gen_golden.py m3", "rules_version": sim.K["rules_version"],
            "features": {"specials": True, "boosters": True, "blockers": True},
            "moves_per_level": MOVES, "replays": replays}
    write(OUT_M3, data)


def write(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        json.dump(data, f, sort_keys=True, separators=(",", ":"))
    print("wrote %d replays to %s" % (len(data["replays"]), path))


def main():
    which = sys.argv[1] if len(sys.argv) > 1 else "all"
    if which not in ("m1", "m2", "m3", "all"):
        sys.exit("usage: gen_golden.py [m1|m2|m3|all]")
    if which in ("m1", "all"):
        gen_m1()
    if which in ("m2", "all"):
        gen_m2()
    if which in ("m3", "all"):
        gen_m3()


if __name__ == "__main__":
    main()
