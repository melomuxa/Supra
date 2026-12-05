extends GutTest
## QA M3 meta layer: adversarial, deterministic cases (docs/qa/m3-coverage.md).
## Complements the developer's tests/unit/test_meta_*.gd (85 cases); nothing here repeats them.
## Known defects are asserted with _known(): while the defect exists the test reports `pending`
## (not a failure) and names the bug file; once fixed it becomes a real assertion.
## covers: Q14 Q14b Q35 Q36 Q41 R-320..R-329 INT-A10 INT-A11 INT-E01..E08 INT-F01..F07 INT-J05

const W := preload("res://tests/qa/m3_qa_world.gd")
const DIR := "user://qa_m3_meta"
const PATH := DIR + "/save.json"
const T0 := W.T0

var _clock: FakeClock
var _ads: StubAdsService
var _lv: Array[LevelData] = []


func before_all() -> void:
	_lv = W.levels()


func before_each() -> void:
	_clock = FakeClock.new(T0)
	_ads = StubAdsService.new()
	W.wipe(PATH)


func after_all() -> void:
	W.wipe(PATH)
	DirAccess.remove_absolute(W.abs_path(DIR))


func _m() -> Meta:
	return W.make_meta(PATH, _clock, _ads)


func _known(ok: bool, bug: String, msg: String) -> void:
	if ok:
		assert_true(true, msg)
	else:
		pending("KNOWN DEFECT %s: %s" % [bug, msg])


func _swap() -> Dictionary:
	return {"cmd": "swap", "from": [0, 0], "to": [1, 0]}


func _start(m: Meta, i: int = 0) -> Dictionary:
	return m.start_attempt(_lv[i])


func _lose_round(m: Meta, i: int = 0) -> Dictionary:
	return W.fail_round(m, _lv[i])


func _lose_lives(m: Meta, n: int) -> void:
	for _i in n:
		_lose_round(m)


# =========================================================== lives and the clock

func test_F01_forward_jumps_never_exceed_max_and_never_overflow() -> void:
	var m := _m()
	_lose_lives(m, 3)
	assert_eq(m.lives_now(), 0)
	for jump in [3600, 86400, 365 * 86400, 100 * 365 * 86400, 4000000000000]:
		var mm := _m()
		mm.clock.set_time(T0 + int(jump))
		assert_eq(mm.lives_now(), 3, "forward %d s refills to max and not beyond" % jump)
		assert_eq(mm.seconds_to_next_life(), 0)
		assert_true(mm.can_start_round())


func test_F02_backwards_clock_gives_nothing_and_never_negative_wait() -> void:
	var m := _m()
	_lose_lives(m, 2)   # 1 left, anchor T0
	for back in [60, 3600, 86400, 20 * 365 * 86400]:
		_clock.set_time(T0 - int(back))
		assert_eq(m.lives_now(), 1, "back %d s: no free life" % back)
		var w := m.seconds_to_next_life()
		assert_gt(w, 0, "wait is positive")
		assert_lt(w, 40 * 365 * 86400, "wait is finite")
	# Ruling (bug 009 / X4): each backwards step re-anchors, so the timer restarts at the earlier
	# time. Restoring the clock afterwards counts that gap (back-then-forward = the accepted X1
	# exposure: forward time cannot be detected offline), but never beyond max.
	_clock.set_time(T0 + 1200)
	assert_eq(m.lives_now(), 3, "back-then-forward refills at most to max (accepted X1)")
	W.wipe(PATH)
	var m2 := _m()
	_lose_lives(m2, 2)
	_clock.set_time(T0 - 3600)
	assert_eq(m2.lives_now(), 1)
	_clock.set_time(T0 - 3600 + 1200)
	assert_eq(m2.lives_now(), 2, "one interval after the re-anchor: exactly one life")
	_clock.set_time(T0 + 2400)
	assert_eq(m.lives_now(), 3)


func test_F03_clock_set_far_forward_then_back_without_a_loss_is_harmless() -> void:
	var m := _m()
	_lose_round(m)   # lives 2, anchor T0
	_clock.set_time(T0 + 5000 * 86400)
	assert_eq(m.lives_now(), 3, "forward cheat refills (accepted limitation, E1)")
	_clock.set_time(T0 + 10)
	assert_eq(m.lives_now(), 3, "back again: still 3, timer not running at max")
	_lose_round(m)
	assert_eq(m.lives_now(), 2)
	_clock.set_time(T0 + 10 + 1200)
	assert_eq(m.lives_now(), 3, "timer restarts at the loss: regen is not frozen")


func test_F03b_honest_clock_correction_after_a_loss_does_not_freeze_regen_for_days() -> void:
	# A player whose phone clock is one day AHEAD loses a round; the phone then syncs to network
	# time (1 day back). The wait must not become a day long.
	var m := _m()
	_clock.set_time(T0 + 86400)
	_lose_round(m)
	_clock.set_time(T0)   # network time sync
	var w := m.seconds_to_next_life()
	assert_lte(w, 1200, "bug 009 fixed: the wait after a 1-day clock correction is at most one interval (%d s)" % w)


func test_F07_exactly_one_life_per_interval_boundary() -> void:
	var m := _m()
	_lose_lives(m, 2)   # lives 1, anchor T0
	_clock.set_time(T0 + 1199)
	assert_eq(m.lives_now(), 1)
	assert_eq(m.seconds_to_next_life(), 1)
	_clock.set_time(T0 + 1200)
	assert_eq(m.lives_now(), 2)
	assert_eq(m.lives_now(), 2, "reading twice must not grant twice")
	_clock.set_time(T0 + 2399)
	assert_eq(m.lives_now(), 2)
	_clock.set_time(T0 + 2400)
	assert_eq(m.lives_now(), 3)


func test_F07b_background_foreground_cycles_never_double_grant() -> void:
	var m := _m()
	_lose_lives(m, 3)
	var gained := 0
	var last := 0
	for step in 120:   # 120 reads, every 30 s = 1 h in total
		_clock.advance(30)
		var l := m.lives_now()
		gained += l - last
		last = l
	assert_eq(last, 3)
	assert_eq(gained, 3, "3 lives over 60 min: no double grants")


func test_F04_time_zone_and_dst_offsets_never_change_regen() -> void:
	var base := _m()
	_lose_lives(base, 3)
	var snapshots: Array[int] = []
	for off in [0, 3600, -3600, 4 * 3600, -8 * 3600, 14 * 3600, -12 * 3600]:
		_clock.offset_s = int(off)
		_clock.set_time(T0 + 1200)
		snapshots.append(base.lives_now())
	assert_eq(snapshots, [1, 1, 1, 1, 1, 1, 1] as Array[int], "offset only matters for the ad-cap day")
	_clock.set_time(T0 + 3 * 1200)
	assert_eq(base.lives_now(), 3)


