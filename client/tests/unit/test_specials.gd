extends GutTest
## M2 specials: creation shapes and spawn cells (R-042..R-048), activation and chains
## (R-053..R-056, R-080..R-083), squares and the Falcon (R-040b, R-0F1, R-0F2).
## Ports of docs/design/tools/test_rules.py, ids kept. Every game here has the M2 gates on.

const H := preload("res://tests/unit/m3_helper.gd")

const SQ: Array[String] = ["3 4 3 4 3", "4 1 1 3 4", "2 1 2 1 2", "3 4 3 4 3", "4 3 4 3 4"]
const R21: Array[String] = ["2 3 4 2 3", "3 4 1 3 4", "1 1 2 1 3", "4 2 3 4 2", "2 3 4 2 3"]


func _c(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)


func _cells(arr: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for v in arr:
		out.append(Vector2i(int(v[0]), int(v[1])))
	out.sort_custom(Board.row_major_less)
	return out


func _cleared(e: Array[Dictionary], step: int = -1) -> int:
	var n := 0
	for c in H.ev(e, "tiles_cleared"):
		if step < 0 or int(c["step"]) == step:
			n += (c["tiles"] as Array).size()
	return n


func _groups(rows: Array) -> Array[Dictionary]:
	return MatchFinder.find_groups(H.m2(rows).board, true)


# ------------------------------------------------------------------ creation

func test_T021_match4_creates_perpendicular_line_at_target() -> void:
	var g := H.m2(R21, {"script": [1, 2, 3]})
	var e := g.swap(_c(2, 1), _c(2, 2))
	var sc: Dictionary = H.ev(e, "special_created")[0]["pieces"][0]
	assert_eq([sc["special"], sc["kind"], sc["cell"]], ["line_v", 1, [2, 2]])
	assert_eq(g.piece(_c(2, 2)).special, "line_v")


func test_T022_match4_vertical_creates_line_h() -> void:
	var g := H.m2(["1 2 3 4 2", "1 3 4 2 3", "2 1 3 4 2", "1 4 2 3 4", "3 2 4 1 3"])
	var e := g.swap(_c(1, 2), _c(0, 2))
	var m: Dictionary = H.ev(e, "matched")[0]["groups"][0]
	assert_eq(m["shape"], "line4")
	assert_eq(m["creates"], "line_h")
	assert_eq(m["spawn"], [0, 2])


func test_T022b_spawn_falls_back_to_other_swapped_cell() -> void:
	var g := H.m2(R21, {"script": [1, 2, 3]})
	var e := g.swap(_c(2, 2), _c(2, 1))
	assert_eq(H.ev(e, "special_created")[0]["pieces"][0]["cell"], [2, 2])


func test_T023_match5_creates_color_burst() -> void:
	var g := H.m2(["2 3 4 2 3", "3 4 1 3 4", "1 1 2 1 1", "4 2 3 4 2", "2 3 4 2 3"], {"script": [1, 2, 3, 4]})
	var e := g.swap(_c(2, 1), _c(2, 2))
	var sc: Dictionary = H.ev(e, "special_created")[0]["pieces"][0]
	assert_eq([sc["special"], sc["kind"], sc["cell"]], ["color_burst", 0, [2, 2]])


func test_T024_L_shape_creates_bomb_at_intersection() -> void:
	var g := H.m2(["3 4 1 3 4", "4 3 1 4 3", "1 1 2 3 4", "3 4 1 2 3", "2 3 4 1 2"],
			{"script": [2, 3, 4, 2, 3]})
	var e := g.swap(_c(2, 3), _c(2, 2))
	var grp: Dictionary = H.ev(e, "matched")[0]["groups"][0]
	assert_eq(grp["shape"], "cross")
	assert_eq(grp["creates"], "bomb")
	assert_eq((grp["cells"] as Array).size(), 5)
	var sc: Dictionary = H.ev(e, "special_created")[0]["pieces"][0]
	assert_eq([sc["special"], sc["kind"], sc["cell"]], ["bomb", 1, [2, 2]])


func test_T025_deterministic_spawn_cells_on_cascade() -> void:
	var grp := _groups(["1 1 1 1 2", "3 4 3 4 3", "4 3 4 3 4", "3 4 3 4 3", "4 3 4 3 4"])[0]
	assert_eq([grp["special"], grp["spawn"]], ["line_v", _c(1, 0)])
	grp = _groups(["3 4 3 4 3", "4 3 4 3 4", "1 1 1 1 1", "4 3 4 3 4", "3 4 3 4 3"])[0]
	assert_eq([grp["special"], grp["spawn"]], ["color_burst", _c(2, 2)])
	grp = _groups(["1 2 3 4 2", "1 3 4 1 3", "1 1 1 3 4", "3 4 2 1 2", "4 2 3 4 1"])[0]
	assert_eq([grp["special"], grp["spawn"], grp["shape"]], ["bomb", _c(0, 2), "cross"])


func test_T026_priority_burst_over_bomb_over_line() -> void:
	var grp := _groups(["1 1 1 1 1", "3 4 1 4 3", "4 3 1 3 4", "3 4 2 4 3", "4 3 4 3 4"])[0]
	assert_eq(grp["special"], "color_burst")
	assert_eq((grp["cells"] as Array).size(), 7)


func test_T028_crate_and_burst_are_not_matchable_with_specials_on() -> void:
	assert_eq(_groups(["1 1 c2 1 1", "3 4 3 4 3", "4 3 4 3 4"]).size(), 0)
	assert_eq(_groups(["1 1 * 1 1", "3 4 3 4 3", "4 3 4 3 4"]).size(), 0)


func test_T029_locked_preferred_spawn_falls_back_to_nearest_free_cell() -> void:
	var grp := _groups(["1 1! 1 1 2", "3 4 3 4 3", "4 3 4 3 4", "3 4 3 4 3", "4 3 4 3 4"])[0]
	assert_eq(grp["special"], "line_v")
	assert_eq(grp["spawn"], _c(0, 0), "idx 1 is locked; (0,0) and (2,0) tie -> row-major")


func test_R047_all_cells_locked_creates_nothing() -> void:
	var grp := _groups(["1! 1! 1! 1! 2", "3 4 3 4 3", "4 3 4 3 4", "3 4 3 4 3", "4 3 4 3 4"])[0]
	assert_eq(grp["special"], "line_v")
	assert_null(grp["spawn"])


# ------------------------------------------------------------------ activation

func test_T030_line_h_in_match_clears_row_and_chains() -> void:
	var g := H.m2(["3 4 2 3 4", "4 3 1 4 3", "1 1H 2 3 4", "3 4 1 2 3", "2 3 4 1 2"],
			{"script": [2, 3, 4, 2, 3, 4, 2, 3, 4, 2, 3, 4, 2, 3, 4]})
	var e := g.swap(_c(2, 1), _c(2, 2))
	var act := H.ev(e, "special_activated")
	assert_eq(act.size(), 1)
	assert_eq(act[0]["special"], "line_h")
	assert_eq(act[0]["trigger"], "match")
	assert_eq(_cells(act[0]["targets"]), [_c(0, 2), _c(1, 2), _c(2, 2), _c(3, 2), _c(4, 2)])
	var cl := H.ev(e, "tiles_cleared")
	assert_eq((cl[0]["tiles"] as Array).size(), 3, "match wave")
	assert_eq((cl[1]["tiles"] as Array).size(), 2, "row remainder")
	assert_eq(int(cl[1]["wave"]), 1)
	assert_eq(int(cl[1]["source_id"]), int(act[0]["id"]))
	assert_eq(g.score, 5 * H.piece_score())


func test_T031_bomb_3x3_via_whip() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 3): "2B"}), {"script": H.cycle_script(60)})
	var e := g.whip(_c(3, 3))
	var act: Dictionary = H.ev(e, "special_activated")[0]
	assert_eq(act["special"], "bomb")
	assert_eq(act["trigger"], "booster")
	assert_eq((act["targets"] as Array).size(), 9)
	assert_eq(_cleared(e), 9)


