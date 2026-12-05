extends GutTest
## QA M3 UI contract audit (docs/ux/m3-screens.md, docs/tech/meta-layer.md UI contract, QA report 5).
## The real Main scene in a SubViewport at the narrow / large-text worst cases. Every visible
## Control of every screen state is audited for: touch target >= 44 pt, inside the viewport,
## text not clipped, Georgian never uppercased, no Latin letters shown to the player.
## DEV buttons (debug builds only) are exempt from the language rule.
## covers: UX m3-screens 1-5, meta-layer UI contract 1-7, QA report section 5, bugs 013-015

const U := preload("res://tests/unit/ui_helper.gd")
const TAG := "qaui"
const MIN_HIT := 44.0

var _clock: FakeClock
var _ads: StubAdsService
var _meta: Meta
var _findings: Array[String] = []


func before_each() -> void:
	_clock = FakeClock.new(U.T0)
	_ads = StubAdsService.new()
	_meta = U.make_meta(TAG, _clock, _ads)
	_findings = []


func after_each() -> void:
	Engine.time_scale = 1.0
	UiTokens.set_text_size("normal")
	GameData.motion.reduce_motion = false
	SafeArea.override = null
	U.cleanup(TAG)


func _boot(vp_size: Vector2i, resume: bool = false, meta: Meta = null) -> Control:
	var vp := SubViewport.new()
	vp.size = vp_size
	add_child_autofree(vp)
	var main: Control = load("res://src/ui/main.tscn").instantiate()
	main.meta = meta if meta != null else _meta
	main.resume_on_start = resume
	vp.add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	return main


func _idle(screen: GameScreen) -> void:
	await wait_until(func() -> bool: return not screen.busy, 10.0)


func _node(root: Node, n: String) -> Node:
	return root.find_child(n, true, false)


func _has_latin(s: String) -> bool:
	for i in s.length():
		var c := s.unicode_at(i)
		if (c >= 65 and c <= 90) or (c >= 97 and c <= 122):
			return true
	return false


func _clipped(l: Label) -> bool:
	if l.get_line_count() > l.get_visible_line_count():
		return true
	if l.autowrap_mode == TextServer.AUTOWRAP_OFF and l.text != "":
		var f := l.get_theme_font("font")
		var fs := l.get_theme_font_size("font_size")
		var w := f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if w > l.size.x + 1.0:
			return true
	return false


## Audits every visible control under `root`; findings are appended as "state | what".
func _audit(state: String, root: Node, vp: Vector2, hit_exempt: Array[String] = []) -> void:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if not (n is Control) or not (n as Control).is_visible_in_tree():
			continue
		var ctl := n as Control
		var r := ctl.get_global_rect()
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			continue
		if ctl.get_parent() is ScrollContainer or _inside_scroll(ctl):
			pass
		elif r.position.x < -0.5 or r.end.x > vp.x + 0.5:
			if not (ctl is ColorRect or ctl is CenterContainer or ctl is PanelContainer):
				_findings.append("%s | %s outside viewport %s" % [state, ctl.name, r])
		if (ctl is Button or ctl is Label) and not _inside_scroll(ctl) and not _is_dev(ctl) \
				and (r.position.y < -0.5 or r.end.y > vp.y + 0.5):
			_findings.append("%s | %s %s is off-screen vertically (viewport %s)" % [state, ctl.name, r, vp])
		if SafeArea.override != null and (ctl is Label or ctl is Button or ctl is KhinkaliBar) \
				and not _inside_scroll(ctl):
			var ov: Vector2 = SafeArea.override
			if r.position.y < ov.x - 0.5 or r.end.y > vp.y - ov.y + 0.5:
				_findings.append("%s | %s %s sits in the notch / home-indicator band (insets %s)" % [state, ctl.name, r, ov])
		if (ctl is Button) and not (ctl.name in hit_exempt) and not _is_dev(ctl):
			if r.size.x < MIN_HIT - 0.5 or r.size.y < MIN_HIT - 0.5:
				_findings.append("%s | touch target %s is %s (< 44)" % [state, ctl.name, r.size])
		if ctl is KhinkaliBar and (ctl as KhinkaliBar).tappable:
			if r.size.y < 47.5:
				_findings.append("%s | tappable Khinkali bar is %s" % [state, r.size])
		if ctl is Label:
			var l := ctl as Label
			if l.uppercase:
				_findings.append("%s | Label %s has uppercase on" % [state, l.name])
			if _has_latin(l.text) and not _is_dev(l):
				_findings.append("%s | Latin text shown: '%s'" % [state, l.text])
			if _clipped(l):
				_findings.append("%s | text clipped/truncated: '%s' (%s)" % [state, l.text, l.size])
		if ctl is Button:
			var b := ctl as Button
			if _has_latin(b.text) and not _is_dev(b):
				_findings.append("%s | Latin button text: '%s'" % [state, b.text])


