extends GutTest
## QA edge cases for M2 (docs/qa/m2-coverage.md, gaps G-01..G-18): specials at the board edge,
## Falcon without targets, Grapevine spread / cap / telegraph corner cases, ingredients with the
## Whip and on the bottom row, Wind with every fixed piece type, burst + falcon on few kinds,
## shuffle after a combo, win and lose in the same turn with a Grapevine.
## covers: R-055 R-091 R-093 R-099c R-0F1 R-0F2 R-124 R-142 R-152 R-213 R-233 R-234 R-235 R-238 R-239

const H := preload("res://tests/unit/m3_helper.gd")


func _c(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)


func _script() -> Array[int]:
	return H.cycle_script(600)


## Invariants every settled board must satisfy (same as the M2 soak).
func _settled(g: Match3Game, label: String) -> void:
	var ids: Dictionary = {}
	for c in g.board.cells:
		var p := g.piece(c)
		assert_not_null(p, "%s: cell %s filled" % [label, str(c)])
		if p == null:
			continue
		assert_false(ids.has(p.id), "%s: unique id %d" % [label, p.id])
		ids[p.id] = true
		if p.ing == 0 and not p.is_crate() and p.special != Piece.BURST:
			assert_true(g.pool.has(p.kind), "%s: kind %d in pool" % [label, p.kind])
	assert_false(g.board.has_match(true), "%s: no run or square left" % label)
	assert_false(g.cascade_guard_tripped, "%s: cascade guard not tripped" % label)
	if g.is_playing():
		assert_true(g.has_valid_move(), "%s: playing board has a valid move" % label)


func _cuts(e: Array[Dictionary]) -> int:
	var n := 0
	for d in H.ev(e, "blocker_cleared"):
		if d["blocker"] == "vine":
			n += 1
	return n


# ------------------------------------------------------------ specials at the board edge

## G-01 R-093 R-055: bomb + bomb swapped in the corner; the 5x5 is clipped to the board.
func test_QA_bomb_bomb_in_the_corner_is_clipped() -> void:
	var g := H.m2(H.pattern(6, {_c(0, 0): "1B", _c(1, 0): "2B"}), {"script": _script(), "pool": [1, 2, 3, 4]})
	var e := g.swap(_c(0, 0), _c(1, 0))
	var combo := H.ev(e, "combo_activated")
	assert_eq(combo.size(), 1)
	assert_eq(combo[0]["combo"], "bomb+bomb")
	assert_eq(combo[0]["center"], [1, 0], "centre = the cell the player dragged onto")
	assert_eq((combo[0]["targets"] as Array).size(), 12, "x 0..3 by y 0..2 only: 4 x 3")
	assert_eq(g.moves_left, 19)
	_settled(g, "corner bomb+bomb")


## G-02 R-091: two lines swapped on the left edge: row + column through the centre only.
func test_QA_line_line_on_the_edge_cross_is_clipped() -> void:
	var g := H.m2(H.pattern(6, {_c(0, 3): "1H", _c(0, 4): "2V"}), {"script": _script(), "pool": [1, 2, 3, 4]})
	var e := g.swap(_c(0, 3), _c(0, 4))
	var combo := H.ev(e, "combo_activated")
	assert_eq(combo[0]["combo"], "line+line")
	var uniq: Dictionary = {}
	for t in combo[0]["targets"]:
		uniq[str(t)] = true
	assert_eq(uniq.size(), 11, "row 6 + column 6, centre shared")
	_settled(g, "edge line+line")


## G-03 R-033/R-034: a special on the edge swapped with a plain tile and forming no match is rejected,
## and costs nothing.
func test_QA_edge_special_with_plain_tile_and_no_match_is_rejected() -> void:
	var g := H.m2(H.pattern(6, {_c(0, 0): "1H"}), {"script": _script(), "pool": [1, 2, 3, 4]})
	var before := H.ascii(g)
	var e := g.swap(_c(0, 0), _c(1, 0))
	var rej := H.ev(e, "swap_rejected")
	assert_eq(rej.size(), 1)
	assert_eq(rej[0]["reason"], "no_match")
	assert_eq(g.moves_left, 20)
	assert_eq(H.ascii(g), before)


# ------------------------------------------------------------ Falcon

