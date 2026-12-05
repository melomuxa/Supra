extends GutTest
## M3 wave B2: the meta layer wired into the UI (docs/ux/m3-screens.md, docs/tech/meta-layer.md
## UI contract). Real Main scene in its own SubViewport, a Meta on a temp save with a FakeClock.

const U := preload("res://tests/unit/ui_helper.gd")
const TAG := "flow"

var _vp: SubViewport
var _clock: FakeClock
var _ads: HoldAds
var _meta: Meta


## A stub whose ad stays "showing" until the test finishes it.
class HoldAds extends StubAdsService:
	var held_kind := ""
	var held: Callable = Callable()
	var hold: bool = false

	func request_rewarded(kind: String, on_done: Callable) -> void:
		if not hold:
			super.request_rewarded(kind, on_done)
			return
		held_kind = kind
		held = on_done

	func finish(out: String) -> void:
		var cb := held
		held = Callable()
		_finish(held_kind, out, cb)


func before_each() -> void:
	_clock = FakeClock.new(U.T0)
	_ads = HoldAds.new()
	_meta = U.make_meta(TAG, _clock, _ads)


func after_each() -> void:
	Engine.time_scale = 1.0
	U.cleanup(TAG)


func _boot(meta: Meta, resume: bool = false) -> Control:
	_vp = SubViewport.new()
	_vp.size = Vector2i(390, 844)
	add_child_autofree(_vp)
	var main: Control = load("res://src/ui/main.tscn").instantiate()
	main.meta = meta
	main.resume_on_start = resume
	_vp.add_child(main)
	await get_tree().process_frame
	return main


func _idle(screen: GameScreen) -> void:
	await wait_until(func() -> bool: return not screen.busy, 10.0)


func _node(root: Node, node_name: String) -> Node:
	return root.find_child(node_name, true, false)


## Plays hint moves until the round ends (won or lost), through the real UI path.
func _play_out(screen: GameScreen) -> void:
	while screen.game.is_playing():
		var h := screen.game.hint()
		if h.is_empty():
			break
		screen.request_swap(h[0], h[1])
		await wait_for_signal(screen.turn_finished, 10.0)


## A short round on level 0 that cannot be won, started through the real flow.
func _start_short(main: Control, moves: int = 1) -> GameScreen:
	var screen: GameScreen = main.game_screen()
	main.level_list().visible = false
	screen.visible = true
	var lv := U.short_level(0, moves)
	lv.goals = [{"type": "score", "target": 999999}]
	screen.start_level_data(lv)
	await _idle(screen)
	return screen


func test_start_refused_at_zero_khinkali_opens_s12() -> void:
	_meta.lives.lives = 0
	_meta.lives.regen_anchor_ts = U.T0
	var main := await _boot(_meta)
	main.open_level(0)
	await get_tree().process_frame
	assert_not_null(main.out_of_lives_popup(), "S12 is shown")
	assert_null(main.game_screen().game, "no round started")
	assert_false(_meta.attempts.has_attempt(), "no attempt opened")
	assert_true(main.level_list().visible, "the list stays reachable")
	assert_eq(_meta.lives.lives, 0)


func test_save_failed_start_shows_toast_and_no_round() -> void:
	var main := await _boot(_meta)
	_meta.last_save_ok = false
	# make the retry save fail: a path inside a missing directory
	var f := FileAccess.open("user://ui_block_file", FileAccess.WRITE)
	f.store_string("x")
	f.close()
	_meta.save_service.path = "user://ui_block_file/save.json"
	main.open_level(0)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_null(main.game_screen().game, "no round starts")
	assert_eq(main.toast_label().text, I18n.t("ui.error.save_retry"))
	assert_false(_meta.attempts.has_attempt())


func test_fail_charges_exactly_once_leaving_offer_without_ad() -> void:
	var main := await _boot(_meta)
	var screen := await _start_short(main)
	await _play_out(screen)
	assert_eq(screen.popup_kind(), "lose_offer", "state A: the +5 ad is offered")
	assert_eq(_meta.lives_now(), 3, "nothing is taken while the offer is open")
	assert_null(_node(screen._popup_layer, "KhinkaliBar"), "no Khinkali bar in state A")
	(_node(screen, "NoThanks") as Button).pressed.emit()
	assert_eq(screen.popup_kind(), "lose_result", "state B")
	assert_eq(_meta.lives_now(), 2, "the Khinkali is taken at the moment A is left")
	assert_not_null(_node(screen._popup_layer, "KhinkaliBar"), "the bar is shown in B")
	assert_false(_meta.attempts.has_attempt(), "the fail closed the attempt")
	(_node(screen, "BackToMap") as Button).pressed.emit()
	assert_true(main.level_list().visible)
	assert_eq(_meta.lives_now(), 2, "leaving B costs nothing more")
	assert_eq(_meta.attempts.attempt_log.size(), 1, "one fail logged")
	# the saved copy agrees
	assert_eq(U.reopen(TAG, _clock).lives_now(), 2)


