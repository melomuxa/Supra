extends GutTest
## QA soak: thousands of turns over all M1 levels, invariants checked after EVERY turn.
## covers: R-007 R-013 R-124 R-140 R-144 (TECHNICAL_PLAN §2a systems 1, 2, 5)
## Runs with explicit M1 rules (rules.json ships the M2 gates on since 2026-12-04); the M2 levels
## and rules are soaked by tests/unit/test_m2_soak.gd. Tunables are at the top.
## Runtime is reported, not asserted tightly: a loaded CI machine took 70 s for a ~40 s run, so
## only a generous hang guard (SOAK_HANG_GUARD_MS) can fail the test.

const H := preload("res://tests/unit/m3_helper.gd")

const GAMES_PER_LEVEL := 40
const MAX_TURNS := 120
const POLICY_SEED := 20261204
## Fails only on something pathological (a hang / quadratic blow-up), never on machine load.
const SOAK_HANG_GUARD_MS := 300000

## M1 rules: every gate off, whatever rules.json ships with.
static var _r1: RulesConfig = null


static func _m1() -> RulesConfig:
	if _r1 == null:
		_r1 = H.rules().with_features(false, false, false)
	return _r1


## The M1 levels: every level file that is valid under M1 rules (no blockers, no v3 content).
static func _m1_levels() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry in DataLoader.list_levels():
		var d: Dictionary = DataLoader.read_json(entry["path"])
		if LevelData.from_dict(d, _m1()).is_valid():
			out.append(entry)
	return out


## Returns a list of violations ("" list = clean). Checks one finished turn.
func _check(g: Match3Game, events: Array[Dictionary], prev_score: int, pool: Array[int]) -> Array[String]:
	var bad: Array[String] = []
	var ids: Dictionary = {}
	for y in g.board.rows:
		for x in g.board.cols:
			var p := g.board.at(x, y)
			if g.board.is_playable(x, y):
				if p == null:
					bad.append("empty playable cell %d,%d" % [x, y])
					continue
				if ids.has(p.id):
					bad.append("duplicate id %d" % p.id)
				ids[p.id] = true
				if not p.is_crate() and p.special == "" and not (p.kind in pool):
					bad.append("kind %d outside pool at %d,%d" % [p.kind, x, y])
				if p.special != "":
					bad.append("special %s exists in M1" % p.special)
			elif p != null:
				bad.append("piece in hole %d,%d" % [x, y])
	if g.board.has_match(false):
		bad.append("match on settled board")
	if g.moves_left < 0:
		bad.append("moves_left negative: %d" % g.moves_left)
	if g.score < prev_score:
		bad.append("score went down")
	var types := H.types(events)
	if g.status == "playing":
		if not g.has_valid_move():
			bad.append("playing with no valid move and no shuffle fix")
		if types.is_empty() or types[types.size() - 1] != "input_ready":
			bad.append("playing turn must end with input_ready")
	else:
		if "input_ready" in types:
			bad.append("input_ready after the level ended")
	if "no_moves" in types and not ("shuffled" in types):
		bad.append("no_moves without shuffled")
	var last_seq := 0
	for e in events:
		if int(e["seq"]) <= last_seq:
			bad.append("event seq not increasing")
			break
		last_seq = int(e["seq"])
	if g.status == "won" and not Goals.all_done(g.goals):
		bad.append("won with open goals")
	if g.status == "lost" and Goals.all_done(g.goals):
		bad.append("lost with all goals done")
	return bad


