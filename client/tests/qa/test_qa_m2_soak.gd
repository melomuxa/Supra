extends GutTest
## QA M2 soak (heavier than the developer's test_m2_soak.gd): every level with specials, boosters and
## blockers on, 20 seeds each, up to 70 commands per game (random legal swaps, 10 % Whip, 8 % Wind),
## invariants after EVERY command, plus counts proving the obstacle code paths were exercised.
## Seeds are fixed, so a failure always reproduces. covers: R-007 R-124 R-142 R-213 R-233 R-235

const H := preload("res://tests/unit/m3_helper.gd")

const GAMES_PER_LEVEL := 20
const MAX_COMMANDS := 70
const POLICY_SEED := 77031204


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
				bad.append("burst with a kind")
		elif p.ing > 0:
			if p.kind != 0 or p.vine or p.is_special() or p.locked:
				bad.append("bad ingredient at %s" % str(c))
		elif p.is_crate():
			if p.hp < 1 or p.hp > 3:
				bad.append("crate hp %d" % p.hp)
		elif not pool.has(p.kind):
			bad.append("kind %d outside pool" % p.kind)
		if p.vine and (p.is_special() or p.locked or p.is_crate() or p.ing > 0):
			bad.append("vine on a non-plain piece at %s" % str(c))
	if g.board.has_match(true):
		bad.append("board not stable")
	if g.vine_count() > maxi(g.vine_cap, 0) and g.vine_on:
		bad.append("vines %d over cap %d" % [g.vine_count(), g.vine_cap])
	for x in g.board.cols:
		for seg in g.board.segments(x):
			var q := g.board.at(x, seg.y)
			if q != null and q.ing > 0:
				bad.append("ingredient resting on a segment bottom (col %d)" % x)
	if g.moves_left < 0:
		bad.append("negative moves")
	if g.is_playing() and not g.has_valid_move():
		bad.append("playing without a valid move (soft-lock)")
	if g.cascade_guard_tripped:
		bad.append("cascade guard tripped")
	return bad


func test_QA_m2_soak_every_level() -> void:
	var bad: Array[String] = []
	var totals := {"games": 0, "commands": 0, "wins": 0, "lost": 0, "unfinished": 0, "shuffles": 0,
			"vine_spread": 0, "vine_cut": 0, "ingredient_dropped": 0, "combos": 0, "whip": 0, "wind": 0,
			"rejected": 0}
	var t0 := Time.get_ticks_msec()
	for entry in DataLoader.list_levels():
		var lv := DataLoader.load_level(entry["path"], H.rules_m2())
		for k in GAMES_PER_LEVEL:
			var g := Match3Game.new(H.rules_m2())
			g.start(lv, lv.seed + 104729 * k)
			var rng := RandomNumberGenerator.new()
			rng.seed = POLICY_SEED + k * 31 + lv.seed
			var n := 0
			while g.is_playing() and n < MAX_COMMANDS:
				var r := rng.randi_range(0, 99)
				var ev: Array[Dictionary]
				if r < 8:
					ev = g.wind()
					totals["wind"] += 1
				elif r < 18:
					ev = g.whip(g.board.cells[rng.randi_range(0, g.board.cells.size() - 1)])
					totals["whip"] += 1
				else:
					var legal := g.legal_swaps()
					if legal.is_empty():
						bad.append("%s game %d: playing with no legal swap" % [lv.id, k])
						break
					var mv: Array = legal[rng.randi_range(0, legal.size() - 1)]
					ev = g.swap(mv[0], mv[1])
				n += 1
				for e in ev:
					match e["type"]:
						"shuffled": totals["shuffles"] += 1
						"vine_spread": totals["vine_spread"] += 1
						"ingredient_dropped": totals["ingredient_dropped"] += 1
						"combo_activated": totals["combos"] += 1
						"swap_rejected", "booster_rejected": totals["rejected"] += 1
						"blocker_cleared":
							if e["blocker"] == "vine":
								totals["vine_cut"] += 1
				for b in _check(g, lv.tile_pool):
					bad.append("%s game %d cmd %d: %s" % [lv.id, k, n, b])
				if bad.size() > 20:
					break
			totals["games"] += 1
			totals["commands"] += n
			if g.status == "won":
				totals["wins"] += 1
			elif g.status == "lost":
				totals["lost"] += 1
			else:
				totals["unfinished"] += 1
	gut.p("QA M2 SOAK %s, %d ms" % [str(totals), Time.get_ticks_msec() - t0])
	assert_eq(bad.size(), 0, "\n".join(bad.slice(0, 10)))
	assert_gt(totals["vine_spread"], 0, "the Grapevine code path ran")
	assert_gt(totals["ingredient_dropped"], 0, "the ingredient exit ran")
	assert_gt(totals["combos"], 0, "combos ran")
