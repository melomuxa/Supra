extends GutTest
## M3 wave B2: cold-start resume (docs/ux/m3-screens.md §5, meta-layer.md UI contract 2 and 4).
## "Kill" = a new Meta loaded from the same save + a new Main.

const U := preload("res://tests/unit/ui_helper.gd")
const TAG := "resume"

var _clock: FakeClock
var _main_vp: Array[SubViewport] = []


func before_each() -> void:
	_clock = FakeClock.new(U.T0)


func after_each() -> void:
	Engine.time_scale = 1.0
	U.cleanup(TAG)


func _boot(meta: Meta, resume: bool = true) -> Control:
	var vp := SubViewport.new()
	vp.size = Vector2i(390, 844)
	add_child_autofree(vp)
	var main: Control = load("res://src/ui/main.tscn").instantiate()
	main.meta = meta
	main.resume_on_start = resume
	vp.add_child(main)
	_main_vp.append(vp)
	await get_tree().process_frame
	return main


func _sig(g: Match3Game) -> String:
	return "%s|score=%d|moves=%d|turn=%d|swaps=%d" % ["/".join(g.board.ascii()), g.score, g.moves_left,
			g.turn, g.swaps]


## Plays an attempt through the core only (what the UI would have recorded), `worst` = the least
## valuable legal swap every time (to lose), else the hint (to win). Returns the game.
func _headless(meta: Meta, lv: LevelData, worst: bool) -> Match3Game:
	var plan := meta.start_attempt(lv)
	var g := Match3Game.new(GameData.rules)
	g.start(lv, -1, plan)
	while g.is_playing():
		var mv: Array = []
		if worst:
			var best := 1 << 30
			for m in g.legal_swaps():
				var v := g.hint_value(m[0], m[1])
				if v < best:
					best = v
					mv = m
		else:
			mv = g.hint()
		g.swap(mv[0], mv[1])
		assert_true(meta.record_command({"cmd": "swap", "from": [mv[0].x, mv[0].y], "to": [mv[1].x, mv[1].y]}))
	return g


## Index of a level that the worst-move player cannot win.
func _losing_level() -> int:
	for i in [4, 9, 14, 19, 24, 29, 34, 39, 44, 49, 54, 59, 64, 69, 74, 79, 84, 89, 94, 99, 104, 109]:
		if i >= GameData.levels.size():
			break
		var lv := GameData.load_level(i)
		var g := Match3Game.new(GameData.rules)
		g.start(lv)
		while g.is_playing():
			var mv: Array = []
			var best := 1 << 30
			for m in g.legal_swaps():
				var v := g.hint_value(m[0], m[1])
				if v < best:
					best = v
					mv = m
			g.swap(mv[0], mv[1])
		if g.status == Match3Game.STATUS_LOST:
			return i
	return -1


func test_kill_after_first_swap_resumes_to_the_identical_board() -> void:
	var m1 := U.make_meta(TAG, _clock)
	var main1 := await _boot(m1, false)
	main1.open_level(0)
	var s1: GameScreen = main1.game_screen()
	await wait_until(func() -> bool: return not s1.busy, 10.0)
	Engine.time_scale = 16.0
	for i in 2:
		var h := s1.game.hint()
		s1.request_swap(h[0], h[1])
		await wait_for_signal(s1.turn_finished, 10.0)
	Engine.time_scale = 1.0
	var want := _sig(s1.game)
	# kill: nothing is flushed on purpose, the save already has both commands
	main1.queue_free()
	await get_tree().process_frame
	var clock2 := FakeClock.new(U.T0 + 5 * 60)   # the app was closed for 5 minutes
	var m2 := U.reopen(TAG, clock2)
	assert_true(m2.attempts.has_attempt(), "the attempt survived the kill")
	var main2 := await _boot(m2)
	var s2: GameScreen = main2.game_screen()
	await wait_until(func() -> bool: return s2.game != null and not s2.busy, 10.0)
	assert_eq(_sig(s2.game), want, "replay gives the identical board, score and moves")
	assert_true(s2.visible and not main2.level_list().visible, "straight onto the board, no list flash")
	assert_eq(s2._toast.text, I18n.t("ui.resume.toast", {"n": 1}))
	assert_eq(m2.lives_now(), 3, "a kill loses no Khinkali")
	assert_true(s2._board.input_enabled, "input is accepted at once")
	# playing on after a resume works and keeps recording
	var h2 := s2.game.hint()
	Engine.time_scale = 16.0
	s2.request_swap(h2[0], h2[1])
	await wait_for_signal(s2.turn_finished, 10.0)
	Engine.time_scale = 1.0
	assert_eq((m2.attempts.current["commands"] as Array).size(), 3)