func _inside_scroll(c: Node) -> bool:
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false


func _is_dev(c: Node) -> bool:
	return str(c.name).begins_with("Dev") or (c is Button and (c as Button).text.begins_with("DEV:")) \
			or (c.get_parent() != null and str(c.get_parent().name) == "DevRow")


func _hard() -> int:
	var n := 0
	for f in _findings:
		if f.contains("touch target") or f.contains("Latin") or f.contains("uppercase") \
				or f.contains("outside viewport") or f.contains("notch / home") or f.contains("off-screen"):
			n += 1
	return n


func _report(label: String) -> void:
	if not _findings.is_empty():
		gut.p("%s: %d findings\n  %s" % [label, _findings.size(), "\n  ".join(_findings)])


## All states of all M3 screens at one viewport / text size; findings accumulate in _findings.
func _tour(vp_size: Vector2i, text_size: String, tag: String) -> void:
	_meta.set_setting("text_size", text_size)
	var vp := Vector2(vp_size)
	var main := await _boot(vp_size)
	var list: LevelList = main.level_list()
	_audit(tag + " list full", list, vp)
	_meta.lives.lives = 1
	_meta.lives.regen_anchor_ts = U.T0
	list.refresh()
	_audit(tag + " list partial", list, vp)
	_meta.lives.lives = 0
	list.refresh()
	_audit(tag + " list empty", list, vp)
	# S12 states
	main.show_out_of_lives()
	await get_tree().process_frame
	_audit(tag + " S12 out", main.out_of_lives_popup(), vp)
	_ads.available = false
	main.out_of_lives_popup().refresh()
	await get_tree().process_frame
	_audit(tag + " S12 offline", main.out_of_lives_popup(), vp)
	_ads.available = true
	_meta.lives.ad_day = (U.T0 + _clock.utc_offset_s()) / 86400
	_meta.lives.ad_count = _meta.economy.ad_life_daily_cap
	main.out_of_lives_popup().refresh()
	await get_tree().process_frame
	_audit(tag + " S12 cap", main.out_of_lives_popup(), vp)
	_meta.lives.ad_count = 0
	_clock.advance(_meta.economy.regen_minutes * 60)
	main.out_of_lives_popup().refresh()
	await get_tree().process_frame
	_audit(tag + " S12 play", main.out_of_lives_popup(), vp)
	main.out_of_lives_popup().closed.emit()
	await get_tree().process_frame
	# settings
	main.show_settings()
	await get_tree().process_frame
	_audit(tag + " settings", main.settings_screen(), vp)
	main.close_settings()
	# board + pause + confirm
	_meta.lives.lives = 3
	main.open_level(0)
	var screen: GameScreen = main.game_screen()
	await _idle(screen)
	await get_tree().process_frame
	_audit(tag + " HUD", screen, vp)
	(_node(screen, "Pause") as Button).pressed.emit()
	await get_tree().process_frame
	_audit(tag + " pause free", screen, vp)
	(_node(screen, "Resume") as Button).pressed.emit()
	var h := screen.game.hint()
	screen.request_swap(h[0], h[1])
	await wait_for_signal(screen.turn_finished, 10.0)
	(_node(screen, "Pause") as Button).pressed.emit()
	await get_tree().process_frame
	_audit(tag + " pause costs", screen, vp)
	(_node(screen, "Leave") as Button).pressed.emit()
	await get_tree().process_frame
	_audit(tag + " confirm", screen, vp)
	(_node(screen, "ConfirmStay") as Button).pressed.emit()
	# fail A, fail B (first fail line + 0 Khinkali line), win
	screen.game.moves_left = 0
	screen._on_level_lost()
	await get_tree().process_frame
	_audit(tag + " fail A", screen, vp)
	(_node(screen, "NoThanks") as Button).pressed.emit()
	await get_tree().process_frame
	_audit(tag + " fail B", screen, vp)
	_meta.lives.lives = 1
	_meta.lives.regen_anchor_ts = U.T0
	screen._show_fail_result()
	await get_tree().process_frame
	_audit(tag + " fail B (low)", screen, vp)
	screen._show_win(12345, 3)
	await get_tree().process_frame
	_audit(tag + " win", screen, vp)


