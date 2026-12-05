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

DDA assist tooling (m2-specs.md section 3; sample sizes are arguments, defaults are stated in --help):
    bot.py sweep-seeds [files] --out pools.json   casual pass rate per candidate run seed, two stages
                                                  (select on stage 1, re-measure on fresh trials = no
                                                  selection bias), builds the `assist.seeds` pool (R-325)
    bot.py assist-check [files] [--pools pools.json]   casual pass rate at A0..A3 (R-326) for the seeds each
                                                  assist level really selects (select_run_seed)
    bot.py rebuild-pools in.json out.json         rebuild the pools from stored stage-2 rates (no new trials)
    bot.py refine-pools in.json out.json          stage 3: re-measure the finalists (+4 moderate candidates) on fresh trials
    bot.py write-pools pools.json                 write the `assist` blocks into the level files (LAST step)
"""
import argparse
import glob
import json
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sim  # noqa: E402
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


def play(level, seed, policy, rnd, specials=None, assist=0):
    g = Game(level, seed=seed, record=False, specials=specials, assist=assist)
    while g.status == "playing":
        mv = choose(g, policy, rnd)
        if mv is None:
            break
        g.swap(*mv)
    return g


def run(level, policy, trials, sweep, base_seed=0, specials=None, scores=None, assist=0, seeds=None):
    """seeds: optional list of run seeds cycled over the trials (overrides sweep)."""
    rnd = random.Random(1234 + base_seed)
    wins, moves_left, stars = 0, 0, 0
    for i in range(trials):
        seed = seeds[i % len(seeds)] if seeds else level["seed"] + (i if sweep else 0)
        g = play(level, seed, policy, rnd, specials, assist)
        if g.status == "won":
            wins += 1
            moves_left += g.moves_left
            stars += g.stars
            if scores is not None:
                scores.append(g.score)
    return wins / float(trials), (moves_left / float(wins) if wins else 0.0), (stars / float(wins) if wins else 0.0)


# ------------------------------------------------------------------ DDA assist tooling (M3)
DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "client", "data")
STRIDE = 7919          # candidate seeds = file seed + STRIDE * k (a prime stride: unrelated boards)


def level_files(args):
    return args or sorted(glob.glob(os.path.join(DATA, "levels", "*", "*", "round_*.json")))


def _wins(job):
    """(level_path, seed, trials, rnd_seed, assist) -> casual wins. Top-level so a Pool can pickle it."""
    path, seed, trials, rseed, assist = job
    if isinstance(path, dict):
        lv = path                                  # a level dict (e.g. with a pool not yet in the file)
    else:
        with open(path) as f:
            lv = json.load(f)
    rnd = random.Random(rseed)
    return sum(play(lv, seed, "casual", rnd, True, assist).status == "won" for _ in range(trials))


def _pool():
    import multiprocessing
    return multiprocessing.Pool(max(1, min(8, (os.cpu_count() or 2) - 2)))


def measure(pool, path, seeds, trials, rseed0, assist=0):
    """Casual pass rate of each run seed (fresh bot randomness per seed)."""
    jobs = [(path, s, trials, rseed0 * 100003 + s, assist) for s in seeds]
    return [w / float(trials) for w in pool.map(_wins, jobs)]


def build_pool(file_seed, stage2, n_neutral=5, n_friendly=3, margin=7, max_spread=0.06, max_lift=11):
    """Pick the assist.seeds pool from stage-2 rates {seed: rate} (R-325, R-326).
    Neutral: the n_neutral seeds with the tightest rate window (spread <= max_spread; fewer seeds if no such
    window exists), in ASCENDING rate order (the streak-1 retry takes eligible[0] = the lowest, so A1.. are never
    lower than A0 on a pool without friendly seeds: A1 = neutral[1], A2 = neutral[2], [3]);
    friendly: up to n_friendly seeds between window middle + margin and + max_lift points (R-326: A3 adds extra
    moves and bias on top of the seed, so a friendly seed must not already use up the 25-point cap), ordered [highest, lowest, middle]
    so the single seed of A1 (streak 2 -> index 1) is the lowest friendly one and A2/A3 average at least as
    high (monotone R-326). Rates are rounded to 2 decimals BEFORE classification (that is what the file
    holds); the pool is then re-classified with sim._pool_class and any seed that is neither neutral nor
    friendly under the FINAL median is dropped, so the file always classifies as intended."""
    items = sorted(((round(r, 2), s) for s, r in stage2.items() if s != file_seed))
    neutral = []
    for n in range(n_neutral, 0, -1):
        best = None
        for i in range(len(items) - n + 1):
            win = items[i:i + n]
            spread = win[-1][0] - win[0][0]
            if spread <= max_spread + 1e-9 and (best is None or spread < best[0]):
                best = (spread, win)
        if best:
            neutral = best[1]
            break
    if not neutral:
        return []
    mid = neutral[len(neutral) // 2][0]
    friendly = sorted([it for it in items if it not in neutral and mid + margin / 100.0 - 1e-9 <= it[0]
                       <= mid + max_lift / 100.0 + 1e-9], reverse=True)[:n_friendly]
    neutral = sorted(neutral)                     # ascending: [0] (the streak-1 retry) is the easiest to beat; A1.. never lower
    # the median moves when friendly seeds are added: take the largest friendly set (and then the largest
    # neutral set) for which every seed still classifies as intended under the final median
    while neutral:
        for f in range(len(friendly), -1, -1):
            fr = friendly[:f]
            if len(fr) == 3:
                fr = [fr[0], fr[2], fr[1]]            # [highest, lowest, middle]: A1 = the lowest friendly seed
            seeds = [{"seed": s, "rate": r} for r, s in neutral + fr]
            keep_n = set(sim._pool_class(seeds, False))
            keep_f = set(sim._pool_class(seeds, True))
            if all(x["seed"] in keep_n for x in seeds[:len(neutral)]) and \
                    all(x["seed"] in keep_f for x in seeds[len(neutral):]):
                return seeds
        neutral = neutral[:-1]                         # drop the highest neutral seed
    return []


def cmd_sweep(argv):
    ap = argparse.ArgumentParser(prog="bot.py sweep-seeds")
    ap.add_argument("levels", nargs="*")
    ap.add_argument("--candidates", type=int, default=30)
    ap.add_argument("--trials1", type=int, default=40, help="stage 1 trials per candidate seed (selection)")
    ap.add_argument("--trials2", type=int, default=150, help="stage 2 trials per kept seed (the recorded rate)")
    ap.add_argument("--out", default="")
    a = ap.parse_args(argv)
    out = {}
    with _pool() as pool:
        for path in level_files(a.levels):
            with open(path) as f:
                lv = json.load(f)
            if lv["band"] == "tutorial":
                out[lv["id"]] = {"path": path, "enabled": False, "seeds": []}
                print("%-34s tutorial: assist.enabled=false" % lv["id"])
                continue
            base = lv["seed"]
            cands = [base + STRIDE * k for k in range(1, a.candidates + 1)]
            r1 = dict(zip(cands, measure(pool, path, cands, a.trials1, 1)))
            order = sorted(cands, key=lambda s: r1[s])
            med = order[len(order) // 2]
            near = sorted(cands, key=lambda s: abs(r1[s] - r1[med]))[:10]
            top = order[-6:]
            keep = list(dict.fromkeys(near + top))
            r2 = dict(zip(keep, measure(pool, path, keep, a.trials2, 2)))
            rb = measure(pool, path, [base], a.trials2, 3)[0]
            seeds = build_pool(base, r2)
            out[lv["id"]] = {"path": path, "enabled": True, "seeds": seeds, "file_seed_rate": rb,
                             "raw_stage1": {str(k): v for k, v in r1.items()},
                             "raw_stage2": {str(k): v for k, v in r2.items()},
                             "stage1_median": r1[med], "stage1_min": r1[order[0]], "stage1_max": r1[order[-1]]}
            print("%-34s file %.2f | stage1 min/med/max %.2f/%.2f/%.2f | pool %s" % (
                lv["id"], rb, r1[order[0]], r1[med], r1[order[-1]],
                " ".join("%d:%.2f" % (x["seed"], x["rate"]) for x in seeds)))
            sys.stdout.flush()
    if a.out:
        with open(a.out, "w") as f:
            json.dump(out, f, indent=1)
        print("wrote", a.out)


def _streaks_of(a):
    """The fail streaks that fall in assist level a (R-321), a few of each so pools cycle."""
    th = sim.K["assist"]["thresholds"]
    hi = (th[a + 1] - 1) if a + 1 < len(th) else th[a] + 2
    return list(range(th[a], hi + 1))


def cmd_check(argv):
    ap = argparse.ArgumentParser(prog="bot.py assist-check")
    ap.add_argument("levels", nargs="*")
    ap.add_argument("--pools", default="", help="pools.json from sweep-seeds (default: the assist blocks in the files)")
    ap.add_argument("--trials", type=int, default=200, help="trials per (assist level, streak seed)")
    ap.add_argument("--z", type=float, default=2.5,
                    help="the monotone test fails only when a drop is larger than z standard errors of the "
                         "difference (D-318): rates are sampled, a strict >= would flag noise")
    a = ap.parse_args(argv)
    pools = json.load(open(a.pools)) if a.pools else {}
    cap = sim.K["assist"]["max_total_lift_pts"]
    bad = 0
    print("A0 = the retry at streak 1 (the assist ladder); `file` = the first attempt on the file seed (reported, not part of R-326)")
    print("%-34s %-6s  %-6s %-6s %-6s %-6s %-6s   %-7s %-6s %s" % ("level", "band", "file", "A0", "A1", "A2", "A3", "A3-A0", "maxdrop", "R-326"))
    with _pool() as pool:
        for path in level_files(a.levels):
            with open(path) as f:
                lv = json.load(f)
            if lv["id"] in pools:
                lv["assist"] = {"enabled": pools[lv["id"]]["enabled"], "seeds": pools[lv["id"]]["seeds"]}
            if not sim.assist_enabled(lv):
                print("%-34s %-6s  assist disabled (tutorial): A0 forever" % (lv["id"], lv["band"][:6]))
                continue
            rates, ns = [], []
            file_rate = None
            for lvl in range(4):
                streaks = _streaks_of(lvl)
                if lvl == 0:
                    streaks = [st for st in streaks if st >= 1]       # the retry (streak 1); see file_rate below
                seeds = [sim.select_run_seed(lv, st, True) for st in streaks]
                jobs = [(lv, s, a.trials, 5000 + lvl * 17 + s, lvl) for s in seeds]
                w = pool.map(_wins, jobs)
                rates.append(sum(w) / float(a.trials * len(seeds)))
                ns.append(a.trials * len(seeds))
            file_rate = sum(pool.map(_wins, [(lv, lv["seed"], a.trials, 4999 + lv["seed"], 0)])) / float(a.trials)
            def se(i):
                return (max(rates[i] * (1 - rates[i]), 0.0025) / ns[i]) ** 0.5
            zs = [(rates[i] - rates[i + 1]) / ((se(i) ** 2 + se(i + 1) ** 2) ** 0.5) for i in range(3)]
            mono = all(z <= a.z for z in zs)
            lift = (rates[3] - rates[0]) * 100
            lift_se = 100 * (se(0) ** 2 + se(3) ** 2) ** 0.5
            over = lift > cap and (lift - cap) / lift_se > a.z          # the cap is tested like the drops (D-318)
            ok = mono and not over
            bad += not ok
            drop = max(0.0, max(rates[i] - rates[i + 1] for i in range(3))) * 100
            print("%-34s %-6s  %.3f  %.3f  %.3f  %.3f  %.3f   %+6.1f+-%.1f  %-5.1f  %s" % (
                lv["id"], lv["band"][:6], file_rate, rates[0], rates[1], rates[2], rates[3], lift, lift_se, drop,
                "ok" if ok else "BREAKS (%s)" % ("not monotone" if not mono else "A3 > A0 + %d" % cap)))
            sys.stdout.flush()
    print("%d level(s) break R-326" % bad)


def cmd_write(argv):
    """Write `assist` blocks into the level files (one go; preserves each file's formatting style: indent 2)."""
    pools = json.load(open(argv[0]))
    for lid, p in sorted(pools.items()):
        with open(p["path"]) as f:
            lv = json.load(f)
        lv["assist"] = {"enabled": p["enabled"]}
        if p["enabled"] and p["seeds"]:
            lv["assist"]["seeds"] = p["seeds"]
        with open(p["path"], "w") as f:
            json.dump(lv, f, indent=2, ensure_ascii=False)
            f.write("\n")
        print("wrote assist into", lid)


def cmd_refine(argv):
    """refine-pools in.json out.json [--trials 300]: stage 3. Re-measure the pool seeds plus 4 extra candidates
    whose stage-1 rate was about +10 points above the level's median (so a moderate friendly seed exists on
    levels where the stage-2 'best 6' are extremes) on FRESH trials, and rebuild every pool from those rates."""
    ap = argparse.ArgumentParser(prog="bot.py refine-pools")
    ap.add_argument("src")
    ap.add_argument("dst")
    ap.add_argument("--trials", type=int, default=300)
    a = ap.parse_args(argv)
    data = json.load(open(a.src))
    with _pool() as pool:
        for lid, p in sorted(data.items()):
            if not p.get("enabled"):
                continue
            with open(p["path"]) as f:
                base = json.load(f)["seed"]
            r1 = {int(k): v for k, v in p["raw_stage1"].items()}
            r2 = {int(k): v for k, v in p["raw_stage2"].items()}
            med = sorted(r1.values())[len(r1) // 2]
            extra = [s for s in sorted(r1, key=lambda s: abs(r1[s] - (med + 0.10))) if s not in r2][:4]
            cands = list(dict.fromkeys([x["seed"] for x in p["seeds"]] + [s for s in r2 if s != base] + extra))
            cands = cands[:18]
            r3 = dict(zip(cands, measure(pool, p["path"], cands, a.trials, 3 + 7)))
            p["raw_stage3"] = {str(k): v for k, v in r3.items()}
            p["seeds"] = build_pool(base, r3)
            print("%-34s %s" % (lid, " ".join("%d:%.2f" % (x["seed"], x["rate"]) for x in p["seeds"])))
            sys.stdout.flush()
    json.dump(data, open(a.dst, "w"), indent=1)
    print("wrote", a.dst)


def cmd_rebuild(argv):
    """rebuild-pools in.json out.json: rebuild every pool from the stored stage-2 rates (no new trials)."""
    data = json.load(open(argv[0]))
    for lid, p in data.items():
        if p.get("enabled") and "raw_stage2" in p:
            p["seeds"] = build_pool(int(p["path"] and json.load(open(p["path"]))["seed"]),
                                    {int(k): v for k, v in p["raw_stage2"].items()})
    json.dump(data, open(argv[1], "w"), indent=1)
    print("wrote", argv[1])


def main():
    if len(sys.argv) > 1 and sys.argv[1] in ("sweep-seeds", "assist-check", "write-pools", "rebuild-pools", "refine-pools"):
        {"sweep-seeds": cmd_sweep, "assist-check": cmd_check, "write-pools": cmd_write,
         "rebuild-pools": cmd_rebuild, "refine-pools": cmd_refine}[sys.argv[1]](sys.argv[2:])
        return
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
