extends GutTest
## View smoke tests (headless): input gestures, and the EventPlayer keeping the BoardView in step
## with the logic board after animated turns (swap, reject, cascade, refill, shuffle).

const H := preload("res://tests/unit/m3_helper.gd")
const NONE := Vector2i(-1, -1)


func test_swipe_right_and_up() -> void:
	var s := SwipeInput.new()
	s.press(Vector2i(2, 2), Vector2(100, 100))
	assert_eq(s.drag(Vector2(105, 101), 15.0), [], "below threshold")
	assert_eq(s.drag(Vector2(130, 104), 15.0), [Vector2i(2, 2), Vector2i(3, 2)])
	assert_eq(s.drag(Vector2(160, 104), 15.0), [], "one swap per gesture")
	assert_eq(s.release(Vector2i(3, 2)), [])
	s.press(Vector2i(2, 2), Vector2(100, 100))
	assert_eq(s.drag(Vector2(98, 70), 15.0), [Vector2i(2, 2), Vector2i(2, 1)])


func test_tap_tap() -> void:
	var s := SwipeInput.new()
	s.press(Vector2i(1, 1), Vector2.ZERO)
	assert_eq(s.release(Vector2i(1, 1)), [])
	assert_eq(s.selected, Vector2i(1, 1))
	s.press(Vector2i(3, 3), Vector2.ZERO)
	assert_eq(s.release(Vector2i(3, 3)), [], "not adjacent: selection moves")
	assert_eq(s.selected, Vector2i(3, 3))
	s.press(Vector2i(3, 4), Vector2.ZERO)
	assert_eq(s.release(Vector2i(3, 4)), [Vector2i(3, 3), Vector2i(3, 4)])
	assert_eq(s.selected, NONE)
	s.press(Vector2i(0, 0), Vector2.ZERO)
	s.release(Vector2i(0, 0))
	s.press(Vector2i(0, 0), Vector2.ZERO)
	s.release(Vector2i(0, 0))
	assert_eq(s.selected, NONE, "tapping the selected tile deselects")


func _assert_mirror(screen: GameScreen) -> void:
	var g := screen.game
	var board: BoardView = screen._board
	var bad := 0
	for c in g.board.cells:
		var p := g.piece(c)
		var t := board.tile_at(c)
		if t == null or t.piece_id != p.id or t.kind != p.kind or t.position.distance_to(board.cell_pos(c)) > 0.5:
			bad += 1
	assert_eq(bad, 0, "view mirrors the logic board")
	assert_eq(board.tiles.size(), g.board.cells.size(), "no leaked or missing tiles")


func test_event_player_keeps_view_in_step() -> void:
	Engine.time_scale = 16.0
	var screen := GameScreen.new()
	screen.size = Vector2(390, 844)
	add_child_autofree(screen)
	var index := 0
	for i in GameData.levels.size():
		if GameData.levels[i]["city"] == "gurjaani" and int(GameData.levels[i]["round"]) == 2:
			index = i   # masked board: segments below holes
	screen.start_level(index)
	await wait_until(func() -> bool: return not screen.busy, 5.0)
	_assert_mirror(screen)
	# a rejected swap animates there and back and changes nothing
	var g := screen.game
	var rejected: Array = []
	for c in g.board.cells:
		var n := Vector2i(c.x + 1, c.y)
		if g.board.is_playable(n.x, n.y) and g.swap_reason(c, n) == "no_match":
			rejected = [c, n]
			break
	screen.request_swap(rejected[0], rejected[1])
	await wait_for_signal(screen.turn_finished, 5.0)
	_assert_mirror(screen)
	for i in 8:
		if not g.is_playing():
			break
		var h := g.hint()
		screen.request_swap(h[0], h[1])
		await wait_for_signal(screen.turn_finished, 10.0)
		_assert_mirror(screen)
	# force the no-moves shuffle path through the view
	g.shuffle()
	var ev := g.elog.drain()
	await screen._player.play(ev)
	_assert_mirror(screen)
	Engine.time_scale = 1.0