func test_extra_moves_ad_adds_five_and_second_loss_goes_to_b() -> void:
	var main := await _boot(_meta)
	var screen := await _start_short(main)
	await _play_out(screen)
	assert_eq(screen.popup_kind(), "lose_offer")
	var before := screen.game.moves_left
	(_node(screen, "AdButton") as Button).pressed.emit()
	assert_false(screen.is_popup_open(), "popup closed on success")
	assert_eq(screen.game.moves_left, before + _meta.economy.ad_extra_moves, "+5 moves")
	assert_eq(_meta.lives_now(), 3, "no Khinkali taken")
	await _idle(screen)
	assert_true(screen.game.is_playing(), "the 5 moves are playable at once")
	assert_eq(int(_meta.attempts.current["ad_extra_moves"]), 1)
	await _play_out(screen)
	assert_eq(screen.popup_kind(), "lose_result", "a second loss in the same attempt opens B directly")
	assert_eq(_meta.lives_now(), 2, "charged once")


func test_no_ad_available_skips_state_a() -> void:
	_ads.available = false
	var main := await _boot(_meta)
	var screen := await _start_short(main)
	await _play_out(screen)
	assert_eq(screen.popup_kind(), "lose_result", "offline: straight to B")
	assert_eq(_meta.lives_now(), 2)
	assert_false(_meta.attempts.has_attempt())


func test_ad_in_flight_disables_buttons_and_failure_re_enables() -> void:
	_ads.hold = true
	var main := await _boot(_meta)
	var screen := await _start_short(main)
	await _play_out(screen)
	var btn: AdButton = _node(screen, "AdButton")
	btn.pressed.emit()
	assert_true(_meta.ad_in_flight())
	assert_true(btn.disabled, "ad button disabled while the ad is showing")
	assert_true(btn.loading)
	_ads.finish("failed")
	assert_false(btn.disabled, "re-enabled after a failure")
	assert_eq((_node(screen, "AdStatus") as Label).text, I18n.t("ui.ad.failed"))
	assert_eq(_meta.lives_now(), 3)
	btn.pressed.emit()
	_ads.finish("declined")
	assert_eq((_node(screen, "AdStatus") as Label).text, I18n.t("ui.ad.not_finished"))
	btn.pressed.emit()
	_ads.finish("rewarded")
	assert_false(screen.is_popup_open())


func test_s12_ad_buttons_and_states() -> void:
	_ads.hold = true
	_meta.lives.lives = 0
	_meta.lives.regen_anchor_ts = U.T0
	var main := await _boot(_meta)
	main.show_out_of_lives()
	var s12: OutOfLivesPopup = main.out_of_lives_popup()
	var btn: AdButton = s12.ad_button()
	assert_true(btn.visible)
	assert_eq((_node(s12, "LeftToday") as Label).text, I18n.t("ui.ad.left_today", {"n": _meta.economy.ad_life_daily_cap}))
	btn.pressed.emit()
	assert_true(btn.disabled and _meta.ad_in_flight(), "disabled while in flight")
	_ads.finish("rewarded")
	assert_eq(_meta.lives_now(), 1, "+1 Khinkali")
	assert_true(s12.is_play_state(), "turns into play now")
	assert_eq(_meta.ads_left_today(), _meta.economy.ad_life_daily_cap - 1)


func test_s12_daily_cap_removes_the_button() -> void:
	_meta.lives.lives = 0
	_meta.lives.regen_anchor_ts = U.T0
	_meta.lives.ad_day = (U.T0 + _clock.utc_offset_s()) / 86400
	_meta.lives.ad_count = _meta.economy.ad_life_daily_cap
	var main := await _boot(_meta)
	main.show_out_of_lives()
	var s12: OutOfLivesPopup = main.out_of_lives_popup()
	assert_false(s12.ad_button().visible, "button removed at the cap")
	assert_false((_node(s12, "LeftToday") as Label).visible)
	assert_true((_node(s12, "DailyDone") as Label).visible)
	assert_true((_node(s12, "BackToMap") as Button).visible, "leaving is never blocked")
	assert_true((_node(s12, "Close") as Button).visible)


func test_s12_offline_disables_ad_and_countdown_to_zero_turns_into_play() -> void:
	_ads.available = false
	_meta.lives.lives = 0
	_meta.lives.regen_anchor_ts = U.T0
	var main := await _boot(_meta)
	main.show_out_of_lives()
	var s12: OutOfLivesPopup = main.out_of_lives_popup()
	assert_true(s12.ad_button().disabled)
	assert_true((_node(s12, "Offline") as Label).visible)
	_clock.advance(_meta.economy.regen_minutes * 60)
	s12.refresh()
	assert_true(s12.is_play_state(), "the countdown reached 0: play now")
	assert_false(s12.ad_button().visible)


