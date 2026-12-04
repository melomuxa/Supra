extends GutTest
## covers: R-145, R-140 (T-120, T-121 adapted)

const H := preload("res://tests/unit/m3_helper.gd")


func _val(g: Match3Game, mv: Array) -> int:
	var c := g.clone()
	c.board.exchange(mv[0], mv[1])
	var seen: Dictionary = {}
	for gr in MatchFinder.find_groups(c.board, false):
		for cell in gr["cells"]:
			seen[cell] = true
	return seen.size()


func test_T120_hint_is_pure_and_deterministic() -> void:
	var lv := H.level_dict(8, 9, [1, 2, 3, 4, 5], 41)
	lv["goals"] = [{"type": "score", "target": 9999}]
	# M1 rules: the expected value below counts match cells only (no +3 per special, R-145)
	var g := H.game_from_level(lv, -1, H.rules().with_features(false, false, false))
	var before := [g.fill_rng.state, g.misc_rng.state, H.ascii(g), g.moves_left, g.turn]
	var h := g.hint()
	assert_eq(h, g.hint())
	assert_eq(g.swap_reason(h[0], h[1]), "")
	assert_eq([g.fill_rng.state, g.misc_rng.state, H.ascii(g), g.moves_left, g.turn], before)
	var best := -1
	for mv in g.legal_swaps():
		best = maxi(best, _val(g, mv))
	assert_eq(_val(g, h), best)
	var first: Array = []
	for mv in g.legal_swaps():
		if _val(g, mv) == best:
			first = mv
			break
	assert_eq(h, first, "first in enumeration order on ties")
	g.status = "won"
	assert_eq(g.hint(), [])


func test_T121_hint_prefers_special_swaps() -> void:
	var g := H.from_ascii(H.pattern(7, {Vector2i(3, 3): "1F", Vector2i(4, 3): "2H"}))
	assert_eq(g.hint(), [Vector2i(3, 3), Vector2i(4, 3)])


func test_R145_hint_prefers_bigger_match() -> void:
	# legal: (2,2)<->(3,2) makes a 3-run; (2,2)<->(2,3) makes a 4-run of 1s in row 2 (wins)
	var g := H.from_ascii(["2 3 4 2 3", "3 4 2 3 4", "1 1 2 1 4", "4 2 1 4 2", "2 3 4 2 3"])
	assert_eq(H.runs_count(g), 0)
	assert_eq(g.hint(), [Vector2i(2, 2), Vector2i(2, 3)])
	assert_eq(_val(g, g.hint()), 4)
