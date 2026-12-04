extends GutTest
## obstacles.md (M2 wave 2): Clay Qvevri (R-200..R-203), ingredients / River Cobblestone
## (R-210..R-219), Grapevine (R-230..R-243) and the shuffle payload (T-131, D-219).
## Ports of docs/design/tools/test_rules.py TestObstacles, ids kept.

const H := preload("res://tests/unit/m3_helper.gd")


func _c(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)


func _script() -> Array[int]:
	return H.cycle_script(400)


## The reference's vine_game(): 7x7 checker with two crafted horizontal swaps at the top
## ((2,0)<->(3,0) and (2,2)<->(3,2) each make a 3-run far from the vines) and vines bottom right.
func _vine_game(vine_cells: Array = [Vector2i(5, 6)], goals: Array = [], cap: int = 8,
		extra: Dictionary = {}) -> Match3Game:
	var toks := {_c(1, 0): "1", _c(2, 0): "3", _c(3, 0): "1", _c(4, 0): "1",
			_c(1, 2): "1", _c(2, 2): "3", _c(3, 2): "1", _c(4, 2): "1"}
	for c: Vector2i in vine_cells:
		toks[c] = "%d~" % ((c.x + 2 * c.y) % 4 + 1)
	toks.merge(extra, true)
	var opts := {"vine_cap": cap, "seed": 7, "script": _script()}
	if not goals.is_empty():
		opts["goals"] = goals
	return H.m2(H.pattern(7, toks), opts)


func _cells(v: Variant) -> Array:
	var out: Array = []
	for c: Vector2i in v:
		out.append([c.x, c.y])
	return out


func _cleared(e: Array[Dictionary]) -> int:
	var n := 0
	for c in H.ev(e, "tiles_cleared"):
		n += (c["tiles"] as Array).size()
	return n


func _vine_cuts(e: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d in H.ev(e, "blocker_cleared"):
		if d["blocker"] == "vine":
			out.append(d)
	return out


# ------------------------------------------------------------------ Clay Qvevri

func test_T200_qvevri_is_a_hp2_crate_from_grid_char_b() -> void:
	var grid: Array = []
	for y in 8:
		grid.append("???b???" if y == 3 else "???????")
	var d := H.level_dict(7, 8, [1, 2, 3, 4], 5, {"board": {"cols": 7, "rows": 8, "grid": grid},
			"goals": [{"type": "clear_blocker", "blocker": "crate"}]})
	var g := H.game_from_level(d, -1, H.rules_m2())
	assert_eq(g.status, "playing")
	assert_eq(g.piece(_c(3, 3)).hp, 2)
	assert_eq(int(g.goals[0]["count"]), 1)


func test_T201_qvevri_needs_two_separate_steps() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 3): "c2"}), {"script": _script(),
			"goals": [{"type": "clear_blocker", "blocker": "crate"}]})
	var e1 := g.whip(_c(3, 2))
	var hp: Array = []
	for d in H.ev(e1, "blocker_damaged"):
		hp.append(int(d["hp_after"]))
	assert_eq(hp, [1])
	assert_eq(g.status, "playing")
	var e2 := g.whip(_c(3, 4))
	assert_eq(H.ev(e2, "blocker_cleared").size(), 1)
	assert_eq(g.status, "won")


func test_T202_qvevri_swap_match_next_to_it_hits_once() -> void:
	var rows := ["2 3 4 2 3", "3 1 2 3 4", "4 1 c2 4 2", "1 4 1 3 4", "2 3 4 2 3"]
	var g := H.m2(rows, {"script": _script(), "goals": [{"type": "clear_blocker", "blocker": "crate"}]})
	var e := g.swap(_c(0, 3), _c(1, 3))
	var hp: Array = []
	for d in H.ev(e, "blocker_damaged"):
		hp.append(int(d["hp_after"]))
	assert_eq(hp, [1])
	assert_eq(g.piece(_c(2, 2)).hp, 1)


# ------------------------------------------------------------------ ingredients

