#!/usr/bin/env python3
"""Validate level files (format v2/v3, v4 additive): JSON Schema + semantic rules S-01..S-39 (level-format.md).

    python3 docs/design/tools/validate_levels.py [--m2] [files...]
        default files: client/data/levels/*/*/round_*.json and client/data/levels_m2/*/*/round_*.json
        --m2 (and every file under levels_m2/) validates as if rules.json features were all on.

Uses `jsonschema` if it is installed; otherwise a built-in minimal JSON Schema
(draft-07 subset) validator. The fallback raises on any schema keyword it does not
implement, so it can never silently pass a constraint it ignored. Exit code 1 on error.
"""
import glob
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
SCHEMA_PATH = os.path.join(HERE, "..", "schema", "level.schema.json")
DATA = os.path.join(HERE, "..", "..", "..", "client", "data")
LEVELS_GLOB = os.path.join(DATA, "levels", "*", "*", "round_*.json")
LEVELS_M2_GLOB = os.path.join(DATA, "levels_m2", "*", "*", "round_*.json")   # M2 demo levels (not in the client list)

# ------------------------------------------------------------------ mini JSON Schema
ANNOTATIONS = {"$schema", "$id", "title", "description", "default", "examples", "$comment", "definitions"}
IMPLEMENTED = {"type", "enum", "const", "required", "properties", "additionalProperties", "items",
               "minItems", "maxItems", "uniqueItems", "minimum", "maximum", "pattern",
               "minLength", "maxLength", "oneOf", "$ref"}


def _is_type(v, t):
    if t == "object":
        return isinstance(v, dict)
    if t == "array":
        return isinstance(v, list)
    if t == "string":
        return isinstance(v, str)
    if t == "integer":
        return isinstance(v, int) and not isinstance(v, bool)
    if t == "number":
        return isinstance(v, (int, float)) and not isinstance(v, bool)
    if t == "boolean":
        return isinstance(v, bool)
    raise ValueError("unsupported type " + t)


def _resolve(ref, root):
    assert ref.startswith("#/"), ref
    node = root
    for part in ref[2:].split("/"):
        node = node[part]
    return node


def mini_validate(v, s, root, path="$"):
    """Return a list of error strings."""
    errs = []
    for k in s:
        if k not in IMPLEMENTED and k not in ANNOTATIONS:
            raise NotImplementedError("schema keyword not supported by fallback validator: " + k)
    if "$ref" in s:
        return mini_validate(v, _resolve(s["$ref"], root), root, path)
    if "type" in s and not _is_type(v, s["type"]):
        return ["%s: expected %s, got %s" % (path, s["type"], type(v).__name__)]
    if "const" in s and v != s["const"]:
        errs.append("%s: must equal %r" % (path, s["const"]))
    if "enum" in s and v not in s["enum"]:
        errs.append("%s: %r not in %r" % (path, v, s["enum"]))
    if isinstance(v, (int, float)) and not isinstance(v, bool):
        if "minimum" in s and v < s["minimum"]:
            errs.append("%s: %r < minimum %r" % (path, v, s["minimum"]))
        if "maximum" in s and v > s["maximum"]:
            errs.append("%s: %r > maximum %r" % (path, v, s["maximum"]))
    if isinstance(v, str):
        if "pattern" in s and not re.search(s["pattern"], v):
            errs.append("%s: %r does not match %s" % (path, v, s["pattern"]))
        if "minLength" in s and len(v) < s["minLength"]:
            errs.append("%s: shorter than %d" % (path, s["minLength"]))
        if "maxLength" in s and len(v) > s["maxLength"]:
            errs.append("%s: longer than %d" % (path, s["maxLength"]))
    if isinstance(v, list):
        if "minItems" in s and len(v) < s["minItems"]:
            errs.append("%s: fewer than %d items" % (path, s["minItems"]))
        if "maxItems" in s and len(v) > s["maxItems"]:
            errs.append("%s: more than %d items" % (path, s["maxItems"]))
        if s.get("uniqueItems") and len({json.dumps(i, sort_keys=True) for i in v}) != len(v):
            errs.append("%s: items not unique" % path)
        if "items" in s:
            for i, item in enumerate(v):
                errs += mini_validate(item, s["items"], root, "%s[%d]" % (path, i))
    if isinstance(v, dict):
        for r in s.get("required", []):
            if r not in v:
                errs.append("%s: missing required '%s'" % (path, r))
        props = s.get("properties", {})
        for k, val in v.items():
            if k in props:
                errs += mini_validate(val, props[k], root, "%s.%s" % (path, k))
            elif s.get("additionalProperties") is False:
                errs.append("%s: unexpected property '%s'" % (path, k))
            elif isinstance(s.get("additionalProperties"), dict):
                errs += mini_validate(val, s["additionalProperties"], root, "%s.%s" % (path, k))
    if "oneOf" in s:
        ok = [i for i, sub in enumerate(s["oneOf"]) if not mini_validate(v, sub, root, path)]
        if len(ok) != 1:
            errs.append("%s: must match exactly one oneOf branch (matched %d)" % (path, len(ok)))
    return errs