## G-04 R-0F1 / R-0F2: no legal target -> targets [], no misc draw, nothing else is hit.
## Step 3 excludes specials, so a board of specials and crates has no candidate.
func test_QA_falcon_with_no_targets_hits_nothing() -> void:
	var rows: Array[String] = ["1F 2H 3V", "4H 1V c3", "2V 3H 4B"]
	var g := H.m2(rows, {"script": _script(), "pool": [1, 2, 3, 4], "goals": [{"type": "score", "target": 1000000}]})
	var misc := g.misc_rng.state
	assert_eq(g.falcon_pick({}), null, "pick returns null")
	assert_eq(g.misc_rng.state, misc, "no draw when there is no candidate")
	var e := g.whip(_c(0, 0))   # activates the Falcon
	var act := H.ev(e, "special_activated")
	assert_eq(act.size(), 1)
	assert_eq(act[0]["targets"], [], "targets []")
	assert_eq(g.misc_rng.state, misc, "still no draw")
	assert_eq(g.moves_left, 20)
	assert_false(g.cascade_guard_tripped)


## G-05 R-0F1 (3): Falcon on a board with a single plain tile kind still resolves (pool of 1 kind
## in a play, the falcon's own kind never matters for the pick).
func test_QA_falcon_pick_is_seeded_and_never_the_falcon_itself() -> void:
	for s in [1, 2, 3, 4, 5, 6]:
		var g := H.m2(H.pattern(6, {_c(2, 2): "1F", _c(3, 3): "2F"}), {"seed": s, "script": _script()})
		var p: Variant = g.falcon_pick({})
		assert_not_null(p)
		assert_ne(p, _c(2, 2))
		assert_ne(p, _c(3, 3), "never another Falcon")


# ------------------------------------------------------------ Grapevine

func _vine_board(extra: Dictionary, vines: Array, cap: int, seed_value: int = 7) -> Match3Game:
	var toks := {_c(1, 0): "1", _c(2, 0): "3", _c(3, 0): "1", _c(4, 0): "1",
			_c(1, 2): "1", _c(2, 2): "3", _c(3, 2): "1", _c(4, 2): "1",
			_c(1, 4): "1", _c(2, 4): "3", _c(3, 4): "1", _c(4, 4): "1"}
	for c: Vector2i in vines:
		toks[c] = "%d~" % ((c.x + 2 * c.y) % 4 + 1)
	toks.merge(extra, true)
	return H.m2(H.pattern(7, toks), {"vine_cap": cap, "seed": seed_value, "script": _script()})


## G-06 R-235: cap == vines on the board: no telegraph, no spread. (The Grapevine draws nothing from
## misc: checked on the first two swaps; the third crafted swap cascades into a Falcon, which is
## a legitimate misc draw of its own.)
func test_QA_vine_at_cap_never_telegraphs() -> void:
	var g := _vine_board({}, [_c(5, 6)], 1)
	var misc := g.misc_rng.state
	var n := 0
	for mv in [[_c(2, 0), _c(3, 0)], [_c(2, 2), _c(3, 2)], [_c(2, 4), _c(3, 4)]]:
		var e := g.swap(mv[0], mv[1])
		assert_eq(H.ev(e, "swap_rejected").size(), 0, "crafted swap is valid")
		assert_eq(H.ev(e, "vine_telegraph").size(), 0)
		assert_eq(H.ev(e, "vine_spread").size(), 0)
		n += 1
		if n == 2:
			assert_eq(g.misc_rng.state, misc, "the Grapevine drew nothing from misc")
	assert_eq(g.vine_count(), 1)
	assert_null(g.sprout)


## G-07 R-233 R-235: cap 2 with one vine: exactly one spread, then it stops (never 3 vines).
func test_QA_vine_stops_exactly_at_the_cap() -> void:
	var g := _vine_board({}, [_c(5, 6)], 2)
	var spreads := 0
	for mv in [[_c(2, 0), _c(3, 0)], [_c(2, 2), _c(3, 2)], [_c(2, 4), _c(3, 4)]]:
		var e := g.swap(mv[0], mv[1])
		spreads += H.ev(e, "vine_spread").size()
		assert_lte(g.vine_count(), 2, "never over the cap")
	assert_eq(spreads, 1)
	assert_eq(g.vine_count(), 2)
	assert_null(g.sprout, "at the cap there is no new telegraph")