func test_T210_ingredient_is_not_matchable_but_can_be_swapped_sideways() -> void:
	var g := H.m2(H.pattern(7, {_c(2, 3): "i1", _c(3, 3): "i1", _c(4, 3): "i1"}), {"script": _script()})
	assert_eq(g.board.find_runs().size(), 0)
	assert_eq(g.board.find_squares().size(), 0)
	assert_eq(g.swap_reason(_c(2, 3), _c(2, 4)), "no_match", "nothing for the tile to match")
	var rows := ["2 3 4 2 3", "3 4 2 3 4", "1 i1 1 2 3", "4 1 3 4 2", "2 3 4 2 3"]
	g = H.m2(rows, {"script": _script()})
	assert_eq(g.swap_reason(_c(1, 2), _c(1, 3)), "", "the 1 moves up and completes 1-1-1")
	g.swap(_c(1, 2), _c(1, 3))
	assert_eq(g.turn, 1)


func test_T211_burst_plus_ingredient_is_rejected() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 3): "*", _c(4, 3): "i1"}), {"script": _script()})
	assert_eq(g.swap_reason(_c(3, 3), _c(4, 3)), "no_match")
	g = H.m2(H.pattern(7, {_c(3, 3): "2H", _c(4, 3): "i1"}), {"script": _script()})
	assert_eq(g.swap_reason(_c(3, 3), _c(4, 3)), "no_match", "a special + ingredient is no combo")


func test_T212_ingredient_is_immune_to_every_effect_and_to_the_whip() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 3): "i1", _c(2, 3): "1B"}), {"script": _script()})
	var rej := H.ev(g.whip(_c(3, 3)), "booster_rejected")
	assert_eq(rej.size(), 1)
	assert_eq(rej[0]["booster"], "whip")
	var e := g.whip(_c(2, 3))   # the bomb's 3x3 covers (3, 3)
	assert_eq(g.ingredient_cells().size(), 1)
	assert_eq(H.ev(e, "ingredient_dropped").size(), 0)
	g = H.m2(H.pattern(7, {_c(3, 3): "i1", _c(1, 1): "*", _c(2, 1): "*"}), {"script": _script(),
			"goals": [{"type": "drop_ingredient"}]})
	g.swap(_c(1, 1), _c(2, 1))   # burst+burst hits every cell but not it, and it falls out
	assert_eq(g.status, "won")


func test_T213_ingredient_exits_on_the_bottom_row_in_event_order() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 5): "i1"}), {"script": _script(),
			"goals": [{"type": "drop_ingredient", "count": 1}, {"type": "score", "target": 1000000000}]})
	var e := g.whip(_c(3, 6))
	var kinds := H.types(e)
	var i := kinds.find("ingredient_dropped")
	assert_gt(i, 0)
	assert_eq(kinds[i - 1], "tiles_fell")
	assert_eq(kinds[i + 1], "goal_progress")
	assert_eq(e[i]["cell"], [3, 6])
	assert_eq(int(g.goals[0]["progress"]), 1)
	assert_eq(g.ingredient_cells().size(), 0)
	assert_eq(g.score, H.piece_score(), "R-214: no score for the drop, only the cleared tile")


func test_T214_stacked_ingredients_drop_in_one_gravity_loop() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 5): "i1", _c(3, 4): "i2"}), {"script": _script(),
			"goals": [{"type": "drop_ingredient"}]})
	assert_eq(int(g.goals[0]["count"]), 2)
	var e := g.whip(_c(3, 6))
	var items: Array = []
	for d in H.ev(e, "ingredient_dropped"):
		items.append(int(d["item"]))
	assert_eq(items, [1, 2])
	assert_eq(g.status, "won")


func test_T215_drop_goal_by_item() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 5): "i1", _c(2, 5): "i2"}), {"script": _script(),
			"goals": [{"type": "drop_ingredient", "item": 2}]})
	assert_eq(int(g.goals[0]["count"]), 1)
	g.whip(_c(3, 6))
	assert_eq(int(g.goals[0]["progress"]), 0, "item 1 dropped, not counted")
	g.whip(_c(2, 6))
	assert_eq(g.status, "won")


