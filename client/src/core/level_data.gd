class_name LevelData
extends RefCounted
## Typed, validated view of one level file (docs/design/level-format.md v2).
## JSON numbers arrive as floats; everything is normalised to int here.
## The designer's validate_levels.py is the full validator; this checks what the client relies on.

const FORMAT_VERSION: int = 2
const RESERVED_SPAWN_KEYS: Array[String] = ["goal_bias", "ingredients"]

var id: String = ""
var region: String = ""
var city: String = ""
var round_num: int = 0
var round_type: String = ""
var band: String = ""
var seed: int = 0
var refill: String = "random"
var cols: int = 0
var rows: int = 0
var grid: PackedStringArray = PackedStringArray()
var tile_pool: Array[int] = []
## Empty = uniform (R-021b).
var weights: Array[int] = []
var moves: int = 0
## Each goal: {type, target} | {type, kind, count} | {type, blocker, count?}; ints only.
var goals: Array[Dictionary] = []
## -1 = no threshold given.
var star_two: int = -1
var star_three: int = -1
var has_tutorial_hint: bool = false
var tutorial_id: String = ""
var tutorial_hint_from: Vector2i = Vector2i.ZERO
var tutorial_hint_to: Vector2i = Vector2i.ZERO
## M2 content: preset specials, floor layers, locks. Rejected while the features are off (S-20).
var pieces: Array[Dictionary] = []
var floor_grid: PackedStringArray = PackedStringArray()
var locks: Array[Vector2i] = []
var errors: PackedStringArray = PackedStringArray()


static func from_dict(d: Dictionary, rules: RulesConfig) -> LevelData:
	var lv := LevelData.new()
	lv._parse(d, rules)
	return lv


func is_valid() -> bool:
	return errors.is_empty()


func _parse(d: Dictionary, rules: RulesConfig) -> void:
	if int(d.get("format_version", -1)) != FORMAT_VERSION:
		errors.append("format_version must be %d" % FORMAT_VERSION)
	id = str(d.get("id", ""))
	region = str(d.get("region", ""))
	city = str(d.get("city", ""))
	round_num = int(d.get("round", 0))
	round_type = str(d.get("round_type", ""))
	band = str(d.get("band", ""))
	seed = int(d.get("seed", 0))
	refill = str(d.get("refill", "random"))
	if refill != "random" and refill != "safe":
		errors.append("refill must be random|safe")
	var b: Dictionary = d.get("board", {})
	cols = int(b.get("cols", 0))
	rows = int(b.get("rows", 0))
	for row in b.get("grid", []):
		grid.append(str(row))
	if grid.size() != rows:
		errors.append("grid must have %d rows" % rows)
	for row in grid:
		if row.length() != cols:
			errors.append("grid row '%s' must have %d columns" % [row, cols])
	if cols < rules.min_dim or cols > rules.max_cols or rows < rules.min_dim or rows > rules.max_rows:
		errors.append("board %dx%d outside rules limits" % [cols, rows])
	for k in d.get("tile_pool", []):
		tile_pool.append(int(k))
	if tile_pool.size() < rules.pool_min or tile_pool.size() > rules.pool_max:
		errors.append("tile_pool size outside rules limits")
	for row in grid:
		for ch in row:
			if ch in ["1", "2", "3", "4", "5", "6"] and not tile_pool.has(int(ch)):
				errors.append("fixed tile %s not in tile_pool (S-03)" % ch)
	var spawn: Dictionary = d.get("spawn", {})
	for k in RESERVED_SPAWN_KEYS:
		if spawn.has(k):
			errors.append("spawn.%s is reserved (S-19)" % k)
	if d.has("assist"):
		errors.append("assist is reserved (S-19)")
	for w in spawn.get("weights", []):
		weights.append(int(w))
	if not weights.is_empty():
		if weights.size() != tile_pool.size():
			errors.append("spawn.weights needs one entry per pool kind (S-18)")
		for w in weights:
			if w < rules.weights_min or w > rules.weights_max:
				errors.append("spawn.weights entry %d outside rules limits (S-18)" % w)
	moves = int(d.get("moves", 0))
	for g in d.get("goals", []):
		goals.append(_normalise_goal(g))
	if goals.is_empty() or goals.size() > 3:
		errors.append("a level needs 1..3 goals")
	var st: Dictionary = d.get("stars", {})
	if st.has("two"):
		star_two = int(st["two"])
	if st.has("three"):
		star_three = int(st["three"])
	if d.has("tutorial"):
		var tut: Dictionary = d["tutorial"]
		tutorial_id = str(tut.get("id", ""))
		if tut.has("hint"):
			has_tutorial_hint = true
			tutorial_hint_from = _cell(tut["hint"]["from"])
			tutorial_hint_to = _cell(tut["hint"]["to"])
	var blk: Dictionary = d.get("blockers", {})
	for row in blk.get("floor", []):
		floor_grid.append(str(row))
	for lk in blk.get("locks", []):
		locks.append(_cell(lk))
	for p in d.get("pieces", []):
		pieces.append({"x": int(p["x"]), "y": int(p["y"]), "kind": int(p.get("kind", 0)),
				"special": str(p["special"])})
	var has_crate := false
	for row in grid:
		for ch in row:
			if ch in ["a", "b", "c"]:
				has_crate = true
	if not rules.feature_blockers and (has_crate or not floor_grid.is_empty() or not locks.is_empty()):
		errors.append("blockers present while features.blockers is false (S-20)")
	if not rules.feature_specials and not pieces.is_empty():
		errors.append("preset pieces present while features.specials is false (S-20)")


static func _normalise_goal(g: Dictionary) -> Dictionary:
	var out: Dictionary = {"type": str(g.get("type", ""))}
	for key in ["target", "kind", "count"]:
		if g.has(key):
			out[key] = int(g[key])
	if g.has("blocker"):
		out["blocker"] = str(g["blocker"])
	return out


static func _cell(v: Variant) -> Vector2i:
	if typeof(v) == TYPE_DICTIONARY:
		return Vector2i(int(v["x"]), int(v["y"]))
	return Vector2i(int(v[0]), int(v[1]))
