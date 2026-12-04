extends GutTest
## covers: R-020..R-023, R-061, R-140..R-144 (T-070..T-072, T-080..T-085, T-103)

const H := preload("res://tests/unit/m3_helper.gd")


func test_T070_shuffle_when_no_moves() -> void:
	var g := H.from_ascii(H.NO_MATCH_CHECKER)
	assert_false(g.has_valid_move())
	g.end_turn()
	var e := g.elog.drain()
	assert_eq(H.types(e), ["no_moves", "shuffled", "input_ready"] as Array[String])
	assert_eq(H.ev(e, "shuffled")[0]["mode"], "permute")
	assert_eq(H.runs_count(g), 0)
	assert_true(g.has_valid_move())
	assert_eq(g.moves_left, 20, "a shuffle costs no move")
	assert_eq(g.score, 0)


func test_R142_shuffle_moves_payload_matches_board() -> void:
	var g := H.from_ascii(H.NO_MATCH_CHECKER)
	var kinds_before: Dictionary = {}
	for c in g.board.cells:
		kinds_before[g.piece(c).id] = g.piece(c).kind
	g.end_turn()
	var sh := H.ev(g.elog.drain(), "shuffled")[0]
	for mv in sh["moves"]:
		var to := Vector2i(mv["to"][0], mv["to"][1])
		assert_eq(g.piece(to).id, mv["id"])
		assert_eq(g.piece(to).kind, kinds_before[mv["id"]], "ids and kinds are kept")


func test_T071_shuffle_deterministic() -> void:
	var a := H.from_ascii(H.NO_MATCH_CHECKER, {"seed": 7})
	var b := H.from_ascii(H.NO_MATCH_CHECKER, {"seed": 7})
	var c := H.from_ascii(H.NO_MATCH_CHECKER, {"seed": 8})
	a.end_turn()
	b.end_turn()
	c.end_turn()
	assert_eq(H.ascii(a), H.ascii(b))
	assert_ne(H.ascii(a), H.ascii(c))


func test_R142_shuffle_draws_only_misc() -> void:
	var g := H.from_ascii(H.NO_MATCH_CHECKER, {"seed": 7})
	var fill := g.fill_rng.state
	g.end_turn()
	assert_eq(g.fill_rng.state, fill)


func test_T072_shuffle_leaves_crates_and_locks_fixed() -> void:
	var rows: Array[String] = ["1 2 1 2 1", "3 c2 3 4 3", "1 2 1 2 1", "3 4 3! 4 3", "1 2 1 2 1"]
	var g := H.from_ascii(rows, {"seed": 3})
	var crate := g.piece(Vector2i(1, 1)).id
	var lock := g.piece(Vector2i(2, 3)).id
	g.shuffle()
	assert_eq(g.piece(Vector2i(1, 1)).id, crate)
	assert_eq(g.piece(Vector2i(2, 3)).id, lock)
	assert_true(g.piece(Vector2i(2, 3)).locked)


func test_T080_initial_board_clean_and_playable() -> void:
	var lv := H.level_dict(8, 8, [1, 2, 3, 4, 5], 1)
	var bad := 0
	for s in range(1, 301):
		var g := H.game_from_level(lv, s)
		if g.status != "playing" or H.runs_count(g) != 0 or not g.has_valid_move():
			bad += 1
	assert_eq(bad, 0)


func test_T081_initial_board_deterministic() -> void:
	var lv := H.level_dict(7, 7, [1, 2, 3], 42)
	var a := H.game_from_level(lv)
	var b := H.game_from_level(lv)
	assert_eq(H.ascii(a), H.ascii(b))
	var c := H.game_from_level(lv, 43)
	assert_ne(H.ascii(a), H.ascii(c))


func test_T082_three_kind_pool_boards_generate() -> void:
	var lv := H.level_dict(8, 9, [1, 2, 3], 1)   # 9x9 in the reference; 8x9 is the max board (R-001)
	var bad := 0
	for s in range(1, 101):
		var g := H.game_from_level(lv, s)
		if g.status != "playing" or H.runs_count(g) != 0:
			bad += 1
	assert_eq(bad, 0)