func test_T216_shuffle_never_moves_an_ingredient() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 1): "i1", _c(4, 2): "i2"}), {"script": _script()})
	var before := _ingredient_map(g)
	var e := g.wind()
	assert_eq(_ingredient_map(g), before)
	assert_eq(H.ev(e, "shuffled")[0]["mode"], "permute")


func _ingredient_map(g: Match3Game) -> Dictionary:
	var out: Dictionary = {}
	for c in g.ingredient_cells():
		out[c] = g.piece(c).ing
	return out


func test_T217_scheduled_spawn_enters_as_the_topmost_refill() -> void:
	var g := H.m2(H.pattern(7), {"script": _script(), "schedule": [{"after_move": 0, "x": 3, "item": 2}],
			"ing_max": 2, "goals": [{"type": "drop_ingredient"}]})
	assert_eq(int(g.goals[0]["count"]), 1, "the schedule counts for the default target")
	var fill := g.fill_rng.state
	var e := g.whip(_c(3, 6))
	var sp: Array = []
	for s in H.ev(e, "tiles_spawned"):
		for t in s["tiles"]:
			if int(t.get("ingredient", 0)) > 0:
				sp.append([t["cell"], int(t["ingredient"]), int(t["kind"])])
	assert_eq(sp, [[[3, 0], 2, 0]])
	assert_eq(g.fill_rng.state, fill, "script consumed, fill stream untouched")
	assert_true(g.ing_schedule[0]["done"])


func test_T218_schedule_waits_for_its_move_and_respects_max_on_board() -> void:
	var sched := [{"after_move": 3, "x": 3, "item": 1}, {"after_move": 0, "x": 4, "item": 1}]
	var g := H.m2(H.pattern(7, {_c(1, 2): "i1"}), {"script": _script(), "schedule": sched, "ing_max": 1})
	g.whip(_c(3, 6))
	assert_false(g.ing_schedule[0]["done"], "not due yet (0 swaps made)")
	g.whip(_c(4, 6))
	assert_false(g.ing_schedule[1]["done"], "board already holds ing_max = 1")


func test_T219_falcon_unblocks_the_lowest_ingredient() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 2): "i1", _c(5, 4): "i1", _c(1, 1): "1F"}), {"script": _script(),
			"goals": [{"type": "drop_ingredient"}]})
	assert_eq(g.falcon_pick({}), _c(5, 5), "nearest the bottom: the piece right below it")
	g.piece(_c(5, 5)).locked = true
	assert_eq(g.falcon_pick({}), _c(3, 3), "a locked piece is not freed by one hit")
	var g2 := H.m2(H.pattern(7, {_c(3, 2): "i1", _c(3, 3): "c2"}), {"script": _script(),
			"goals": [{"type": "drop_ingredient"}]})
	assert_ne(g2.falcon_pick({}), _c(3, 3), "an hp 2 crate would not free it")


# ------------------------------------------------------------------ Grapevine

func test_T230_vined_tile_is_not_matchable_swappable_and_falls() -> void:
	var g := H.m2(H.pattern(7, {_c(1, 3): "1", _c(2, 3): "1~", _c(3, 3): "1"}), {"script": _script(),
			"vine_cap": 8})
	assert_eq(g.board.find_runs().size(), 0, "the vined 1 does not join 1-1")
	assert_eq(g.swap_reason(_c(2, 3), _c(2, 4)), "immovable")
	assert_eq(g.swap_reason(_c(2, 2), _c(2, 3)), "immovable")
	var vid := g.piece(_c(2, 3)).id
	g.whip(_c(2, 5))   # two cells below: not adjacent, no cut
	assert_eq(g.piece(_c(2, 4)).id, vid, "it fell one cell")
	assert_true(g.piece(_c(2, 4)).vine, "and kept its vine")


