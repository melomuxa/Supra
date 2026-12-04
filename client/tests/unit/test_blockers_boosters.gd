extends GutTest
## M2 blocker primitives (R-100..R-103, R-053, R-058) and boosters (R-150..R-152).
## Ports of docs/design/tools/test_rules.py TestBlockers, T-063 (chain clears) and T-130, ids kept.

const H := preload("res://tests/unit/m3_helper.gd")


func _c(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)


func _crate_events(e: Array[Dictionary], type: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d in H.ev(e, type):
		if d["blocker"] == "crate":
			out.append(d)
	return out


func _cleared(e: Array[Dictionary]) -> int:
	var n := 0
	for c in H.ev(e, "tiles_cleared"):
		n += (c["tiles"] as Array).size()
	return n


# ------------------------------------------------------------------ crates

func test_T050_crate_one_damage_per_step_even_with_direct_and_adjacent() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 3): "2B", _c(4, 3): "c3"}), {"script": H.cycle_script(80),
			"goals": [{"type": "clear_blocker", "blocker": "crate"}]})
	var e := g.whip(_c(3, 3))
	var dmg := _crate_events(e, "blocker_damaged")
	assert_eq(dmg.size(), 1)
	assert_eq(int(dmg[0]["hp_after"]), 2)
	assert_null(dmg[0]["wave"], "R-058 crate damage is after the chain, not in a wave")


func test_T051_crate_destroyed_counts_goal() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 3): "c1"}), {"script": H.cycle_script(80),
			"goals": [{"type": "clear_blocker", "blocker": "crate"}]})
	assert_eq(int(g.goals[0]["count"]), 1, "R-025 count from the board")
	var e := g.whip(_c(3, 2))
	assert_eq(H.ev(e, "blocker_cleared").size(), 1)
	assert_eq(g.status, "won")


func test_T052_whip_destroys_crate_outright_up_to_hp3() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 3): "c3"}), {"script": H.cycle_script(80),
			"goals": [{"type": "clear_blocker", "blocker": "crate"}]})
	var e := g.whip(_c(3, 3))
	var dmg := _crate_events(e, "blocker_damaged")
	assert_eq(int(dmg[0]["hp_after"]), 0)
	assert_false(dmg[0].has("wave"), "the whip's own crate hit has no wave (reference payload)")
	assert_eq(g.status, "won")
	assert_eq(g.moves_left, 20, "boosters cost no move")


func test_T053_crate_falls_with_gravity() -> void:
	var g := H.m2(H.pattern(5, {_c(1, 1): "c2"}), {"script": H.cycle_script(80)})
	var crate_id := g.piece(_c(1, 1)).id
	g.whip(_c(1, 3))
	var found: Array[Vector2i] = []
	for c in g.board.cells:
		if g.piece(c).id == crate_id:
			found.append(c)
	assert_eq(found, [_c(1, 2)] as Array[Vector2i])


func test_R101_crate_is_not_damaged_by_a_match_hit_only_adjacency() -> void:
	# match next to a crate: adjacency damage 1 (R-058), crate never in a group (R-005)
	var rows: Array[String] = ["2 3 4 2 3", "3 4 2 3 4", "1 1 2 1 3", "c2 2 3 4 2", "2 3 4 2 3"]
	var g := H.m2(rows, {"script": [4, 1, 2]})
	var e := g.swap(_c(2, 2), _c(3, 2))
	var dmg := _crate_events(e, "blocker_damaged")
	assert_eq(dmg.size(), 1)
	assert_eq(int(dmg[0]["hp_after"]), 1)


# ------------------------------------------------------------------ floor and lock

func test_T054_floor_layers() -> void:
	var floor := [". . . . .", ". . . . .", ". . 2 . .", ". . . . .", ". . . . ."]
	var g := H.m2(H.pattern(5), {"floor": floor, "script": H.cycle_script(80),
			"goals": [{"type": "clear_blocker", "blocker": "floor"}]})
	assert_eq(int(g.goals[0]["count"]), 1)
	var e := g.whip(_c(2, 2))
	assert_eq(g.board.floor_at(_c(2, 2)), 1)
	assert_eq(int(H.ev(e, "blocker_damaged")[0]["hp_after"]), 1)
	assert_eq(g.status, "playing")
	e = g.whip(_c(2, 2))
	assert_eq(g.board.floor_at(_c(2, 2)), 0)
	assert_eq(H.ev(e, "blocker_cleared")[0]["blocker"], "floor")
	assert_eq(g.status, "won")


func test_R100_floor_ignores_lock_removal() -> void:
	var floor := [". . . . .", ". . . . .", ". . . . .", ". . . . .", ". . . . ."]
	floor[2] = "1 1 . . ."
	var rows: Array[String] = ["3 4 2 3 4", "4 3 1 4 3", "1 1! 2 3 4", "3 4 1 2 3", "2 3 4 1 2"]
	var g := H.m2(rows, {"floor": floor, "script": [2, 3, 4, 2, 3, 4, 2, 3, 4]})
	g.swap(_c(2, 1), _c(2, 2))
	assert_eq(g.board.floor_at(_c(1, 2)), 1, "a lock removal does not damage the floor")
	assert_eq(g.board.floor_at(_c(0, 2)), 0, "a removed tile does")


