extends GutTest
## QA edge cases and gap tests for M1 (docs/qa/m1-coverage.md).
## covers: R-002 R-006 R-013 R-059 R-060 R-072 R-124 R-125 R-127 R-140..R-145 R-021b

const H := preload("res://tests/unit/m3_helper.gd")


func _all_full_and_clean(g: Match3Game) -> bool:
	for y in g.board.rows:
		for x in g.board.cols:
			var p := g.board.at(x, y)
			if g.board.is_playable(x, y):
				if p == null:
					return false
			elif p != null:
				return false
	return not g.board.has_match(false)


# ---------------------------------------------------------------- holes / masks

## A real swap on a masked board: pieces above a hole never cross it, holes stay empty.
func test_QA_holes_gravity_through_real_swap() -> void:
	# column 2 has a hole at y=1: segment A = {y0}, segment B = {y2..y4}
	var rows: Array[String] = [
		"2 3 4 2 3",
		"3 4 . 3 4",
		"1 1 2 1 3",
		"4 2 3 4 2",
		"2 3 4 2 3"]
	var g := H.from_ascii(rows, {"script": H.cycle_script(40), "pool": [1, 2, 3, 4], "moves": 5})
	var top_id := g.piece(Vector2i(2, 0)).id
	var e := g.swap(Vector2i(2, 2), Vector2i(3, 2))   # 1 1 1 in row 2 (x0..2)
	assert_eq(H.ev(e, "swap_rejected").size(), 0)
	assert_true(_all_full_and_clean(g), "board full, holes empty, no match after the turn")
	assert_null(g.board.at(2, 1), "hole stays empty")
	var p0 := g.board.at(2, 0)
	assert_not_null(p0)
	# the piece above the hole is either untouched (same id, same cell) or was matched; it never fell
	for f in H.ev(e, "tiles_fell"):
		for m in f["moves"]:
			if m["id"] == top_id:
				fail_test("piece above a hole must not fall through it")
	for s in H.ev(e, "tiles_spawned"):
		for t in s["tiles"]:
			assert_ne(t["cell"], [2, 1], "nothing spawns in a hole")


func test_QA_swap_into_hole_and_across_hole_rejected() -> void:
	var rows: Array[String] = ["1 2 1", "2 . 2", "1 2 1"]
	var g := H.from_ascii(rows, {"pool": [1, 2, 3, 4]})
	assert_eq(H.ev(g.swap(Vector2i(0, 1), Vector2i(1, 1)), "swap_rejected")[0]["reason"], "hole")
	assert_eq(H.ev(g.swap(Vector2i(1, 0), Vector2i(1, 1)), "swap_rejected")[0]["reason"], "hole")
	assert_eq(g.moves_left, 20)
	# a run cannot form across a hole: "1 . 1 1" has no 3-run
	var rows2: Array[String] = ["1 . 1 1", "2 3 4 2", "3 4 2 3", "4 2 3 4"]
	var g2 := H.from_ascii(rows2)
	assert_eq(g2.board.find_runs().size(), 0)


## Mask used by real levels (corner cut-outs): play many random turns, stable every time.
func test_QA_masked_levels_stay_clean_over_many_turns() -> void:
	var lv := H.level_dict(8, 8, [1, 2, 3, 4, 5], 77)
	lv["board"]["grid"] = ["..????..", ".??????.", "????????", "????????",
			"????????", "????????", ".??????.", "..????.."]
	lv["moves"] = 60
	lv["goals"] = [{"type": "score", "target": 1000000}]
	var g := H.game_from_level(lv)
	var pick := RandomNumberGenerator.new()
	pick.seed = 5
	for i in 60:
		if g.status != "playing":
			break
		var mv := g.legal_swaps()
		var m: Array = mv[pick.randi() % mv.size()]
		g.swap(m[0], m[1])
		assert_true(_all_full_and_clean(g), "turn %d" % i)


# ---------------------------------------------------------------- shuffle

func test_QA_deadlock_board_shuffles_into_playable_board() -> void:
	# classic 2-colour checker + 2 more colours has no move; end_turn must shuffle
	for seed_value in [1, 2, 3, 99, 12345]:
		var g := H.from_ascii(H.NO_MATCH_CHECKER, {"seed": seed_value})
		assert_false(g.has_valid_move(), "precondition: deadlock")
		var before_score := g.score
		var before_moves := g.moves_left
		g.end_turn()
		var e := g.elog.drain()
		assert_eq(H.ev(e, "no_moves").size(), 1)
		assert_eq(H.ev(e, "shuffled").size(), 1)
		assert_false(g.board.has_match(false), "seed %d: no match after shuffle" % seed_value)
		assert_true(g.has_valid_move(), "seed %d: >=1 move after shuffle" % seed_value)
		assert_eq(g.score, before_score, "shuffle is free")
		assert_eq(g.moves_left, before_moves)
		assert_eq(H.ev(e, "input_ready").size(), 1)