func test_T231_telegraph_then_spread_one_turn_later() -> void:
	var g := _vine_game()
	var cands := [_c(5, 5), _c(4, 6), _c(6, 6)]
	var misc := Xorshift32.from_rules(g.seed ^ g.rules.rng_misc_seed_xor, g.rules)
	var want1: Vector2i = cands[misc.rand_int(3)]
	var e1 := g.swap(_c(2, 0), _c(3, 0))
	var t1: Array = []
	for t in H.ev(e1, "vine_telegraph"):
		t1.append(t["cell"])
	assert_eq(t1, [[want1.x, want1.y]])
	assert_eq(H.ev(e1, "vine_spread").size(), 0, "nothing spreads on turn 1")
	assert_eq(g.vine_count(), 1)
	var fill := g.fill_rng.state
	var e2 := g.swap(_c(2, 2), _c(3, 2))
	var sp: Array = []
	for s in H.ev(e2, "vine_spread"):
		sp.append(s["cell"])
	assert_eq(sp, [[want1.x, want1.y]])
	assert_true(g.piece(want1).vine)
	assert_eq(g.vine_count(), 2)
	assert_eq(H.ev(e2, "vine_telegraph").size(), 1, "the next target is shown at once")
	assert_eq(g.fill_rng.state, fill, "scripted refill: the fill stream is untouched")
	# turn-end order: ... vine_spread, goal_progress*, vine_telegraph, [no_moves, shuffled], input_ready
	var kinds := H.types(e2)
	assert_lt(kinds.find("vine_spread"), kinds.find("vine_telegraph"))
	assert_eq(kinds[-1], "input_ready")


func test_T232_vine_step_draws_only_from_misc_and_is_deterministic() -> void:
	var a := _vine_game()
	var b := _vine_game()
	for gm: Match3Game in [a, b]:
		gm.swap(_c(2, 0), _c(3, 0))
		gm.swap(_c(2, 2), _c(3, 2))
	assert_eq(H.ascii(a), H.ascii(b))
	assert_eq(a.sprout, b.sprout)
	assert_eq(a.misc_rng.state, b.misc_rng.state)
	var fresh := Xorshift32.from_rules(a.seed ^ a.rules.rng_misc_seed_xor, a.rules)
	assert_ne(a.misc_rng.state, fresh.state)


func test_T233_a_cut_this_turn_postpones_the_spread() -> void:
	var g := _vine_game([Vector2i(5, 6)], [], 8, {_c(5, 5): "4"})
	g.swap(_c(2, 0), _c(3, 0))
	var sprout: Variant = g.sprout
	assert_not_null(sprout)
	g.vine_cut_turn = true   # injected the way R-238 sets it
	var before := g.vine_count()
	g.vine_step()
	assert_eq(g.vine_count(), before, "postponed")
	assert_eq(g.sprout, sprout, "and the telegraph stays")
	g.vine_cut_turn = false
	g.vine_step()
	assert_eq(g.vine_count(), before + 1)


func test_T234_adjacent_clear_cuts_the_vine_and_the_tile_stays() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 3): "2~"}), {"goals": [{"type": "clear_blocker", "blocker": "vine"}],
			"vine_cap": 8, "script": _script()})
	assert_eq(int(g.goals[0]["count"]), 1)
	assert_eq(g.vine_total, 1)
	var tile_id := g.piece(_c(3, 3)).id
	var e := g.whip(_c(3, 2))   # vacates the cell above the vine
	var cut := _vine_cuts(e)
	assert_eq(cut.size(), 1)
	assert_eq(cut[0]["cell"], [3, 3])
	assert_eq(int(cut[0]["id"]), tile_id)
	var at := g.piece(_c(3, 4)).id if g.piece(_c(3, 4)).id == tile_id else g.piece(_c(3, 3)).id
	assert_eq(at, tile_id, "the tile stays on the board")
	assert_eq(g.vine_count(), 0)
	assert_eq(g.status, "won", "cut-all goal done, tile still on the board")