def schema_errors(level, schema):
    try:
        import jsonschema  # noqa: F401
        validator = jsonschema.Draft7Validator(schema)
        return ["%s: %s" % ("$." + ".".join(map(str, e.path)), e.message) for e in validator.iter_errors(level)]
    except ImportError:
        return mini_validate(level, schema, schema)


# ------------------------------------------------------------------ semantic rules
def semantic_errors(lv, path=None, m2=False):
    from sim import Game, K
    m2 = m2 or bool(path and "levels_m2" in os.path.normpath(path).split(os.sep))
    ob = K.get("obstacles", {})
    errs = []
    with open(os.path.join(DATA, "regions.json")) as f:
        reg = json.load(f)
    b = lv["board"]
    cols, rows, grid = b["cols"], b["rows"], b["grid"]
    pool = set(lv["tile_pool"])
    # S-01
    if len(grid) != rows or any(len(r) != cols for r in grid):
        return ["S-01 grid must be rows x cols (%dx%d)" % (rows, cols)]
    # S-02 identity, path, region/city exist
    want = "%s.%s.%02d" % (lv["region"], lv["city"], lv["round"])
    if lv["id"] != want:
        errs.append("S-02 id '%s' must be '%s'" % (lv["id"], want))
    if path:
        tail = os.path.normpath(path).split(os.sep)[-3:]
        if tail != [lv["region"], lv["city"], "round_%02d.json" % lv["round"]]:
            errs.append("S-02 file must be levels/%s/%s/round_%02d.json" % (lv["region"], lv["city"], lv["round"]))
    cities = {r["id"]: {c["id"]: c["rounds"] for c in r["cities"]} for r in reg["regions"]}
    if lv["region"] not in cities or lv["city"] not in cities.get(lv["region"], {}):
        errs.append("S-02 region/city not in regions.json")
    elif lv["round"] > cities[lv["region"]][lv["city"]]:
        errs.append("S-02 round beyond the city's round count")
    # S-03
    for y, r in enumerate(grid):
        for x, ch in enumerate(r):
            if ch in "123456" and int(ch) not in pool:
                errs.append("S-03 grid (%d,%d) kind %s not in tile_pool" % (x, y, ch))
    # S-04
    floor = lv.get("blockers", {}).get("floor")
    n_floor = 0
    if floor:
        if len(floor) != rows or any(len(r) != cols for r in floor):
            errs.append("S-04 floor must be rows x cols")
        else:
            for y in range(rows):
                for x in range(cols):
                    if floor[y][x] != ".":
                        n_floor += 1
                        if grid[y][x] == ".":
                            errs.append("S-04 floor on a hole at (%d,%d)" % (x, y))
    # S-05
    locks = lv.get("blockers", {}).get("locks", [])
    seen = set()
    for lk in locks:
        x, y = lk["x"], lk["y"]
        if not (0 <= x < cols and 0 <= y < rows) or grid[y][x] not in "?123456":
            errs.append("S-05 lock at (%d,%d) must sit on '?' or a fixed tile" % (x, y))
        if (x, y) in seen:
            errs.append("S-05 duplicate lock at (%d,%d)" % (x, y))
        seen.add((x, y))
    # S-06
    seen = set()
    for p in lv.get("pieces", []):
        x, y = p["x"], p["y"]
        if not (0 <= x < cols and 0 <= y < rows) or grid[y][x] != "?":
            errs.append("S-06 piece at (%d,%d) must sit on '?'" % (x, y))
        if (x, y) in seen or (x, y) in {(l["x"], l["y"]) for l in locks}:
            errs.append("S-06 piece at (%d,%d) overlaps another piece/lock" % (x, y))
        seen.add((x, y))
        if p["special"] == "color_burst" and "kind" in p:
            errs.append("S-06 color_burst at (%d,%d) must not have a kind" % (x, y))
        if p["special"] != "color_burst" and p.get("kind") not in pool:
            errs.append("S-06 %s at (%d,%d) needs a kind in tile_pool" % (p["special"], x, y))
    # S-07
    n_crate = sum(r.count("a") + r.count("b") + r.count("c") for r in grid)
    vines = lv.get("blockers", {}).get("vines", [])
    present = {"floor": n_floor, "crate": n_crate, "lock": len(locks), "vine": len(vines)}
    kinds_seen = set()
    for g in lv["goals"]:
        key = (g["type"], g.get("kind"), g.get("blocker"), g.get("item"))
        if key in kinds_seen:
            errs.append("S-07 duplicate goal %r" % (key,))
        kinds_seen.add(key)
        if g["type"] == "collect_tile" and g["kind"] not in pool:
            errs.append("S-07 collect_tile kind %d not in tile_pool" % g["kind"])
        if g["type"] == "clear_blocker":
            have = present[g["blocker"]]
            if have == 0:
                errs.append("S-07 goal clears %s but the level has none" % g["blocker"])
            elif g.get("count", have) > have:
                errs.append("S-07 goal count %d > %d %s present" % (g["count"], have, g["blocker"]))
    # S-08
    if lv["stars"]["two"] >= lv["stars"]["three"]:
        errs.append("S-08 stars.two must be < stars.three")
    # S-13: playable area
    playable = sum(1 for r in grid for ch in r if ch != ".")
    if playable < 20:
        errs.append("S-13 fewer than 20 playable cells (%d)" % playable)
    # S-15 board size from rules.json
    if cols > K["board"]["max_cols"] or rows > K["board"]["max_rows"] or min(cols, rows) < K["board"]["min_dim"]:
        errs.append("S-15 board %dx%d outside rules.json board limits" % (cols, rows))
    # S-17 round type
    tmpl = {t["round"]: t for t in reg["round_template"]}
    if lv["round_type"] != tmpl[lv["round"]]["round_type"]:
        errs.append("S-17 round %d must have round_type '%s'" % (lv["round"], tmpl[lv["round"]]["round_type"]))
    # S-18 weights
    w = lv.get("spawn", {}).get("weights")
    if w is not None:
        if len(w) != len(lv["tile_pool"]):
            errs.append("S-18 spawn.weights must have one entry per tile_pool kind")
        if any(not K["weights"]["min"] <= v <= K["weights"]["max"] for v in w):
            errs.append("S-18 spawn.weights outside rules.json weights range")
    # S-19 (v4: relaxed) spawn.goal_bias and assist are live; their rules are S-38 / S-39 below
    errs += assist_errors(lv, K)
    # S-20 milestone feature gates
    if not (K["features"]["blockers"] or m2) and (n_crate or n_floor or locks):
        errs.append("S-20 blockers are not enabled in rules.json features")
    if not (K["features"]["specials"] or m2) and lv.get("pieces"):
        errs.append("S-20 preset special pieces need features.specials")
    # S-22 score rounds: exactly one score goal (owner spec section 3)
    if lv["round_type"] == "score" and [g["type"] for g in lv["goals"]] != ["score"]:
        errs.append("S-22 a score round has exactly one goal, of type score")
    errs += obstacle_errors(lv, K, ob, m2, n_crate, vines, locks, playable)
    # S-10 / S-09 need the reference generation
    if errs:
        return errs
    try:
        g = Game(lv, record=False)
    except Exception as e:  # noqa: BLE001
        return errs + ["S-10 initial board generation failed: %s" % e]
    if g.find_runs() or g.find_squares():
        errs.append("S-10 initial board has a pre-existing match")
    if not g.has_valid_move():
        errs.append("S-10 initial board has no valid move")
    errs += assist_seed_errors(lv)
    # S-09 hint
    hint = lv.get("tutorial", {}).get("hint")
    if hint:
        a = (hint["from"]["x"], hint["from"]["y"])
        c = (hint["to"]["x"], hint["to"]["y"])
        r = g.swap_reason(a, c)
        if r:
            errs.append("S-09 tutorial hint swap is not a valid move on the initial board (%s)" % r)
    # S-12 sanity of move budget vs goals
    need = sum(x["count"] for x in lv["goals"] if x["type"] == "collect_tile")
    if need > 12 * lv["moves"]:
        errs.append("S-12 collect goals (%d) look unreachable in %d moves" % (need, lv["moves"]))
    # S-14: tutorial levels must use 'safe' refill
    if lv["band"] == "tutorial" and lv.get("refill") != "safe":
        errs.append("S-14 tutorial levels must set refill = 'safe'")
    # S-21 sanity: a score target must be reachable in principle (<= 40 pieces per move at the base score)
    for gl in lv["goals"]:
        if gl["type"] == "score" and gl["target"] > 40 * K["score"]["piece"] * lv["moves"]:
            errs.append("S-21 score target looks unreachable")
    return errs