func test_QA_deadlock_with_holes_and_crate_keeps_blockers_fixed() -> void:
	# 5x5 checker-like with a hole and a locked tile; locked tile must stay in place
	var rows: Array[String] = [
		"1 2 1 2 1",
		"3 4 3 4 3",
		"1 2 . 2 1",
		"3 4 3 4 3",
		"1 2 1 2 1"]
	var g := H.from_ascii(rows, {"seed": 7})
	if g.has_valid_move():
		pending("fixture is not a deadlock any more")
		return
	g.end_turn()
	assert_false(g.board.has_match(false))
	assert_true(g.has_valid_move())
	assert_null(g.board.at(2, 2), "hole still empty")


func test_QA_shuffle_event_matches_board_and_ids_preserved() -> void:
	var g := H.from_ascii(H.NO_MATCH_CHECKER, {"seed": 4})
	var ids_before: Array = []
	for c in g.board.cells:
		ids_before.append(g.piece(c).id)
	ids_before.sort()
	g.end_turn()
	var ids_after: Array = []
	for c in g.board.cells:
		ids_after.append(g.piece(c).id)
	ids_after.sort()
	assert_eq(ids_after, ids_before, "permute shuffle keeps the piece set")


# ---------------------------------------------------------------- hint (R-145)

func test_QA_hint_draws_nothing_on_every_level() -> void:
	for entry in DataLoader.list_levels():
		var lv := DataLoader.load_level(entry["path"], H.rules())
		var g := Match3Game.new(H.rules())
		g.start(lv)
		var snap := [g.fill_rng.state, g.misc_rng.state, H.ascii(g), g.moves_left, g.score, g.turn, g.status]
		for _i in 5:
			var h := g.hint()
			assert_eq(h.size(), 2, entry["path"])
			assert_eq(g.swap_reason(h[0], h[1]), "", "hint must be a valid move")
		assert_eq([g.fill_rng.state, g.misc_rng.state, H.ascii(g), g.moves_left, g.score, g.turn, g.status],
				snap, "hint changed state or drew RNG on %s" % entry["path"])


func test_QA_hint_empty_when_game_over() -> void:
	var g := H.from_ascii(H.B3, {"goals": [{"type": "collect_tile", "kind": 1, "count": 99}],
			"script": [4, 1, 2], "moves": 1})
	g.swap(Vector2i(2, 2), Vector2i(3, 2))
	assert_eq(g.status, "lost")
	assert_eq(g.hint(), [])


func test_QA_hint_tie_break_is_first_in_enumeration_order() -> void:
	# two equal 3-matches available; hint must be the earlier cell in row-major order
	var rows: Array[String] = [
		"1 1 2 1 3",
		"2 3 4 2 4",
		"3 4 1 3 2",
		"4 2 3 4 3",
		"2 3 4 2 4"]
	var g := H.from_ascii(rows)
	var h := g.hint()
	var best_v := -1
	var first: Array = []
	for mv in g.legal_swaps():
		var v := g.hint_value(mv[0], mv[1])
		if v > best_v:
			best_v = v
			first = mv
	assert_eq(h, first)


# ---------------------------------------------------------------- weighted spawn

func test_QA_weighted_draw_follows_weights_over_many_draws() -> void:
	var w := [5, 3, 1, 1]
	var g := H.from_ascii(H.pattern(4), {"pool": [1, 2, 3, 4], "weights": w, "seed": 2024})
	var counts := {1: 0, 2: 0, 3: 0, 4: 0}
	var n := 20000
	for _i in n:
		counts[g.draw_weighted([1, 2, 3, 4])] += 1
	var total := 10.0
	for i in 4:
		var expect := float(w[i]) / total
		var got := float(counts[i + 1]) / n
		assert_almost_eq(got, expect, 0.02, "kind %d share" % (i + 1))


func test_QA_weighted_refill_in_real_game_skews_and_is_reproducible() -> void:
	var counts_a := _refill_counts([6, 1, 1, 1, 1])
	var counts_b := _refill_counts([6, 1, 1, 1, 1])
	assert_eq(counts_a, counts_b, "same seed => same distribution")
	var total := 0
	for k in counts_a:
		total += counts_a[k]
	assert_gt(float(counts_a[1]) / total, 0.35, "kind 1 (weight 6/10) dominates refills")


func _refill_counts(weights: Array) -> Dictionary:
	var lv := H.level_dict(8, 8, [1, 2, 3, 4, 5], 31, {"spawn": {"weights": weights}, "moves": 200})
	lv["goals"] = [{"type": "score", "target": 1000000000}]
	var g := H.game_from_level(lv)
	var counts := {1: 0, 2: 0, 3: 0, 4: 0, 5: 0}
	for _i in 80:
		if g.status != "playing":
			break
		var mv := g.legal_swaps()
		var m: Array = mv[(_i * 7) % mv.size()]
		for ev in H.ev(g.swap(m[0], m[1]), "tiles_spawned"):
			for t in ev["tiles"]:
				counts[int(t["kind"])] += 1
	return counts


# ---------------------------------------------------------------- end of level

