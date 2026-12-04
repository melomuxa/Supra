extends GutTest
## M2 special swaps and combos (R-033, R-034, R-090..R-099c, R-097).
## Ports of docs/design/tools/test_rules.py TestSwapSpecials and T-107, ids kept.

const H := preload("res://tests/unit/m3_helper.gd")


func _c(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)


func _mk(a: String, b: String, opts: Dictionary = {}) -> Match3Game:
	var o := opts.duplicate()
	o["script"] = H.cycle_script(300)
	return H.m2(H.pattern(7, {_c(3, 3): a, _c(4, 3): b}), o)


func _cleared_step1(e: Array[Dictionary]) -> int:
	var n := 0
	for c in H.ev(e, "tiles_cleared"):
		if int(c["step"]) == 1:
			n += (c["tiles"] as Array).size()
	return n


func test_T040_burst_plus_tile() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 3): "*"}), {"script": H.cycle_script(200)})
	var kind_right := g.piece(_c(4, 3)).kind
	var n := 0
	for c in g.board.cells:
		if g.board.mk(c.x, c.y) == kind_right:
			n += 1
	var e := g.swap(_c(3, 3), _c(4, 3))
	var combo: Dictionary = H.ev(e, "combo_activated")[0]
	assert_eq(combo["combo"], "burst+tile")
	assert_eq(int(combo["kind"]), kind_right)
	assert_eq(_cleared_step1(e), n + 1, "all of that kind + the burst")
	assert_eq(g.moves_left, 19)
	assert_eq(H.types(e).slice(0, 3), ["swapped", "moves_changed", "combo_activated"] as Array[String],
			"R-052: a combo step has no matched event")


func test_T041_line_line_cross() -> void:
	var e := _mk("1H", "2V").swap(_c(3, 3), _c(4, 3))
	var combo: Dictionary = H.ev(e, "combo_activated")[0]
	assert_eq(combo["combo"], "line+line")
	assert_eq(combo["center"], [4, 3])
	assert_eq((combo["targets"] as Array).size(), 13)
	assert_eq(combo["ids"].size(), 2)


func test_T042_line_bomb_three_wide() -> void:
	var e := _mk("1H", "2B").swap(_c(3, 3), _c(4, 3))
	var combo: Dictionary = H.ev(e, "combo_activated")[0]
	assert_eq(combo["combo"], "line+bomb")
	assert_eq((combo["targets"] as Array).size(), 33)


func test_T043_bomb_bomb_5x5() -> void:
	var e := _mk("1B", "2B").swap(_c(3, 3), _c(4, 3))
	var combo: Dictionary = H.ev(e, "combo_activated")[0]
	assert_eq(combo["combo"], "bomb+bomb")
	assert_eq((combo["targets"] as Array).size(), 25)


func test_T044_burst_burst_clears_board() -> void:
	var e := _mk("*", "*").swap(_c(3, 3), _c(4, 3))
	assert_eq(H.ev(e, "combo_activated")[0]["combo"], "burst+burst")
	assert_eq(_cleared_step1(e), 49)


func test_T045_burst_line_converts_kind() -> void:
	var g := _mk("2H", "*")
	var n_plain := 0
	for c in g.board.cells:
		var p := g.piece(c)
		if p != null and p.kind == 2 and not p.is_special():
			n_plain += 1
	var e := g.swap(_c(3, 3), _c(4, 3))
	var combo: Dictionary = H.ev(e, "combo_activated")[0]
	assert_eq(combo["combo"], "burst+line")
	assert_eq(int(combo["kind"]), 2)
	var created: Array = H.ev(e, "special_created")[0]["pieces"]
	assert_eq(created.size(), n_plain)
	for p in created:
		assert_true(p["special"] == "line_h" or p["special"] == "line_v")
	assert_eq(H.ev(e, "special_created")[0]["source"], "combo")
	assert_true(H.ev(e, "special_activated").size() >= n_plain + 1)
	# R-097: the burst is consumed without activating; the swapped line activates (trigger combo)
	var burst_id := int(combo["ids"][1])
	for a in H.ev(e, "special_activated"):
		assert_ne(int(a["id"]), burst_id)


