#!/usr/bin/env python3
"""Generate cross-language golden replays from the Python reference (docs/design/tools/sim.py).

For every level file in client/data/levels, play N moves with M1 rules (specials off),
choosing move index (turn * 7 + 3) % len(legal_swaps) each turn, and record the commands,
the full event lists and the final board. A lost run uses the R-127 continue once. The GUT test test_golden_replays.gd replays the same
commands in GDScript and requires identical events.

Run from the repo root:  python3 client/tests/tools/gen_golden.py
Re-run whenever rules.json, a level file or the rules change, and review the diff.
"""
import glob
import json
import os
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "docs", "design", "tools"))
import sim  # noqa: E402

MOVES = 99  # play to the end of the level (won or lost)
OUT = os.path.join(ROOT, "client", "tests", "fixtures", "golden_replays.json")


def play(path):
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
    return {
        "level": os.path.relpath(path, os.path.join(ROOT, "client")).replace(os.sep, "/"),
        "level_started": start,
        "turns": turns,
        "final_board": g.ascii(),
        "final_score": g.score,
        "final_status": g.status,
        "fill_state": g.fill_rng.s,
        "misc_state": g.misc_rng.s,
    }


def main():
    files = sorted(glob.glob(os.path.join(ROOT, "client", "data", "levels", "*", "*", "round_*.json")))
    data = {"generator": "client/tests/tools/gen_golden.py", "rules_version": sim.K["rules_version"],
            "moves_per_level": MOVES, "replays": [play(f) for f in files]}
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w") as f:
        json.dump(data, f, sort_keys=True, separators=(",", ":"))
    print("wrote %d replays to %s" % (len(data["replays"]), OUT))


if __name__ == "__main__":
    main()