def assist_errors(lv, K):
    """S-38 / S-39 (m2-specs.md section 5, level-format v4): spawn bias and the DDA assist block."""
    errs = []
    gb = lv.get("spawn", {}).get("goal_bias")
    if gb is not None:
        extra = gb.get("extra", 0)
        if not 0 <= extra <= K["spawn_bias"]["extra_max"]:
            errs.append("S-38 spawn.goal_bias.extra must be 0..%d" % K["spawn_bias"]["extra_max"])
        if extra and not any(g["type"] == "collect_tile" for g in lv["goals"]):
            errs.append("S-38 spawn.goal_bias needs a collect_tile goal")
        if extra and lv["band"] in ("tutorial", "breather"):
            errs.append("S-38 spawn.goal_bias is not allowed on %s levels (R-310, R-317c)" % lv["band"])
    asst = lv.get("assist")
    if asst is not None:
        seeds = [s["seed"] for s in asst.get("seeds", [])]
        if len(seeds) != len(set(seeds)):
            errs.append("S-39 assist.seeds must be unique")
        if not asst["enabled"] and seeds:
            errs.append("S-39 assist.enabled is false but assist.seeds is not empty")
    if lv["band"] == "tutorial" and (asst is None or asst["enabled"]):
        errs.append("S-39 tutorial levels need assist: {enabled: false} (R-325)")
    return errs