func test_T235_special_effect_cuts_without_removing_the_tile_or_counting_it() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 3): "2~", _c(3, 1): "1H"}), {"vine_cap": 8, "script": _script(),
			"goals": [{"type": "collect_tile", "kind": 2, "count": 99},
				{"type": "clear_blocker", "blocker": "vine"}]})
	var vid0 := g.piece(_c(3, 3)).id
	g.whip(_c(3, 1))   # line_h row 1 (and what follows from it)
	var p0 := g.piece(_c(3, 3))
	assert_false(p0.vine if p0.id == vid0 else false)
	g = H.m2(H.pattern(7, {_c(3, 3): "2~", _c(3, 4): "2B"}), {"vine_cap": 8, "script": _script(),
			"goals": [{"type": "collect_tile", "kind": 2, "count": 99}]})
	var vid := g.piece(_c(3, 3)).id
	var before := int(g.goals[0]["progress"])
	var e := g.whip(_c(3, 4))   # a direct hit: the bomb covers the vined cell
	var still := 0
	for c in g.board.cells:
		if g.piece(c).id == vid:
			still += 1
	assert_eq(still, 1, "still on the board")
	assert_eq(g.vine_count(), 0)
	var cleared_ids: Array = []
	for d in H.ev(e, "tiles_cleared"):
		for t in d["tiles"]:
			cleared_ids.append(int(t["id"]))
	assert_false(cleared_ids.has(vid), "the cut tile is not cleared")
	assert_eq(int(g.goals[0]["progress"]) - before, _kind_cleared(e, 2), "a cut is not a collect")


func _kind_cleared(e: Array[Dictionary], kind: int) -> int:
	var n := 0
	for d in H.ev(e, "tiles_cleared"):
		for t in d["tiles"]:
			if int(t["kind"]) == kind:
				n += 1
	return n


func test_T236_cap_stops_the_spread_and_the_telegraph() -> void:
	var g := _vine_game([Vector2i(5, 6), Vector2i(4, 6)], [], 2)
	var e := g.swap(_c(2, 0), _c(3, 0))
	assert_eq(H.ev(e, "vine_telegraph").size(), 0)
	e = g.swap(_c(2, 2), _c(3, 2))
	assert_eq(H.ev(e, "vine_spread").size(), 0)
	assert_eq(g.vine_count(), 2)


func test_T237_sprout_is_void_when_its_vines_are_gone() -> void:
	var g := _vine_game()
	g.swap(_c(2, 0), _c(3, 0))
	assert_not_null(g.sprout)
	for c in g.vine_cells():
		g.piece(c).vine = false
	g.vine_step()
	assert_null(g.sprout)
	var e := g.elog.drain()
	assert_eq(H.ev(e, "vine_telegraph")[0]["cell"], null, "the void telegraph is announced")


func test_T238_only_plain_tiles_are_covered() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 3): "2~", _c(3, 2): "1B", _c(3, 4): "c2", _c(2, 3): "i1",
			_c(4, 3): "1!"}), {"vine_cap": 8, "script": _script()})
	var sp: Array = []
	for c in g.board.cells:
		if g.spreadable(c):
			sp.append(c)
	assert_eq(sp, [])


func test_T239_whip_removes_vine_and_tile_and_counts_a_cut() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 3): "2~"}), {"goals": [{"type": "clear_blocker", "blocker": "vine"}],
			"vine_cap": 8, "script": _script()})
	var e := g.whip(_c(3, 3))
	assert_eq(g.status, "won")
	assert_eq(_cleared(e), 1)
	var kinds := H.types(e)
	assert_lt(kinds.find("tiles_cleared"), kinds.find("blocker_cleared"), "tiles before the cut in a wave")


func test_T240_shuffle_and_burst_line_leave_vined_tiles_alone() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 3): "2~", _c(1, 1): "*", _c(2, 1): "2H"}), {"vine_cap": 8,
			"script": _script()})
	g.wind()
	assert_true(g.piece(_c(3, 3)).vine)
	assert_eq(g.piece(_c(3, 3)).kind, 2)
	g.swap(_c(1, 1), _c(2, 1))   # burst + line of kind 2
	for c in g.board.cells:
		var p := g.piece(c)
		assert_true(not p.vine or p.special == "", "a vined tile is never converted")