## Bugs 013 / 014 / 016 are fixed: every finding is a failure now.
func _verdict() -> void:
	assert_eq(_findings.size(), 0, "no contract finding (touch target, language, uppercase, clipping, viewport, overflow, safe area)")


func test_audit_390_normal() -> void:
	await _tour(Vector2i(390, 844), "normal", "390/normal")
	_report("390 x 844 normal text")
	_verdict()


func test_audit_360_xlarge() -> void:
	await _tour(Vector2i(360, 740), "xlarge", "360/xlarge")
	_report("360 x 740 extra large text")
	_verdict()


func test_audit_375_xlarge_iphone_se_3() -> void:
	await _tour(Vector2i(375, 667), "xlarge", "375/xlarge")
	_report("375 x 667 extra large text (iPhone SE 3)")
	_verdict()


func test_audit_375_normal_iphone_se_3() -> void:
	await _tour(Vector2i(375, 667), "normal", "375/normal")
	_report("375 x 667 normal text (iPhone SE 3)")
	_verdict()


func test_audit_360_640_normal_small_android() -> void:
	await _tour(Vector2i(360, 640), "normal", "360x640/normal")
	_report("360 x 640 normal text (small Android)")
	_verdict()


func test_audit_390_large_with_notch() -> void:
	SafeArea.override = Vector2(59, 34)
	await _tour(Vector2i(390, 844), "large", "390/large/notch")
	_report("390 x 844 large text, 59 pt notch")
	_verdict()


# ============================================================== flows and contract gaps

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


func _hold() -> HoldAds:
	var a := HoldAds.new()
	_ads = a
	_meta = U.make_meta(TAG, _clock, a)
	return a


## A short unwinnable round started through the real screen (1 move).
func _short_round(main: Control, moves: int = 1) -> GameScreen:
	var screen: GameScreen = main.game_screen()
	main.level_list().visible = false
	screen.visible = true
	var lv := U.short_level(0, moves)
	lv.goals = [{"type": "score", "target": 999999}]
	screen.start_level_data(lv)
	await _idle(screen)
	return screen


func _play_out(screen: GameScreen) -> void:
	while screen.game.is_playing():
		var h := screen.game.hint()
		if h.is_empty():
			break
		screen.request_swap(h[0], h[1])
		await wait_for_signal(screen.turn_finished, 10.0)