def assist_seed_errors(lv):
    """S-39b: every seed of the pool must open a valid board (like S-10 for the file seed)."""
    from sim import Game
    errs = []
    for s in lv.get("assist", {}).get("seeds", []):
        try:
            g = Game(lv, seed=s["seed"], record=False)
        except Exception as e:  # noqa: BLE001
            errs.append("S-39 assist seed %d: initial board generation failed: %s" % (s["seed"], e))
            continue
        if g.find_runs() or g.find_squares() or not g.has_valid_move():
            errs.append("S-39 assist seed %d: opening board has a match or no valid move" % s["seed"])
    return errs


def obstacle_errors(lv, K, ob, m2, n_crate, vines, locks, playable):
    """S-23..S-30: format v3 content (obstacles.md): ingredients, Grapevine, new goals, round shape."""
    errs = []
    b = lv["board"]
    cols, rows, grid = b["cols"], b["rows"], b["grid"]
    bl = lv.get("blockers", {})
    sched = lv.get("spawn", {}).get("ingredients", {}).get("schedule", [])
    ing_cells = [(x, y, "ijk".index(ch) + 1) for y, r in enumerate(grid) for x, ch in enumerate(r) if ch in "ijk"]
    goals = lv["goals"]
    uses_v3 = bool(ing_cells or vines or "vine_cap" in bl or sched or any(
        g["type"] in ("drop_ingredient", "vine_limit")
        or (g["type"] == "clear_blocker" and g["blocker"] == "vine") for g in goals))
    # S-23 version gate, S-20 feature gate
    if uses_v3 and lv["format_version"] != 3:
        errs.append("S-23 ingredients / Grapevine / drop_ingredient / vine_limit need format_version 3")
    if uses_v3 and not (K["features"]["blockers"] or m2):
        errs.append("S-20 ingredients and vines need rules.json features.blockers")
    # S-24 every crate (Qvevri) touches a non-crate playable cell, so a clear next to it can happen
    for y, r in enumerate(grid):
        for x, ch in enumerate(r):
            if ch in "abc":
                nb = [grid[ny][nx] for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))
                      if 0 <= nx < cols and 0 <= ny < rows]
                if not any(c not in ".abc" for c in nb):
                    errs.append("S-24 crate at (%d,%d) has no non-crate playable neighbour" % (x, y))
    # S-25 Grapevine
    if vines:
        seen = set()
        lockset = {(l["x"], l["y"]) for l in locks}
        for v in vines:
            c = (v["x"], v["y"])
            if not (0 <= c[0] < cols and 0 <= c[1] < rows) or grid[c[1]][c[0]] not in "?123456":
                errs.append("S-25 vine at (%d,%d) must sit on '?' or a fixed tile" % c)
                continue
            if c in seen or c in lockset or any((p["x"], p["y"]) == c for p in lv.get("pieces", [])):
                errs.append("S-25 vine at (%d,%d) overlaps another vine/lock/preset piece" % c)
            seen.add(c)
            nb = [grid[ny][nx] for nx, ny in ((c[0] + 1, c[1]), (c[0] - 1, c[1]), (c[0], c[1] + 1), (c[0], c[1] - 1))
                  if 0 <= nx < cols and 0 <= ny < rows]
            if not any(ch in "?123456" for ch in nb):
                errs.append("S-25 vine at (%d,%d) has no tile neighbour, it could never be cut" % c)
        cap = bl.get("vine_cap", ob.get("vine_cap_default", 8))
        if len(vines) > cap:
            errs.append("S-25 %d initial vines exceed vine_cap %d" % (len(vines), cap))
        lim = playable * ob.get("vine_cap_max_pct", 25) // 100
        if cap > lim:
            errs.append("S-25 vine_cap %d exceeds %d%% of the %d playable cells (%d): the level could become unwinnable"
                        % (cap, ob.get("vine_cap_max_pct", 25), playable, lim))
    elif "vine_cap" in bl:
        errs.append("S-25 vine_cap without blockers.vines")
    # S-26 ingredient geometry: single-segment columns, nothing starts on the exit row
    cols_used = {x for x, _, _ in ing_cells} | {e["x"] for e in sched}
    for x in sorted(cols_used):
        if not 0 <= x < cols:
            errs.append("S-26 ingredient column %d is outside the board" % x)
            continue
        ys = [y for y in range(rows) if grid[y][x] != "."]
        if not ys or ys[-1] - ys[0] + 1 != len(ys):
            errs.append("S-26 column %d is split by a hole: ingredients need one segment per column" % x)
    for x, y, it in ing_cells:
        if y == rows - 1 or (y + 1 < rows and grid[y + 1][x] == "."):
            errs.append("S-26 ingredient at (%d,%d) starts on its exit (bottom) cell" % (x, y))
    for e in sched:
        if e["after_move"] > lv["moves"]:
            errs.append("S-26 scheduled ingredient after_move %d is beyond the %d moves" % (e["after_move"], lv["moves"]))
    # S-27 drop goals are satisfiable from the supply
    for g in goals:
        if g["type"] != "drop_ingredient":
            continue
        it = g.get("item")
        have = sum(1 for _, _, i in ing_cells if it in (None, i)) + sum(1 for e in sched if it in (None, e["item"]))
        if have == 0:
            errs.append("S-27 drop_ingredient goal but no matching ingredient is ever on the board")
        elif g.get("count", have) > have:
            errs.append("S-27 drop_ingredient count %d > %d ingredients supplied" % (g["count"], have))
    # S-28 / S-29 round shape (owner spec section 3)
    types = {g["type"] + (":" + g["blocker"] if g["type"] == "clear_blocker" else "") for g in goals}
    rt = lv["round_type"]
    if rt == "drop" and "drop_ingredient" not in types:
        errs.append("S-28 a drop round needs a drop_ingredient goal")
    if rt == "clear" and not any(t.startswith(("clear_blocker", "drop_ingredient", "vine_limit")) for t in types):
        errs.append("S-29 a clear round needs a clear_blocker, drop_ingredient or vine_limit goal")
    # S-30 vine_limit
    for g in goals:
        if g["type"] == "vine_limit":
            cap = bl.get("vine_cap", ob.get("vine_cap_default", 8))
            if not vines:
                errs.append("S-30 vine_limit needs blockers.vines")
            elif g["max"] >= cap:
                errs.append("S-30 vine_limit.max %d must be below vine_cap %d" % (g["max"], cap))
    return errs


def main(argv):
    with open(SCHEMA_PATH) as f:
        schema = json.load(f)
    m2 = "--m2" in argv
    argv = [a for a in argv if a != "--m2"]
    files = argv or sorted(glob.glob(LEVELS_GLOB)) + sorted(glob.glob(LEVELS_M2_GLOB))
    bad = 0
    try:
        import jsonschema  # noqa: F401
        engine = "jsonschema"
    except ImportError:
        engine = "built-in minimal validator"
    print("schema engine: %s" % engine)
    ids = set()
    for path in files:
        with open(path) as f:
            lv = json.load(f)
        errs = schema_errors(lv, schema)
        if not errs:
            errs = semantic_errors(lv, path, m2)
            if lv["id"] in ids:
                errs.append("duplicate id " + lv["id"])
            ids.add(lv["id"])
        status = "OK  " if not errs else "FAIL"
        print("%s %s" % (status, os.path.relpath(path, DATA)))
        for e in errs:
            print("     - " + e)
        bad += bool(errs)
    print("%d file(s), %d failing" % (len(files), bad))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