func test_T241_falcon_goes_for_a_vine_next_to_the_sprout() -> void:
	var g := H.m2(H.pattern(7, {_c(1, 1): "2~", _c(5, 5): "4~", _c(1, 3): "1F"}),
			{"goals": [{"type": "clear_blocker", "blocker": "vine"}], "vine_cap": 8, "script": _script()})
	assert_eq(g.falcon_pick({}), _c(1, 1), "no sprout: first in row-major order")
	g.sprout = _c(5, 4)
	assert_eq(g.falcon_pick({}), _c(5, 5), "prefers the vine next to the telegraph")


func test_T242_cut_all_goal_target_grows_with_each_spread() -> void:
	var g := _vine_game([Vector2i(5, 6)], [{"type": "clear_blocker", "blocker": "vine"}])
	assert_eq(int(g.goals[0]["count"]), 1)
	g.swap(_c(2, 0), _c(3, 0))
	var e := g.swap(_c(2, 2), _c(3, 2))
	assert_eq(int(g.goals[0]["count"]), 2)
	var gp: Array[Dictionary] = []
	for d in H.ev(e, "goal_progress"):
		if d["goal_type"] == "clear_blocker":
			gp.append(d)
	assert_eq([int(gp[-1]["step"]), int(gp[-1]["target"]), gp[-1]["completed"]], [0, 2, false])


func test_T243_vine_limit_is_a_condition_goal() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 3): "2~", _c(3, 4): "1~", _c(3, 5): "4~"}),
			{"goals": [{"type": "vine_limit", "max": 2}], "vine_cap": 8, "script": _script()})
	assert_eq([int(g.goals[0]["progress"]), g.goals[0]["done"]], [3, false])
	var e := g.whip(_c(3, 2))   # cuts the vine at (3,3)
	assert_eq(g.status, "won")
	var gp := H.ev(e, "goal_progress")[0]
	assert_eq([int(gp["current"]), int(gp["target"]), gp["completed"]], [2, 2, true])


func test_vine_limit_progress_is_uncapped_and_not_sticky() -> void:
	# a spread above max un-completes the goal again (R-243: a condition, current uncapped)
	var g := _vine_game([Vector2i(5, 6)], [{"type": "vine_limit", "max": 1},
			{"type": "score", "target": 1000000000}])
	assert_true(g.goals[0]["done"])
	g.swap(_c(2, 0), _c(3, 0))
	var e := g.swap(_c(2, 2), _c(3, 2))
	var gp: Array[Dictionary] = []
	for d in H.ev(e, "goal_progress"):
		if d["goal_type"] == "vine_limit":
			gp.append(d)
	assert_eq([int(gp[-1]["step"]), int(gp[-1]["current"]), int(gp[-1]["target"]), gp[-1]["completed"]],
			[0, 2, 1, false])
	assert_false(g.goals[0]["done"])


# ------------------------------------------------------------------ shuffle payload (D-219)

## R-142 / R-143: moves / changes describe the on-screen board -> the final board, also after
## failed attempts and for the re-roll fallback.
func _check_shuffle(g: Match3Game) -> Dictionary:
	var before: Dictionary = {}
	for c in g.board.cells:
		before[g.piece(c).id] = [c, g.piece(c).kind]
	var sh := H.ev(g.wind(), "shuffled")[0]
	var after: Dictionary = {}
	for c in g.board.cells:
		after[g.piece(c).id] = [c, g.piece(c).kind]
	var ka := before.keys()
	var kb := after.keys()
	ka.sort()
	kb.sort()
	assert_eq(ka, kb)
	if sh["mode"] == "permute":
		var moved: Dictionary = {}
		for m in sh["moves"]:
			moved[int(m["id"])] = m
		for id: int in before:
			var c: Vector2i = before[id][0]
			if moved.has(id):
				assert_eq(moved[id]["from"], [c.x, c.y])
				var to: Vector2i = after[id][0]
				assert_eq(moved[id]["to"], [to.x, to.y])
			else:
				assert_eq(after[id][0], c)
	else:
		var ch: Dictionary = {}
		for m in sh["changes"]:
			ch[int(m["id"])] = m
		for id: int in before:
			var c: Vector2i = before[id][0]
			assert_eq(after[id][0], c, "nothing moves in a re-roll")
			if ch.has(id):
				assert_eq(ch[id]["cell"], [c.x, c.y])
				assert_eq(int(ch[id]["kind"]), int(after[id][1]))
				assert_ne(int(before[id][1]), int(after[id][1]))
			else:
				assert_eq(int(before[id][1]), int(after[id][1]))
	return sh


