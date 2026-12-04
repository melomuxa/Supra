#!/usr/bin/env python3
"""Bot playthroughs of level files: pass-rate estimates for difficulty tuning.

    python3 docs/design/tools/bot.py [level files...] [--trials 150] [--specials off|on|both]
    (default files: client/data/levels/*/*/round_*.json and client/data/levels_m2/*/*/round_*.json)

Four policies:
  casual  - 75% "myopic": the swap with the biggest step-1 match (no foresight of cascades), 25% random.
            The nearest proxy for a human who sees the board but cannot predict refills.
  random  - uniformly random legal swap (floor: a very weak player)
  mixed   - 70% greedy / 30% random (rough proxy for a casual human; calibrate in P1 playtests)
  greedy  - best 1-ply swap by goal progress, then score, INCLUDING the whole cascade (it sees the refill: optimistic)
Pass rate is measured over (a) the shipped seed (bot randomness only) and
(b) a sweep of seeds around it (board variance). No boosters, no continues.
"""
import argparse
import glob
import json
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sim import Game  # noqa: E402


def value(g):
    return (g.status == "won") * 10 + g.progress_fraction() * 1000 + g.score * 0.001


def step1_size(g, a, b):
    g._exchange(a, b)
    n = len({c for gr in g.find_groups((a, b)) for c in gr["cells"]})
    g._exchange(a, b)
    return n


AIMED = ("drop_ingredient", "vine_limit", "clear_blocker", "collect_tile")


def relevance(g, cells):
    """How much a step-1 clear helps the open goals (a human aims at the obstacle, not only at size):
    drop -> cleared cells below an ingredient in its column; crate/vine -> distinct blockers touching a
    cleared cell; collect_tile -> cleared tiles of that kind. Used by the casual bot only on goal levels."""
    cs = set(cells)
    r = 0
    for gl in g.goals:
        if gl["done"]:
            continue
        t = gl["type"]
        if t == "drop_ingredient":
            for (x, y) in g.ingredients():
                r += sum(1 for (cx, cy) in cs if cx == x and cy > y) + (2 if (x, y + 1) in cs else 0)
        elif t in ("vine_limit",) or (t == "clear_blocker" and gl["blocker"] in ("crate", "vine")):
            want = "crate" if t == "clear_blocker" and gl["blocker"] == "crate" else "vine"
            hit = set()
            for (x, y) in cs:
                for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if g.in_bounds(*n) and g.piece(n) is not None and (
                            g.piece(n).is_crate if want == "crate" else g.piece(n).vine):
                        hit.add(n)
            r += 3 * len(hit)
        elif t == "collect_tile":
            r += sum(1 for c in cs if g.mk(*c) == gl["kind"])
    return r


def step1_cells(g, a, b):
    g._exchange(a, b)
    cells = {c for gr in g.find_groups((a, b)) for c in gr["cells"]}
    g._exchange(a, b)
    return cells


def choose(g, policy, rnd):
    moves = g.legal_swaps()
    if not moves:
        return None
    if policy == "casual":
        if rnd.random() < 0.25:
            return rnd.choice(moves)
        if any(gl["type"] in AIMED[:3] or (gl["type"] == "collect_tile") for gl in g.goals):
            scored = []
            for a, b in moves:
                cells = step1_cells(g, a, b)
                scored.append(((relevance(g, cells), len(cells)), (a, b)))
            top = max(k for k, _ in scored)
            return rnd.choice([m for k, m in scored if k == top])
        sized = [(step1_size(g, a, b), (a, b)) for a, b in moves]
        top = max(n for n, _ in sized)
        return rnd.choice([m for n, m in sized if n == top])
    if policy == "random" or (policy == "mixed" and rnd.random() < 0.3):
        return rnd.choice(moves)
    best, best_v = [], -1.0
    for a, b in moves:
        c = g.clone()
        c.swap(a, b)
        v = value(c)
        if v > best_v + 1e-9:
            best, best_v = [(a, b)], v
        elif abs(v - best_v) <= 1e-9:
            best.append((a, b))
    return rnd.choice(best)


def play(level, seed, policy, rnd, specials=None):
    g = Game(level, seed=seed, record=False, specials=specials)
    while g.status == "playing":
        mv = choose(g, policy, rnd)
        if mv is None:
            break
        g.swap(*mv)
    return g


def run(level, policy, trials, sweep, base_seed=0, specials=None, scores=None):
    rnd = random.Random(1234 + base_seed)
    wins, moves_left, stars = 0, 0, 0
    for i in range(trials):
        seed = level["seed"] + (i if sweep else 0)
        g = play(level, seed, policy, rnd, specials)
        if g.status == "won":
            wins += 1
            moves_left += g.moves_left
            stars += g.stars
            if scores is not None:
                scores.append(g.score)
    return wins / float(trials), (moves_left / float(wins) if wins else 0.0), (stars / float(wins) if wins else 0.0)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("levels", nargs="*")
    ap.add_argument("--trials", type=int, default=100)
    ap.add_argument("--policies", default="random,casual,mixed,greedy")
    ap.add_argument("--specials", default="off", choices=["off", "on", "both"],
                    help="rules.json features.specials: M1 = off; on = M2 rules (levels get easier)")
    a = ap.parse_args()
    data = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "client", "data")
    files = a.levels or (sorted(glob.glob(os.path.join(data, "levels", "*", "*", "round_*.json")))
                         + sorted(glob.glob(os.path.join(data, "levels_m2", "*", "*", "round_*.json"))))
    modes = {"off": [False], "on": [True], "both": [False, True]}[a.specials]
    print("%-22s %-5s %-7s %-12s %-12s %s" % ("level", "spec", "policy", "pass@seed", "pass@sweep", "avg moves left / stars / win-score p50,p85 (sweep)"))
    for path in files:
        with open(path) as f:
            lv = json.load(f)
        tgt = lv.get("design", {}).get("target_pass_rate")
        for sp in modes:
            for pol in a.policies.split(","):
                p1, _, _ = run(lv, pol, a.trials, sweep=False, specials=sp)
                sc = []
                p2, ml, st = run(lv, pol, a.trials, sweep=True, specials=sp, scores=sc)
                sc.sort()
                pct = (sc[len(sc) // 2], sc[int(len(sc) * 0.85)]) if sc else (0, 0)
                print("%-22s %-5s %-7s %-12.2f %-12.2f %.1f / %.2f / %d,%d   (target %s)" % (
                    lv["id"], "on" if sp else "off", pol, p1, p2, ml, st, pct[0], pct[1], tgt))


if __name__ == "__main__":
    main()