func test_F10_ad_cap_midnight_local_boundary_and_zone_change() -> void:
	var ls := LivesService.new(EconomyConfig.load_default())
	ls.utc_offset_s = 4 * 3600
	var day_start := 20000 * DAY_S - 4 * 3600   # local midnight at UTC+4
	var n := 0
	for i in 5:
		assert_true(_ad(ls, day_start + 3600 * i), "ad %d of the day" % i)
		n += 1
	assert_false(_ad(ls, day_start + DAY_S - 1), "6th ad one second before local midnight")
	assert_true(_ad(ls, day_start + DAY_S), "first ad after local midnight")
	assert_eq(ls.ads_used_today(day_start + DAY_S), 1)


const DAY_S := 86400


## Gives the service an empty-lives state whose timer starts at `now`, then asks for an ad life.
func _ad(ls: LivesService, now: int) -> bool:
	ls.lives = 0
	ls.regen_anchor_ts = now
	return ls.add_life_from_ad(now)


func test_E_ad_cap_survives_clock_moved_back_within_and_before_the_day() -> void:
	var ls := LivesService.new(EconomyConfig.load_default())
	var d := 20000 * DAY_S
	for i in 5:
		assert_true(_ad(ls, d + 100 + i))
	for back in [1, 3600, DAY_S, 40 * DAY_S]:
		assert_false(_ad(ls, d + 100 - int(back)), "clock %d s back: still capped" % back)
		assert_false(ls.can_add_life_from_ad(d + 100 - int(back)))


func test_E_ad_cap_per_day_when_clock_goes_forward_then_back() -> void:
	# Day D: 3 ads. Clock to D+1: 1 ad. Clock back to D: the cap of day D (5) must hold -> 2 more.
	var ls := LivesService.new(EconomyConfig.load_default())
	var d := 20000 * DAY_S
	var granted_in_d := 0
	for i in 3:
		if _ad(ls, d + 10 + i):
			granted_in_d += 1
	assert_true(_ad(ls, d + DAY_S + 10))
	for i in 6:
		if _ad(ls, d + 20 + i):
			granted_in_d += 1
	# ACCEPTED LIMITATION (bug 008, Team Lead ruling): the counter keeps one day slot, so a clock
	# moved forward and back exceeds the cap on the older day. Lives are not sold; offline game.
	assert_gt(granted_in_d, 5, "accepted behaviour: the cap of day D can be exceeded by a clock round trip (%d)" % granted_in_d)
	assert_lte(granted_in_d, 3 + 5, "but the exposure is bounded by one extra cap")


func test_ad_free_life_only_below_max_and_request_is_refused_silently() -> void:
	var m := _m()
	assert_false(m.ad_eligible(AdsService.KIND_FREE_LIFE))
	assert_false(m.request_rewarded(AdsService.KIND_FREE_LIFE))
	assert_eq(_ads.requests.size(), 0, "no ad shown at max")
	_lose_round(m)
	assert_true(m.request_rewarded(AdsService.KIND_FREE_LIFE))
	assert_eq(m.lives_now(), 3)
	assert_false(m.request_rewarded(AdsService.KIND_FREE_LIFE), "back at max")


func test_ad_free_life_five_per_day_through_the_facade_then_next_day() -> void:
	var m := _m()
	var granted := 0
	for i in 8:
		_lose_round(m, 0)   # lives 2 (or lower)
		if m.request_rewarded(AdsService.KIND_FREE_LIFE):
			granted += 1
		_clock.advance(1)
	assert_eq(granted, 5, "8 attempts at the same day: cap 5")
	assert_eq(m.lives.ads_used_today(m.now()), 5)
	_clock.advance(86400)
	_lose_round(m)
	assert_true(m.request_rewarded(AdsService.KIND_FREE_LIFE), "next day: allowed again")


func test_ad_outcomes_other_than_rewarded_change_nothing() -> void:
	for outcome in [AdsService.DECLINED, AdsService.FAILED, AdsService.OFFLINE]:
		W.wipe(PATH)
		var m := _m()
		_lose_round(m)
		_ads.outcome = outcome
		var before := W.norm(m)
		var file_before := W.read_bytes(PATH)
		var seen: Array[String] = []
		m.request_rewarded(AdsService.KIND_FREE_LIFE, func(_k: String, o: String) -> void: seen.append(o))
		assert_eq(seen, [outcome] as Array[String])
		assert_eq(W.norm(m), before, "%s: state unchanged" % outcome)
		assert_eq(W.read_bytes(PATH), file_before, "%s: no save written" % outcome)


func test_ad_unavailable_stub_reports_offline_and_is_not_offered() -> void:
	var m := _m()
	_lose_round(m)
	_ads.available = false
	assert_false(m.can_offer_ad(AdsService.KIND_FREE_LIFE))
	var seen: Array[String] = []
	m.request_rewarded(AdsService.KIND_FREE_LIFE, func(_k: String, o: String) -> void: seen.append(o))
	assert_eq(seen, [AdsService.OFFLINE] as Array[String])
	assert_eq(m.lives_now(), 2)


func test_ad_unknown_kind_is_refused() -> void:
	var m := _m()
	assert_false(m.ad_eligible("coins"))
	assert_false(m.request_rewarded("coins"))


func test_ad_extra_moves_once_per_round_and_only_on_the_fail_screen() -> void:
	var m := _m()
	assert_false(m.ad_eligible(AdsService.KIND_EXTRA_MOVES), "no attempt")
	_start(m)
	m.record_command(_swap())
	assert_false(m.ad_eligible(AdsService.KIND_EXTRA_MOVES), "still playing")
	m.level_lost()
	assert_true(m.request_rewarded(AdsService.KIND_EXTRA_MOVES))
	assert_eq(m.attempts.current["state"], "playing")
	assert_eq(m.attempts.current["ad_extra_moves"], 1)
	m.record_command(_swap())
	m.level_lost()
	assert_false(m.ad_eligible(AdsService.KIND_EXTRA_MOVES), "second time in the same round")
	assert_false(m.request_rewarded(AdsService.KIND_EXTRA_MOVES))
	var e := m.leave_fail_screen()
	assert_eq(e["result"], "lost")
	assert_eq(m.lives_now(), 2, "one charge for the whole round")
	assert_eq(m.progress.fail_streak(_lv[0].id), 1)
	# a new attempt gets its own ad
	_start(m)
	m.record_command(_swap())
	m.level_lost()
	assert_true(m.ad_eligible(AdsService.KIND_EXTRA_MOVES))