func test_T032_bomb_clipped_at_edge() -> void:
	var g := H.m2(H.pattern(7, {_c(0, 0): "1B"}), {"script": H.cycle_script(60)})
	var e := g.whip(_c(0, 0))
	assert_eq((H.ev(e, "special_activated")[0]["targets"] as Array).size(), 4)


func test_T033_line_crosses_holes() -> void:
	var rows := H.pattern(5)
	rows[2] = "1H . 3 4 1"
	var g := H.m2(rows, {"script": H.cycle_script(30)})
	var e := g.whip(_c(0, 2))
	assert_eq(_cells(H.ev(e, "special_activated")[0]["targets"]), [_c(0, 2), _c(2, 2), _c(3, 2), _c(4, 2)])


func test_T034_burst_chain_targets_most_common_kind() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 3): "2B", _c(4, 3): "*"}), {"script": H.cycle_script(80)})
	# expected R-081 kind after the bomb's 3x3 is gone: count matchable kinds on that board
	var probe := H.m2(H.pattern(7, {_c(3, 3): "2B", _c(4, 3): "*"}))
	for c in probe.board.square(_c(3, 3), 1):
		probe.board.put(c, null)
	var counts: Dictionary = {}
	for c in probe.board.cells:
		var k := probe.board.mk(c.x, c.y)
		if k != 0:
			counts[k] = int(counts.get(k, 0)) + 1
	var best := 0
	for k: int in counts:
		if best == 0 or counts[k] > counts[best] or (counts[k] == counts[best] and k < best):
			best = k
	var e := g.whip(_c(3, 3))
	var acts := H.ev(e, "special_activated")
	assert_eq([acts[0]["special"], acts[1]["special"]], ["bomb", "color_burst"])
	assert_eq(acts[1]["trigger"], "special")
	assert_eq(int(acts[1]["target_kind"]), best)
	assert_eq((acts[1]["targets"] as Array).size(), int(counts[best]))


