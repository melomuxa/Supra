# Level format v2

Levels are **data, never code**. One JSON file per round: `client/data/levels/<region>/<city>/round_NN.json` (NN = 01..10). Which regions, cities and rounds exist is `client/data/regions.json`; the tile slot → item mapping is `client/data/tiles.json`. The machine-readable contract is [`schema/level.schema.json`](schema/level.schema.json) (JSON Schema draft-07); semantic rules S-01..S-22 are enforced by [`tools/validate_levels.py`](tools/validate_levels.py). Behaviour of the fields is [`match-rules.md`](match-rules.md) v0.2. v2 supersedes v1 (global `level_NNN` files); any later change bumps `format_version`. **No player-facing text lives in a level** (the game is Georgian only; text comes from the string table).

```
python3 docs/design/tools/validate_levels.py                        # schema + semantic checks, all levels
python3 docs/design/tools/bot.py --trials 100 [--specials off|on|both] [files]   # pass-rate estimates (default: all levels)
python3 docs/design/tools/test_rules.py                             # rule acceptance cases (71)
```

## Fields

| field | type | required | meaning |
|---|---|---|---|
| `format_version` | const `2` | yes | |
| `id` | `<region>.<city>.<NN>` | yes | e.g. `kakheti.sagarejo.01`; equals the path (S-02) |
| `region`, `city` | slug | yes | must exist in `regions.json` |
| `round` | int 1..10 | yes | position inside the city |
| `round_type` | `score` \| `drop` \| `clear` \| `boss` | yes | rounds 1–3 `score`, 4–6 `drop`, 7–9 `clear`, 10 `boss` (S-17; owner spec §3) |
| `band` | `tutorial` `easy` `medium` `hard` `breather` `finale` | yes | difficulty band (below) |
| `seed` | int 1..2³²−1 | yes | seeds both RNG streams (R-012) |
| `refill` | `random` \| `safe` | no (`random`) | `safe` = refill candidates exclude matches (R-061); mandatory for `tutorial` (S-14) |
| `board.cols`, `board.rows` | int 4..8 / 4..9 | yes | max **8 × 9** (S-15) |
| `board.grid` | string[rows] | yes | `.` hole · `?` random tile · `1`–`6` fixed tile · `a` `b` `c` crate hp 1/2/3 (M2) |
| `tile_pool` | int[3..6] unique | yes | kinds in play (slots of `tiles.json`); **order matters** for RNG |
| `moves` | int 3..99 | yes | move limit |
| `spawn.weights` | int[len(tile_pool)], each 1..20 | no | **static per-kind weights**, same order as `tile_pool`; omitted = uniform. Draw: R-021b (`rand_int(Σw)`, walk the candidates). Applies to the initial fill and to refills, never to shuffles |
| `spawn.goal_bias`, `spawn.ingredients`, `assist` | object | **reserved** | M2 (goal-aware spawn bias, ingredient spawning for drop rounds, help-only DDA assist). Names are reserved so files stay compatible; they must be absent until specified (S-19) |
| `goals` | 1..3 | yes | all must be met. M1 types: `{type:"score", target}` · `{type:"collect_tile", kind, count}` · `{type:"clear_blocker", blocker, count?}`. M2 adds `drop_item` and the boss order |
| `blockers.floor`, `blockers.locks`, `pieces` | | no | M2 content (S-20 rejects them while `features.blockers/specials` are false) |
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
  "moves": 25,
  "goals": [
    {
      "type": "score",
      "target": 3500
    }
  ],
  "stars": {
    "two": 4500,
    "three": 5000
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
      "random": 0.67,
      "casual": 0.94,
      "mixed": 1.0,
      "greedy": 1.0
    },
    "notes": "rules 0.2, specials off (M1). Bot sweep 100 seeds (greedy 40): pass@seed casual 0.91 vs sweep 0.94; casual avg moves left 7.8; casual with specials on 0.98 (M2 makes it easier: retune then)."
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
| S-19 | reserved fields (`spawn.goal_bias`, `spawn.ingredients`, `assist`) absent |
| S-20 | blockers / preset pieces only when `rules.json` `features` enable them |
| S-21 | a score target ≤ 40 pieces per move at the base score (sanity) |
| S-22 | a `score` round has exactly one goal, of type `score` |