func test_ad_late_extra_moves_callback_after_leaving_the_fail_screen_changes_nothing() -> void:
	var net := W.DeferredAds.new()
	var m := W.make_meta(PATH, _clock, net)
	_start(m)
	m.record_command(_swap())
	m.level_lost()
	var seen: Array[String] = []
	assert_true(m.request_rewarded(AdsService.KIND_EXTRA_MOVES, func(_k: String, o: String) -> void: seen.append(o)))
	m.leave_fail_screen()   # player gives up while the ad is loading
	var before := W.norm(m)
	net.fire(AdsService.REWARDED)
	assert_eq(W.norm(m), before, "no reward is applied to a finished attempt")
	assert_ne(seen, [AdsService.REWARDED] as Array[String],
			"bug 010 fixed: on_done never says 'rewarded' for a reward that was not applied")
	assert_eq(seen, [AdsService.FAILED] as Array[String])


func test_ad_double_tap_on_free_life_wastes_the_second_ad() -> void:
	var net := W.DeferredAds.new()
	var m := W.make_meta(PATH, _clock, net)
	_lose_round(m)   # 2 lives
	assert_true(m.request_rewarded(AdsService.KIND_FREE_LIFE))
	var second := m.request_rewarded(AdsService.KIND_FREE_LIFE)
	assert_false(second, "bug 010 fixed: a second request while one is in flight is refused")
	for i in range(net.pending.size() - 1, -1, -1):
		net.fire(AdsService.REWARDED, i)
	assert_eq(m.lives_now(), 3, "never above max")
	assert_lte(m.lives.ads_used_today(m.now()), 1, "the wasted reward does not eat the daily cap")


# ============================================================ attempts and charges

func test_quit_before_first_move_is_free_even_after_a_booster_and_repeated() -> void:
	var m := _m()
	m.boosters.counts["whip"] = 2
	for i in 5:
		assert_false(_start(m).is_empty())
		if i % 2 == 1:
			m.record_command({"cmd": "whip", "cell": [1, 1]})
		var r := m.quit_attempt()
		assert_false(r["charged"], "quit %d" % i)
	assert_eq(m.lives_now(), 3)
	assert_eq(m.progress.fail_streak(_lv[0].id), 0)
	assert_eq(m.attempts.attempt_log.size(), 0, "free quits are not logged")
	assert_eq(m.boosters.count("whip"), 0, "the two boosters used before quitting are gone (spent, not refunded)")


func test_kill_before_first_move_is_free() -> void:
	var m := _m()
	_start(m)
	var m2 := _m()
	assert_false(m2.attempts.has_attempt())
	assert_eq(m2.lives_now(), 3)
	assert_false(m2.start_attempt(_lv[0]).is_empty(), "a new attempt can start")


func test_open_attempt_without_a_move_blocks_starting_another_level_until_quit() -> void:
	var m := _m()
	_start(m, 0)
	assert_true(_start(m, 0).is_empty(), "same level")
	assert_true(m.start_attempt(_lv[1]).is_empty(), "a different level while one is open")
	m.quit_attempt()
	assert_false(_start(m, 0).is_empty())


func test_double_tap_leave_and_late_quit_charge_exactly_once() -> void:
	var m := _m()
	_start(m)
	m.record_command(_swap())
	m.level_lost()
	m.level_lost()
	assert_false(m.leave_fail_screen().is_empty())
	assert_true(m.leave_fail_screen().is_empty(), "second leave")
	assert_false(m.quit_attempt()["charged"], "quit after leave")
	m.level_lost()
	assert_true(m.leave_fail_screen().is_empty())
	assert_eq(m.lives_now(), 2)
	assert_eq(m.progress.fail_streak(_lv[0].id), 1)
	assert_eq(m.attempts.attempt_log.size(), 1)


func test_reload_during_the_fail_screen_then_leave_charges_once_even_after_more_reloads() -> void:
	var m := _m()
	_start(m)
	m.record_command(_swap())
	m.level_lost()
	for _i in 3:
		m = _m()   # three kills on the fail screen
		assert_eq(m.attempts.current["state"], "lost_pending")
		assert_eq(m.lives_now(), 3, "nothing charged by killing")
	m.leave_fail_screen()
	m = _m()
	assert_false(m.attempts.has_attempt(), "not resurrected after the charge")
	assert_eq(m.lives_now(), 2)
	assert_eq(m.progress.fail_streak(_lv[0].id), 1)
	assert_true(m.leave_fail_screen().is_empty())


func test_kill_inside_the_charge_save_never_double_charges_or_dodges() -> void:
	for stage in ["after_tmp", "after_bak"]:
		W.wipe(PATH)
		var m := _m()
		_start(m)
		m.record_command(_swap())
		m.level_lost()
		m.save_service.crash_at = stage
		m.leave_fail_screen()   # the process dies inside the save
		var r := _m()
		var charged_on_disk := r.lives_now() == 2
		if stage == "after_tmp":
			assert_false(charged_on_disk, "old state on disk: back on the fail screen")
			assert_eq(r.attempts.current["state"], "lost_pending")
			r.leave_fail_screen()
		assert_eq(r.lives_now(), 2, "%s: exactly one life lost in total" % stage)
		assert_eq(r.progress.fail_streak(_lv[0].id), 1, "%s: streak +1 once" % stage)
		assert_eq(r.attempts.attempt_log.size(), 1, "%s: one log entry" % stage)
		assert_false(r.attempts.has_attempt())
		assert_eq(_m().lives_now(), 2)


func test_kill_after_a_move_resumes_and_quit_then_costs_exactly_one() -> void:
	var m := _m()
	_start(m)
	m.record_command(_swap())
	m = _m()
	assert_true(m.attempts.has_attempt(), "resumed")
	assert_eq(m.lives_now(), 3, "the kill itself cost nothing")
	assert_true(_start(m).is_empty(), "cannot start a second attempt over the resumed one")
	var r := m.quit_attempt()
	assert_true(r["charged"], "quit after a first move is a fail (INT-A11: no dodge)")
	assert_eq(m.lives_now(), 2)
	m = _m()
	assert_eq(m.lives_now(), 2)
	assert_false(m.attempts.has_attempt())


