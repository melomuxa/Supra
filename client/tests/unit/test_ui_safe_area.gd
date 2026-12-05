extends GutTest
## Notch handling (SafeArea): with a 59 pt top inset nothing on the list, Settings (normal and
## xlarge text) or S12 sits in the status-bar band; and the resumed Grapevine telegraph.

const U := preload("res://tests/unit/ui_helper.gd")
const TAG := "safearea"
const TOP := 59.0
const BOTTOM := 34.0

var _clock: FakeClock


func before_each() -> void:
	_clock = FakeClock.new(U.T0)
	SafeArea.override = Vector2(TOP, BOTTOM)


func after_each() -> void:
	SafeArea.override = null
	Engine.time_scale = 1.0
	U.cleanup(TAG)


func _boot(meta: Meta, resume: bool = false) -> Control:
	var vp := SubViewport.new()
	vp.size = Vector2i(390, 844)
	add_child_autofree(vp)
	var main: Control = load("res://src/ui/main.tscn").instantiate()
	main.meta = meta
	main.resume_on_start = resume
	vp.add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	return main


## Visible Labels / Buttons / KhinkaliBars under `root` whose rect starts above the band end
## (or ends below the bottom band start).
func _intruders(root: Node, vp_h: float) -> Array[String]:
	var bad: Array[String] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if not (n is Label or n is Button or n is KhinkaliBar) or not (n as Control).is_visible_in_tree():
			continue
		var r := (n as Control).get_global_rect()
		if r.size.y <= 0.0:
			continue
		if r.position.y < TOP - 0.5 or r.end.y > vp_h - BOTTOM + 0.5:
			if n is Control and (n as Control).get_parent() is ScrollContainer:
				continue
			bad.append("%s %s" % [n.name, r])
	return bad


func test_level_list_clears_the_notch() -> void:
	var meta := U.make_meta(TAG, _clock)
	meta.lives.lives = 1
	meta.lives.regen_anchor_ts = meta.now() - 400
	var main := await _boot(meta)
	var list: LevelList = main.level_list()
	list.khinkali_bar().tick()
	await get_tree().process_frame
	var bar := list.find_child("KhinkaliBar", true, false) as Control
	if bar == null:
		bar = list.khinkali_bar()
	assert_gte(bar.get_global_rect().position.y, TOP, "bar below the island band")
	for n in list.find_children("*", "Label", true, false):
		var l := n as Label
		if l.is_visible_in_tree() and l.get_parent() != null and not (l.get_parent() is VBoxContainer and l.get_parent().get_parent() is ScrollContainer) and l.get_global_rect().position.y < TOP:
			fail_test("label in the notch band: %s %s" % [l.text, l.get_global_rect()])


func test_settings_clears_the_notch_at_every_text_size() -> void:
	var meta := U.make_meta(TAG, _clock)
	var main := await _boot(meta)
	main.show_settings()
	await get_tree().process_frame
	var back := main.find_child("Back", true, false) as Control
	assert_gte(back.get_global_rect().position.y, TOP, "Back below the status bar")
	meta.set_setting("text_size", "xlarge")
	main._on_setting_changed("text_size")
	await get_tree().process_frame
	await get_tree().process_frame
	back = main.find_child("Back", true, false) as Control
	assert_gte(back.get_global_rect().position.y, TOP, "Back below the status bar at xlarge")


func test_s12_stays_inside_the_safe_area() -> void:
	var meta := U.make_meta(TAG, _clock)
	meta.lives.lives = 0
	meta.lives.regen_anchor_ts = meta.now() - 300
	var main := await _boot(meta)
	main.show_out_of_lives()
	await get_tree().process_frame
	await get_tree().process_frame
	var s12: Control = main.out_of_lives_popup()
	var panel := s12.find_child("Panel", true, false) as Control
	assert_gte(panel.get_global_rect().position.y, TOP)
	assert_lte(panel.get_global_rect().end.y, 844.0 - BOTTOM)


func test_resumed_grapevine_shows_the_same_telegraph() -> void:
	var idx := -1
	for i in GameData.levels.size():
		if LevelList.level_id_of(i) == "kakheti.sagarejo.07":
			idx = i
	assert_gt(idx, -1)
	var m1 := U.make_meta(TAG, _clock)
	m1.dev_unlock_all()
	var main1 := await _boot(m1)
	main1.open_level(idx)
	var s1: GameScreen = main1.game_screen()
	await wait_until(func() -> bool: return not s1.busy, 10.0)
	Engine.time_scale = 16.0
	var n := 0
	while s1.game.sprout == null and s1.game.is_playing() and n < 30:
		var h := s1.game.hint()
		s1.request_swap(h[0], h[1])
		await wait_for_signal(s1.turn_finished, 10.0)
		n += 1
	Engine.time_scale = 1.0
	assert_not_null(s1.game.sprout, "a telegraph exists")
	assert_true(s1.game.is_playing())
	var want: Variant = s1._board.telegraph_cell
	assert_eq(want, s1.game.sprout)
	var core_sprout: Variant = s1.game.sprout
	main1.queue_free()
	await get_tree().process_frame
	var m2 := U.reopen(TAG, FakeClock.new(U.T0 + 60))
	var main2 := await _boot(m2, true)
	var s2: GameScreen = main2.game_screen()
	await wait_until(func() -> bool: return s2.game != null and not s2.busy, 10.0)
	assert_eq(s2.game.sprout, core_sprout)
	assert_eq(s2._board.telegraph_cell, want, "resumed view shows the same mark")
