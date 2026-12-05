class_name LevelData
extends RefCounted
## Typed, validated view of one level file (docs/design/level-format.md v3; v2 files read as before).
## JSON numbers arrive as floats; everything is normalised to int here.
## The designer's validate_levels.py is the full validator; this checks what the client relies on.

## The format versions this client implements (level-format.md S-23: v3 = obstacles.md content).
const FORMAT_VERSIONS: Array[int] = [2, 3]
const FORMAT_VERSION: int = 3
const INGREDIENT_CHARS := "ijk"
const ITEM_MAX: int = 3
const BLOCKER_GOALS: Array[String] = ["floor", "crate", "lock", "vine"]
const GOAL_TYPES: Array[String] = ["score", "collect_tile", "clear_blocker", "drop_ingredient", "vine_limit"]

var format_version: int = 0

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
## M2 content: preset specials ({x, y, kind, special}), floor layers (grid of '.' / 1..3),
## locks, and crates in `grid` (a/b/c). Rejected while the features are off (S-20).
var pieces: Array[Dictionary] = []
var floor_grid: PackedStringArray = PackedStringArray()
var locks: Array[Vector2i] = []
## v3 (obstacles.md): Grapevine start cells (R-230) and cap (-1 = not given; R-235).
var vines: Array[Vector2i] = []
var vine_cap: int = -1
## v3: spawn.ingredients present (R-217). Entries {after_move, x, item}; ing_max -1 = default.
var has_ing_spawn: bool = false
var ing_schedule: Array[Dictionary] = []
var ing_max: int = -1
## m2-specs.md R-325 level block `assist: {enabled, seeds: [{seed, rate}]}` (optional).
## Absent = enabled with no seed pool (file seed on every attempt). Tutorial levels are never
## assisted (assist_enabled is forced false; an explicit `enabled: true` there is an error).
var has_assist_block: bool = false
var assist_enabled: bool = true
## [{"seed": int, "rate": float 0..1}] in file order.
var assist_seeds: Array[Dictionary] = []
## m2-specs.md R-310 `spawn.goal_bias.extra` (0 = off): the author's spawn-bias weight (S-38).
var goal_bias_extra: int = 0
var errors: PackedStringArray = PackedStringArray()


static func from_dict(d: Dictionary, rules: RulesConfig) -> LevelData:
	var lv := LevelData.new()
	lv._parse(d, rules)
	return lv


func is_valid() -> bool:
	return errors.is_empty()


func _parse(d: Dictionary, rules: RulesConfig) -> void:
	format_version = int(d.get("format_version", -1))
	if not FORMAT_VERSIONS.has(format_version):
		errors.append("format_version must be one of %s" % str(FORMAT_VERSIONS))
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
	_parse_assist(d)
	_parse_goal_bias(spawn, rules)
	var blk: Dictionary = d.get("blockers", {})
	for row in blk.get("floor", []):
		floor_grid.append(str(row))
	for lk in blk.get("locks", []):
		locks.append(_cell(lk))
	for v in blk.get("vines", []):
		vines.append(_cell(v))
	if blk.has("vine_cap"):
		vine_cap = int(blk["vine_cap"])
	if spawn.has("ingredients"):
		var si: Dictionary = spawn["ingredients"]
		has_ing_spawn = true
		for e in si.get("schedule", []):
			ing_schedule.append({"after_move": int(e.get("after_move", 0)), "x": int(e.get("x", -1)),
					"item": int(e.get("item", 0))})
		if si.has("max_on_board"):
			ing_max = int(si["max_on_board"])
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
	var v3 := uses_v3()
	if v3 and format_version != 3:
		errors.append("ingredients / Grapevine / drop_ingredient / vine_limit need format_version 3 (S-23)")
	if v3 and not rules.feature_blockers:
		errors.append("ingredients and vines present while features.blockers is false (S-20)")
	_check_m2_content(rules)
	_check_v3_content(rules)


func is_tutorial() -> bool:
	return tutorial_id != "" or band == "tutorial"