func test_booster_only_attempt_resumes_and_quit_is_still_free() -> void:
	var m := _m()
	m.boosters.counts["wind"] = 1
	_start(m)
	m.record_command({"cmd": "wind"})
	m = _m()
	assert_true(m.attempts.has_attempt())
	assert_eq(m.boosters.count("wind"), 0, "spend persisted with the command")
	assert_false(m.quit_attempt()["charged"])
	assert_eq(m.lives_now(), 3)


func test_streak_is_per_level_and_a_win_resets_only_its_level() -> void:
	var m := _m()
	_lose_round(m, 0)
	_lose_round(m, 0)
	assert_eq(m.progress.fail_streak(_lv[0].id), 2)
	_start(m, 0)
	m.record_command(_swap())
	m.win_attempt(100, 1)
	assert_eq(m.progress.fail_streak(_lv[0].id), 0)
	_lose_round(m, 1)
	assert_eq(m.progress.fail_streak(_lv[1].id), 1)
	assert_eq(m.progress.fail_streak(_lv[0].id), 0)


func test_pointer_and_best_results_never_go_back() -> void:
	var m := _m()
	_start(m, 0)
	m.record_command(_swap())
	m.win_attempt(5000, 3)
	assert_eq(m.progress.pointer_id(), "a.x.02")
	for _i in 2:
		_start(m, 0)   # replay level 1 and do worse
		m.record_command(_swap())
		m.win_attempt(10, 1)
	_lose_round(m, 0)
	assert_eq(m.progress.pointer_id(), "a.x.02", "wins of an old level and fails never move it")
	assert_eq(m.progress.stars(_lv[0].id), 3)
	assert_eq(m.progress.best_score(_lv[0].id), 5000)
	m = _m()
	assert_eq(m.progress.stars(_lv[0].id), 3, "persisted")


func test_locked_level_and_wrong_ids_are_refused_and_cost_nothing() -> void:
	var m := _m()
	assert_true(m.start_attempt(_lv[3]).is_empty(), "round 4 while the pointer is at round 1")
	var ghost := LevelData.new()
	ghost.id = "zz.nowhere.01"
	assert_true(m.start_attempt(ghost).is_empty())
	ghost.id = ""
	assert_true(m.start_attempt(ghost).is_empty())
	ghost.id = "a.x.99"
	assert_true(m.start_attempt(ghost).is_empty())
	assert_false(m.attempts.has_attempt())
	assert_eq(m.lives_now(), 3)


func test_no_start_without_a_life_and_refusal_does_not_corrupt_state() -> void:
	var m := _m()
	_lose_lives(m, 3)
	assert_false(m.can_start_round())
	var before := W.norm(m)
	assert_true(_start(m).is_empty())
	assert_eq(W.norm(m), before)
	assert_eq(m.progress.record(_lv[0].id)["attempts"], 3, "a refused start does not count as an attempt")


func test_free_fails_are_off_round_one_fail_costs_a_life_Q35() -> void:
	var m := _m()
	var e := _lose_round(m, 0)
	assert_eq(e["result"], "lost")
	assert_eq(m.lives_now(), 2, "round 1 of the whole journey, first ever fail")
	assert_eq(EconomyConfig.load_default().lives_max, 3)


func test_win_after_extra_moves_ad_is_a_win_not_a_fail() -> void:
	var m := _m()
	_lose_round(m, 0)
	_start(m, 0)
	m.record_command(_swap())
	m.level_lost()
	m.request_rewarded(AdsService.KIND_EXTRA_MOVES)
	m.record_command(_swap())
	var r := m.win_attempt(900, 2)
	assert_eq(r["log"]["result"], "won")
	assert_true(r["log"]["ad_extra_moves_used"])
	assert_eq(m.progress.fail_streak(_lv[0].id), 0)
	assert_eq(m.lives_now(), 2, "only the first, real fail was charged")


func test_win_without_an_attempt_and_double_win_are_noops() -> void:
	var m := _m()
	assert_true(m.win_attempt(100, 3).is_empty())
	_start(m)
	m.record_command(_swap())
	assert_false(m.win_attempt(100, 3).is_empty())
	assert_true(m.win_attempt(100, 3).is_empty(), "second win call (double tap) does nothing")
	assert_eq(m.progress.record(_lv[0].id)["wins"], 1)
	assert_eq(m.progress.pointer_id(), "a.x.02")


func test_commands_after_the_end_or_while_lost_are_refused() -> void:
	var m := _m()
	assert_false(m.record_command(_swap()), "no attempt")
	_start(m)
	m.record_command(_swap())
	m.level_lost()
	assert_false(m.record_command(_swap()), "a move on the fail screen")
	assert_false(m.record_command({"cmd": "continue"}), "a forged continue")
	assert_false(m.record_command({"cmd": "teleport"}), "unknown command")
	assert_false(m.record_command({"cmd": "swap", "from": [0, 0]}), "incomplete swap")


# ==================================================================== assist

func test_assist_level_and_plan_are_monotone_in_the_streak_and_ignore_ads() -> void:
	var m := _m()
	var lv := W.with_pool(_lv[1])
	var prev := {"assist": 0, "bias_extra": 0, "assist_moves": 0, "hint_idle_ms": 1 << 30}
	for s in range(0, 40):
		var p := AssistPolicy.plan(lv, s, true, m.rules)
		assert_gte(int(p["assist"]), int(prev["assist"]), "assist level at streak %d" % s)
		assert_gte(int(p["bias_extra"]), int(prev["bias_extra"]))
		assert_gte(int(p["assist_moves"]), int(prev["assist_moves"]))
		assert_lte(int(p["hint_idle_ms"]), int(prev["hint_idle_ms"]))
		assert_lte(int(p["moves"]), lv.moves + m.rules.assist_extra_moves_cap)
		prev = p
	var base := m.plan_attempt(lv)
	_lose_round(m, 0)
	_lose_round(m, 0)
	var streak_plan := m.plan_attempt(_lv[0])
	_ads.outcome = AdsService.REWARDED
	m.request_rewarded(AdsService.KIND_FREE_LIFE)
	assert_eq(m.plan_attempt(_lv[0]), streak_plan, "a free-life ad never changes the plan (R-327)")
	_start(m, 0)
	m.record_command(_swap())
	m.level_lost()
	m.request_rewarded(AdsService.KIND_EXTRA_MOVES)
	assert_eq(m.attempts.current["assist"], streak_plan["assist"], "extra-moves ad does not touch the assist")
	assert_eq(m.attempts.current["run_seed"], streak_plan["run_seed"])
	m.record_command(_swap())
	m.level_lost()
	m.leave_fail_screen()
	assert_eq(m.progress.fail_streak(_lv[0].id), 3, "ads did not reduce or reset the streak")
	assert_eq(base["assist"], 0)