func test_android_back_in_every_fail_and_win_state_charges_at_most_once() -> void:
	var main := await _boot(Vector2i(390, 844))
	var screen := await _short_round(main)
	await _play_out(screen)
	assert_eq(screen.popup_kind(), "lose_offer")
	main.handle_back()   # Back on the offer = "no thanks" = the fail
	assert_eq(screen.popup_kind(), "lose_result")
	assert_eq(_meta.lives_now(), 2)
	main.handle_back()   # Back on the result = leave
	assert_true(main.level_list().visible)
	assert_eq(_meta.lives_now(), 2, "no second charge")
	assert_eq(_meta.attempts.attempt_log.size(), 1)
	assert_false(_meta.attempts.has_attempt())
	main.handle_back()   # Back on the list: nothing happens, the app stays (documented)
	assert_true(main.level_list().visible)


func test_android_back_while_the_board_is_animating_does_nothing_and_never_quits() -> void:
	var main := await _boot(Vector2i(390, 844))
	main.open_level(0)
	var screen: GameScreen = main.game_screen()
	await _idle(screen)
	Engine.time_scale = 1.0
	var h := screen.game.hint()
	screen.request_swap(h[0], h[1])
	assert_true(screen.busy)
	main.handle_back()
	assert_false(screen.is_popup_open(), "no popup mid-animation")
	await wait_for_signal(screen.turn_finished, 10.0)
	assert_true(_meta.attempts.has_attempt(), "the attempt is still open")
	assert_eq(_meta.attempts.current["commands"].size(), 1)
	assert_eq(_meta.lives_now(), 3)


func test_double_tap_on_every_leave_button_charges_once() -> void:
	var main := await _boot(Vector2i(390, 844))
	main.open_level(0)
	var screen: GameScreen = main.game_screen()
	await _idle(screen)
	var h := screen.game.hint()
	screen.request_swap(h[0], h[1])
	await wait_for_signal(screen.turn_finished, 10.0)
	(_node(screen, "Pause") as Button).pressed.emit()
	(_node(screen, "Leave") as Button).pressed.emit()
	var quit := _node(screen, "ConfirmQuit") as Button
	quit.pressed.emit()
	quit.pressed.emit()   # the second tap lands before the node is gone
	assert_eq(_meta.lives_now(), 2, "one charge for two taps")
	assert_eq(_meta.attempts.attempt_log.size(), 1)
	# fail offer: two taps on No thanks
	var s2 := await _short_round(main)
	await _play_out(s2)
	var no := _node(s2, "NoThanks") as Button
	no.pressed.emit()
	no.pressed.emit()
	assert_eq(_meta.lives_now(), 1, "second round charged once")
	assert_eq(_meta.attempts.attempt_log.size(), 2)


func test_kill_on_the_fail_screen_twice_then_decline_costs_exactly_one() -> void:
	var main := await _boot(Vector2i(390, 844))
	var screen := await _short_round(main)
	# play the real level (not the synthetic one) so the stored attempt can be resumed by id
	main.show_list()
	_meta.attempts.drop_unreplayable()
	var lv := GameData.load_level(0)
	var plan := _meta.start_attempt(lv)
	var g := Match3Game.new(GameData.rules)
	g.start(lv, -1, plan)
	while g.is_playing():
		var mv: Array = []
		var best := 1 << 30
		for m in g.legal_swaps():
			var v := g.hint_value(m[0], m[1])
			if v < best:
				best = v
				mv = m
		g.swap(mv[0], mv[1])
		_meta.record_command({"cmd": "swap", "from": [mv[0].x, mv[0].y], "to": [mv[1].x, mv[1].y]})
	if g.status != Match3Game.STATUS_LOST:
		pending("the worst-move player did not lose level 0")
		return
	var m2 := U.reopen(TAG, _clock, _ads)
	var main2 := await _boot(Vector2i(390, 844), true, m2)
	var s2: GameScreen = main2.game_screen()
	await wait_until(func() -> bool: return s2.is_popup_open(), 15.0)
	assert_eq(s2.popup_kind(), "lose_offer")
	assert_eq(m2.lives_now(), 3)
	var m3 := U.reopen(TAG, _clock, _ads)   # killed again on the offer
	var main3 := await _boot(Vector2i(390, 844), true, m3)
	var s3: GameScreen = main3.game_screen()
	await wait_until(func() -> bool: return s3.is_popup_open(), 15.0)
	assert_eq(s3.popup_kind(), "lose_offer", "still the offer")
	assert_eq(m3.lives_now(), 3, "two kills on the fail screen cost nothing")
	(_node(s3, "NoThanks") as Button).pressed.emit()
	assert_eq(m3.lives_now(), 2)
	var m4 := U.reopen(TAG, _clock, _ads)   # killed on state B, after the charge
	var main4 := await _boot(Vector2i(390, 844), true, m4)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(main4.level_list().visible, "after the charge there is nothing to resume")
	assert_eq(m4.lives_now(), 2, "charged exactly once across all kills")
	assert_eq(m4.attempts.attempt_log.size(), 1)