func test_T035_newly_created_special_not_hit_same_step() -> void:
	var g := H.m2(R21, {"script": [1, 2, 3]})
	var e := g.swap(_c(2, 1), _c(2, 2))
	assert_eq(g.piece(_c(2, 2)).special, "line_v")
	assert_eq(H.ev(e, "special_activated").size(), 0, "the new special is not activated in its step")
	# R-056 order: special_created after the clear, before the score
	var t := H.types(e)
	assert_true(t.find("tiles_cleared") < t.find("special_created"))
	assert_true(t.find("special_created") < t.find("score_changed"))


func test_R054_each_special_activates_once_per_step() -> void:
	# two line_h in one row: the first activation hits the second, which activates once
	var rows := H.pattern(7, {_c(1, 3): "4H", _c(5, 3): "4H"})
	var g := H.m2(rows, {"script": H.cycle_script(80)})
	var e := g.whip(_c(1, 3))
	var ids: Array = []
	for a in H.ev(e, "special_activated"):
		ids.append(int(a["id"]))
	assert_eq(ids.size(), 2)
	assert_ne(ids[0], ids[1])


# ------------------------------------------------------------------ squares and Falcon

func test_T100_square_creates_falcon_at_to() -> void:
	var g := H.m2(SQ, {"script": [2, 3, 4, 2, 2, 3, 4, 2, 2, 3, 4, 2, 2, 3, 4, 2]})
	var e := g.swap(_c(3, 2), _c(2, 2))
	var m: Dictionary = H.ev(e, "matched")[0]["groups"][0]
	assert_eq([m["shape"], m["creates"], m["spawn"]], ["square", "falcon", [2, 2]])
	assert_eq((m["cells"] as Array).size(), 4)
	var p := g.piece(_c(2, 2))
	assert_eq([p.special, p.kind], ["falcon", 1])
	assert_eq(g.score, 4 * H.piece_score())


func test_T101_shape_priority_with_squares() -> void:
	var grp := _groups(["3 4 3 4 3", "4 1 1 1 4", "2 1 1 2 1", "3 4 3 4 3", "4 3 4 3 4"])[0]
	assert_eq([grp["shape"], grp["special"]], ["square", "falcon"])
	assert_eq(grp["spawn"], _c(1, 1), "top-left of the first square")
	assert_eq(_groups(["1 1 1 1 3", "4 1 1 2 4", "2 3 4 3 2", "3 4 3 4 3", "4 3 4 3 4"])[0]["shape"], "line4")
	assert_eq(_groups(["1 1 1 1 3", "1 1 4 2 4", "1 3 4 3 2", "3 4 3 4 3", "4 3 4 3 4"])[0]["shape"], "cross")
	assert_eq(_groups(["1 1 1 1 1", "1 1 4 2 4", "2 3 4 3 2", "3 4 3 4 3", "4 3 4 3 4"])[0]["shape"], "line5")


func test_T102_gate_off_on_the_same_board() -> void:
	# the same square swap is valid with specials on and rejected with them off
	assert_eq(H.m2(SQ).swap_reason(_c(3, 2), _c(2, 2)), "")
	assert_eq(H.from_ascii(SQ, {"features": {"specials": false}}).swap_reason(_c(3, 2), _c(2, 2)), "no_match")