func test_assist_streak_input_is_the_level_streak_only_not_lives_or_attempt_count() -> void:
	var m := _m()
	var lv := W.with_pool(_lv[0])
	_lose_round(m, 1)   # fails elsewhere
	_lose_round(m, 1)
	_lose_round(m, 1)
	_clock.advance(5000)
	assert_eq(m.plan_attempt(lv)["assist"], 0, "other levels' fails and lives do not feed the assist")
	assert_eq(m.plan_attempt(lv)["run_seed"], lv.seed)


func test_assist_switch_persists_and_is_frozen_inside_a_running_attempt() -> void:
	var m := _m()
	var lv := W.with_pool(_lv[0])
	for _i in 5:
		m.progress.record_fail(lv.id)
	var on := m.plan_attempt(lv)
	assert_eq(on["assist"], 3, "streak 5 = top level")
	assert_ne(on["run_seed"], lv.seed, "retry seed from the pool")
	assert_eq(on["moves"], lv.moves + on["assist_moves"])
	_start(m, 0)   # uses the real level object, no pool: just to open the attempt
	m.attempts.current["assist"] = on["assist"]
	m.record_command(_swap())
	m.set_setting("assist_enabled", false)
	assert_false(m.plan_attempt(lv)["assist"] > 0, "off: A0")
	assert_eq(m.plan_attempt(lv)["run_seed"], lv.seed, "off: file seed")
	var m2 := _m()
	assert_false(m2.settings.assist_enabled, "the switch persisted")
	assert_eq(m2.resume_attempt()["assist"], on["assist"], "a running attempt keeps its frozen plan")
	m2.set_setting("assist_enabled", true)
	assert_eq(m2.plan_attempt(lv)["assist"], 3, "switching back on picks the streak up again (never reset by the switch)")


func test_tutorial_level_ignores_the_assist_even_with_a_big_streak() -> void:
	var m := _m()
	var lv := DataLoader.load_level("res://data/levels/kakheti/sagarejo/round_01.json", W.rules())
	assert_true(lv.is_tutorial())
	for _i in 9:
		m.progress.record_fail(lv.id)
	var p := AssistPolicy.plan(lv, 9, true, m.rules)
	assert_eq(p["assist"], 0)
	assert_eq(p["run_seed"], lv.seed)
	assert_eq(p["moves"], lv.moves)


# ============================================================ settings

func test_settings_roundtrip_every_key_and_reject_garbage() -> void:
	var m := _m()
	m.set_setting("sound", false)
	m.set_setting("music", false)
	m.set_setting("haptics", false)
	m.set_setting("reduce_motion", true)
	m.set_setting("assist_enabled", false)
	m.set_setting("text_size", "xlarge")
	var r := _m()
	assert_eq(r.settings.to_dict(), {"sound": false, "music": false, "haptics": false,
			"reduce_motion": true, "assist_enabled": false, "text_size": "xlarge"})
	r.set_setting("text_size", "gigantic")
	assert_eq(r.settings.text_size, "normal", "unknown size falls back to normal")
	r.set_setting("sound", "yes")
	assert_false(r.settings.sound, "a mistyped value keeps the previous one")
	r.set_setting("no_such_key", 5)
	assert_false(r.settings.to_dict().has("no_such_key"))


# ======================================================================= save

func _corrupt_main_with(text: String) -> void:
	W.write_text(PATH, text)


func test_E03_truncated_empty_garbage_main_falls_back_without_crashing() -> void:
	for variant in ["truncated", "empty", "garbage", "array", "binary", "wrong_type_blocks"]:
		W.wipe(PATH)
		var m := _m()
		_lose_round(m)           # save #1 (main)
		m.set_setting("sound", false)   # save #2: .bak = after the fail, main = + setting
		var main := W.read_bytes(PATH)
		match variant:
			"truncated":
				W.write_bytes(PATH, main.slice(0, main.size() / 2))
			"empty":
				W.write_bytes(PATH, PackedByteArray())
			"garbage":
				_corrupt_main_with("<<<not json at all>>>")
			"array":
				_corrupt_main_with("[1,2,3]")
			"binary":
				W.write_bytes(PATH, PackedByteArray([0, 255, 1, 254, 0, 0, 7]))
			"wrong_type_blocks":
				_corrupt_main_with('{"save_version":1,"lives":5,"progress":[],"settings":"x","boosters":null}')
		var r := _m()
		assert_eq(r.load_status, SaveService.STATUS_FROM_BACKUP, variant)
		assert_eq(r.lives_now(), 2, "%s: the .bak holds the fail" % variant)
		assert_true(r.settings.sound, "%s: at most one save lost (the setting)" % variant)
		r.set_setting("music", false)   # and the game can save again
		assert_eq(_m().load_status, SaveService.STATUS_OK, variant)


func test_E03b_corrupt_main_and_corrupt_backup_start_fresh_with_a_message_status() -> void:
	var m := _m()
	_lose_round(m)
	m.set_setting("sound", false)
	W.write_text(PATH, "{")
	W.write_text(PATH + ".bak", "}")
	var r := _m()
	assert_eq(r.load_status, SaveService.STATUS_FRESH_CORRUPT)
	assert_eq(r.lives_now(), 3, "a fresh save starts at max (and lost all progress: no exploit)")
	assert_eq(r.progress.pointer_id(), "a.x.01")
	assert_true(r.save(), "can write again")
	assert_eq(_m().load_status, SaveService.STATUS_OK)


func test_E02_crash_at_every_save_stage_gives_old_or_new_never_neither() -> void:
	for stage in ["after_tmp", "after_bak"]:
		W.wipe(PATH)
		var m := _m()
		m.set_setting("sound", false)          # a valid save on disk
		var old := W.norm(_m())
		m.save_service.crash_at = stage
		m.set_setting("music", false)
		var new_mem := W.norm(m)
		var r := _m()
		var got := W.norm(r)
		if stage == "after_tmp":
			assert_eq(got, old, "stage %s: old state" % stage)
			assert_eq(r.load_status, SaveService.STATUS_OK)
		else:
			assert_eq(got, new_mem, "stage %s: the new state, recovered from the temp file" % stage)
			assert_eq(r.load_status, SaveService.STATUS_RECOVERED_TMP)
		assert_true(r.save(), "%s: the next save works" % stage)
		assert_eq(W.norm(_m()), got)


