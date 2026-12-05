extends GutTest
## M3 wave B2: level list top bar, Settings (S13), the assist switch and the apply-at-once
## settings, all through the real Main scene (docs/ux/m3-screens.md §1, §4).

const U := preload("res://tests/unit/ui_helper.gd")
const W := preload("res://tests/qa/m3_qa_world.gd")
const TAG := "screens"

var _clock: FakeClock
var _meta: Meta


func before_each() -> void:
	_clock = FakeClock.new(U.T0)
	_meta = U.make_meta(TAG, _clock)


func after_each() -> void:
	GameData.motion.reduce_motion = false
	UiTokens.set_text_size("normal")
	U.cleanup(TAG)


func _boot(meta: Meta) -> Control:
	var vp := SubViewport.new()
	vp.size = Vector2i(390, 844)
	add_child_autofree(vp)
	var main: Control = load("res://src/ui/main.tscn").instantiate()
	main.meta = meta
	main.resume_on_start = false
	vp.add_child(main)
	await get_tree().process_frame
	return main


func _toggle(main: Control, key: String, on: bool) -> void:
	var sw: ToggleSwitch = main.settings_screen().switch_for(key)
	sw.button_pressed = on


func test_list_has_khinkali_bar_gear_and_locks_levels() -> void:
	var main := await _boot(_meta)
	var list: LevelList = main.level_list()
	assert_not_null(list.khinkali_bar())
	assert_eq(list.khinkali_bar().glyph_states(), [true, true, true] as Array[bool])
	assert_true((list.find_child(LevelList.row_name(0), true, false) as Button).disabled == false)
	assert_true((list.find_child(LevelList.row_name(1), true, false) as Button).disabled,
			"a locked level is disabled")
	(list.find_child("Settings", true, false) as Button).pressed.emit()
	assert_not_null(main.settings_screen(), "the gear opens Settings")


func test_dev_unlock_opens_every_level_in_debug_builds() -> void:
	var main := await _boot(_meta)
	var list: LevelList = main.level_list()
	assert_true(OS.is_debug_build())
	(list.find_child("DevUnlockAll", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert_false((list.find_child(LevelList.row_name(5), true, false) as Button).disabled)
	(list.find_child("DevBoosters", true, false) as Button).pressed.emit()
	assert_eq(_meta.boosters.count("whip"), 2)
	assert_eq(_meta.boosters.count("wind"), 2)


func test_tap_on_empty_khinkali_bar_opens_s12() -> void:
	_meta.lives.lives = 0
	_meta.lives.regen_anchor_ts = U.T0
	var main := await _boot(_meta)
	main.level_list().khinkali_bar().tapped.emit()
	assert_not_null(main.out_of_lives_popup())
	(main.out_of_lives_popup().find_child("BackToMap", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert_null(main.out_of_lives_popup(), "closing S12 leaves the list reachable")
	assert_true(main.level_list().visible)


func test_settings_persist_across_reload() -> void:
	var main := await _boot(_meta)
	main.show_settings()
	_toggle(main, "sound", false)
	_toggle(main, "music", false)
	_toggle(main, "haptics", false)
	_toggle(main, "reduce_motion", true)
	(main.settings_screen().size_button("large") as Button).pressed.emit()
	var again := U.reopen(TAG, _clock)
	var d := again.settings.to_dict()
	assert_eq(d["sound"], false)
	assert_eq(d["music"], false)
	assert_eq(d["haptics"], false)
	assert_eq(d["reduce_motion"], true)
	assert_eq(d["text_size"], "large")
	assert_eq(d["assist_enabled"], true, "assist is ON by default")


func test_reduce_motion_and_text_size_apply_at_once() -> void:
	var main := await _boot(_meta)
	main.show_settings()
	var base := UiTokens.i("fontBody")
	_toggle(main, "reduce_motion", true)
	assert_true(GameData.motion.reduce_motion)
	assert_false(GameData.motion.shake_enabled())
	(main.settings_screen().size_button("xlarge") as Button).pressed.emit()
	assert_eq(UiTokens.i("fontBody"), int(round(base * 1.5)))
	assert_eq(UiTokens.num("fontHudNumber"), 32.0 * 1.3, "HUD numerals are capped")
	(main.settings_screen().size_button("normal") as Button).pressed.emit()
	assert_eq(UiTokens.i("fontBody"), base)


func test_assist_switch_off_plays_the_file_seed() -> void:
	var lv := W.with_pool(GameData.load_level(0))
	_meta.progress.record(lv.id)["fail_streak"] = 6
	var on_plan := _meta.plan_attempt(lv)
	assert_gt(int(on_plan["assist"]), 0, "assist is on by default and a long streak lends a hand")
	var main := await _boot(_meta)
	main.show_settings()
	_toggle(main, "assist_enabled", false)
	var off_plan := _meta.plan_attempt(lv)
	assert_eq(off_plan["assist"], 0)
	assert_eq(off_plan["run_seed"], lv.seed, "switch off = the file seed")
	assert_eq(U.reopen(TAG, _clock).settings.assist_enabled, false, "saved")


func test_settings_from_pause_returns_to_pause() -> void:
	var main := await _boot(_meta)
	main.open_level(0)
	var s: GameScreen = main.game_screen()
	await wait_until(func() -> bool: return not s.busy, 10.0)
	(s.find_child("Pause", true, false) as Button).pressed.emit()
	(s._popup_layer.find_child("Settings", true, false) as Button).pressed.emit()
	assert_not_null(main.settings_screen(), "Settings opens above the board")
	main.handle_back()
	assert_null(main.settings_screen())
	assert_eq(s.popup_kind(), "pause", "Back returns to the pause popup, the round stays paused")


func test_failed_setting_save_reverts_the_toggle_and_toasts() -> void:
	var main := await _boot(_meta)
	main.show_settings()
	var f := FileAccess.open("user://ui_block_file2", FileAccess.WRITE)
	f.store_string("x")
	f.close()
	_meta.save_service.path = "user://ui_block_file2/save.json"
	_toggle(main, "sound", false)
	var sw: ToggleSwitch = main.settings_screen().switch_for("sound")
	assert_true(sw.on, "the toggle returns to its old position")
	assert_eq(main.toast_label().text, I18n.t("ui.error.save_retry"))
	assert_true(_meta.settings.sound)


func test_ui_strings_exist_for_every_key_the_screens_use() -> void:
	for k in ["ui.khinkali.next_in", "ui.khinkali.full", "ui.khinkali.count_label", "ui.ad.label",
			"ui.ad.watch_khinkali", "ui.ad.watch_moves", "ui.ad.no_thanks", "ui.ad.left_today",
			"ui.ad.daily_done", "ui.ad.failed", "ui.ad.not_finished", "ui.fail.extra_moves_offer",
			"ui.fail.first", "ui.quit.confirm_title", "ui.resume.toast", "ui.error.save_retry",
			"ui.settings.assist", "ui.settings.assist.desc", "ui.map.locked", "ui.pause.quit_free"]:
		assert_ne(I18n.t(k), k, "string exists: %s" % k)