func test_T046_burst_bomb_converts_kind() -> void:
	var e := _mk("2B", "*").swap(_c(4, 3), _c(3, 3))
	var combo: Dictionary = H.ev(e, "combo_activated")[0]
	assert_eq(combo["combo"], "burst+bomb")
	for p in H.ev(e, "special_created")[0]["pieces"]:
		assert_eq(p["special"], "bomb")


func test_R094_conversion_orientation_draws_misc_row_major() -> void:
	var g := _mk("2H", "*")
	var misc := Xorshift32.from_rules(g.seed ^ H.rules().rng_misc_seed_xor, H.rules())
	var exp: Array = []
	for c in g.board.cells:
		var p := g.piece(c)
		if p.kind == 2 and not p.is_special():
			exp.append([[c.x, c.y], "line_h" if misc.rand_int(2) == 0 else "line_v"])
	var e := g.swap(_c(3, 3), _c(4, 3))
	var got: Array = []
	for p in H.ev(e, "special_created")[0]["pieces"]:
		got.append([p["cell"], p["special"]])
	assert_eq(H.normalise(got), H.normalise(exp))


func test_R097_combo_pieces_consumed_without_individual_activation() -> void:
	var e := _mk("1H", "2V").swap(_c(3, 3), _c(4, 3))
	var combo: Dictionary = H.ev(e, "combo_activated")[0]
	var ids: Array = [int(combo["ids"][0]), int(combo["ids"][1])]
	for a in H.ev(e, "special_activated"):
		assert_false(ids.has(int(a["id"])), "a swapped combo piece never activates on its own")
	var first: Dictionary = H.ev(e, "tiles_cleared")[0]
	assert_eq(first["cause"], "combo")
	assert_eq([int(first["tiles"][0]["id"]), int(first["tiles"][1]["id"])], ids, "dragged piece first")


func test_T047_special_swap_always_valid() -> void:
	assert_eq(_mk("1H", "2B").swap_reason(_c(3, 3), _c(4, 3)), "")
	var g := H.m2(H.pattern(7, {_c(3, 3): "*"}))
	assert_eq(g.swap_reason(_c(3, 3), _c(3, 2)), "")


func test_T048_special_with_plain_tile_needs_match() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 3): "4H"}))
	assert_eq(g.swap_reason(_c(3, 3), _c(4, 3)), "no_match")


func test_T107_falcon_combos() -> void:
	var goals := [{"type": "collect_tile", "kind": 3, "count": 9}]
	var e := _mk("1F", "2F", {"goals": goals}).swap(_c(3, 3), _c(4, 3))
	var c: Dictionary = H.ev(e, "combo_activated")[0]
	assert_eq([c["combo"], (c["targets"] as Array).size()], ["falcon+falcon", H.rules().falcon_falcon_targets])
	e = _mk("1F", "2H", {"goals": goals}).swap(_c(3, 3), _c(4, 3))
	c = H.ev(e, "combo_activated")[0]
	assert_eq([c["combo"], (c["targets"] as Array).size()], ["falcon+line", 7])
	var ys: Dictionary = {}
	for t in c["targets"]:
		ys[int(t[1])] = true
	assert_eq(ys.size(), 1, "one row through the target")
	e = _mk("1F", "2B", {"goals": goals}).swap(_c(3, 3), _c(4, 3))
	c = H.ev(e, "combo_activated")[0]
	assert_eq(c["combo"], "falcon+bomb")
	assert_between((c["targets"] as Array).size(), 4, 9)
	var g := _mk("1F", "*", {"goals": goals})
	e = g.swap(_c(3, 3), _c(4, 3))
	c = H.ev(e, "combo_activated")[0]
	assert_eq(c["combo"], "burst+falcon")
	var made: Array = H.ev(e, "special_created")[0]["pieces"]
	assert_false(made.is_empty())
	for p in made:
		assert_eq([p["special"], int(p["kind"])], ["falcon", 1])
	assert_eq(H.ev(e, "special_activated").size(), made.size() + 1, "converted + the swapped falcon")


func test_R098_falcon_falcon_targets_are_distinct_goal_tiles() -> void:
	var goals := [{"type": "collect_tile", "kind": 3, "count": 9}]
	var e := _mk("1F", "2F", {"goals": goals}).swap(_c(3, 3), _c(4, 3))
	var ts: Array = H.ev(e, "combo_activated")[0]["targets"]
	var seen: Dictionary = {}
	for t in ts:
		seen[str(t)] = true
	assert_eq(seen.size(), ts.size())
