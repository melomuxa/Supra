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
	U.cleanup("touch")


const U := preload("res://tests/unit/ui_helper.gd")
const DEV_COUNT := 2

var _vp: SubViewport


func _open_level(features: Dictionary = {}) -> Dictionary:
	_vp = SubViewport.new()
	_vp.size = Vector2i(390, 844)
	add_child_autofree(_vp)
	var main: Control = load("res://src/ui/main.tscn").instantiate()
	main.meta = U.make_meta("touch")
	main.meta.dev_grant_boosters(DEV_COUNT)   # no booster tutorial level until M4
	_vp.add_child(main)
	main.game_screen().feature_overrides = features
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


## A finger tap on a Control: the touch plus the mouse events Godot emulates from it
## (input_devices/pointing/emulate_mouse_from_touch), which is what Buttons react to.
func _tap_control(ctrl: Control) -> void:
	var pos := ctrl.get_global_rect().get_center()
	for pressed: bool in [true, false]:
		var t := InputEventScreenTouch.new()
		t.index = 0
		t.position = pos
		t.pressed = pressed
		_vp.push_input(t, true)
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_LEFT
		m.position = pos
		m.global_position = pos
		m.pressed = pressed
		m.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		await _send(m)


func _tap_cell(board: BoardView, c: Vector2i) -> void:
	var p := _cell_screen_pos(board, c)
	await _touch(p, true)
	await _touch(p, false)


const M2 := {"specials": true, "boosters": true, "blockers": true}


func test_booster_wind_tap_shuffles_without_a_move() -> void:
	Engine.time_scale = 16.0
	var o := await _open_level(M2)
	var screen: GameScreen = o["screen"]
	var bar: Control = screen.find_child("BoosterBar", true, false)
	assert_true(bar.visible, "booster bar shown when the boosters gate is on")
	var moves_before := screen.game.moves_left
	var seen: Array[String] = []
	screen.event_played.connect(func(e: Dictionary) -> void: seen.append(str(e["type"])))
	await _tap_control(screen.find_child("BoosterWind", true, false))
	await wait_for_signal(screen.turn_finished, 10.0)
	assert_has(seen, "booster_used")
	assert_has(seen, "shuffled")
	assert_eq(screen.game.moves_left, moves_before, "Mountain Wind costs no move")
	assert_eq(screen.boosters.count("wind"), DEV_COUNT - 1, "one Wind spent")
	Engine.time_scale = 1.0


func test_booster_whip_target_mode_cancel_then_tap_cell() -> void:
	Engine.time_scale = 16.0
	var o := await _open_level(M2)
	var screen: GameScreen = o["screen"]
	var board: BoardView = screen._board
	var whip: Control = screen.find_child("BoosterWhip", true, false)
	await _tap_control(whip)
	assert_true(screen.whip_mode, "tap on the Whip enters target mode")
	assert_true(board.target_mode)
	assert_true(screen.find_child("WhipBanner", true, false).visible, "banner with Cancel")
	await _tap_control(screen.find_child("WhipCancel", true, false))
	assert_false(screen.whip_mode, "Cancel leaves target mode")
	assert_eq(screen.boosters.count("whip"), DEV_COUNT, "cancel costs nothing")
	await _tap_control(whip)
	assert_true(screen.whip_mode)
	var moves_before := screen.game.moves_left
	var target := Vector2i(3, 3)
	var id_before := screen.game.piece(target).id
	var seen: Array[Dictionary] = []
	screen.event_played.connect(func(e: Dictionary) -> void: seen.append(e))
	await _tap_cell(board, target)
	await wait_for_signal(screen.turn_finished, 10.0)
	var used: Array = seen.filter(func(e: Dictionary) -> bool: return e["type"] == "booster_used")
	assert_eq(used.size(), 1)
	assert_eq(used[0]["cell"], [3, 3])
	assert_ne(screen.game.piece(target).id, id_before, "the whipped piece is gone")
	assert_eq(screen.game.moves_left, moves_before, "the Whip costs no move")
	assert_eq(screen.boosters.count("whip"), DEV_COUNT - 1)
	assert_false(screen.whip_mode)
	Engine.time_scale = 1.0


func test_swipe_two_specials_plays_a_combo() -> void:
	Engine.time_scale = 16.0
	var o := await _open_level(M2)
	var screen: GameScreen = o["screen"]
	var board: BoardView = screen._board
	var hint := screen.game.hint()
	# turn the hinted pair into a line + bomb (logic and view), as a real board would have them
	screen.game.piece(hint[0]).special = Piece.LINE_H
	screen.game.piece(hint[1]).special = Piece.BOMB
	board.tile_at(hint[0]).set_special(Piece.LINE_H)
	board.tile_at(hint[1]).set_special(Piece.BOMB)
	var moves_before := screen.game.moves_left
	var seen: Array[Dictionary] = []
	screen.event_played.connect(func(e: Dictionary) -> void: seen.append(e))
	var a := _cell_screen_pos(board, hint[0])
	var b := _cell_screen_pos(board, hint[1])
	await _touch(a, true)
	for i in range(1, 5):
		await _drag(a.lerp(b, i / 4.0), (b - a) / 4.0)
	await _touch(b, false)
	await wait_for_signal(screen.turn_finished, 10.0)
	var combos: Array = seen.filter(func(e: Dictionary) -> bool: return e["type"] == "combo_activated")
	assert_eq(combos.size(), 1, "the swipe played a combo")
	if combos.size() == 1:
		assert_eq(combos[0]["combo"], "line+bomb")
	assert_eq(screen.game.moves_left, moves_before - 1)
	Engine.time_scale = 1.0
