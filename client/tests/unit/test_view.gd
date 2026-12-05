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


## The sandbox inventory (no Meta) is topped up so every booster command is accepted.
func _refill(screen: GameScreen) -> void:
	for id in BoosterInventory.IDS:
		screen.boosters.counts[id] = 2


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


## M2: specials, crates, locks and floor stay mirrored too.
func _assert_mirror_m2(screen: GameScreen, what: String) -> void:
	var g := screen.game
	var board: BoardView = screen._board
	var bad: Array[String] = []
	for c in g.board.cells:
		var p := g.piece(c)
		var t := board.tile_at(c)
		if t == null or t.piece_id != p.id or t.kind != p.kind or t.special != p.special \
				or t.hp != p.hp or t.locked != p.locked or t.ing != p.ing or t.vine != p.vine \
				or t.position.distance_to(board.cell_pos(c)) > 0.5:
			bad.append(str(c))
		if board.floor_at(c) != g.board.floor_at(c):
			bad.append("floor %s" % str(c))
	if board.telegraph_cell != g.sprout:
		bad.append("telegraph %s, logic sprout %s" % [str(board.telegraph_cell), str(g.sprout)])
	assert_eq(bad, [] as Array[String], "view mirrors the logic board after %s" % what)
	assert_eq(board.tiles.size(), g.board.cells.size(), "no leaked or missing tiles after %s" % what)


func _demo_level(id: String) -> LevelData:
	var golden: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(
			"res://tests/fixtures/golden_replays_m2.json"))
	for rp in golden["replays"]:
		if rp.has("level_dict") and rp["level_dict"]["id"] == id:
			return LevelData.from_dict(rp["level_dict"], H.rules_m2())
	return null


func test_event_player_m2_specials_blockers_boosters_in_step() -> void:
	await _play_demo_in_step("demo.m2.blockers", 14)


## obstacles.md: ingredients (exits, scheduled spawns), Grapevine (telegraph, spread, cuts) and
## the Qvevri stay mirrored, including the telegraph mark.
func test_event_player_obstacles_in_step() -> void:
	var seen := await _play_demo_in_step("demo.m2.obstacles", 24)
	gut.p("obstacle events played: %s" % str(seen))
	for t in ["vine_telegraph", "vine_spread", "ingredient_dropped", "blocker_cleared", "tiles_spawned"]:
		assert_true(int(seen.get(t, 0)) > 0, "%s played through the view" % t)


## Plays `commands` hint swaps / whips / winds on a golden demo board; returns event type counts.
func _play_demo_in_step(id: String, commands: int) -> Dictionary:
	var seen: Dictionary = {}
	Engine.time_scale = 16.0
	var screen := GameScreen.new()
	screen.size = Vector2(390, 844)
	screen.feature_overrides = H.M2
	add_child_autofree(screen)
	screen._player.event_played.connect(func(e: Dictionary) -> void:
		seen[e["type"]] = int(seen.get(e["type"], 0)) + 1)
	var lv := _demo_level(id)
	assert_not_null(lv)
	assert_true(lv.is_valid(), str(lv.errors))
	screen.start_level_data(lv)
	await wait_until(func() -> bool: return not screen.busy, 5.0)
	_assert_mirror_m2(screen, "level_started")
	var g := screen.game
	for i in commands:
		if not g.is_playing():
			break
		if i % 4 == 1:
			var target := g.board.cells[0]
			for c in g.board.cells:
				var p := g.piece(c)
				if p.is_special() or p.is_crate() or p.locked or p.vine:
					target = c
					break
			_refill(screen)
			screen.request_whip(target)
			await wait_for_signal(screen.turn_finished, 10.0)
			_assert_mirror_m2(screen, "whip %s" % str(target))
		elif i % 4 == 3:
			_refill(screen)
			screen.request_wind()
			await wait_for_signal(screen.turn_finished, 10.0)
			_assert_mirror_m2(screen, "wind")
		else:
			var h := g.hint()
			screen.request_swap(h[0], h[1])
			await wait_for_signal(screen.turn_finished, 10.0)
			_assert_mirror_m2(screen, "swap %s" % str(h))
	Engine.time_scale = 1.0
	return seen


func test_tile_view_markers_for_every_special() -> void:
	var t := TileView.new()
	add_child_autofree(t)
	for sp: String in Piece.SPECIALS:
		t.setup(1, 0 if sp == Piece.BURST else 2, 40.0, Color.BLACK, 2.0, 4.0, sp)
		assert_eq(t.special, sp)
	t.setup(2, 0, 40.0, Color.BLACK, 2.0, 4.0, "", 3)
	assert_eq(t.hp, 3)
	t.set_hp(1)
	assert_eq(t.hp, 1)
	t.setup(3, 1, 40.0, Color.BLACK, 2.0, 4.0, "", 0, true)
	t.set_locked(false)
	assert_false(t.locked)
	t.setup(4, 0, 40.0, Color.BLACK, 2.0, 4.0, "", 0, false, 3)
	assert_eq(t.ing, 3)
	t.setup(5, 2, 40.0, Color.BLACK, 2.0, 4.0, "", 0, false, 0, true)
	assert_true(t.vine)
	t.set_vine(false)
	assert_false(t.vine)
	assert_false(t.vine_strokes_cross(), "the Grapevine placeholder has no crossing strokes (no cross shape)")
	t.set_kind(3)
	assert_eq([t.kind, t.vine], [3, false])
	for k in ViewDefaults.SPECIAL_NAME_KEYS.values():
		assert_true(I18n.table.has(str(k)), "special name key %s in the string table" % k)
