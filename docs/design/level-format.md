# Level format v3 (backward compatible with v2)

Levels are **data, never code**. One JSON file per round: `client/data/levels/<region>/<city>/round_NN.json` (NN = 01..10). Which regions, cities and rounds exist is `client/data/regions.json`; the tile slot → item mapping is `client/data/tiles.json`. The machine-readable contract is [`schema/level.schema.json`](schema/level.schema.json) (JSON Schema draft-07); semantic rules S-01..S-30 are enforced by [`tools/validate_levels.py`](tools/validate_levels.py). Behaviour of the fields is [`match-rules.md`](match-rules.md) v0.3 and [`obstacles.md`](obstacles.md). v2 supersedes v1 (global `level_NNN` files). **v3 (M2 wave 1) is additive:** a file that uses none of the v3 fields stays `format_version: 2` and is read exactly as before; a file that uses ingredients, Grapevine or the new goals must say `3` (S-23). The client accepts only the versions it implements (today 2). **No player-facing text lives in a level** (the game is Georgian only; text comes from the string table).

```
python3 docs/design/tools/validate_levels.py [--m2]                  # schema + semantic checks: client/data/levels (v2 and v3)
python3 docs/design/tools/bot.py --trials 100 [--specials off|on|both] [files]   # pass-rate estimates (default: all levels)
python3 docs/design/tools/test_rules.py                             # rule acceptance cases (100)
```

## Fields