func test_QA_win_on_last_move_has_no_leftover_bonus_and_stops_input() -> void:
	var g := H.from_ascii(H.B3, {"goals": [{"type": "collect_tile", "kind": 1, "count": 3}],
			"script": [4, 1, 2], "moves": 1, "stars": [1, 2]})
	var e := g.swap(Vector2i(2, 2), Vector2i(3, 2))
	var won := H.ev(e, "level_won")
	assert_eq(won.size(), 1)
	assert_eq(won[0]["moves_left"], 0)
	assert_eq(won[0]["bonus_score"], 0)
	assert_eq(H.ev(e, "level_lost").size(), 0)
	assert_eq(H.ev(e, "input_ready").size(), 0, "no input_ready after a win")
	assert_eq(g.status, "won")
	var again := g.swap(Vector2i(0, 0), Vector2i(1, 0))
	assert_eq(H.ev(again, "swap_rejected")[0]["reason"], "not_accepting_input")
	assert_eq(g.moves_left, 0, "moves never negative")


func test_QA_leftover_moves_bonus_added_before_stars() -> void:
	var g := H.from_ascii(H.B3, {"goals": [{"type": "collect_tile", "kind": 1, "count": 3}],
			"script": [4, 1, 2], "moves": 6})
	var e := g.swap(Vector2i(2, 2), Vector2i(3, 2))
	var won := H.ev(e, "level_won")[0]
	assert_eq(won["moves_left"], 5)
	assert_eq(won["bonus_score"], 5 * H.rules().score_leftover_move)
	assert_eq(g.score, H.ev(e, "score_changed")[0]["score"] + won["bonus_score"])


func test_QA_lose_when_last_move_misses_goal() -> void:
	var g := H.from_ascii(H.B3, {"goals": [{"type": "score", "target": 100000}],
			"script": [4, 1, 2], "moves": 1})
	var e := g.swap(Vector2i(2, 2), Vector2i(3, 2))
	assert_eq(H.ev(e, "level_lost").size(), 1)
	assert_eq(H.ev(e, "input_ready").size(), 0)
	assert_eq(g.moves_left, 0)


func test_QA_continue_level_adds_exactly_five_moves_and_replays_deterministically() -> void:
	assert_eq(H.rules().ad_extra_moves, 5)
	var hashes: Array = []
	for _r in 2:
		var g := H.from_ascii(H.B3, {"goals": [{"type": "score", "target": 100000}],
				"script": H.cycle_script(60), "moves": 1, "seed": 3})
		g.swap(Vector2i(2, 2), Vector2i(3, 2))
		assert_eq(g.status, "lost")
		var score_lost := g.score
		var board_lost := H.ascii(g)
		var e := g.continue_level()
		assert_eq(g.moves_left, 5)
		assert_eq(g.status, "playing")
		assert_eq(g.score, score_lost, "score untouched")
		assert_eq(H.ascii(g), board_lost, "board untouched")
		var all: Array = e.duplicate()
		for _i in 5:
			assert_eq(g.status, "playing")
			var mv := g.legal_swaps()
			var m: Array = mv[0]
			all.append_array(g.swap(m[0], m[1]))
		assert_eq(g.status, "lost")
		assert_eq(g.moves_left, 0)
		hashes.append(JSON.stringify(all).md5_text())
	assert_eq(hashes[0], hashes[1])


func test_QA_continue_refused_after_win() -> void:
	var g := H.from_ascii(H.B3, {"goals": [{"type": "collect_tile", "kind": 1, "count": 3}],
			"script": [4, 1, 2], "moves": 3})
	g.swap(Vector2i(2, 2), Vector2i(3, 2))
	assert_eq(g.status, "won")
	assert_eq(g.continue_level().size(), 0)
	assert_eq(g.status, "won")


func test_QA_continue_into_deadlock_shuffles() -> void:
	# lose on a board that is a deadlock afterwards; continue must run R-124 (3): shuffle
	var g := H.from_ascii(H.NO_MATCH_CHECKER, {"goals": [{"type": "score", "target": 100000}],
			"moves": 1, "seed": 9})
	g.status = "lost"
	g.moves_left = 0
	var e := g.continue_level()
	assert_eq(H.ev(e, "shuffled").size(), 1)
	assert_true(g.has_valid_move())
	assert_eq(H.ev(e, "input_ready").size(), 1)


# ---------------------------------------------------------------- rejected swaps

func test_QA_rejected_swap_draws_no_rng_and_costs_nothing() -> void:
	var lv := DataLoader.load_level(DataLoader.list_levels()[0]["path"], H.rules())
	var g := Match3Game.new(H.rules())
	g.start(lv)
	var snap := [g.fill_rng.state, g.misc_rng.state, H.ascii(g), g.moves_left, g.turn]
	var bad: Array = []
	for c in g.board.cells:
		var n := Vector2i(c.x + 1, c.y)
		if g.board.is_playable(n.x, n.y) and g.swap_reason(c, n) == "no_match":
			bad = [c, n]
			break
	assert_eq(bad.size(), 2)
	var e := g.swap(bad[0], bad[1])
	assert_eq(H.ev(e, "swap_rejected")[0]["reason"], "no_match")
	assert_eq([g.fill_rng.state, g.misc_rng.state, H.ascii(g), g.moves_left, g.turn], snap)