func test_E02b_the_command_and_its_booster_spend_land_in_the_same_save() -> void:
	for stage in ["after_tmp", "after_bak"]:
		W.wipe(PATH)
		var m := _m()
		m.boosters.counts["whip"] = 3
		_start(m)
		m.record_command(_swap())
		var cmds_before: int = m.attempts.current["commands"].size()
		m.save_service.crash_at = stage
		m.record_command({"cmd": "whip", "cell": [2, 2]})
		var r := _m()
		var cmds: int = r.resume_attempt()["commands"].size()
		var whips := r.boosters.count("whip")
		if stage == "after_tmp":
			assert_eq([cmds, whips], [cmds_before, 3], "old: neither the command nor the spend")
		else:
			assert_eq([cmds, whips], [cmds_before + 1, 2], "new: both")


func test_E01_stale_and_stray_temp_files_do_not_win_over_a_valid_main() -> void:
	var m := _m()
	m.set_setting("sound", false)
	_lose_round(m)
	var good := W.norm(_m())
	W.write_text(PATH + ".tmp", FileAccess.get_file_as_string(PATH + ".bak"))   # older valid doc
	assert_eq(W.norm(_m()), good, "valid but older temp ignored while main is valid")
	W.write_text(PATH + ".tmp", "garbage")
	assert_eq(W.norm(_m()), good)
	DirAccess.remove_absolute(W.abs_path(PATH))
	var r := _m()
	assert_eq(r.load_status, SaveService.STATUS_FROM_BACKUP, "main missing, tmp garbage: .bak")
	assert_gte(r.lives_now(), 2, "bak is at most one save older")


func test_E08_newer_save_is_never_overwritten_and_play_continues_in_memory() -> void:
	var m := _m()
	_lose_round(m)
	m.set_setting("sound", false)
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	doc["save_version"] = 99
	doc["future_field"] = {"x": 1}
	W.write_text(PATH, JSON.stringify(doc))
	var bytes := W.read_bytes(PATH)
	var bak_bytes := W.read_bytes(PATH + ".bak")
	var r := _m()
	assert_eq(r.load_status, SaveService.STATUS_NEWER_VERSION)
	assert_true(r.save_service.read_only)
	var failed: Array[String] = []
	r.save_failed.connect(func(reason: String) -> void: failed.append(reason))
	r.set_setting("music", false)
	_fail_on(r)
	assert_gte(failed.size(), 2, "every save reports save_failed")
	assert_eq(W.read_bytes(PATH), bytes, "the newer file is byte-identical")
	assert_eq(W.read_bytes(PATH + ".bak"), bak_bytes, ".bak untouched too")
	assert_false(r.last_save_ok)
	assert_false(FileAccess.file_exists(PATH + ".tmp"), "no temp file left")
	# downgrade then upgrade back: the newer data is still there
	var again := _m()
	assert_eq(again.load_status, SaveService.STATUS_NEWER_VERSION)


func _fail_on(m: Meta) -> void:
	_lose_round(m)


func test_E08b_newer_save_without_backup_plays_fresh_and_still_keeps_the_file() -> void:
	W.write_text(PATH, '{"save_version": 7, "whatever": true}')
	var r := _m()
	assert_eq(r.load_status, SaveService.STATUS_NEWER_VERSION)
	assert_eq(r.lives_now(), 3)
	assert_false(r.save())
	assert_eq(FileAccess.get_file_as_string(PATH), '{"save_version": 7, "whatever": true}')


func test_E07_unwritable_directory_never_crashes_and_reports() -> void:
	DirAccess.make_dir_recursive_absolute(W.abs_path(DIR))
	var ro := W.abs_path(DIR + "/ro")
	DirAccess.make_dir_recursive_absolute(ro)
	OS.execute("chmod", ["555", ro])
	var bad := ro + "/save.json"
	var m := W.make_meta(bad, _clock, _ads)
	var failed: Array[String] = []
	m.save_failed.connect(func(reason: String) -> void: failed.append(reason))
	_lose_round(m)
	var wrote := FileAccess.file_exists(bad)
	OS.execute("chmod", ["755", ro])
	DirAccess.remove_absolute(ro)
	if wrote:
		pending("directory still writable (running as root?)")
		return
	assert_gte(failed.size(), 1)
	assert_false(m.last_save_ok)
	assert_eq(m.lives_now(), 2, "play continues in memory (design note E3: a failed save is a dodgeable charge)")


func test_E_hostile_but_parseable_values_are_clamped() -> void:
	var doc := {"save_version": 1, "saved_at": 1,
			"lives": {"lives": 99, "regen_anchor_ts": -50, "ad_day": 5, "ad_count": -3},
			"progress": {"pointer": {"region": "a", "city": "x", "round": 99}, "journey_complete": "yes",
					"levels": {"a.x.01": {"stars": -4, "best_score": -1, "wins": "x", "attempts": 2.7, "fail_streak": -9},
							"junk": 5},
					"cities_done": "oops", "regions_done": [1, 2]},
			"settings": {"text_size": "huge", "sound": 1, "assist_enabled": "no"},
			"boosters": {"counts": {"whip": 1000, "wind": -5}, "claimed": [1]},
			"attempt": {"level_id": "a.x.01", "state": "weird", "commands": [{"cmd": "nope"}, 5,
					{"cmd": "swap", "from": [0, 0], "to": [1, 0]}]},
			"attempt_log": [1, "x", {"result": "lost"}]}
	W.write_text(PATH, JSON.stringify(doc))
	var m := _m()
	assert_eq(m.load_status, SaveService.STATUS_OK)
	assert_eq(m.lives_now(), 3, "99 clamps to max")
	assert_eq(m.progress.pointer_id(), "a.x.01", "a pointer outside the journey is ignored")
	assert_eq(m.progress.stars("a.x.01"), 0)
	assert_eq(m.progress.fail_streak("a.x.01"), 0)
	assert_false(m.progress.journey_complete)
	assert_eq(m.boosters.count("whip"), 5)
	assert_eq(m.boosters.count("wind"), 0)
	assert_eq(m.settings.text_size, "normal")
	assert_eq(m.attempts.current["state"], "playing")
	assert_eq(m.attempts.current["commands"].size(), 1, "forged commands dropped")
	assert_eq(m.attempts.attempt_log.size(), 1, "only dictionary log entries kept")
	assert_true(m.save())


