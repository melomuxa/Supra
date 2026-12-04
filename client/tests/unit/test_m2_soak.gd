extends GutTest
## M2 soak: every level with specials, boosters and blockers on, random swaps / whips / winds,
## invariants after EVERY command (R-007 with squares, ids unique, kinds in the pool, specials
## keep a pool kind, moves never negative; obstacles.md: vines <= cap, no ingredient left on a
## bottom cell, ingredients keep an item) and a seeded replay giving the identical event list.

const H := preload("res://tests/unit/m3_helper.gd")

const GAMES_PER_LEVEL := 3
const MAX_COMMANDS := 45
const POLICY_SEED := 20261204


func _check(g: Match3Game, pool: Array[int]) -> Array[String]:
	var bad: Array[String] = []
	var ids: Dictionary = {}
	for c in g.board.cells:
		var p := g.piece(c)
		if p == null:
			bad.append("empty playable cell %s" % str(c))
			continue
		if ids.has(p.id):
			bad.append("duplicate id %d" % p.id)
		ids[p.id] = true
		if p.special == Piece.BURST:
			if p.kind != 0:
				bad.append("burst with kind %d" % p.kind)
		elif p.ing > 0:
			if p.kind != 0 or p.ing > LevelData.ITEM_MAX or p.vine or p.is_special():
				bad.append("bad ingredient at %s" % str(c))
		elif not p.is_crate() and not pool.has(p.kind):
			bad.append("kind %d outside pool at %s" % [p.kind, str(c)])
	if g.board.has_match(true):
		bad.append("board not stable (run or square left)")
	if g.vine_on and g.vine_count() > g.vine_cap:
		bad.append("vines %d over cap %d" % [g.vine_count(), g.vine_cap])
	if not g.vine_on and g.vine_count() > 0:
		bad.append("vines without Grapevine")
	for x in g.board.cols:
		for seg in g.board.segments(x):
			var q := g.board.at(x, seg.y)
			if q != null and q.ing > 0:
				bad.append("ingredient left on the bottom cell of column %d" % x)
	if g.moves_left < 0:
		bad.append("negative moves")
	if g.is_playing() and not g.has_valid_move():
		bad.append("playing without a valid move")
	return bad


## One seeded game; returns the concatenated event types+seq as a fingerprint.
func _play(lv: LevelData, seed_value: int, policy_seed: int, bad: Array[String]) -> String:
	var g := Match3Game.new(H.rules_m2())
	var fp := PackedStringArray()
	fp.append(JSON.stringify(H.normalise(g.start(lv, seed_value))))
	var rng := RandomNumberGenerator.new()
	rng.seed = policy_seed
	for i in MAX_COMMANDS:
		if not g.is_playing():
			break
		var ev: Array[Dictionary]
		var r := rng.randi_range(0, 9)
		if r == 0:
			ev = g.wind()
		elif r == 1:
			ev = g.whip(g.board.cells[rng.randi_range(0, g.board.cells.size() - 1)])
		else:
			var legal := g.legal_swaps()
			var mv: Array = legal[rng.randi_range(0, legal.size() - 1)]
			ev = g.swap(mv[0], mv[1])
		fp.append(JSON.stringify(H.normalise(ev)))
		for b in _check(g, lv.tile_pool):
			bad.append("%s seed %d cmd %d: %s" % [lv.id, seed_value, i, b])
		if g.cascade_guard_tripped:
			bad.append("%s seed %d: cascade guard tripped" % [lv.id, seed_value])
	return "\n".join(fp)


func test_m2_soak_all_levels_invariants_and_replay() -> void:
	var bad: Array[String] = []
	var games := 0
	for entry in DataLoader.list_levels():
		var lv := DataLoader.load_level(entry["path"], H.rules_m2())
		for k in GAMES_PER_LEVEL:
			var seed_value := lv.seed + 7919 * k
			var a := _play(lv, seed_value, POLICY_SEED + k, bad)
			if k == 0:
				var b := _play(lv, seed_value, POLICY_SEED + k, [] as Array[String])
				assert_eq(a.md5_text(), b.md5_text(), "%s: seeded replay reproduces the event list" % lv.id)
			games += 1
	assert_eq(bad.size(), 0, "\n".join(bad.slice(0, 10)))
	gut.p("M2 soak: %d games" % games)