func _fp(opts: Dictionary = {}) -> Match3Game:
	var o := opts.duplicate()
	o["script"] = H.cycle_script(200)
	return H.m2(H.pattern(7, {_c(3, 3): "1F"}), o)


func test_T104_falcon_targets_goal_tile_lowest_leftmost() -> void:
	var g := _fp({"goals": [{"type": "collect_tile", "kind": 2, "count": 9}]})
	var exp := Vector2i(-1, -1)
	for c in g.board.cells:
		var p := g.piece(c)
		if p.kind == 2 and not p.is_special():
			if exp.x < 0 or c.y > exp.y or (c.y == exp.y and c.x < exp.x):
				exp = c
	var e := g.whip(_c(3, 3))
	var act: Dictionary = H.ev(e, "special_activated")[0]
	assert_eq(act["special"], "falcon")
	assert_eq(_cells(act["targets"]), [exp])
	assert_eq(int(g.goals[0]["progress"]), 1, "exactly the one targeted tile counted")


func test_T105_falcon_prefers_goal_blockers_lowest_hp() -> void:
	var rows := H.pattern(7, {_c(3, 3): "1F", _c(5, 1): "c2", _c(1, 5): "c3"})
	var g := H.m2(rows, {"script": H.cycle_script(200), "goals": [
			{"type": "collect_tile", "kind": 2, "count": 9},
			{"type": "clear_blocker", "blocker": "crate"}]})
	var e := g.whip(_c(3, 3))
	assert_eq(_cells(H.ev(e, "special_activated")[0]["targets"]), [_c(5, 1)])
	var dm: Array = []
	for d in H.ev(e, "blocker_damaged"):
		if d["blocker"] == "crate":
			dm.append(d)
	assert_eq([dm[0]["cell"], int(dm[0]["hp_after"])], [[5, 1], 1])


func test_R0F1_falcon_lock_and_floor_goals() -> void:
	var rows := H.pattern(7, {_c(3, 3): "1F", _c(6, 0): "3!", _c(2, 5): "1!"})
	var g := H.m2(rows, {"script": H.cycle_script(200),
			"goals": [{"type": "clear_blocker", "blocker": "lock"}]})
	var e := g.whip(_c(3, 3))
	assert_eq(_cells(H.ev(e, "special_activated")[0]["targets"]), [_c(6, 0)], "first locked tile, row-major")
	var floor := [". . . . . . .", ". 2 . . . . .", ". . . . . . .", ". . . . . . .",
			". . . . . 1 .", ". . . . . . .", ". . . . . . ."]
	g = H.m2(H.pattern(7, {_c(3, 3): "1F"}), {"script": H.cycle_script(200), "floor": floor,
			"goals": [{"type": "clear_blocker", "blocker": "floor"}]})
	e = g.whip(_c(3, 3))
	assert_eq(_cells(H.ev(e, "special_activated")[0]["targets"]), [_c(5, 4)], "lowest floor hp first")


func test_T106_falcon_fallback_is_seeded_misc_pick() -> void:
	for seed_value: int in [3, 99]:
		var g := _fp({"seed": seed_value})
		var cands: Array[Vector2i] = []
		for c in g.board.cells:
			if not g.piece(c).is_special():
				cands.append(c)
		var r := Xorshift32.from_rules(seed_value ^ H.rules().rng_misc_seed_xor, H.rules())
		var exp := cands[r.rand_int(cands.size())]
		var fill_state := g.fill_rng.state
		var misc_state := g.misc_rng.state
		var e := g.whip(_c(3, 3))
		assert_eq(_cells(H.ev(e, "special_activated")[0]["targets"]), [exp])
		assert_ne(g.misc_rng.state, misc_state, "the pick drew from misc")
		assert_eq(g.fill_rng.state, fill_state, "Falcon targeting never draws from fill (refill is scripted)")
		var g2 := _fp({"seed": seed_value})
		g2.whip(_c(3, 3))
		assert_eq(H.ascii(g), H.ascii(g2), "deterministic")


func test_T108_special_swaps_always_valid_incl_falcon() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 3): "1F", _c(4, 3): "2H"}))
	assert_eq(g.swap_reason(_c(3, 3), _c(4, 3)), "")
	g = H.m2(H.pattern(7, {_c(3, 3): "1F"}))
	var reasons: Array = []
	for n: Vector2i in [_c(4, 3), _c(2, 3), _c(3, 2), _c(3, 4)]:
		reasons.append(g.swap_reason(_c(3, 3), n))
	assert_has(reasons, "no_match", "falcon + plain tile needs a match")