func test_replay_that_ended_lost_opens_the_fail_screen_and_charges_once() -> void:
	var idx := _losing_level()
	assert_gt(idx, -1, "found a level the worst player loses")
	var m1 := U.make_meta(TAG, _clock)
	m1.dev_unlock_all()
	var lv := GameData.load_level(idx)
	var g := _headless(m1, lv, true)
	assert_eq(g.status, Match3Game.STATUS_LOST)
	# killed before level_lost(): the stored state is still "playing"
	assert_eq(m1.attempts.current["state"], "playing")
	var m2 := U.reopen(TAG, _clock)
	var main := await _boot(m2)
	var s: GameScreen = main.game_screen()
	await wait_until(func() -> bool: return s.is_popup_open(), 15.0)
	assert_eq(s.popup_kind(), "lose_offer", "the fail screen resumes into state A")
	assert_eq(m2.attempts.current["state"], "lost_pending", "the replay's end closed the stored state")
	assert_eq(m2.lives_now(), 3, "not charged yet")
	(s._popup_layer.find_child("NoThanks", true, false) as Button).pressed.emit()
	assert_eq(m2.lives_now(), 2, "charged exactly once")
	assert_false(m2.attempts.has_attempt())
	assert_eq(U.reopen(TAG, _clock).lives_now(), 2)


func test_replay_that_ended_won_is_closed_as_a_win() -> void:
	var m1 := U.make_meta(TAG, _clock)
	var lv := GameData.load_level(0)
	var g := _headless(m1, lv, false)
	if g.status != Match3Game.STATUS_WON:
		pending("the hint bot did not win level 0 (%s)" % g.status)
		return
	var m2 := U.reopen(TAG, _clock)
	var main := await _boot(m2)
	var s: GameScreen = main.game_screen()
	await wait_until(func() -> bool: return s.is_popup_open(), 15.0)
	assert_eq(s.popup_kind(), "win")
	assert_false(m2.attempts.has_attempt(), "the won replay closed the attempt")
	assert_true(m2.progress.is_unlocked(LevelList.level_id_of(1)), "progress advanced")
	assert_gt(m2.progress.stars(LevelList.level_id_of(0)), 0)
	assert_eq(m2.lives_now(), 3)


func test_changed_level_data_drops_the_attempt_as_a_free_quit() -> void:
	var m1 := U.make_meta(TAG, _clock)
	var lv := GameData.load_level(0)
	var plan := m1.start_attempt(lv)
	var g := Match3Game.new(GameData.rules)
	g.start(lv, -1, plan)
	var h := g.hint()
	g.swap(h[0], h[1])
	m1.record_command({"cmd": "swap", "from": [h[0].x, h[0].y], "to": [h[1].x, h[1].y]})
	# an app update changed the level: tamper with the stored fingerprint
	var f := FileAccess.open(U.save_path(TAG), FileAccess.READ)
	var doc: Dictionary = JSON.parse_string(f.get_as_text())
	f.close()
	doc["attempt"]["data_hash"] = "0000000000000000"
	var w := FileAccess.open(U.save_path(TAG), FileAccess.WRITE)
	w.store_string(JSON.stringify(doc))
	w.close()
	var m2 := U.reopen(TAG, _clock)
	var main := await _boot(m2)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(main.level_list().visible, "the list, no board")
	assert_eq(main.resume_note, "dropped_updated")
	assert_eq(main.toast_label().text, I18n.t("ui.error.generic"))
	assert_eq(m2.lives_now(), 3, "no Khinkali lost")
	assert_false(m2.attempts.has_attempt())
	assert_eq(m2.progress.fail_streak(lv.id), 0)


func test_no_stored_attempt_starts_on_the_list() -> void:
	var m := U.make_meta(TAG, _clock)
	m.start_attempt(GameData.load_level(0))   # opened but no command: not stored, a free quit
	var m2 := U.reopen(TAG, _clock)
	var main := await _boot(m2)
	await get_tree().process_frame
	assert_true(main.level_list().visible)
	assert_null(main.game_screen().game)