func test_T131_shuffled_event_is_relative_to_the_on_screen_board() -> void:
	var late := false
	for s in range(1, 60):
		var d := H.level_dict(4, 5, [1, 2, 3], s, {"goals": [{"type": "score", "target": 99999}]})
		var sh := _check_shuffle(H.game_from_level(d, -1, H.rules_m2()))
		late = late or int(sh.get("attempt", 1)) > 1
	var r := H.rules_m2().copy()
	r.shuffle_max_attempts = 0   # force the re-roll fallback
	var d5 := H.level_dict(4, 5, [1, 2, 3], 5, {"goals": [{"type": "score", "target": 99999}]})
	assert_eq(_check_shuffle(H.game_from_level(d5, -1, r))["mode"], "reroll")


# ------------------------------------------------------------------ level data v3

func test_level_v3_fields_parse_and_gate() -> void:
	var grid: Array = []
	for y in 8:
		grid.append("?i?j?k?" if y == 0 else "???????")
	var d := H.level_dict(7, 8, [1, 2, 3, 4, 5], 11, {"format_version": 3,
			"board": {"cols": 7, "rows": 8, "grid": grid},
			"goals": [{"type": "drop_ingredient", "item": 2}, {"type": "vine_limit", "max": 2}],
			"blockers": {"vines": [{"x": 3, "y": 4}, {"x": 4, "y": 4}], "vine_cap": 5},
			"spawn": {"ingredients": {"schedule": [{"after_move": 2, "x": 3, "item": 2}], "max_on_board": 3}}})
	var lv := LevelData.from_dict(d, H.rules_m2())
	assert_true(lv.is_valid(), str(lv.errors))
	assert_eq(str(lv.vines), str([_c(3, 4), _c(4, 4)]))
	assert_eq(lv.vine_cap, 5)
	assert_eq(lv.ing_max, 3)
	var g := Match3Game.new(H.rules_m2())
	var e := g.start(lv)
	assert_eq(g.status, "playing")
	assert_true(g.vine_on and g.has_ing)
	assert_eq(g.vine_cap, 5)
	assert_eq(int(g.goals[0]["count"]), 2, "R-218: one j on the board + one scheduled item 2")
	assert_eq([int(g.goals[1]["progress"]), g.goals[1]["done"]], [2, true])
	var ps: Array = e[0]["pieces"]
	var ing := 0
	var vined := 0
	for p in ps:
		ing += 1 if p.has("ingredient") else 0
		vined += 1 if p.has("vine") else 0
	assert_eq([ing, vined], [3, 2], "additive level_started keys only when set")
	# v2 + v3 content is refused (S-23); M1 gates refuse it too (S-20)
	var d2 := d.duplicate(true)
	d2["format_version"] = 2
	assert_false(LevelData.from_dict(d2, H.rules_m2()).is_valid())
	assert_false(LevelData.from_dict(d, H.rules().with_features(false, false, false)).is_valid())
	var d4 := d.duplicate(true)
	d4["format_version"] = 4
	assert_false(LevelData.from_dict(d4, H.rules_m2()).is_valid(), "unknown versions are refused")


func test_clone_keeps_obstacle_state() -> void:
	var g := _vine_game()
	g.swap(_c(2, 0), _c(3, 0))
	var k := g.clone()
	assert_eq(k.sprout, g.sprout)
	assert_eq([k.swaps, k.vine_on, k.vine_cap, k.vine_total], [g.swaps, g.vine_on, g.vine_cap, g.vine_total])
	k.swap(_c(2, 2), _c(3, 2))
	g.swap(_c(2, 2), _c(3, 2))
	assert_eq(H.ascii(k), H.ascii(g))
	assert_eq(k.misc_rng.state, g.misc_rng.state)