(S-11, S-16 unused.)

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

## M1 level set (10 score levels, Kakheti)

| level | band | board | kinds | refill | moves | target | seed | stars 2 / 3 | random / casual / mixed / greedy pass (sweep) | casual pass@seed |
|---|---|---|---|---|---|---|---|---|---|---|
| `kakheti.gurjaani.01` | breather | 7x8 | 5 | random | 24 | 3500 | 1011 | 4340 / 4870 | 0.69 / 0.89 / 1.00 / 1.00 | 0.86 |
| `kakheti.gurjaani.02` | easy | 8x8 | 5 | random | 26 | 3750 | 1012 | 4680 / 5270 | 0.57 / 0.91 / 1.00 / 1.00 | 0.84 |
| `kakheti.gurjaani.03` | easy | 8x9 | 5 | random | 26 | 4250 | 1013 | 5110 / 5640 | 0.71 / 0.94 / 1.00 / 1.00 | 0.89 |
| `kakheti.sagarejo.01` | tutorial | 7x8 | 4 | safe | 25 | 3500 | 1001 | 4500 / 5000 | 0.67 / 0.94 / 1.00 / 1.00 | 0.91 |
| `kakheti.sagarejo.02` | easy | 8x8 | 5 | random | 23 | 3500 | 1004 | 4410 / 5000 | 0.79 / 0.85 / 1.00 / 1.00 | 0.93 |
| `kakheti.sagarejo.03` | easy | 8x9 | 5 | random | 24 | 4000 | 1003 | 4930 / 5540 | 0.72 / 0.85 / 1.00 / 1.00 | 0.87 |
| `kakheti.sighnaghi.01` | breather | 7x8 | 5 | random | 26 | 3750 | 1026 | 4550 / 5380 | 0.73 / 0.94 / 1.00 / 1.00 | 0.89 |
| `kakheti.sighnaghi.02` | easy | 8x8 | 5 | random | 28 | 4000 | 1024 | 4880 / 5490 | 0.72 / 0.90 / 1.00 / 1.00 | 0.99 |
| `kakheti.sighnaghi.03` | easy | 8x9 | 5 | random | 28 | 4500 | 1023 | 5420 / 6220 | 0.68 / 0.92 / 1.00 / 1.00 | 0.84 |
| `kakheti.telavi.01` | breather | 8x8 | 5 | random | 25 | 3750 | 1033 | 4460 / 5210 | 0.69 / 0.87 / 1.00 / 1.00 | 0.91 |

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

`kakheti.gurjaani.02` (seed 1012)
```
. . 5 3 2 3 . .
. 5 2 4 1 2 3 .
3 5 3 4 3 2 1 2
4 4 3 5 2 1 4 2
5 5 4 2 1 3 5 1
4 1 2 3 2 2 5 4
3 5 2 4 3 3 2 1
3 4 4 5 3 2 1 3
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

`kakheti.sagarejo.02` (seed 1004)
```
5 4 4 5 5 3 1 5
3 1 3 4 1 5 5 1
3 4 4 1 2 3 1 4
1 3 5 2 5 2 1 2
4 1 3 1 4 3 2 4
1 5 3 1 4 5 3 3
4 3 5 2 2 3 1 3
4 1 4 4 5 4 4 1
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

`kakheti.sighnaghi.02` (seed 1024)
```
. . 3 5 5 2 . .
. 1 4 4 2 1 1 .
2 3 1 3 3 5 2 5
2 1 2 3 4 1 4 1
4 4 2 4 2 3 5 4
5 4 4 5 1 1 5 3
2 2 4 4 3 2 2 1
4 4 1 2 3 1 5 2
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

`format_version` is an integer; the client refuses files with a version it does not know. Additive optional fields keep the version; renaming/removing/changing meaning bumps it. Rule constants (`client/data/rules.json`) carry `rules_version`; a level is guaranteed to behave as tuned only under the rules version and `features` it was bot-tested with (recorded in `design.notes`). **Enabling M2 specials makes the M1 levels easier** (measured with `bot.py --specials both`); retune moves when M2 ships.