## S-38 (level-format v4): extra 0..spawn_bias.extra_max; a non-zero extra needs a collect_tile goal
## and is refused on tutorial / breather levels.
func _parse_goal_bias(spawn: Dictionary, rules: RulesConfig) -> void:
	if not spawn.has("goal_bias"):
		return
	var gb: Variant = spawn["goal_bias"]
	if typeof(gb) != TYPE_DICTIONARY:
		errors.append("spawn.goal_bias must be an object (S-38)")
		return
	var ex: Variant = (gb as Dictionary).get("extra", 0)
	if typeof(ex) != TYPE_INT and typeof(ex) != TYPE_FLOAT:
		errors.append("spawn.goal_bias.extra must be a number (S-38)")
		return
	goal_bias_extra = int(ex)
	if goal_bias_extra < 0 or goal_bias_extra > rules.spawn_bias_extra_max:
		errors.append("spawn.goal_bias.extra must be 0..%d (S-38)" % rules.spawn_bias_extra_max)
	if goal_bias_extra != 0:
		var has_collect := false
		for g in goals:
			if g["type"] == "collect_tile":
				has_collect = true
		if not has_collect:
			errors.append("spawn.goal_bias needs a collect_tile goal (S-38)")
		if band == "tutorial" or band == "breather" or tutorial_id != "":
			errors.append("spawn.goal_bias is not allowed on tutorial / breather levels (S-38)")


func _parse_assist(d: Dictionary) -> void:
	if not d.has("assist"):
		assist_enabled = not is_tutorial()
		return
	has_assist_block = true
	if typeof(d["assist"]) != TYPE_DICTIONARY:
		errors.append("assist must be an object (R-325)")
		assist_enabled = false
		return
	var a: Dictionary = d["assist"]
	var en: Variant = a.get("enabled", true)
	if typeof(en) != TYPE_BOOL:
		errors.append("assist.enabled must be true or false (R-325)")
		en = false
	if is_tutorial() and en == true and a.has("enabled"):
		errors.append("assist.enabled must be false on tutorial levels (R-325)")
	assist_enabled = en == true and not is_tutorial()
	var seeds: Variant = a.get("seeds", [])
	if typeof(seeds) != TYPE_ARRAY:
		errors.append("assist.seeds must be a list (R-325)")
		return
	for e in seeds:
		if typeof(e) != TYPE_DICTIONARY or not (e as Dictionary).has("seed") or not (e as Dictionary).has("rate"):
			errors.append("assist.seeds entries need seed and rate (R-325)")
			continue
		var rate := float(e["rate"])
		if rate < 0.0 or rate > 1.0:
			errors.append("assist.seeds rate %s outside 0..1 (R-325)" % str(e["rate"]))
		assist_seeds.append({"seed": int(e["seed"]), "rate": rate})


## The M2 fields the client relies on (level-format.md S-04..S-06); the designer's validator
## remains the full check.
func _check_m2_content(rules: RulesConfig) -> void:
	if not floor_grid.is_empty():
		if floor_grid.size() != rows:
			errors.append("blockers.floor must have %d rows (S-04)" % rows)
		for y in mini(floor_grid.size(), rows):
			var row := floor_grid[y]
			if row.length() != cols:
				errors.append("blockers.floor row %d must have %d columns (S-04)" % [y, cols])
				continue
			for x in cols:
				var ch := row[x]
				if ch == ".":
					continue
				if not ch.is_valid_int() or int(ch) < 1 or int(ch) > rules.floor_max_hp:
					errors.append("blockers.floor (%d,%d) must be . or 1..%d (S-04)" % [x, y, rules.floor_max_hp])
				elif y < grid.size() and grid[y][x] == ".":
					errors.append("blockers.floor (%d,%d) on a hole (S-04)" % [x, y])
	var seen: Dictionary = {}
	for lk in locks:
		if not _in_grid(lk) or not ("?123456".contains(grid[lk.y][lk.x])):
			errors.append("lock (%d,%d) must be on a ? or fixed-tile cell (S-05)" % [lk.x, lk.y])
		if seen.has(lk):
			errors.append("duplicate lock (%d,%d) (S-05)" % [lk.x, lk.y])
		seen[lk] = true
	for p in pieces:
		var c := Vector2i(int(p["x"]), int(p["y"]))
		var sp: String = p["special"]
		if not Piece.SPECIALS.has(sp):
			errors.append("preset piece (%d,%d): unknown special '%s' (S-06)" % [c.x, c.y, sp])
		if not _in_grid(c) or grid[c.y][c.x] != "?":
			errors.append("preset piece (%d,%d) must be on a ? cell (S-06)" % [c.x, c.y])
		if sp == Piece.BURST:
			if int(p["kind"]) != 0:
				errors.append("preset color_burst (%d,%d) has no kind (S-06)" % [c.x, c.y])
		elif not tile_pool.has(int(p["kind"])):
			errors.append("preset piece (%d,%d) kind must be in tile_pool (S-06)" % [c.x, c.y])