## G-08 R-234: no spreadable neighbour (all specials / crates / locks) -> no telegraph, no draw.
func test_QA_vine_with_no_free_neighbour_does_not_telegraph() -> void:
	var extra := {_c(5, 5): "1H", _c(6, 5): "c2", _c(4, 6): "3!"}
	var g := _vine_board(extra, [_c(5, 6)], 8)
	# (5,5) special, (4,6) locked, (6,6) is the remaining plain neighbour: cover it with a crate too
	g.board.put(_c(6, 6), g.new_piece(0, "", 2))
	assert_eq(g.spreadable(_c(5, 5)), false)
	var any := false
	for c in g.board.cells:
		any = any or g.spreadable(c)
	assert_false(any, "precondition: nothing is spreadable")
	var misc := g.misc_rng.state
	var e := g.swap(_c(2, 0), _c(3, 0))
	assert_eq(H.ev(e, "swap_rejected").size(), 0)
	assert_eq(H.ev(e, "vine_telegraph").size(), 0)
	assert_null(g.sprout)
	assert_eq(g.misc_rng.state, misc)


## G-09 R-233: the telegraphed cell holds a special when the turn ends -> the telegraph is void and
## the special is not covered.
func test_QA_telegraph_target_turned_into_a_special_is_void() -> void:
	var g := _vine_board({}, [_c(5, 6)], 8)
	g.swap(_c(2, 0), _c(3, 0))
	assert_not_null(g.sprout)
	var s: Vector2i = g.sprout
	var keep_kind := g.piece(s).kind
	g.board.put(s, g.new_piece(keep_kind, "line_h"))   # a special appears on the marked cell
	var before := g.vine_count()
	var e := g.swap(_c(2, 2), _c(3, 2))
	var tele := H.ev(e, "vine_telegraph")
	assert_eq(H.ev(e, "vine_spread").size(), 0, "nothing is covered")
	assert_eq(g.vine_count(), before, "a special is never covered")
	assert_eq(g.piece(s).special, "line_h")
	assert_eq(tele.size(), 2, "void first, then a new target in the same step")
	assert_null(tele[0]["cell"])
	assert_not_null(tele[1]["cell"])
	assert_ne(tele[1]["cell"], [s.x, s.y])
	_settled(g, "special on the sprout")


## G-10 R-233: whatever plain tile sits on the marked cell is covered, even a different one
## (the telegraph marks a cell, not a tile).
func test_QA_telegraph_marks_a_cell_not_a_tile() -> void:
	var g := _vine_board({}, [_c(5, 6)], 8)
	g.swap(_c(2, 0), _c(3, 0))
	var s: Vector2i = g.sprout
	var old_id := g.piece(s).id
	g.board.put(s, g.new_piece(g.piece(s).kind))   # replace by a fresh plain tile
	var new_id := g.piece(s).id
	assert_ne(old_id, new_id)
	var e := g.swap(_c(2, 2), _c(3, 2))
	var sp := H.ev(e, "vine_spread")
	assert_eq(sp.size(), 1, "spread happened on the marked cell")
	assert_eq(sp[0]["cell"], [s.x, s.y])
	assert_eq(int(sp[0]["id"]), new_id, "covers the tile that is there now")


## G-11 R-233 R-238: cutting every vine next to the marked cell makes it void; the level goes on.
func test_QA_vine_telegraph_void_after_its_only_neighbour_vine_is_cut() -> void:
	var g := _vine_board({}, [_c(5, 6)], 8)
	g.swap(_c(2, 0), _c(3, 0))
	assert_not_null(g.sprout)
	var e := g.whip(_c(5, 5))   # vacates the cell above the vine: cut
	assert_eq(_cuts(e), 1)
	assert_eq(g.vine_count(), 0)
	var e2 := g.swap(_c(2, 2), _c(3, 2))
	var tele := H.ev(e2, "vine_telegraph")
	assert_eq(H.ev(e2, "vine_spread").size(), 0, "no vine left to spread")
	assert_eq(tele.size(), 1)
	assert_null(tele[0]["cell"], "the sprout is void: no vine neighbour left")
	assert_null(g.sprout)
	assert_eq(g.vine_count(), 0)
	_settled(g, "after the last vine was cut")


# ------------------------------------------------------------ ingredients and the Whip

