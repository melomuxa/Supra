#!/usr/bin/env python3
"""Flow model for the no-currency economy (economy.csv, client/data/regions.json).

    python3 docs/design/tools/economy_model.py

For one city (10 rounds) and the 3 launch regions: expected failed attempts, Golden Khinkali
lost, forced waiting without ads, and boosters earned. Pass rates are the human targets of
level-format.md (first-attempt, no boosters, no +5-moves ad) -- first guesses to recalibrate
after playtests.
"""
import csv
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(HERE, "..", "..", "..", "client", "data")
PASS = {"breather": 0.92, "easy": 0.88, "medium": 0.70, "hard": 0.45, "finale": 0.40}
MIN_PER_ATTEMPT = 2.0


def main():
    eco = {r["id"]: r for r in csv.DictReader(open(os.path.join(HERE, "..", "economy.csv")))}
    amt = lambda k: float(eco[k]["amount"])  # noqa: E731
    reg = json.load(open(os.path.join(DATA, "regions.json")))
    tmpl = reg["round_template"]
    attempts = sum(1.0 / PASS[t["default_band"]] for t in tmpl)
    fails = attempts - len(tmpl)
    play_min = attempts * MIN_PER_ATTEMPT
    regen = play_min / amt("life_regen_minutes")
    deficit = max(0.0, fails - amt("lives_max") - regen)
    wait = deficit * amt("life_regen_minutes")
    cities = sum(len(r["cities"]) for r in reg["regions"])
    print("one city (10 rounds): %.1f attempts, %.1f expected fails, %.0f min of play" % (attempts, fails, play_min))
    print("Khinkali: %d stored + %.1f regenerated while playing -> %.0f min forced waiting per city without ads"
          % (amt("lives_max"), regen, wait))
    print("a full refill takes %d min; the player can instead watch 1 ad per missing Khinkali" % (amt("lives_max") * amt("life_regen_minutes")))
    wb = amt("city_first_complete_whip") * cities + amt("region_first_complete_whip") * len(reg["regions"]) + amt("tutorial_whip")
    print("boosters earned over the %d launch cities: %.0f Whip + %.0f Wind (cap %d each)"
          % (cities, wb, wb - amt("tutorial_whip") + amt("tutorial_wind"), amt("booster_inventory_cap")))


if __name__ == "__main__":
    main()
