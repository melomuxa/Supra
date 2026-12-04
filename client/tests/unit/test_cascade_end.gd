extends GutTest
## covers: R-050, R-070, R-071, R-072, R-073, R-120, R-122, R-123, R-124, R-125, R-126, R-127
## (T-060..T-066)

const H := preload("res://tests/unit/m3_helper.gd")


func test_T060_cascade_multiplier() -> void:
	var g := H.from_ascii(H.B3, {"script": [3, 3, 3]})
	var e := g.swap(Vector2i(2, 2), Vector2i(3, 2))
	var cs := H.ev(e, "cascade_step")
	assert_eq(cs.size(), 1)
	assert_eq([cs[0]["step"], cs[0]["multiplier_pct"]], [2, 150])
	var p := H.piece_score()
	assert_eq(g.score, 3 * p + 3 * p * 3 / 2)
	assert_eq(g.last_steps, 2)


func test_R070_multiplier_table() -> void:
	var g := H.from_ascii(H.B3)
	var got: Array[int] = []
	for step in range(1, 8):
		got.append(g.mult_pct(step))
	assert_eq(got, [100, 150, 200, 250, 300, 300, 300] as Array[int])


func test_T061_win_when_goals_met_after_settle() -> void:
	var g := H.from_ascii(H.B3, {"goals": [{"type": "collect_tile", "kind": 1, "count": 3}],
			"script": [4, 1, 2], "moves": 5})
	var e := g.swap(Vector2i(2, 2), Vector2i(3, 2))
	var won := H.ev(e, "level_won")[0]
	assert_eq(won["moves_left"], 4)
	assert_eq(won["bonus_score"], 4 * H.rules().score_leftover_move)
	assert_eq(g.status, "won")
	assert_eq(H.ev(e, "input_ready").size(), 0, "no input_ready after the level ends")


func test_R073_stars() -> void:
	var p := H.piece_score()
	var bonus := 4 * H.rules().score_leftover_move
	var final := 3 * p + bonus
	var cases := [[[final + 1, final + 2], 1], [[final, final + 1], 2], [[final - 1, final], 3]]
	for c in cases:
		var g := H.from_ascii(H.B3, {"goals": [{"type": "collect_tile", "kind": 1, "count": 3}],
				"script": [4, 1, 2], "moves": 5, "stars": c[0]})
		var e := g.swap(Vector2i(2, 2), Vector2i(3, 2))
		assert_eq(H.ev(e, "level_won")[0]["stars"], c[1])


func test_T062_lose_when_out_of_moves() -> void:
	var g := H.from_ascii(H.B3, {"goals": [{"type": "collect_tile", "kind": 1, "count": 99}],
			"script": [4, 1, 2], "moves": 1})
	var e := g.swap(Vector2i(2, 2), Vector2i(3, 2))
	var lost := H.ev(e, "level_lost")[0]
	assert_eq(lost["reason"], "out_of_moves")
	assert_eq(lost["goals"], [{"type": "collect_tile", "current": 3, "target": 99}])
	assert_eq(g.status, "lost")


func test_T063_collect_counts_cascade_clears() -> void:
	# adapted: the original uses an M2 bomb; here the step-2 cascade clears three more 1s
	var g := H.from_ascii(H.B3, {"goals": [{"type": "collect_tile", "kind": 1, "count": 99}],
			"script": [1, 1, 1, 4, 2, 3]})
	var e := g.swap(Vector2i(2, 2), Vector2i(3, 2))
	assert_true(H.ev(e, "cascade_step").size() >= 1)
	assert_eq(g.goals[0]["progress"], 6)
	var gp := H.ev(e, "goal_progress")
	assert_eq(gp.size(), 2, "goal_progress once per step when it changed")
	assert_eq([gp[0]["current"], gp[1]["current"]], [3, 6])


func test_T064_score_goal() -> void:
	var g := H.from_ascii(H.B3, {"goals": [{"type": "score", "target": 30}], "script": [4, 1, 2]})
	g.swap(Vector2i(2, 2), Vector2i(3, 2))
	assert_eq(g.status, "won")


func test_R122_score_goal_progress_event() -> void:
	var g := H.from_ascii(H.B3, {"goals": [{"type": "score", "target": 1000}], "script": [4, 1, 2]})
	var e := g.swap(Vector2i(2, 2), Vector2i(3, 2))
	var gp := H.ev(e, "goal_progress")[0]
	assert_eq([gp["goal_type"], gp["current"], gp["target"], gp["completed"]],
			["score", 3 * H.piece_score(), 1000, false])


func test_T065_continue_once_per_round() -> void:
	var g := H.from_ascii(H.B3, {"goals": [{"type": "collect_tile", "kind": 1, "count": 99}],
			"script": [4, 1, 2], "moves": 1})
	g.swap(Vector2i(2, 2), Vector2i(3, 2))
	assert_eq(g.status, "lost")
	var e := g.continue_level()
	assert_eq(g.status, "playing")
	assert_eq(g.moves_left, H.rules().ad_extra_moves)
	assert_eq(H.ev(e, "moves_changed")[0]["reason"], "ad_extra_moves")
	assert_eq(H.ev(e, "moves_changed")[0]["delta"], H.rules().ad_extra_moves)
	assert_eq(H.ev(e, "input_ready")[0]["moves_left"], 5)
	var left := g.moves_left
	for i in left:
		var mv: Array = g.legal_swaps()[0]
		g.swap(mv[0], mv[1])
	assert_eq(g.status, "lost")
	assert_eq(g.continue_level().size(), 0, "a second continue is refused with no events")
	assert_eq(g.status, "lost")


func test_R127_continue_refused_while_playing_or_won() -> void:
	var g := H.from_ascii(H.B3)
	assert_eq(g.continue_level().size(), 0)
	assert_eq(g.moves_left, 20)


func test_T066_goal_met_mid_cascade_still_finishes_then_wins() -> void:
	var g := H.from_ascii(H.B3, {"goals": [{"type": "collect_tile", "kind": 1, "count": 3}],
			"script": [3, 3, 3, 4, 4, 4], "moves": 5})
	var e := g.swap(Vector2i(2, 2), Vector2i(3, 2))
	assert_true(H.ev(e, "cascade_step").size() >= 1)
	assert_eq(H.ev(e, "level_won").size(), 1)
	assert_eq(e[e.size() - 1]["type"], "level_won")


func test_R124_win_beats_lose_on_last_move() -> void:
	var g := H.from_ascii(H.B3, {"goals": [{"type": "collect_tile", "kind": 1, "count": 3}],
			"script": [4, 1, 2], "moves": 1})
	var e := g.swap(Vector2i(2, 2), Vector2i(3, 2))
	assert_eq(H.ev(e, "level_won").size(), 1)
	assert_eq(H.ev(e, "level_lost").size(), 0)
	assert_eq(H.ev(e, "level_won")[0]["bonus_score"], 0)