func test_R021_fixed_tiles_count_in_the_filter() -> void:
	var lv := H.level_dict(5, 5, [1, 2, 3, 4], 9)
	lv["board"]["grid"] = ["11???", "?????", "??.??", "?????", "????3"]
	var g := H.game_from_level(lv)
	assert_eq(g.status, "playing")
	assert_eq(g.piece(Vector2i(0, 0)).kind, 1)
	assert_ne(g.piece(Vector2i(2, 0)).kind, 1)
	assert_null(g.piece(Vector2i(2, 2)))
	assert_eq(g.piece(Vector2i(4, 4)).kind, 3)
	assert_eq(H.runs_count(g), 0)


func test_R004_initial_ids_row_major_from_1() -> void:
	var g := H.game_from_level(H.level_dict(6, 6, [1, 2, 3, 4, 5], 3))
	var expect := 1
	for c in g.board.cells:
		assert_eq(g.piece(c).id, expect)
		expect += 1


func test_R023_impossible_board_is_invalid() -> void:
	var lv := H.level_dict(4, 4, [1, 2, 3], 1)
	lv["board"]["grid"] = ["1111", "2222", "3333", "1212"]
	var lvd := LevelData.from_dict(lv, H.rules())
	var g := Match3Game.new(H.rules())
	var e := g.start(lvd)
	assert_eq(g.status, "invalid")
	assert_ne(g.invalid_reason, "")
	assert_eq(e.size(), 0)


func test_T084_reroll_fallback_when_permutation_budget_is_zero() -> void:
	var r := H.rules().copy()
	r.shuffle_max_attempts = 0
	var g := H.from_ascii(H.NO_MATCH_CHECKER, {"seed": 11, "rules": r})
	g.end_turn()
	var e := g.elog.drain()
	var sh := H.ev(e, "shuffled")[0]
	assert_eq(sh["mode"], "reroll")
	assert_eq(H.runs_count(g), 0)
	assert_true(g.has_valid_move())
	for ch in sh["changes"]:
		var c := Vector2i(ch["cell"][0], ch["cell"][1])
		assert_eq(g.piece(c).kind, ch["kind"])
		assert_eq(g.piece(c).id, ch["id"])


func test_T085_safe_refill_filter_blocks_completed_runs() -> void:
	var lv := H.level_dict(8, 8, [1, 2, 3, 4], 9, {"refill": "safe"})
	var bad := 0
	for s in range(1, 120):
		var g := H.game_from_level(lv, s)
		for x in 8:
			g.board.put(Vector2i(x, 0), null)
			g.board.put(Vector2i(x, 1), null)
		g.gravity_refill(1)
		if H.runs_count(g) != 0:
			bad += 1
	assert_eq(bad, 0)


## T-083 adapted: deterministic move choice instead of Python's random.Random(1).
func test_T083_safe_refill_never_spawns_matches() -> void:
	var lv := H.level_dict(8, 8, [1, 2, 3, 4, 5], 5, {"refill": "safe", "moves": 40})
	lv["goals"] = [{"type": "score", "target": 1000000000}]
	var g := H.game_from_level(lv)
	for i in 15:
		var mv := g.legal_swaps()
		if mv.is_empty() or g.status != "playing":
			break
		var pick: Array = mv[(i * 7 + 3) % mv.size()]
		g.swap(pick[0], pick[1])
		assert_eq(H.runs_count(g), 0)


func test_T103_initial_boards_never_contain_squares() -> void:
	var lv := H.level_dict(8, 9, [1, 2, 3, 4], 1)
	var bad := 0
	for s in range(1, 150):
		var g := H.game_from_level(lv, s)
		if not g.board.find_squares().is_empty():
			bad += 1
	assert_eq(bad, 0)


func test_R144_board_stable_after_every_turn() -> void:
	var lv := H.level_dict(7, 8, [1, 2, 3, 4, 5, 6], 31, {"moves": 60})
	lv["goals"] = [{"type": "score", "target": 1000000000}]
	var g := H.game_from_level(lv)
	for i in 40:
		if g.status != "playing":
			break
		var mv := g.legal_swaps()
		var pick: Array = mv[(i * 5 + 1) % mv.size()]
		g.swap(pick[0], pick[1])
		assert_eq(H.runs_count(g), 0)
		var ids: Dictionary = {}
		for c in g.board.cells:
			var p := g.piece(c)
			assert_not_null(p)
			assert_true(g.pool.has(p.kind))
			ids[p.id] = true
		assert_eq(ids.size(), g.board.cells.size(), "ids unique")
		if g.status == "playing":
			assert_true(g.has_valid_move())
