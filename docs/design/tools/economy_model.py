#!/usr/bin/env python3
"""Flow model for the no-currency economy (economy.csv, client/data/regions.json, level files).

    python3 docs/design/tools/economy_model.py

M3 version (2026-12-05, owner Q35: lives count from round 1, no free fails). For three pass-rate
scenarios it prints, per city and per hour of play: expected fails, Golden Khinkali lost, time
until the player is out of Khinkali, the share of wall-clock time spent waiting, and the chance
that a brand-new player runs out of Khinkali inside Sagarejo rounds 1-3.

Pass rates per band come from the bot columns stored in the level files (`design.bot_pass_rate`,
first-attempt, no boosters, no +5-moves ad, assist 0); a band without a measured level uses the
midpoint of the level-format.md band range (marked `~`). Casual and mixed are the two proxies for
a human (level-format.md "Bots"): casual is the pessimistic one, mixed the optimistic one; the
`human target` column is the band target the levels are tuned to. Assumptions are constants below.
"""
import csv
import glob
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(HERE, "..", "..", "..", "client", "data")
MIN_PER_ATTEMPT = 2.0          # minutes of play per attempt (about 20 moves at ~4 s plus animation); assumption
AD_RESCUE = 0.40               # share of first losses a +5-moves ad turns into a win (near misses); assumption
# band ranges from level-format.md (mid-points) used when no level of a band has been measured
FALLBACK = {"casual": {"hard": 0.47, "finale": 0.36, "medium": 0.70, "easy": 0.88, "breather": 0.90},
            "mixed": {"hard": 0.775, "finale": 0.625, "medium": 0.95, "easy": 1.0, "breather": 1.0}}
HUMAN = {"breather": 0.92, "easy": 0.88, "medium": 0.70, "hard": 0.45, "finale": 0.40}


def measured():
    """{policy: {band: mean pass rate}} and {level id: {policy: rate}} from the level files."""
    by_band, by_level = {}, {}
    for f in sorted(glob.glob(os.path.join(DATA, "levels", "*", "*", "round_*.json"))):
        lv = json.load(open(f))
        br = lv.get("design", {}).get("bot_pass_rate")
        if not br:
            continue
        by_level[lv["id"]] = br
        for pol in ("random", "casual", "mixed"):
            by_band.setdefault(pol, {}).setdefault(lv["band"], []).append(br[pol])
    return {p: {b: sum(v) / len(v) for b, v in d.items()} for p, d in by_band.items()}, by_level


def scenario_rates(name, band_means):
    if name == "human target":
        return dict(HUMAN)
    return {b: band_means.get(name, {}).get(b, FALLBACK[name][b]) for b in HUMAN}


def p_dry(rates, lives):
    """Probability that a player with `lives` Khinkali at the start loses all of them before finishing
    the rounds with first-attempt pass rates `rates` (retries until a win; no regen, no ads: pessimistic)."""
    # dp[l] = probability of being at the current round with l lives left
    dp = {lives: 1.0}
    dry = 0.0
    for p in rates:
        nxt = {}
        for l, pr in dp.items():
            # number of fails before the win: geometric; the round is won with k fails if k < l
            for k in range(l):
                nxt[l - k] = nxt.get(l - k, 0.0) + pr * (1 - p) ** k * p
            dry += pr * (1 - p) ** l
        dp = nxt
    return dry


def main():
    eco = {r["id"]: r for r in csv.DictReader(open(os.path.join(HERE, "..", "economy.csv")))}
    amt = lambda k: float(eco[k]["amount"])  # noqa: E731
    lives, regen_min = amt("lives_max"), amt("life_regen_minutes")
    reg = json.load(open(os.path.join(DATA, "regions.json")))
    tmpl = reg["round_template"]
    means, by_level = measured()
    print("Assumptions: %.0f min per attempt, +5-moves ad rescues %.0f%% of first losses (opt-in), "
          "%d Khinkali, +1 per %d min, lives count from round 1 (Q35).\n" % (
              MIN_PER_ATTEMPT, AD_RESCUE * 100, lives, regen_min))
    print("%-13s %-34s %s" % ("scenario", "pass rate by band (b/e/m/h/f; ~ = band mid-point, not measured)", ""))
    rows = []
    for name in ("casual", "mixed", "human target"):
        r = scenario_rates(name, means)
        tag = {b: ("" if (name == "human target" or b in means.get(name, {})) else "~") for b in HUMAN}
        print("%-13s %s" % (name, " / ".join("%s%.2f" % (tag[b], r[b]) for b in ("breather", "easy", "medium", "hard", "finale"))))
        rows.append((name, r))
    print()
    hdr = "%-13s %9s %9s %10s %12s %14s %12s %14s" % (
        "scenario", "attempts", "fails", "fails/hour", "dry after", "time playing", "wait/city", "wait/city")
    print(hdr)
    print("%-13s %9s %9s %10s %12s %14s %12s %14s" % (
        "", "per city", "per city", "of play", "(min, 3 full)", "when dry", "no ads", "+5 ad on loss"))
    for name, r in rows:
        attempts = sum(1.0 / r[t["default_band"]] for t in tmpl)
        fails = attempts - len(tmpl)
        play_min = attempts * MIN_PER_ATTEMPT
        fph = fails / (play_min / 60.0)
        regen_ph = 60.0 / regen_min
        drain = fph - regen_ph
        dry_after = (lives / drain) * 60.0 if drain > 0 else float("inf")
        share = min(1.0, regen_ph / fph) if fph > 0 else 1.0

        def wait(f):
            return max(0.0, f - lives - play_min / regen_min) * regen_min
        print("%-13s %9.1f %9.1f %10.1f %12s %13.0f%% %11.0f m %13.0f m" % (
            name, attempts, fails, fph, ("%.0f" % dry_after) if dry_after != float("inf") else "never",
            share * 100, wait(fails), wait(fails * (1 - AD_RESCUE))))
    print("\nA full refill takes %d min; the player may instead watch 1 rewarded ad per missing Khinkali "
          "(cap %d per day, Q36)." % (lives * regen_min, float(eco["ad_free_life"]["cap"])))
    print("\nNew player, Sagarejo rounds 1-3 (no free fails, no regen, no ads, no assist: pessimistic):")
    ids = ["kakheti.sagarejo.01", "kakheti.sagarejo.02", "kakheti.sagarejo.03"]
    for pol in ("random", "casual", "mixed"):
        rates = [by_level[i][pol] for i in ids]
        print("  %-7s rounds 1-3 first-attempt pass %s -> chance of 0 Khinkali before round 4: %.1f %%"
              % (pol, " / ".join("%.2f" % x for x in rates), 100 * p_dry(rates, int(lives))))
    cities = sum(len(r["cities"]) for r in reg["regions"])
    wb = (amt("city_first_complete_whip") * cities + amt("region_first_complete_whip") * len(reg["regions"])
          + amt("tutorial_whip"))
    print("\nboosters earned over the %d launch cities: %.0f Whip + %.0f Wind (cap %d each)"
          % (cities, wb, wb - amt("tutorial_whip") + amt("tutorial_wind"), amt("booster_inventory_cap")))


if __name__ == "__main__":
    main()