func test_khinkali_bar_counts_from_timestamps() -> void:
	_meta.lives.lives = 1
	_meta.lives.regen_anchor_ts = U.T0
	var bar := KhinkaliBar.new().setup(_meta, false, true)
	add_child_autofree(bar)
	assert_eq(bar.glyph_states(), [true, false, false] as Array[bool])
	var cd := (_node(bar, "Countdown") as Label).text
	assert_true(cd.contains(KhinkaliBar.format_mmss(_meta.economy.regen_minutes * 60)), cd)
	_clock.advance(10)
	var gained := []
	bar.gained.connect(func() -> void: gained.append(1))
	bar.tick()
	assert_true((_node(bar, "Countdown") as Label).text.contains("19:50"), "computed from now - anchor")
	_clock.advance(_meta.economy.regen_minutes * 60)
	bar.tick()
	assert_eq(bar.glyph_states(), [true, true, false] as Array[bool])
	assert_eq(gained.size(), 1, "gained fires once when the countdown hits 0")
	assert_eq(KhinkaliBar.format_mmss(75), "01:15")


func test_free_quit_before_first_move_and_charged_quit_after() -> void:
	var main := await _boot(_meta)
	main.open_level(0)
	var screen: GameScreen = main.game_screen()
	await _idle(screen)
	(_node(screen, "Pause") as Button).pressed.emit()
	assert_eq((_node(screen, "QuitCaption") as Label).text, I18n.t("ui.pause.quit_free"))
	assert_null(_node(screen, "Retry"), "Retry is not in the pause popup")
	(_node(screen, "Leave") as Button).pressed.emit()
	assert_null(_node(screen, "QuitConfirm"), "no confirm before the first move")
	assert_true(main.level_list().visible)
	assert_eq(_meta.lives_now(), 3, "free quit")
	assert_false(_meta.attempts.has_attempt())
	# second round: one move, then the costly quit
	main.open_level(0)
	await _idle(screen)
	Engine.time_scale = 16.0
	var h := screen.game.hint()
	screen.request_swap(h[0], h[1])
	await wait_for_signal(screen.turn_finished, 10.0)
	Engine.time_scale = 1.0
	assert_true(_meta.attempts.first_move_made())
	(_node(screen, "Pause") as Button).pressed.emit()
	assert_eq((_node(screen, "QuitCaption") as Label).text, I18n.t("ui.pause.quit_costs"))
	(_node(screen, "Leave") as Button).pressed.emit()
	assert_not_null(_node(screen, "QuitConfirm"), "confirm stacked above the pause popup")
	assert_not_null(_node(screen, "Resume"), "pause popup is still below it")
	(_node(screen, "ConfirmStay") as Button).pressed.emit()
	assert_eq(_meta.lives_now(), 3, "stay costs nothing")
	assert_true(screen.game.is_playing())
	(_node(screen, "Pause") as Button).pressed.emit()
	(_node(screen, "Leave") as Button).pressed.emit()
	(_node(screen, "ConfirmQuit") as Button).pressed.emit()
	assert_true(main.level_list().visible)
	assert_eq(_meta.lives_now(), 2, "a costly quit takes one Khinkali")
	assert_eq(main.toast_label().text, I18n.t("ui.fail.khinkali_lost"))
	assert_false(_meta.attempts.has_attempt())


func test_back_paths_never_leave_an_attempt_open() -> void:
	var main := await _boot(_meta)
	main.open_level(0)
	var screen: GameScreen = main.game_screen()
	await _idle(screen)
	main.handle_back()   # Android Back on a board = the pause popup, never a quit
	assert_eq(screen.popup_kind(), "pause")
	assert_true(_meta.attempts.has_attempt())
	main.handle_back()   # Back on the pause popup = resume
	assert_false(screen.is_popup_open())
	# a path that forgot: the safety net in show_list ends the attempt
	Engine.time_scale = 16.0
	var h := screen.game.hint()
	screen.request_swap(h[0], h[1])
	await wait_for_signal(screen.turn_finished, 10.0)
	Engine.time_scale = 1.0
	main.show_list()
	assert_false(_meta.attempts.has_attempt(), "no attempt left open after leaving the board")
	assert_eq(_meta.lives_now(), 2, "it was a costly quit")


func test_booster_use_is_saved_atomically_with_its_command() -> void:
	_meta.dev_grant_boosters(2)
	var main := await _boot(_meta)
	var screen: GameScreen = main.game_screen()
	screen.feature_overrides = {"specials": true, "boosters": true, "blockers": true}
	main.open_level(0)
	await _idle(screen)
	Engine.time_scale = 16.0
	screen.request_wind()
	await wait_for_signal(screen.turn_finished, 10.0)
	Engine.time_scale = 1.0
	assert_eq(_meta.boosters.count("wind"), 1)
	var again := U.reopen(TAG, _clock)
	assert_eq(again.boosters.count("wind"), 1, "the spend is on disk")
	assert_eq(again.attempts.current["commands"], [{"cmd": "wind"}], "with the command that spent it")
	assert_eq(again.boosters.count("whip"), 2)


func test_hint_uses_the_attempts_assist_delay() -> void:
	var main := await _boot(_meta)
	main.open_level(0)
	var screen: GameScreen = main.game_screen()
	await _idle(screen)
	var plan := _meta.attempts.current
	assert_eq(screen._hint_ms, AssistPolicy.hint_idle_ms(int(plan["assist"]), _meta.rules))
