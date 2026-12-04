extends GutTest
## covers: R-040, R-041, R-042 (M1 shapes), R-051, R-053, R-059, R-060, R-071, R-102 (lock)
## (T-020, T-025/T-026/T-101 shape part, T-027, T-028, T-055, T-056 adapted, T-102)

const H := preload("res://tests/unit/m3_helper.gd")


func test_T020_simple_match3_gravity_refill() -> void:
	var g := H.from_ascii(H.B3, {"script": [4, 1, 2]})
	var e := g.swap(Vector2i(2, 2), Vector2i(3, 2))
	assert_eq(g.moves_left, 19)
	var m := H.ev(e, "matched")
	assert_eq(m.size(), 1)
	var grp: Dictionary = m[0]["groups"][0]
	assert_eq(grp["shape"], "line3")
	assert_eq(grp["cells"], [[0, 2], [1, 2], [2, 2]])
	assert_null(grp["creates"])
	assert_eq(H.ev(e, "special_created").size(), 0)
	assert_eq(H.ascii(g), ["4 1 2 2 3",
			"2 3 4 3 4",
			"3 4 2 2 3",
			"4 2 3 4 2",
			"2 3 4 2 3"] as Array[String])
	assert_eq(g.score, 3 * H.piece_score())
	assert_eq(g.status, "playing")
	assert_eq(H.types(e), ["swapped", "moves_changed", "matched", "tiles_cleared",
			"score_changed", "goal_progress", "tiles_fell", "tiles_spawned", "input_ready"] as Array[String])


func test_T020b_event_envelope_seq_and_turn() -> void:
	var g := H.from_ascii(H.B3, {"script": [4, 1, 2]})
	var e := g.swap(Vector2i(2, 2), Vector2i(3, 2))
	for i in e.size():
		assert_eq(e[i]["seq"], i + 1)
		assert_eq(e[i]["turn"], 1)


func test_T020c_fall_and_spawn_payloads() -> void:
	var g := H.from_ascii(H.B3, {"script": [4, 1, 2]})
	var e := g.swap(Vector2i(2, 2), Vector2i(3, 2))
	var fell: Array = H.ev(e, "tiles_fell")[0]["moves"]
	assert_eq(fell.size(), 6, "two tiles above each cleared cell fall one row")
	for mv in fell:
		assert_eq(mv["to"][1] - mv["from"][1], 1)
	var sp: Array = H.ev(e, "tiles_spawned")[0]["tiles"]
	assert_eq(sp.size(), 3)
	for t in sp:
		assert_eq(t["cell"][1], 0)
		assert_eq(t["from"], [t["cell"][0], -1], "enters directly above the segment top")
	var cl: Array = H.ev(e, "tiles_cleared")[0]["tiles"]
	assert_eq(cl.size(), 3)
	assert_eq(cl[0]["cause"], "match")
	assert_null(cl[0]["special"])


func test_T027_two_groups_one_swap() -> void:
	var rows: Array[String] = ["3 4 3 4 3 4",
			"4 3 4 3 4 3",
			"1 1 2 1 2 2",
			"3 4 3 4 3 4",
			"4 3 4 3 4 3"]
	var g := H.from_ascii(rows, {"script": [3, 4, 3, 4, 3, 4]})
	var e := g.swap(Vector2i(2, 2), Vector2i(3, 2))
	var m: Array = H.ev(e, "matched")[0]["groups"]
	assert_eq(m.size(), 2)
	assert_eq([m[0]["kind"], m[1]["kind"]], [1, 2], "ordered by first cell, row-major")
	assert_eq([m[0]["shape"], m[1]["shape"]], ["line3", "line3"])
	assert_eq([m[0]["group_id"], m[1]["group_id"]], [0, 1])
	var n := 0
	for c in H.ev(e, "tiles_cleared"):
		if c["step"] == 1:
			n += (c["tiles"] as Array).size()
	assert_eq(n, 6)


func test_T028_matches_need_matchable_kind_not_crate_or_burst() -> void:
	var g := H.from_ascii(["1 1 c2 1 1", "3 4 3 4 3", "4 3 4 3 4"])
	assert_eq(MatchFinder.find_groups(g.board, false).size(), 0)
	g = H.from_ascii(["1 1 * 1 1", "3 4 3 4 3", "4 3 4 3 4"])
	assert_eq(MatchFinder.find_groups(g.board, false).size(), 0)


## T-025/T-026/T-101 (shape part): in M1 shapes are classified, no special is created.
func test_M1_shapes_line4_line5_cross() -> void:
	var g := H.from_ascii(["1 1 1 1 2", "3 4 3 4 3", "4 3 4 3 4", "3 4 3 4 3", "4 3 4 3 4"])
	var grp: Dictionary = MatchFinder.find_groups(g.board, false)[0]
	assert_eq([grp["shape"], grp["special"], grp["spawn"]], ["line4", null, null])
	g = H.from_ascii(["3 4 3 4 3", "4 3 4 3 4", "1 1 1 1 1", "4 3 4 3 4", "3 4 3 4 3"])
	assert_eq(MatchFinder.find_groups(g.board, false)[0]["shape"], "line5")
	g = H.from_ascii(["1 2 3 4 2", "1 3 4 1 3", "1 1 1 3 4", "3 4 2 1 2", "4 2 3 4 1"])
	grp = MatchFinder.find_groups(g.board, false)[0]
	assert_eq(grp["shape"], "cross")
	assert_eq((grp["cells"] as Array).size(), 5)


