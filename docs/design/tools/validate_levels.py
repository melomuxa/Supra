#!/usr/bin/env python3
"""Validate level files (format v2): JSON Schema + semantic rules S-01..S-22 (level-format.md).

    python3 docs/design/tools/validate_levels.py [files...]     (default: client/data/levels/*/*/round_*.json)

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
def semantic_errors(lv, path=None):
    from sim import Game, K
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
    present = {"floor": n_floor, "crate": n_crate, "lock": len(locks)}
    kinds_seen = set()
    for g in lv["goals"]:
        key = (g["type"], g.get("kind"), g.get("blocker"))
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
    # S-19 reserved fields
    for key, val in (("spawn.goal_bias", lv.get("spawn", {}).get("goal_bias")),
                     ("spawn.ingredients", lv.get("spawn", {}).get("ingredients")),
                     ("assist", lv.get("assist"))):
        if val is not None:
            errs.append("S-19 %s is reserved for M2 and must be absent" % key)
    # S-20 milestone feature gates
    if not K["features"]["blockers"] and (n_crate or n_floor or locks):
        errs.append("S-20 blockers are not enabled in rules.json features")
    if not K["features"]["specials"] and lv.get("pieces"):
        errs.append("S-20 preset special pieces need features.specials")
    # S-22 score rounds: exactly one score goal (owner spec section 3)
    if lv["round_type"] == "score" and [g["type"] for g in lv["goals"]] != ["score"]:
        errs.append("S-22 a score round has exactly one goal, of type score")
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


def main(argv):
    with open(SCHEMA_PATH) as f:
        schema = json.load(f)
    files = argv or sorted(glob.glob(LEVELS_GLOB))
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
            errs = semantic_errors(lv, path)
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
