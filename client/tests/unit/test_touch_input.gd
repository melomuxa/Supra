extends GutTest
## Regression test for the iOS Simulator finding (2026-12-04): real touches (InputEventScreenTouch /
## ScreenDrag) must get through the whole Control tree to BoardView._unhandled_input.
## A full-screen Control with the default STOP mouse filter (Main, GameScreen) swallowed them, so the
## board ignored every swipe and tap on a touch screen, while a mouse on the Mac still worked.
## The tests send synthetic touch events through the real Main scene with Viewport.push_input, which in
## Godot 4.7 runs the whole pipeline (_input, GUI controls, then _unhandled_input). Main lives in its own
## SubViewport (phone size) because GUT's results overlay sits on top of the root viewport and would take
## every touch itself; Input.parse_input_event does not deliver to the window under --headless.


func after_each() -> void:
	Engine.time_scale = 1.0


var _vp: SubViewport


func _open_level() -> Dictionary:
	_vp = SubViewport.new()
	_vp.size = Vector2i(390, 844)
	add_child_autofree(_vp)
	var main: Control = load("res://src/ui/main.tscn").instantiate()
	_vp.add_child(main)
	main.open_level(0)
	var screen: GameScreen = main.game_screen()
	await wait_until(func() -> bool: return not screen.busy, 10.0)
	return {"main": main, "screen": screen}


## Screen position of the centre of a board cell (viewport coordinates, what a finger reports).
func _cell_screen_pos(board: BoardView, c: Vector2i) -> Vector2:
	return board.get_global_transform_with_canvas() * board.cell_pos(c)


func _send(e: InputEvent) -> void:
	_vp.push_input(e, true)
	await get_tree().process_frame


func _touch(pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = pos
	e.pressed = pressed
	await _send(e)


func _drag(pos: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = pos
	e.relative = rel
	await _send(e)


func test_swipe_on_board_makes_a_move() -> void:
	Engine.time_scale = 16.0
	var o := await _open_level()
	var screen: GameScreen = o["screen"]
	var board: BoardView = screen._board
	assert_true(board.input_enabled, "board accepts input once the level is ready")
	var hint := screen.game.hint()
	var moves_before := screen.game.moves_left
	var a := _cell_screen_pos(board, hint[0])
	var b := _cell_screen_pos(board, hint[1])
	await _touch(a, true)
	for i in range(1, 5):
		var p := a.lerp(b, i / 4.0)
		await _drag(p, (b - a) / 4.0)
	await _touch(b, false)
	await wait_for_signal(screen.turn_finished, 10.0)
	assert_eq(screen.game.moves_left, moves_before - 1, "a swipe through the Control tree spent one move")
	Engine.time_scale = 1.0


func test_tap_tap_on_board_makes_a_move() -> void:
	Engine.time_scale = 16.0
	var o := await _open_level()
	var screen: GameScreen = o["screen"]
	var board: BoardView = screen._board
	var hint := screen.game.hint()
	var moves_before := screen.game.moves_left
	var a := _cell_screen_pos(board, hint[0])
	var b := _cell_screen_pos(board, hint[1])
	await _touch(a, true)
	await _touch(a, false)
	assert_eq(board.tile_at(hint[0]).selected, true, "first tap selects the tile")
	await _touch(b, true)
	await _touch(b, false)
	await wait_for_signal(screen.turn_finished, 10.0)
	assert_eq(screen.game.moves_left, moves_before - 1, "tap-tap through the Control tree spent one move")
	Engine.time_scale = 1.0