func test_T026_priority_line5_over_cross() -> void:
	var g := H.from_ascii(["1 1 1 1 1", "3 4 1 4 3", "4 3 1 3 4", "3 4 2 4 3", "4 3 4 3 4"])
	var grp: Dictionary = MatchFinder.find_groups(g.board, false)[0]
	assert_eq(grp["shape"], "line5")
	assert_eq((grp["cells"] as Array).size(), 7)


func test_T101_shape_priority_without_squares() -> void:
	var rows: Array[String] = ["1 1 1 1 3", "4 1 1 2 4", "2 3 4 3 2", "3 4 3 4 3", "4 3 4 3 4"]
	assert_eq(MatchFinder.find_groups(H.from_ascii(rows).board, false)[0]["shape"], "line4")
	rows = ["1 1 1 1 3", "1 1 4 2 4", "1 3 4 3 2", "3 4 3 4 3", "4 3 4 3 4"]
	assert_eq(MatchFinder.find_groups(H.from_ascii(rows).board, false)[0]["shape"], "cross")
	rows = ["1 1 1 1 1", "1 1 4 2 4", "2 3 4 3 2", "3 4 3 4 3", "4 3 4 3 4"]
	assert_eq(MatchFinder.find_groups(H.from_ascii(rows).board, false)[0]["shape"], "line5")
	# T-101's first board (3-run + 2x2 squares): in M1 squares are ignored -> a plain line3
	rows = ["3 4 3 4 3", "4 1 1 1 4", "2 1 1 2 1", "3 4 3 4 3", "4 3 4 3 4"]
	var gs := MatchFinder.find_groups(H.from_ascii(rows).board, false)
	assert_eq(gs.size(), 1)
	assert_eq(gs[0]["shape"], "line3")


func test_T102_m1_gate_squares_and_specials_off() -> void:
	var sq: Array[String] = ["3 4 3 4 3", "4 1 1 3 4", "2 1 2 1 2", "3 4 3 4 3", "4 3 4 3 4"]
	var m1 := {"specials": false, "boosters": false, "blockers": false}
	var g := H.from_ascii(sq, {"features": m1})
	assert_eq(g.swap_reason(Vector2i(3, 2), Vector2i(2, 2)), "no_match", "a 2x2 is not a match in M1")
	g = H.from_ascii(["1 1 3 1 2", "3 4 1 4 3", "4 3 4 3 4", "3 4 3 4 3", "4 3 4 3 4"],
			{"script": [2, 3, 4, 2, 2, 3, 4, 2, 2, 3, 4, 2], "features": m1})
	var e := g.swap(Vector2i(2, 1), Vector2i(2, 0))
	assert_eq(H.ev(e, "special_created").size(), 0)
	assert_null(H.ev(e, "matched")[0]["groups"][0]["creates"])
	assert_eq(g.score, 4 * H.piece_score())


func test_T055_lock_absorbs_clear() -> void:
	var rows: Array[String] = ["3 4 2 3 4", "4 3 1 4 3", "1 1! 2 3 4", "3 4 1 2 3", "2 3 4 1 2"]
	var g := H.from_ascii(rows, {"script": [2, 3, 4, 2, 3, 4, 2, 3, 4]})
	var lock_id := g.piece(Vector2i(1, 2)).id
	var e := g.swap(Vector2i(2, 1), Vector2i(2, 2))
	var bc: Array = []
	for b in H.ev(e, "blocker_cleared"):
		bc.append(b["blocker"])
	assert_eq(bc, ["lock"])
	assert_eq(g.piece(Vector2i(1, 2)).id, lock_id)
	assert_false(g.piece(Vector2i(1, 2)).locked)
	var n := 0
	for c in H.ev(e, "tiles_cleared"):
		n += (c["tiles"] as Array).size()
	assert_eq(n, 2)


## T-056 adapted (the original uses the M2 whip): gravity and refill stay inside segments.
func test_T056_gravity_in_segments_across_holes() -> void:
	var rows := H.pattern(5)
	rows[2] = "1 2 . 4 1"
	var g := H.from_ascii(rows, {"script": [4]})
	var moved_id := g.piece(Vector2i(2, 3)).id
	g.board.put(Vector2i(2, 4), null)
	g.gravity_refill(1)
	var e := g.elog.drain()
	var fell: Array = H.ev(e, "tiles_fell")[0]["moves"]
	assert_eq(fell.size(), 1)
	assert_eq([fell[0]["id"], fell[0]["from"], fell[0]["to"]], [moved_id, [2, 3], [2, 4]])
	var sp: Array = H.ev(e, "tiles_spawned")[0]["tiles"]
	assert_eq(sp.size(), 1)
	assert_eq(sp[0]["cell"], [2, 3], "upper segment untouched: nothing crosses the hole")
	assert_eq(sp[0]["from"], [2, 2], "spawns just above its own segment top")
	assert_null(g.board.at(2, 2))


func test_R060_refill_order_columns_left_to_right_bottom_up() -> void:
	var g := H.from_ascii(H.pattern(4), {"script": [1, 2, 3, 4]})
	g.board.put(Vector2i(0, 0), null)
	g.board.put(Vector2i(0, 1), null)
	g.board.put(Vector2i(2, 0), null)
	g.board.put(Vector2i(2, 1), null)
	g.gravity_refill(1)
	var sp: Array = H.ev(g.elog.drain(), "tiles_spawned")[0]["tiles"]
	var got: Array = []
	for t in sp:
		got.append([t["cell"], t["kind"], t["from"]])
	assert_eq(got, [[[0, 1], 1, [0, -1]], [[0, 0], 2, [0, -2]],
			[[2, 1], 3, [2, -1]], [[2, 0], 4, [2, -2]]])