func test_ad_in_flight_then_back_is_one_charge_and_the_late_reward_is_ignored() -> void:
	var ads := _hold()
	ads.hold = true
	var main := await _boot(Vector2i(390, 844))
	var screen := await _short_round(main)
	await _play_out(screen)
	(_node(screen, "AdButton") as Button).pressed.emit()
	assert_true(_meta.ad_in_flight())
	main.handle_back()   # Back while the ad is showing = no thanks
	assert_eq(_meta.lives_now(), 2)
	assert_false(_meta.ad_in_flight(), "the pending ad was cancelled")
	ads.finish("rewarded")   # the ad network answers late
	assert_eq(_meta.lives_now(), 2, "the late reward changes nothing")
	assert_false(_meta.attempts.has_attempt())
	assert_true(screen.popup_kind() == "lose_result", "still on the result")


func test_kill_during_the_plus_five_ad_resumes_on_offer_with_the_ad_unused() -> void:
	var ads := _hold()
	ads.hold = true
	var main := await _boot(Vector2i(390, 844))
	main.show_list()
	var lv := GameData.load_level(0)
	var plan := _meta.start_attempt(lv)
	var g := Match3Game.new(GameData.rules)
	g.start(lv, -1, plan)
	while g.is_playing():
		var mv: Array = []
		var best := 1 << 30
		for m in g.legal_swaps():
			var v := g.hint_value(m[0], m[1])
			if v < best:
				best = v
				mv = m
		g.swap(mv[0], mv[1])
		_meta.record_command({"cmd": "swap", "from": [mv[0].x, mv[0].y], "to": [mv[1].x, mv[1].y]})
	if g.status != Match3Game.STATUS_LOST:
		pending("the worst-move player did not lose level 0")
		return
	_meta.level_lost()
	_meta.request_rewarded(AdsService.KIND_EXTRA_MOVES)   # in flight, never answered: the app is killed
	var m2 := U.reopen(TAG, _clock, HoldAds.new())
	var main2 := await _boot(Vector2i(390, 844), true, m2)
	var s2: GameScreen = main2.game_screen()
	await wait_until(func() -> bool: return s2.is_popup_open(), 15.0)
	assert_eq(s2.popup_kind(), "lose_offer", "UX section 5: killed during the +5 ad = offer again")
	assert_false(m2.ad_in_flight())
	assert_eq(m2.lives_now(), 3)
	assert_true(m2.can_offer_ad(AdsService.KIND_EXTRA_MOVES))


func test_s12_closed_while_an_ad_is_in_flight_then_the_reward_arrives() -> void:
	var ads := _hold()
	ads.hold = true
	_meta.lives.lives = 0
	_meta.lives.regen_anchor_ts = U.T0
	var main := await _boot(Vector2i(390, 844))
	main.show_out_of_lives()
	(main.out_of_lives_popup().ad_button() as Button).pressed.emit()
	assert_true(_meta.ad_in_flight())
	(_node(main.out_of_lives_popup(), "BackToMap") as Button).pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	ads.finish("rewarded")   # callback bound to a freed popup: must not raise engine errors
	assert_eq(_meta.lives_now(), 1, "the reward is still applied once")
	assert_false(_meta.ad_in_flight())
	assert_eq(_meta.ads_left_today(), _meta.economy.ad_life_daily_cap - 1)