func test_T055_lock_absorbs_clear_with_specials_on() -> void:
	var rows: Array[String] = ["3 4 2 3 4", "4 3 1 4 3", "1 1! 2 3 4", "3 4 1 2 3", "2 3 4 1 2"]
	var g := H.m2(rows, {"script": [2, 3, 4, 2, 3, 4, 2, 3, 4]})
	var lock_id := g.piece(_c(1, 2)).id
	var e := g.swap(_c(2, 1), _c(2, 2))
	var kinds: Array = []
	for b in H.ev(e, "blocker_cleared"):
		kinds.append(b["blocker"])
	assert_eq(kinds, ["lock"])
	assert_eq(g.piece(_c(1, 2)).id, lock_id)
	assert_false(g.piece(_c(1, 2)).locked)
	assert_eq(_cleared(e), 2)


func test_T057_whip_removes_locked_tile_and_lock() -> void:
	var g := H.m2(H.pattern(5, {_c(2, 2): "3!"}), {"script": H.cycle_script(30)})
	var e := g.whip(_c(2, 2))
	assert_eq(_cleared(e), 1)
	assert_eq(H.ev(e, "blocker_cleared").size(), 0)


func test_R102_lock_not_converted_by_burst_line() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 3): "2H", _c(4, 3): "*", _c(0, 2): "1!"}),
			{"script": H.cycle_script(300)})
	var lid := g.piece(_c(0, 2)).id
	var e := g.swap(_c(3, 3), _c(4, 3))
	for p in H.ev(e, "special_created")[0]["pieces"]:
		assert_ne(int(p["id"]), lid)


# ------------------------------------------------------------------ goals through chains

func test_T063_collect_counts_specials_and_chain_clears() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 3): "2B"}), {"script": H.cycle_script(80),
			"goals": [{"type": "collect_tile", "kind": 1, "count": 99}]})
	var n1 := 0
	for c in g.board.square(_c(3, 3), 1):
		if g.piece(c).kind == 1:
			n1 += 1
	g.whip(_c(3, 3))
	assert_true(int(g.goals[0]["progress"]) >= n1)


# ------------------------------------------------------------------ boosters

func test_R150_boosters_rejected_when_not_playing_or_bad_cell() -> void:
	var rows := H.pattern(5)
	rows[0] = "1 . 3 4 1"
	var g := H.m2(rows)
	var e := g.whip(_c(1, 0))
	assert_eq(H.types(e), ["booster_rejected"] as Array[String])
	assert_eq(e[0]["booster"], "whip")
	assert_eq(e[0]["cell"], [1, 0])
	e = g.whip(_c(9, 9))
	assert_eq(e[0]["type"], "booster_rejected")
	assert_eq(g.turn, 0, "a rejected booster is not a turn")
	g.status = "won"
	assert_eq(H.ev(g.whip(_c(0, 0)), "booster_rejected").size(), 1)


func test_R150_boosters_gate_off_rejects() -> void:
	var g := H.from_ascii(H.pattern(5), {"features": {"boosters": false}})
	assert_eq(H.ev(g.whip(_c(0, 0)), "booster_rejected").size(), 1)
	assert_eq(H.ev(g.wind(), "booster_rejected").size(), 1)
	assert_eq(g.turn, 0)


func test_R151_whip_event_order_and_no_move_cost() -> void:
	var g := H.m2(H.pattern(5), {"script": H.cycle_script(30)})
	var e := g.whip(_c(2, 2))
	var t := H.types(e)
	assert_eq(t[0], "booster_used")
	assert_eq(t[1], "tiles_cleared")
	assert_eq(e[1]["cause"], "booster")
	assert_eq(t[t.size() - 1], "input_ready")
	assert_eq(g.moves_left, 20)
	assert_eq(g.turn, 1)


func test_T130_wind_costs_no_move_and_shuffles() -> void:
	var g := H.game_from_level(H.level_dict(8, 9, [1, 2, 3, 4, 5], 8,
			{"goals": [{"type": "score", "target": 99999}]}), -1, H.rules_m2())
	var before := H.ascii(g)
	var fill := g.fill_rng.state
	var e := g.wind()
	assert_eq(g.moves_left, 20)
	assert_eq(H.types(e).slice(0, 2), ["booster_used", "shuffled"] as Array[String])
	assert_ne(H.ascii(g), before)
	assert_eq(g.fill_rng.state, fill, "misc stream only")
	assert_eq(g.score, 0)
	assert_true(g.has_valid_move() and not g.board.has_match(true))
	g.status = "lost"
	assert_eq(H.ev(g.wind(), "booster_rejected")[0]["booster"], "wind")