## Does the file use any v3 feature (S-23)?
func uses_v3() -> bool:
	if has_ing_spawn or not vines.is_empty() or vine_cap >= 0:
		return true
	for row in grid:
		for ch in row:
			if INGREDIENT_CHARS.contains(ch):
				return true
	for g in goals:
		if g["type"] in ["drop_ingredient", "vine_limit"]:
			return true
		if g["type"] == "clear_blocker" and g.get("blocker", "") == "vine":
			return true
	return false


## The v3 fields the client relies on (S-25, S-26, S-30 basics, goal shapes); the designer's
## validator remains the full check.
func _check_v3_content(rules: RulesConfig) -> void:
	for g in goals:
		var t: String = g["type"]
		if not GOAL_TYPES.has(t):
			errors.append("unknown goal type '%s'" % t)
		elif t == "clear_blocker" and not BLOCKER_GOALS.has(str(g.get("blocker", ""))):
			errors.append("clear_blocker: unknown blocker '%s'" % str(g.get("blocker", "")))
		elif t == "drop_ingredient" and g.has("item") and (int(g["item"]) < 1 or int(g["item"]) > ITEM_MAX):
			errors.append("drop_ingredient.item must be 1..%d" % ITEM_MAX)
		elif t == "vine_limit":
			if not g.has("max"):
				errors.append("vine_limit needs max")
			elif vines.is_empty():
				errors.append("vine_limit needs blockers.vines (S-30)")
	var seen: Dictionary = {}
	for v in vines:
		if not _in_grid(v) or not ("?123456".contains(grid[v.y][v.x])):
			errors.append("vine (%d,%d) must be on a ? or fixed-tile cell (S-25)" % [v.x, v.y])
		if seen.has(v) or locks.has(v):
			errors.append("vine (%d,%d) overlaps another vine or a lock (S-25)" % [v.x, v.y])
		seen[v] = true
	if vine_cap >= 0 and vines.is_empty():
		errors.append("vine_cap without blockers.vines (S-25)")
	if not vines.is_empty() and vines.size() > effective_vine_cap(rules):
		errors.append("%d initial vines exceed vine_cap %d (S-25)" % [vines.size(), effective_vine_cap(rules)])
	for e in ing_schedule:
		var x: int = e["x"]
		if x < 0 or x >= cols:
			errors.append("spawn.ingredients: column %d outside the board (S-26)" % x)
		if int(e["item"]) < 1 or int(e["item"]) > ITEM_MAX:
			errors.append("spawn.ingredients: item must be 1..%d" % ITEM_MAX)
		if int(e["after_move"]) < 0:
			errors.append("spawn.ingredients: after_move must be >= 0")
	if has_ing_spawn and ing_max == 0:
		errors.append("spawn.ingredients.max_on_board must be >= 1")


func effective_vine_cap(rules: RulesConfig) -> int:
	return vine_cap if vine_cap >= 0 else rules.vine_cap_default


func effective_ing_max(rules: RulesConfig) -> int:
	return ing_max if ing_max >= 0 else rules.ingredient_max_on_board_default


func _in_grid(c: Vector2i) -> bool:
	return c.y >= 0 and c.y < grid.size() and c.x >= 0 and c.x < grid[c.y].length()


static func _normalise_goal(g: Dictionary) -> Dictionary:
	var out: Dictionary = {"type": str(g.get("type", ""))}
	for key in ["target", "kind", "count", "item", "max"]:
		if g.has(key):
			out[key] = int(g[key])
	if g.has("blocker"):
		out["blocker"] = str(g["blocker"])
	return out


static func _cell(v: Variant) -> Vector2i:
	if typeof(v) == TYPE_DICTIONARY:
		return Vector2i(int(v["x"]), int(v["y"]))
	return Vector2i(int(v[0]), int(v[1]))