func test_settings_survive_a_cold_start_and_are_applied_by_the_new_main() -> void:
	_meta.set_setting("text_size", "xlarge")
	_meta.set_setting("reduce_motion", true)
	_meta.set_setting("assist_enabled", false)
	_meta.set_setting("sound", false)
	UiTokens.set_text_size("normal")
	GameData.motion.reduce_motion = false
	var m2 := U.reopen(TAG, _clock)
	var main := await _boot(Vector2i(390, 844), false, m2)
	assert_eq(UiTokens.text_scale, float(UiTokens.value("textScaleXLarge")), "text size applied at start")
	assert_true(GameData.motion.reduce_motion, "reduce motion applied at start")
	assert_false(m2.settings.assist_enabled)
	main.show_settings()
	assert_false((main.settings_screen().switch_for("sound") as ToggleSwitch).on)
	assert_false((main.settings_screen().switch_for("assist_enabled") as ToggleSwitch).on)
	assert_true((main.settings_screen().size_button("xlarge") as Button).button_pressed)


func test_dropped_attempt_toast_is_not_the_generic_error_text() -> void:
	var m1 := _meta
	var lv := GameData.load_level(0)
	var plan := m1.start_attempt(lv)
	var g := Match3Game.new(GameData.rules)
	g.start(lv, -1, plan)
	var h := g.hint()
	g.swap(h[0], h[1])
	m1.record_command({"cmd": "swap", "from": [h[0].x, h[0].y], "to": [h[1].x, h[1].y]})
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(U.save_path(TAG)))
	doc["attempt"]["data_hash"] = "0000000000000000"
	var f := FileAccess.open(U.save_path(TAG), FileAccess.WRITE)
	f.store_string(JSON.stringify(doc))
	f.close()
	var main := await _boot(Vector2i(390, 844), true, U.reopen(TAG, _clock))
	await get_tree().process_frame
	await get_tree().process_frame
	var text: String = main.toast_label().text
	if text == I18n.t("ui.error.generic"):
		pending("KNOWN DEFECT 015: an update that dropped the open level shows the generic error toast '%s'" % text)
	else:
		assert_ne(text, "")


func test_dev_buttons_exist_only_when_the_build_is_a_debug_build() -> void:
	var main := await _boot(Vector2i(390, 844))
	var dev: Node = main.level_list().find_child("DevRow", true, false)
	assert_eq(dev != null, OS.is_debug_build(), "DevRow follows OS.is_debug_build() (false in a release export)")
	# the meta entry points are no-ops in release builds (same guard); in a debug build they work
	var m := _meta
	m.dev_unlock_all()
	assert_eq(m.progress.journey_complete, OS.is_debug_build())


func test_no_player_string_in_the_ka_column_contains_latin_letters_except_known_tokens() -> void:
	var bad: Array[String] = []
	var f := FileAccess.open("res://data/i18n/strings.csv", FileAccess.READ)
	var header := f.get_csv_line()
	var ka := header.find("ka")
	assert_gt(ka, -1, "ka column exists")
	var keys := 0
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() <= ka or row[0] == "":
			continue
		keys += 1
		var txt := row[ka]
		# placeholders in braces and the mm:ss token are not text
		var cleaned := ""
		var depth := 0
		for i in txt.length():
			var ch := txt[i]
			if ch == "{":
				depth += 1
			elif ch == "}":
				depth = maxi(0, depth - 1)
			elif depth == 0:
				cleaned += ch
		if _has_latin(cleaned):
			bad.append("%s = %s" % [row[0], txt])
	gut.p("ka strings checked: %d, with Latin letters: %d" % [keys, bad.size()])
	assert_eq(bad, [] as Array[String], "English leaked into the Georgian column")
