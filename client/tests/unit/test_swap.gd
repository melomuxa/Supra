extends GutTest
## covers: R-030, R-031, R-032, R-033, R-035, R-036 (T-010..T-014)

const H := preload("res://tests/unit/m3_helper.gd")


func test_T010_not_adjacent() -> void:
	var g := H.from_ascii(H.B3)
	var e := g.swap(Vector2i(0, 0), Vector2i(2, 0))
	assert_eq(H.ev(e, "swap_rejected")[0]["reason"], "not_adjacent")
	assert_eq(g.moves_left, 20)


func test_T010b_diagonal_is_not_adjacent() -> void:
	var g := H.from_ascii(H.B3)
	assert_eq(g.swap_reason(Vector2i(1, 1), Vector2i(2, 2)), "not_adjacent")


func test_T011_no_match_rejected_no_state_change() -> void:
	var g := H.from_ascii(H.NO_MATCH_CHECKER)
	var before := H.ascii(g)
	var fill := g.fill_rng.state
	var misc := g.misc_rng.state
	var e := g.swap(Vector2i(0, 0), Vector2i(1, 0))
	assert_eq(H.ev(e, "swap_rejected")[0]["reason"], "no_match")
	assert_eq(H.ev(e, "swapped").size(), 0)
	assert_eq(e.size(), 1, "a rejected swap emits only swap_rejected")
	assert_eq(H.ascii(g), before)
	assert_eq(g.moves_left, 20)
	assert_eq(g.turn, 0)
	assert_eq([g.fill_rng.state, g.misc_rng.state], [fill, misc], "no RNG draw (R-036)")
	assert_eq(e[0]["from"], [0, 0])
	assert_eq(e[0]["to"], [1, 0])


func test_T012_crate_and_lock_immovable() -> void:
	var g := H.from_ascii(["1 2 3", "c1 4 1", "2 3!  4"])
	var e := g.swap(Vector2i(0, 1), Vector2i(1, 1))
	assert_eq(H.ev(e, "swap_rejected")[0]["reason"], "immovable")
	e = g.swap(Vector2i(1, 2), Vector2i(1, 1))
	assert_eq(H.ev(e, "swap_rejected")[0]["reason"], "immovable")


func test_T013_hole_and_out_of_bounds() -> void:
	var g := H.from_ascii(["1 . 3", "2 4 1", "3 1 2"])
	assert_eq(H.ev(g.swap(Vector2i(0, 0), Vector2i(1, 0)), "swap_rejected")[0]["reason"], "hole")
	assert_eq(H.ev(g.swap(Vector2i(0, 0), Vector2i(-1, 0)), "swap_rejected")[0]["reason"], "hole")


func test_R031_rejection_order_hole_before_not_adjacent() -> void:
	var g := H.from_ascii(["1 . 3", "2 4 1", "3 1 2"])
	assert_eq(g.swap_reason(Vector2i(0, 0), Vector2i(5, 5)), "hole")


func test_T014_input_refused_when_over() -> void:
	var g := H.from_ascii(H.B3, {"goals": [{"type": "collect_tile", "kind": 1, "count": 3}],
			"script": [3, 3, 4]})
	g.swap(Vector2i(2, 2), Vector2i(3, 2))
	assert_eq(g.status, "won")
	var e := g.swap(Vector2i(0, 0), Vector2i(1, 0))
	assert_eq(H.ev(e, "swap_rejected")[0]["reason"], "not_accepting_input")


func test_R035_valid_swap_costs_one_move_and_moves_pieces() -> void:
	var g := H.from_ascii(H.B3, {"script": [4, 1, 2]})
	var dragged := g.piece(Vector2i(2, 2)).id
	var other := g.piece(Vector2i(3, 2)).id
	var e := g.swap(Vector2i(2, 2), Vector2i(3, 2))
	var sw := H.ev(e, "swapped")[0]
	assert_eq(sw["ids"], [dragged, other])
	assert_eq(sw["moves_left"], 19)
	var mc := H.ev(e, "moves_changed")[0]
	assert_eq([mc["delta"], mc["reason"], mc["moves_left"]], [-1, "swap", 19])
	assert_eq(e[0]["turn"], 1)