func test_E_hostile_null_leaf_values_in_valid_json() -> void:
	# Bug 012 (fixed): valid JSON with a null (or array) leaf must not raise script errors.
	var doc := {"save_version": 1, "saved_at": 1,
			"lives": {"lives": null, "regen_anchor_ts": [1], "ad_day": null, "ad_count": null},
			"progress": {"pointer": null, "levels": {"a.x.01": {}}, "cities_done": null},
			"settings": {}, "boosters": {"counts": null, "claimed": null}}
	W.write_text(PATH, JSON.stringify(doc))
	var m := _m()
	assert_gte(m.lives_now(), 0)


func test_E_hostile_wrong_typed_leaf_values_do_not_crash() -> void:
	# lives.lives = "2" (string), progress levels with null fields
	var doc := {"save_version": 1, "saved_at": 1,
			"lives": {"lives": "2", "regen_anchor_ts": "7", "ad_day": "x", "ad_count": 1.5},
			"progress": {"pointer": "oops", "levels": {"a.x.01": {}}, "cities_done": "no"},
			"settings": {}, "boosters": {"counts": "no", "claimed": "no"}}
	W.write_text(PATH, JSON.stringify(doc))
	var m := _m()
	assert_eq(m.load_status, SaveService.STATUS_OK)
	assert_gte(m.lives_now(), 0)
	assert_lte(m.lives_now(), 3)


func null_dict() -> Dictionary:
	return {}


func test_two_rapid_saves_leave_backup_equal_to_the_previous_state() -> void:
	var m := _m()
	m.set_setting("sound", false)
	m.set_setting("music", false)
	m.set_setting("haptics", false)
	var main_state := W.norm(_m())
	W.write_text(PATH, "{")
	var r := _m()
	assert_eq(r.load_status, SaveService.STATUS_FROM_BACKUP)
	assert_true(r.settings.haptics, "main had haptics off, .bak (one save earlier) did not")
	assert_false(r.settings.music)
	assert_ne(W.norm(r), main_state)


func test_J05_hundred_cold_starts_keep_the_save_identical_and_small() -> void:
	var m := _m()
	m.boosters.counts["whip"] = 1
	_start(m)
	m.record_command(_swap())
	m.save()
	var size0 := W.read_bytes(PATH).size()
	var ref := W.norm(m)
	for i in 100:
		m = _m()
		assert_eq(W.norm(m), ref, "cold start %d" % i)
		m.save()
	assert_eq(W.read_bytes(PATH).size(), size0, "size does not drift")
	assert_false(FileAccess.file_exists(PATH + ".tmp"))


func test_J05b_the_save_stays_small_after_hundreds_of_attempts() -> void:
	var m := _m()
	for i in 700:
		_clock.advance(1300 * 3)   # lives always regenerate: this is about size, not lives
		m.lives.lives = 3
		var lv := _lv[i % 3]
		_start(m, i % 3)
		m.record_command(_swap())
		if i % 4 == 0 and m.progress.is_unlocked(lv.id):
			m.win_attempt(100 * i, 1 + i % 3)
		else:
			m.quit_attempt()
	assert_eq(m.attempts.attempt_log.size(), AttemptService.LOG_MAX)
	var size := W.read_bytes(PATH).size()
	assert_lt(size, 150 * 1024, "save size after 700 attempts: %d bytes" % size)
	gut.p("save size after 700 attempts: %d bytes" % size)


func test_attempt_command_list_has_no_bound_but_is_bounded_by_play() -> void:
	# What a long, boosters-heavy attempt costs on disk (design note: commands[] is not capped).
	var m := _m()
	_start(m)
	for _i in 300:
		m.record_command(_swap())
	m.save()
	var size := W.read_bytes(PATH).size()
	assert_lt(size, 40 * 1024, "300 commands = %d bytes" % size)


# ======================================================================= boosters

func test_boosters_one_time_grants_cap_and_persistence() -> void:
	var m := _m()
	var g1 := m.grant_tutorial_booster("whip")
	assert_eq(g1["added"]["whip"], 1)
	assert_true(m.grant_tutorial_booster("whip").is_empty(), "once")
	assert_true(_m().grant_tutorial_booster("whip").is_empty(), "once across a restart")
	assert_true(m.grant_tutorial_booster("nonsense").is_empty())
	# fill to the cap through the booster API and check that excess is reported lost
	m.boosters.counts["wind"] = 5
	var g := m.boosters.grant("city_first_complete", "a.x")
	assert_eq(g["added"]["wind"], 0)
	assert_eq(g["lost"]["wind"], 1)
	assert_eq(m.boosters.count("wind"), 5)
	assert_true(m.boosters.grant("city_first_complete", "a.x").is_empty(), "same city once")
	assert_false(m.boosters.grant("city_first_complete", "a.y").is_empty(), "another city")


func test_boss_win_grants_once_even_when_the_boss_is_replayed_and_after_reload() -> void:
	var m := _m()
	for i in 3:
		_start(m, i)
		m.record_command(_swap())
		m.win_attempt(1000, 3)
	_start(m, 3)   # a.x.04 = boss of city x
	m.record_command(_swap())
	var r := m.win_attempt(1000, 3)
	assert_eq(r["grants"].size(), 1)
	var whip := m.boosters.count("whip")
	for _i in 3:
		m = _m()
		_start(m, 3)
		m.record_command(_swap())
		assert_eq(m.win_attempt(2000, 3)["grants"].size(), 0, "replayed boss: no second grant")
	assert_eq(m.boosters.count("whip"), whip)


func test_booster_spend_with_an_empty_inventory_never_goes_negative() -> void:
	var m := _m()
	_start(m)
	m.record_command({"cmd": "whip", "cell": [1, 1]})
	assert_eq(m.boosters.count("whip"), 0)
	m.record_command({"cmd": "wind"})
	assert_eq(m.boosters.count("wind"), 0)


# ================================================================ resume + core

func _play_n(m: Meta, g: Match3Game, salt: int, n: int) -> void:
	for _i in n:
		if not g.is_playing():
			return
		var cmd := W.pick(g, salt, m.boosters.count("whip"), m.boosters.count("wind"))
		if cmd.is_empty():
			return
		var ev := W.apply(g, cmd)
		if not W.rejected(ev):
			m.record_command(cmd)