## G-12 R-213: an ingredient that starts on the bottom cell (the validator forbids it, S-26) leaves
## after the first step's gravity and still counts for the goal.
func test_QA_ingredient_on_the_bottom_row_at_start_exits_on_the_first_step() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 6): "i1", _c(1, 0): "1", _c(2, 0): "3", _c(3, 0): "1", _c(4, 0): "1"}),
			{"script": _script(), "goals": [{"type": "drop_ingredient"}]})
	assert_eq(g.status, "playing")
	var e := g.swap(_c(2, 0), _c(3, 0))
	var drops := H.ev(e, "ingredient_dropped")
	assert_eq(drops.size(), 1, "it leaves in the first step that has gravity")
	assert_eq(g.status, "won", "the drop goal is complete")


## G-13 R-212 R-150: Whip on an ingredient is rejected and free (also with a drop goal still open).
func test_QA_whip_on_an_ingredient_is_rejected_and_free() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 3): "i1"}), {"script": _script(), "goals": [{"type": "drop_ingredient"}]})
	var before := H.ascii(g)
	var e := g.whip(_c(3, 3))
	assert_eq(H.types(e), ["booster_rejected"] as Array[String])
	assert_eq(g.moves_left, 20)
	assert_eq(H.ascii(g), before)


## G-14 R-213 R-214: Whip the tile under an ingredient on the second-to-last row: it falls, exits
## in the same turn, and the goal wins the level in that turn (no further refill step needed).
func test_QA_whip_below_an_ingredient_lets_it_drop_and_win() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 5): "i1"}), {"script": _script(), "goals": [{"type": "drop_ingredient"}]})
	var e := g.whip(_c(3, 6))
	var kinds := H.types(e)
	assert_gt(kinds.find("ingredient_dropped"), kinds.find("tiles_fell"), "fell first, then exited")
	assert_eq(g.status, "won")
	assert_eq(g.moves_left, 20, "the Whip is free")
	assert_eq(H.ev(e, "level_won").size(), 1)


## G-15 R-239 R-058: Whip on a locked tile removes tile and lock, and the vacated cell cuts the
## neighbouring vine and damages the neighbouring crate by exactly 1.
func test_QA_whip_on_a_locked_tile_cuts_neighbour_vine_and_hits_neighbour_crate() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 3): "2!", _c(3, 4): "3~", _c(2, 3): "c2"}),
			{"script": _script(), "vine_cap": 8, "goals": [{"type": "score", "target": 1000000}]})
	var e := g.whip(_c(3, 3))
	assert_eq(_cuts(e), 1, "vine below is cut")
	var dmg := H.ev(e, "blocker_damaged")
	assert_eq(dmg.size(), 1)
	assert_eq(int(dmg[0]["hp_after"]), 1, "exactly one damage")


# ------------------------------------------------------------ Wind

## G-16 R-142 R-152 R-215: Wind never moves a vined tile, locked tile, crate or ingredient, keeps
## ids, and leaves a stable board with a valid move. Several seeds.
func test_QA_wind_keeps_every_fixed_piece_type_in_place() -> void:
	for s in [1, 2, 3, 4, 5, 6, 7, 8]:
		var g := H.m2(H.pattern(7, {_c(1, 1): "1~", _c(5, 2): "2!", _c(3, 3): "c2", _c(4, 4): "i1",
				_c(0, 6): "3~", _c(6, 0): "4!"}), {"seed": s, "script": _script(), "vine_cap": 8})
		var fixed: Dictionary = {}
		for c in [_c(1, 1), _c(5, 2), _c(3, 3), _c(4, 4), _c(0, 6), _c(6, 0)]:
			fixed[c] = g.piece(c).id
		var e := g.wind()
		assert_eq(H.ev(e, "shuffled").size(), 1, "seed %d: wind shuffles even with moves left" % s)
		for c: Vector2i in fixed:
			assert_eq(g.piece(c).id, fixed[c], "seed %d: %s did not move" % [s, str(c)])
		assert_true(g.piece(_c(1, 1)).vine and g.piece(_c(0, 6)).vine)
		assert_true(g.piece(_c(5, 2)).locked and g.piece(_c(6, 0)).locked)
		assert_eq(g.moves_left, 20)
		assert_eq(g.score, 0)
		_settled(g, "wind seed %d" % s)


# ------------------------------------------------------------ few kinds

func _script3() -> Array[int]:
	var out: Array[int] = []
	for i in 600:
		out.append((i % 3) + 1)
	return out