| field | type | required | meaning |
|---|---|---|---|
| `format_version` | `2` or `3` | yes | 3 = uses a v3 field (S-23) |
| `id` | `<region>.<city>.<NN>` | yes | e.g. `kakheti.sagarejo.01`; equals the path (S-02) |
| `region`, `city` | slug | yes | must exist in `regions.json` |
| `round` | int 1..10 | yes | position inside the city |
| `round_type` | `score` \| `drop` \| `clear` \| `boss` | yes | rounds 1–3 `score`, 4–6 `drop`, 7–9 `clear`, 10 `boss` (S-17; owner spec §3) |
| `band` | `tutorial` `easy` `medium` `hard` `breather` `finale` | yes | difficulty band (below) |
| `seed` | int 1..2³²−1 | yes | seeds both RNG streams (R-012) |
| `refill` | `random` \| `safe` | no (`random`) | `safe` = refill candidates exclude matches (R-061); mandatory for `tutorial` (S-14) |
| `board.cols`, `board.rows` | int 4..8 / 4..9 | yes | max **8 × 9** (S-15) |
| `board.grid` | string[rows] | yes | `.` hole · `?` random tile · `1`–`6` fixed tile · `a` `b` `c` crate hp 1/2/3 (M2; `b` = Clay Qvevri) · `i` `j` `k` ingredient item 1/2/3 (**v3**) |
| `tile_pool` | int[3..6] unique | yes | kinds in play (slots of `tiles.json`); **order matters** for RNG |
| `moves` | int 3..99 | yes | move limit |
| `spawn.weights` | int[len(tile_pool)], each 1..20 | no | **static per-kind weights**, same order as `tile_pool`; omitted = uniform. Draw: R-021b (`rand_int(Σw)`, walk the candidates). Applies to the initial fill and to refills, never to shuffles |
| `spawn.ingredients` | `{schedule:[{after_move, x, item}], max_on_board?}` | no (**v3**) | scheduled ingredient spawns, obstacles.md R-217 |
| `spawn.goal_bias`, `assist` | object | **reserved** | M2 (goal-aware spawn bias, help-only DDA assist). Must be absent until specified (S-19) |
| `goals` | 1..3 | yes | all must be met. M1 types: `{type:"score", target}` · `{type:"collect_tile", kind, count}` · `{type:"clear_blocker", blocker, count?}` (`blocker` ∈ floor/crate/lock/**vine**). **v3:** `{type:"drop_ingredient", item?, count?}` · `{type:"vine_limit", max}` (obstacles.md §4). The boss order is a combination of up to 3 goals |
| `blockers.floor`, `blockers.locks`, `pieces` | | no | M2 content (S-20 rejects them while `features.blockers/specials` are false) |
| `blockers.vines`, `blockers.vine_cap` | cell[], int 1..24 | no (**v3**) | Grapevine start cells and the spread cap (obstacles.md R-230, R-235) |
| `stars` | `{two, three}` | yes | score thresholds; a win = 1 star |
| `tutorial` | `{id, hint?}` | no | FTUE hook: `id` keys the tutorial script; `hint` = scripted first move, must be valid (S-09) |
| `design` | object | no | designer metadata ignored at runtime: `target_pass_rate`, `bot_pass_rate`, `notes` |

Coordinates: `x` = column, `y` = row, origin top-left, y down.

### Weighted draw (the deterministic rule)
With `w[k]` from `spawn.weights` (default 1) and a candidate list `cands` in pool order: `total = Σ w[k]`, `r = fill.rand_int(total)`; for each `k` in `cands`: if `r < w[k]` return `k`, else `r -= w[k]`. Weights of 1 reproduce the uniform draw bit for bit. Pinned vector (tests T-110): pool `[1,2,3]`, weights `[3,1,2]`, seed 1 → `1,3,3,1,1,1,2,2`.

### Example — `client/data/levels/kakheti/sagarejo/round_01.json`
```json
{
  "format_version": 2,
  "id": "kakheti.sagarejo.01",
  "region": "kakheti",
  "city": "sagarejo",
  "round": 1,
  "round_type": "score",
  "band": "tutorial",
  "seed": 1001,
  "refill": "safe",
  "board": {
    "cols": 7,
    "rows": 8,
    "grid": [
      "???????",
      "???????",
      "???????",
      "???????",
      "???????",
      "???????",
      "???????",
      "???????"
    ]
  },
  "tile_pool": [
    1,
    2,
    3,
    4
  ],
  "moves": 21,
  "goals": [
    {
      "type": "score",
      "target": 3500
    }
  ],
  "stars": {
    "two": 4640,
    "three": 5340
  },
  "tutorial": {
    "id": "ftue_swap",
    "hint": {
      "from": {
        "x": 2,
        "y": 1
      },
      "to": {
        "x": 2,
        "y": 2
      }
    }
  },
  "design": {
    "target_pass_rate": 0.95,
    "bot_pass_rate": {
      "random": 0.79,
      "casual": 0.95,
      "mixed": 1.0,
      "greedy": 1.0
    },
    "notes": "rules 0.3, retuned for specials ON (M2, wave 1). Bot sweep 100 seeds: casual 0.95 (pass@seed 0.89), casual avg moves left 8.0; specials OFF (M1 build): random 0.55 casual 0.77 mixed 1.00 greedy 1.00. Stars = casual-on winning-score median / 85th percentile. Was moves 25, seed 1001, stars 4500/5000 (specials-off tuning)."
  }
}
```

## Semantic rules (validator)

| id | rule |
|---|---|
| S-01 | `grid` has exactly `rows` strings of `cols` characters |
| S-02 | `id == region.city.NN`; path is `levels/<region>/<city>/round_NN.json`; region/city exist in `regions.json`; round ≤ the city's rounds; ids unique |
| S-03 | every digit in `grid` ∈ `tile_pool` |
| S-04 | `blockers.floor` is `rows × cols`, no layer on a hole |
| S-05 | each lock on a `?` or fixed-tile cell, no duplicates |
| S-06 | each preset piece on a `?` cell; line/bomb/falcon have a `kind` ∈ pool, `color_burst` none |
| S-07 | goals reference things that exist (kind ∈ pool, blocker present, count ≤ present, no duplicates) |
| S-08 | `stars.two < stars.three` |
| S-09 | a `tutorial.hint` swap is valid on the generated initial board |
| S-10 | initial board generation succeeds; no run, no 2×2 square, ≥1 valid move |
| S-12 | collect goals ≤ 12 × `moves` |
| S-13 | at least 20 playable cells |
| S-14 | `band: tutorial` ⇒ `refill: "safe"` |
| S-15 | board within `rules.json` limits (8 × 9) |
| S-17 | `round_type` matches the round per `regions.json` |
| S-18 | `spawn.weights` has one entry per pool kind, each within `rules.json` `weights` |
| S-19 | reserved fields (`spawn.goal_bias`, `assist`) absent (`spawn.ingredients` was specified in v3) |
| S-20 | blockers / preset pieces only when `rules.json` `features` enable them |
| S-21 | a score target ≤ 40 pieces per move at the base score (sanity) |
| S-22 | a `score` round has exactly one goal, of type `score` |
| S-23 | any v3 feature (ingredient cell, `spawn.ingredients`, vines, `drop_ingredient`, `vine_limit`, `clear_blocker vine`) ⇒ `format_version` 3 |
| S-24 | every crate (Qvevri) has a playable non-crate orthogonal neighbour |
| S-25 | vines: on `?`/fixed-tile cells, no overlaps, each with a tile neighbour; initial count ≤ `vine_cap` ≤ 25 % of the playable cells (R-244) |
| S-26 | ingredients: columns they use have one segment (no hole below a playable cell); none starts on its bottom cell; `after_move` ≤ `moves` |
| S-27 | a `drop_ingredient` goal has a supply (initial + schedule) ≥ its `count` |
| S-28 | a `drop` round (4–6) has a `drop_ingredient` goal |
| S-29 | a `clear` round (7–9) has a `clear_blocker`, `drop_ingredient` or `vine_limit` goal |
| S-30 | `vine_limit` needs vines and `max` < `vine_cap` |

(S-11, S-16 unused.) S-20 is waived for files under `client/data/levels_m2/` and with `--m2` (they are validated as if every feature were on).

**Where levels live.** `client/data/levels/` is the client list: 14 levels = 10 M1 score levels (`format_version 2`) + 4 M2 demos (`format_version 3`); the client reads v2 and v3 and `features.specials/boosters/blockers` are on. The former `levels_m2/` folder was merged into `levels/`; `bot.py` and the validator still read `levels_m2/` if it exists.

## Difficulty bands and targets

A city follows the owner's 10-round shape: round 1 is the **breather** after the previous city's boss, 2–3 easy, 4–9 medium rising with spikes, 10 the finale. Targets are first-attempt human pass rates without boosters or the +5-moves ad; the bot columns are proxies until humans play (D-113):

| band | human target | **casual** bot (primary proxy) | mixed | greedy | random bot | use |
|---|---|---|---|---|---|---|
| `tutorial` | ≥ 95 % | 90–96 % | 100 % | 100 % | ≥ 60 % | Sagarejo 1; safe refill |
| `breather` | 88–95 % | 86–94 % | ≥ 98 % | 100 % | 40–80 % | round 1 of a city |
| `easy` | 85–92 % | 84–93 % | ≥ 98 % | 100 % | 40–80 % | rounds 2–3 |
| `medium` | 65–75 % | 65–78 % | ≥ 90 % | ≥ 98 % | ≤ 40 % | rounds 4–8 (M2) |
| `hard` | 40–50 % | 40–55 % | 70–85 % | 90 % | ≤ 15 % | round 9 (M2) |
| `finale` | 30–40 % | 30–42 % | 55–70 % | 80 % | ≤ 5 % | boss (M2) |

Bots: **random**; **casual** = 75 % the swap with the biggest step-1 match (no cascade foresight) / 25 % random; **mixed** = 70 % greedy / 30 % random; **greedy** = best full-turn result (sees the refill, so it is optimistic). Why casual: measured on the same score levels casual passes 70–95 % while mixed passes 100 %, because greedy previews every cascade. Treat mixed/greedy as ceilings and calibrate casual against real players in the M1 playtest (D-113). Also keep **pass@seed within ±8 points of pass@sweep** — the shipped `seed` fixes the opening board.

**Tuning loop.** (1) set board, pool, goal; (2) run `bot.py`; (3) change **moves** first, then the target, then pool size (6 tiles is far harder than 5: casual 28 % vs 85 % on the same board); (4) never tune with boosters; (5) store the measured rates in `design.bot_pass_rate`; (6) set `stars.two`/`three` to the median / 85th percentile of casual-bot winning scores.

## M1 level set (10 score levels, Kakheti) — retuned for specials ON (D-218)

Pass rates are the 100-seed sweep with **specials on** (the M2 rules; the first four columns) and, last, the same bots with **specials off** (the M1 build, `random / casual / mixed / greedy`). Specials add 15–35 points of casual pass rate, so no single `moves` value sits in the bands both ways: the levels are tuned for the rules they will ship with; the off column is for the M1-only build and the golden tests. `seed` changed for gurjaani.02 (1012 → 1103), sagarejo.02 (1004 → 1107) and sighnaghi.02 (1024 → 1027) so that pass@seed is within ±8 points of the sweep (bug 003).

| level | band | board | kinds | refill | moves | target | seed | stars 2 / 3 | ON random / casual / mixed / greedy | casual pass@seed (on) | OFF random / casual / mixed / greedy |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `kakheti.gurjaani.01` | breather | 7x8 | 5 | random | 20 | 3500 | 1011 | 4550 / 5150 | 0.64 / 0.90 / 1.00 / 1.00 | 0.95 | 0.42 / 0.70 / 1.00 / 1.00. |
| `kakheti.gurjaani.02` | easy | 8x8 | 5 | random | 21 | 3750 | 1103 | 4810 / 5400 | 0.60 / 0.93 / 1.00 / 1.00 | 0.90 | 0.34 / 0.59 / 1.00 / 1.00. |
| `kakheti.gurjaani.03` | easy | 8x9 | 5 | random | 21 | 4250 | 1013 | 5240 / 6170 | 0.66 / 0.90 / 1.00 / 1.00 | 0.98 | 0.34 / 0.63 / 1.00 / 1.00. |
| `kakheti.sagarejo.01` | tutorial | 7x8 | 4 | safe | 21 | 3500 | 1001 | 4640 / 5340 | 0.79 / 0.95 / 1.00 / 1.00 | 0.89 | 0.55 / 0.77 / 1.00 / 1.00. |
| `kakheti.sagarejo.02` | easy | 8x8 | 5 | random | 18 | 3500 | 1107 | 4420 / 5220 | 0.64 / 0.85 / 1.00 / 1.00 | 0.90 | 0.38 / 0.59 / 1.00 / 1.00. |
| `kakheti.sagarejo.03` | easy | 8x9 | 5 | random | 20 | 4000 | 1003 | 5040 / 5920 | 0.62 / 0.93 / 1.00 / 1.00 | 0.98 | 0.39 / 0.69 / 1.00 / 1.00. |
| `kakheti.sighnaghi.01` | breather | 7x8 | 5 | random | 21 | 3750 | 1026 | 4820 / 5460 | 0.71 / 0.90 / 1.00 / 1.00 | 0.95 | 0.35 / 0.57 / 1.00 / 1.00. |
| `kakheti.sighnaghi.02` | easy | 8x8 | 5 | random | 21 | 4000 | 1027 | 4870 / 5410 | 0.51 / 0.84 / 1.00 / 1.00 | 0.84 | 0.25 / 0.45 / 1.00 / 1.00. |
| `kakheti.sighnaghi.03` | easy | 8x9 | 5 | random | 21 | 4500 | 1023 | 5550 / 6330 | 0.58 / 0.85 / 1.00 / 1.00 | 0.80 | 0.26 / 0.43 / 1.00 / 1.00. |
| `kakheti.telavi.01` | breather | 8x8 | 5 | random | 20 | 3750 | 1033 | 4800 / 5590 | 0.65 / 0.93 / 1.00 / 1.00 | 0.93 | 0.25 / 0.62 / 1.00 / 1.00. |

## Reference initial boards for ports

Generated by the reference implementation with `specials = false` (they are identical with specials on, D-108). A GDScript port must reproduce them from `seed` + `tile_pool` + `refill` + `spawn` alone (R-021, R-021b); this checks the RNG, the candidate filter (runs and squares), the weighted draw and the row-major fill end to end. Digits are tile slots, `.` holes.

`kakheti.gurjaani.01` (seed 1011)
```
4 3 2 2 1 5 4
5 2 5 1 1 5 2
2 2 1 5 3 2 4
4 3 2 5 1 2 5
5 2 3 3 1 4 5
5 4 5 2 4 4 2
3 3 5 3 1 2 2
5 3 3 2 4 4 1
```

`kakheti.gurjaani.02` (seed 1103)
```
. . 1 4 5 1 . .
. 5 4 3 3 5 1 .
2 4 2 3 5 5 3 4
1 1 5 1 5 3 5 1
5 2 4 3 4 1 4 1
1 5 5 1 1 4 4 2
1 1 4 5 3 4 3 5
5 4 3 2 5 1 2 5
```

`kakheti.gurjaani.03` (seed 1013)
```
. 4 2 3 4 3 2 .
3 3 4 1 3 3 4 5
4 3 1 3 4 2 2 4
5 1 4 4 5 3 2 5
5 2 2 4 2 2 5 2
4 3 5 5 2 1 1 5
5 3 1 4 4 5 3 1
3 5 2 4 1 2 3 2
. 3 3 1 5 5 2 .
```

`kakheti.sagarejo.01` (seed 1001)
```
4 3 1 3 2 4 4
3 4 1 4 1 3 1
1 4 4 1 1 3 3
1 2 3 4 2 2 1
3 1 4 2 3 1 4
1 4 2 4 1 1 2
3 2 1 1 2 4 1
1 4 4 3 2 3 3
```

`kakheti.sagarejo.02` (seed 1107)
```
2 3 4 5 5 1 3 3
5 2 4 3 3 2 5 2
5 4 2 2 5 4 4 1
4 1 2 1 4 5 5 4
5 1 4 4 3 4 4 5
3 4 5 1 5 3 1 2
4 1 4 3 3 1 3 2
2 5 4 4 3 1 2 4
```

`kakheti.sagarejo.03` (seed 1003)
```
. 4 5 5 1 2 2 .
4 2 4 5 3 5 4 3
1 4 5 4 1 5 4 3
1 4 4 5 1 2 5 4
3 1 4 5 4 5 2 4
1 2 3 3 1 2 1 1
5 1 4 2 1 2 5 1
3 3 2 1 5 4 3 5
. 4 3 3 1 1 3 .
```

`kakheti.sighnaghi.01` (seed 1026)
```
4 2 5 1 4 2 2
1 3 2 3 1 2 4
4 1 4 2 4 1 5
4 4 3 3 4 5 5
3 2 1 4 2 3 2
1 5 5 1 3 4 1
3 1 4 3 4 3 5
4 1 4 2 2 3 5
```

`kakheti.sighnaghi.02` (seed 1027)
```
. . 2 1 2 5 . .
. 5 3 2 2 4 2 .
2 1 5 1 4 2 1 4
1 5 2 1 5 4 5 3
4 1 3 3 2 2 5 5
5 5 4 4 2 4 4 3
5 1 1 5 3 3 5 1
3 3 5 1 1 2 3 3
```

`kakheti.sighnaghi.03` (seed 1023)
```
. 4 5 1 2 3 1 .
1 5 4 1 4 3 2 1
1 1 4 5 5 4 1 1
5 4 3 2 2 1 5 5
4 4 3 2 5 4 1 1
5 1 1 4 1 1 5 3
5 2 5 2 5 1 3 4
1 1 4 1 5 5 1 4
. 3 3 1 3 2 2 .
```

`kakheti.telavi.01` (seed 1033)
```
. 1 3 3 2 1 1 .
4 3 2 4 1 2 1 5
1 1 3 4 4 3 4 4
5 2 1 5 2 2 1 3
3 3 4 2 1 3 3 2
3 5 5 1 3 5 5 4
2 5 2 2 1 3 3 4
. 2 5 5 3 4 4 .
```

## Versioning and compatibility

`format_version` is an integer; the client refuses files with a version it does not know. Additive optional fields keep the version; renaming/removing/changing meaning bumps it. Rule constants (`client/data/rules.json`) carry `rules_version`; a level is guaranteed to behave as tuned only under the rules version and `features` it was bot-tested with (recorded in `design.notes`). **Enabling M2 specials makes the M1 levels easier** (measured with `bot.py --specials both`); the M1 levels were retuned for specials ON on 2026-12-04 (D-218), which makes them harder than the original tuning while `features.specials` is false.