func test_resume_replay_equals_uninterrupted_play_for_every_level_file() -> void:
	var bad: Array[String] = []
	for i in 6:
		W.wipe(PATH)
		var m := _m()
		m.boosters.counts["whip"] = 5
		m.boosters.counts["wind"] = 5
		var lv := _lv[i]
		if i % 2 == 0:
			W.with_pool(lv, 9100 + i)
			m.progress.record_fail(lv.id)
			m.progress.record_fail(lv.id)   # streak 2 = A1 with a retry seed
		m.progress.journey_complete = true   # unlock everything
		var att := m.start_attempt(lv)
		var g := W.new_game(lv, att)
		var shadow := W.new_game(lv, att)
		_play_n(m, g, 100 + i, 6)
		# the shadow is the uninterrupted game: replay the recorded commands onto it
		for c in m.attempts.current["commands"]:
			W.apply(shadow, c)
		var r := _m()
		var stored := r.resume_attempt()
		if stored.is_empty():
			bad.append("%s: no stored attempt after 6 turns" % lv.id)
			continue
		var back := W.replay(lv, stored)
		if W.sig(back) != W.sig(g):
			bad.append("%s: replay != live (%s vs %s)" % [lv.id, W.sig(back).left(60), W.sig(g).left(60)])
		if r.boosters.count("whip") != m.boosters.count("whip") or r.boosters.count("wind") != m.boosters.count("wind"):
			bad.append("%s: booster counts differ after resume" % lv.id)
		# both continue with the same policy and must stay identical
		for _k in 8:
			if not g.is_playing():
				break
			var cmd := W.pick(g, 55 + i, 5, 5)
			if cmd.is_empty():
				break
			var e1 := W.apply(g, cmd)
			var e2 := W.apply(back, cmd)
			if W.rejected(e1) != W.rejected(e2) or W.sig(g) != W.sig(back):
				bad.append("%s: diverged after resume" % lv.id)
				break
	assert_eq(bad.size(), 0, "\n".join(bad))


func test_kill_on_the_fail_screen_then_extra_moves_ad_continues_identically() -> void:
	var lv := W.short_level(1, 3, _lv[1].id)   # 3 moves: lose quickly
	var m := _m()
	m.progress.journey_complete = true
	var att := m.start_attempt(lv)
	var g := W.new_game(lv, att)
	_play_n(m, g, 7, 10)
	assert_true(g.status == "lost" or g.status == "won", "3 moves end the level (%s)" % g.status)
	if g.status != "lost":
		pending("policy won a 3-move level; nothing to test")
		return
	m.level_lost()
	var m2 := _m()
	var stored := m2.resume_attempt()
	assert_eq(stored["state"], "lost_pending")
	var back := W.replay(lv, stored)
	assert_eq(W.sig(back), W.sig(g))
	assert_eq(back.status, "lost")
	assert_true(m2.request_rewarded(AdsService.KIND_EXTRA_MOVES))
	W.apply(back, {"cmd": "continue"})
	W.apply(g, {"cmd": "continue"})
	assert_eq(W.sig(back), W.sig(g))
	assert_eq(back.status, "playing")
	# the continue is part of the stored list and replays as well
	var m3 := _m()
	var again := W.replay(lv, m3.resume_attempt())
	assert_eq(W.sig(again), W.sig(g))
	assert_eq(m3.resume_attempt()["commands"].back()["cmd"], "continue")


func test_E_kill_after_the_last_move_before_level_lost_cannot_dodge_the_fail() -> void:
	var lv := W.short_level(1, 2, _lv[1].id)
	var m := _m()
	m.progress.journey_complete = true
	var att := m.start_attempt(lv)
	var g := W.new_game(lv, att)
	_play_n(m, g, 3, 5)
	if g.status != "lost":
		pending("2-move level was won/not lost by the policy")
		return
	var r := _m()   # killed after the last command, before level_lost()
	var back := W.replay(lv, r.resume_attempt())
	assert_eq(back.status, "lost", "the replay reaches the loss itself")
	assert_eq(r.resume_attempt()["state"], "playing", "meta still says playing: the UI must call level_lost()")
	r.level_lost()
	r.leave_fail_screen()
	assert_eq(r.lives_now(), 2, "charged exactly once")
	assert_eq(_m().lives_now(), 2)


func test_E_kill_after_the_winning_move_before_win_attempt_replays_to_won() -> void:
	# Find a level + policy that wins quickly: relax the goal via a copy of a real level.
	var d: Dictionary = DataLoader.read_json(W.LEVEL_PATHS[1])
	d["goals"] = [{"type": "score", "target": 60}]
	var lv := LevelData.from_dict(d, W.rules())
	lv.id = "a.x.01"
	var m := _m()
	var att := m.start_attempt(lv)
	var g := W.new_game(lv, att)
	_play_n(m, g, 4, 10)
	assert_eq(g.status, "won", "the 60-point goal is reached")
	var r := _m()   # killed before win_attempt()
	assert_true(r.attempts.has_attempt())
	var back := W.replay(lv, r.resume_attempt())
	assert_eq(back.status, "won")
	assert_eq(W.sig(back), W.sig(g))
	assert_false(r.win_attempt(back.score, back.stars).is_empty())
	assert_eq(r.progress.pointer_id(), "a.x.02")
	assert_eq(_m().progress.pointer_id(), "a.x.02")


func test_DESIGN_the_stored_attempt_has_no_fingerprint_of_the_level_data() -> void:
	# An app update that changes a level (moves / grid / seed) makes the stored command list replay
	# onto a different game. Detecting it needs a content fingerprint in the stored attempt.
	var lv := _lv[1]
	var m := _m()
	m.progress.journey_complete = true
	var att := m.start_attempt(lv)
	var g := W.new_game(lv, att)
	_play_n(m, g, 9, 4)
	var stored := _m().resume_attempt()
	var changed := DataLoader.load_level(W.LEVEL_PATHS[2], W.rules())   # an app update swapped the board
	changed.id = lv.id
	var other := W.replay(changed, stored)
	var diverged := W.sig(other) != W.sig(g)
	var has_fp := stored.has("data_hash") or stored.has("content_version") or stored.has("level_hash")
	assert_true(diverged, "(setup) a changed level really replays differently")
	assert_true(has_fp, "bug 011 fixed: stored attempt fields: %s" % str(stored.keys()))
	var r := _m().resume_attempt(changed)
	assert_eq(r.get("status"), Meta.STATUS_DROPPED_UPDATED, "the changed level drops the attempt")


func test_drop_unreplayable_is_a_free_pass_by_design_and_never_a_player_action() -> void:
	var m := _m()
	_start(m)
	m.record_command(_swap())
	m.attempts.drop_unreplayable()
	m.save()
	assert_eq(m.lives_now(), 3)
	assert_eq(m.progress.fail_streak(_lv[0].id), 0)
	assert_false(_m().attempts.has_attempt())
