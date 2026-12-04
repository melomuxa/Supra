extends RefCounted
## Test helpers mirroring docs/design/tools/test_rules.py (Game.from_ascii, pattern, ev).

const NO_MATCH_CHECKER: Array[String] = [
	"1 2 1 2 1", "3 4 3 4 3", "1 2 1 2 1", "3 4 3 4 3", "1 2 1 2 1"]

## row 2 can become 1 1 1 2 3 by swapping (2,2)<->(3,2)
const B3: Array[String] = [
	"2 3 4 2 3",
	"3 4 2 3 4",
	"1 1 2 1 3",
	"4 2 3 4 2",
	"2 3 4 2 3"]

static var _rules: RulesConfig = null


static func rules() -> RulesConfig:
	if _rules == null:
		_rules = DataLoader.load_rules()
	return _rules


static func piece_score() -> int:
	return rules().score_piece


## Tokens: '.' hole, '3' tile, '3H' '3V' '3B' '3F' specials of kind 3, '*' color_burst,
## 'c2' crate hp 2, '3!' locked tile. Options: pool, goals, moves, seed, script, refill,
## weights, rules, stars ([two, three]).
static func from_ascii(rows: Array, opts: Dictionary = {}) -> Match3Game:
	var r: RulesConfig = opts.get("rules", rules())
	var g := Match3Game.new(r)
	var toks: Array = []
	for row in rows:
		toks.append(str(row).split(" ", false))
	var nrows := toks.size()
	var ncols: int = (toks[0] as PackedStringArray).size()
	var mask := PackedByteArray()
	for y in nrows:
		for x in ncols:
			mask.append(0 if toks[y][x] == "." else 1)
	g.board = Board.new(ncols, nrows, mask)
	g.level_id = "test"
	var pool: Array[int] = []
	for k in opts.get("pool", [1, 2, 3, 4]):
		pool.append(int(k))
	g.pool = pool
	var w: Array[int] = []
	for k in opts.get("weights", []):
		w.append(int(k))
	g.weights = w
	g.seed = int(opts.get("seed", 1))
	g.init_rngs()
	g.refill_mode = str(opts.get("refill", "random"))
	g.moves_left = int(opts.get("moves", 20))
	var stars: Array = opts.get("stars", [-1, -1])
	g.star_two = int(stars[0])
	g.star_three = int(stars[1])
	for y in nrows:
		for x in ncols:
			var t: String = toks[y][x]
			var c := Vector2i(x, y)
			if t == ".":
				continue
			if t == "*":
				g.board.put(c, g.new_piece(0, "color_burst"))
			elif t.begins_with("c"):
				g.board.put(c, g.new_piece(0, "", int(t.substr(1))))
			elif t.ends_with("!"):
				g.board.put(c, g.new_piece(int(t.left(-1)), "", 0, true))
			elif t.right(1) in ["H", "V", "B", "F"]:
				var sp: String = {"H": "line_h", "V": "line_v", "B": "bomb", "F": "falcon"}[t.right(1)]
				g.board.put(c, g.new_piece(int(t.left(-1)), sp))
			else:
				g.board.put(c, g.new_piece(int(t)))
	var goal_list: Array[Dictionary] = []
	for gd in opts.get("goals", [{"type": "score", "target": 1000000000}]):
		goal_list.append(gd)
	g.goals = Goals.make(goal_list, g.board)
	if opts.has("script"):
		var s: Array[int] = []
		for k in opts["script"]:
			s.append(int(k))
		g.set_refill_script(s)
	return g


## n x n board, kind = (x + 2y) % 4 + 1: no runs possible. specials: {Vector2i: token}.
static func pattern(n: int, specials: Dictionary = {}) -> Array[String]:
	var rows: Array[String] = []
	for y in n:
		var row := PackedStringArray()
		for x in n:
			var c := Vector2i(x, y)
			row.append(str(specials[c]) if specials.has(c) else str((x + 2 * y) % 4 + 1))
		rows.append(" ".join(row))
	return rows


## Script [1, 2, 3, 4, 1, 2, ...] of length n.
static func cycle_script(n: int) -> Array[int]:
	var s: Array[int] = []
	for i in n:
		s.append((i % 4) + 1)
	return s


static func ev(events: Array[Dictionary], type: String) -> Array[Dictionary]:
	return EventLog.of_type(events, type)


static func types(events: Array[Dictionary]) -> Array[String]:
	var out: Array[String] = []
	for e in events:
		out.append(str(e["type"]))
	return out


static func ascii(g: Match3Game) -> Array[String]:
	var out: Array[String] = []
	for row in g.board.ascii():
		out.append(row)
	return out


static func level_dict(cols: int, rows: int, pool: Array, seed_value: int, extra: Dictionary = {}) -> Dictionary:
	var grid: Array = []
	for _y in rows:
		grid.append("?".repeat(cols))
	var d := {"format_version": 2, "id": "t", "seed": seed_value,
			"board": {"cols": cols, "rows": rows, "grid": grid},
			"tile_pool": pool, "moves": 20, "goals": [{"type": "score", "target": 100}]}
	d.merge(extra, true)
	return d


static func game_from_level(d: Dictionary, seed_override: int = -1) -> Match3Game:
	var lv := LevelData.from_dict(d, rules())
	var g := Match3Game.new(rules())
	g.start(lv, seed_override)
	return g


static func runs_count(g: Match3Game) -> int:
	return g.board.find_runs().size()


## Run every event through JSON so numbers/arrays compare like data parsed from a file.
static func normalise(v: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(v))


## First difference between `expected` and `actual` ("" if `expected` is contained in `actual`).
## Dictionaries: every expected key must exist and match (extra actual keys are allowed).
static func subset_diff(expected: Variant, actual: Variant, path: String = "$") -> String:
	if typeof(expected) == TYPE_DICTIONARY:
		if typeof(actual) != TYPE_DICTIONARY:
			return "%s: expected object, got %s" % [path, str(actual)]
		for k in expected:
			if not (actual as Dictionary).has(k):
				return "%s.%s: missing" % [path, k]
			var d := subset_diff(expected[k], actual[k], "%s.%s" % [path, k])
			if d != "":
				return d
		return ""
	if typeof(expected) == TYPE_ARRAY:
		if typeof(actual) != TYPE_ARRAY or (actual as Array).size() != (expected as Array).size():
			return "%s: expected %s, got %s" % [path, str(expected), str(actual)]
		for i in (expected as Array).size():
			var d := subset_diff(expected[i], actual[i], "%s[%d]" % [path, i])
			if d != "":
				return d
		return ""
	if typeof(expected) in [TYPE_INT, TYPE_FLOAT] and typeof(actual) in [TYPE_INT, TYPE_FLOAT]:
		return "" if float(expected) == float(actual) else "%s: expected %s, got %s" % [path, str(expected), str(actual)]
	if typeof(expected) != typeof(actual):
		return "%s: expected %s, got %s" % [path, str(expected), str(actual)]
	return "" if expected == actual else "%s: expected %s, got %s" % [path, str(expected), str(actual)]