## Plays one game. Policy mixes: random legal swap / hint / occasional rejected swap.
## Returns {turns, moves: Array of [fx,fy,tx,ty] (accepted + rejected), hash, status, shuffles}
func _play(path: String, seed_override: int, policy_seed: int) -> Dictionary:
	var lv := DataLoader.load_level(path, _m1())
	var g := Match3Game.new(_m1())
	var all: Array = g.start(lv, seed_override)
	assert_ne(g.status, "invalid", path)
	var pick := RandomNumberGenerator.new()
	pick.seed = policy_seed
	var moves: Array = []
	var shuffles := 0
	var turns := 0
	var continued := false
	while turns < MAX_TURNS:
		if g.status == "lost" and not continued:
			continued = true
			moves.append(["continue"])
			all.append_array(g.continue_level())
			continue
		if g.status != "playing":
			break
		var mv: Array
		var r := pick.randi() % 10
		var legal := g.legal_swaps()
		if r == 0:
			# deliberately try an arbitrary pair; may be rejected, must change nothing
			var c: Vector2i = g.board.cells[pick.randi() % g.board.cells.size()]
			mv = [c, Vector2i(c.x + 1, c.y)]
		elif r <= 2:
			mv = g.hint()
		else:
			mv = legal[pick.randi() % legal.size()]
		var prev_score := g.score
		var snap_before := H.ascii(g)
		var moves_before := g.moves_left
		var ev := g.swap(mv[0], mv[1])
		moves.append([mv[0].x, mv[0].y, mv[1].x, mv[1].y])
		all.append_array(ev)
		if H.ev(ev, "swap_rejected").size() > 0:
			if H.ascii(g) != snap_before or g.moves_left != moves_before:
				fail_test("rejected swap changed state on %s" % path)
			continue
		turns += 1
		shuffles += H.ev(ev, "shuffled").size()
		var bad := _check(g, ev, prev_score, g.pool)
		if not bad.is_empty():
			fail_test("%s seed %d turn %d: %s" % [path, seed_override, turns, "; ".join(bad)])
			break
	return {"turns": turns, "moves": moves, "status": g.status, "shuffles": shuffles,
			"hash": JSON.stringify(all).md5_text(), "score": g.score}


func _replay(path: String, seed_override: int, moves: Array) -> String:
	var lv := DataLoader.load_level(path, _m1())
	var g := Match3Game.new(_m1())
	var all: Array = g.start(lv, seed_override)
	for m in moves:
		if m[0] is String:
			all.append_array(g.continue_level())
		else:
			all.append_array(g.swap(Vector2i(m[0], m[1]), Vector2i(m[2], m[3])))
	return JSON.stringify(all).md5_text()


func test_soak_all_levels_invariants_and_replay() -> void:
	var levels := _m1_levels()
	assert_true(levels.size() >= 10, "the 10 M1 levels")
	var total_turns := 0
	var total_shuffles := 0
	var wins := 0
	var games := 0
	var t0 := Time.get_ticks_msec()
	for entry in levels:
		var path: String = entry["path"]
		var lv := DataLoader.load_level(path, _m1())
		for i in GAMES_PER_LEVEL:
			# game 0 = the shipped seed, the rest = other seeds
			var sd: int = lv.seed if i == 0 else lv.seed * 7919 + i * 104729
			var res := _play(path, sd, POLICY_SEED + i)
			games += 1
			total_turns += int(res["turns"])
			total_shuffles += int(res["shuffles"])
			if res["status"] == "won":
				wins += 1
			if i < 3:
				assert_eq(_replay(path, sd, res["moves"]), res["hash"],
						"replay mismatch %s seed %d" % [path, sd])
	var ms := Time.get_ticks_msec() - t0
	gut.p("SOAK: %d games, %d turns, %d shuffles, %d wins, %d ms" % [games, total_turns, total_shuffles, wins, ms])
	assert_gt(total_turns, 3000, "soak must exercise thousands of turns")
	assert_lt(ms, SOAK_HANG_GUARD_MS, "soak hang guard (runtime is reported above, not budgeted)")


## Forced shuffle pressure: tiny 4-kind boards deadlock often; invariants must hold every time.
func test_soak_deadlock_prone_small_boards() -> void:
	var shuffles := 0
	for s in 150:
		var lv := H.level_dict(4, 4, [1, 2, 3, 4, 5, 6], 500 + s, {"moves": 40})
		lv["goals"] = [{"type": "score", "target": 1000000000}]
		var g := H.game_from_level(lv, -1, _m1())
		if g.status == "invalid":
			continue
		var pick := RandomNumberGenerator.new()
		pick.seed = s
		for t in 40:
			if g.status != "playing":
				break
			var legal := g.legal_swaps()
			var m: Array = legal[pick.randi() % legal.size()]
			var prev := g.score
			var ev := g.swap(m[0], m[1])
			shuffles += H.ev(ev, "shuffled").size()
			var bad := _check(g, ev, prev, g.pool)
			if not bad.is_empty():
				fail_test("4x4 seed %d turn %d: %s" % [500 + s, t, "; ".join(bad)])
				return
	gut.p("SOAK small boards: %d shuffles" % shuffles)
	assert_gt(shuffles, 0, "expected at least one shuffle on 4x4 6-kind boards")