## G-17 R-099c: burst + falcon on a 3-kind board: converts, resolves, board stable, no guard trip.
func test_QA_burst_plus_falcon_on_a_three_kind_board() -> void:
	for s in [1, 2, 3, 4, 5]:
		var rows: Array[String] = []
		for y in 6:
			var row := PackedStringArray()
			for x in 6:
				row.append(str((x + y) % 3 + 1))
			rows.append(" ".join(row))
		var r := rows.duplicate()
		var t2 := (r[2] as String).split(" ")
		t2[2] = "*"
		t2[3] = "%dF" % (int(t2[3]))
		r[2] = " ".join(t2)
		var g := H.m2(r, {"seed": s, "pool": [1, 2, 3], "script": _script3(), "moves": 10})
		var e := g.swap(_c(2, 2), _c(3, 2))
		var combo := H.ev(e, "combo_activated")
		assert_eq(combo.size(), 1, "seed %d" % s)
		assert_eq(combo[0]["combo"], "burst+falcon")
		_settled(g, "burst+falcon 3 kinds seed %d" % s)


# ------------------------------------------------------------ shuffle after a combo

## G-18 R-124 (3): the combo's refill leaves a deadlock -> no_moves, shuffled, input_ready, in that
## order, one move charged for the whole turn.
func test_QA_shuffle_after_a_combo() -> void:
	var rows := H.NO_MATCH_CHECKER.duplicate()
	var t := (rows[2] as String).split(" ")
	t[1] = "*"
	t[2] = "*"
	rows[2] = " ".join(t)
	var script: Array[int] = []
	for x in 5:
		for y in range(4, -1, -1):
			var k := ((x % 2) + 1) if y % 2 == 0 else ((x % 2) + 3)
			script.append(k)
	var g := H.m2(rows, {"script": script, "pool": [1, 2, 3, 4], "moves": 9})
	var e := g.swap(_c(1, 2), _c(2, 2))
	var kinds := H.types(e)
	assert_eq(H.ev(e, "combo_activated")[0]["combo"], "burst+burst")
	assert_true(kinds.has("no_moves"), "the refilled board was a deadlock")
	assert_true(kinds.has("shuffled"))
	assert_lt(kinds.find("no_moves"), kinds.find("shuffled"))
	assert_lt(kinds.find("shuffled"), kinds.rfind("input_ready"))
	assert_eq(g.moves_left, 8, "one move for the turn, none for the shuffle")
	_settled(g, "shuffle after burst+burst")


# ------------------------------------------------------------ win / lose in the same turn

## G-19 R-124 R-232: the last move completes the goal on a Grapevine level: win, and no vine step.
func test_QA_win_on_the_last_move_skips_the_vine_step() -> void:
	var g := _vine_board({}, [_c(5, 6)], 8)
	g.moves_left = 1
	g.make_goals([{"type": "score", "target": 1}] as Array[Dictionary])
	var e := g.swap(_c(2, 0), _c(3, 0))
	assert_eq(g.status, "won")
	assert_eq(H.ev(e, "vine_telegraph").size() + H.ev(e, "vine_spread").size(), 0, "no vine step on a won turn")
	assert_eq(H.ev(e, "level_won").size(), 1)
	assert_eq(H.ev(e, "input_ready").size(), 0)


## G-20 R-124 R-232: out of moves with the goal missed: lost, no vine step.
func test_QA_lose_on_the_last_move_skips_the_vine_step() -> void:
	var g := _vine_board({}, [_c(5, 6)], 8)
	g.moves_left = 1
	g.make_goals([{"type": "score", "target": 1000000}] as Array[Dictionary])
	var e := g.swap(_c(2, 0), _c(3, 0))
	assert_eq(g.status, "lost")
	assert_eq(H.ev(e, "vine_telegraph").size() + H.ev(e, "vine_spread").size(), 0)
	assert_eq(H.ev(e, "level_lost").size(), 1)


## G-21 R-124 (1) before (2): the goal completes in the very turn the last move is spent: won, not lost.
func test_QA_goal_met_with_zero_moves_left_is_a_win_not_a_loss() -> void:
	var g := H.m2(H.pattern(7, {_c(3, 3): "2~"}), {"script": _script(), "vine_cap": 8, "moves": 1,
			"goals": [{"type": "clear_blocker", "blocker": "vine"}]})
	g.moves_left = 0   # as if the last move had just been spent
	var e := g.whip(_c(3, 2))   # a booster still resolves the turn: the cut completes the goal
	assert_eq(g.status, "won")
	assert_eq(H.ev(e, "level_lost").size(), 0)
