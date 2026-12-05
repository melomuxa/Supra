extends GutTest
## QA M3 re-test of the fixed bugs 008-012 (docs/qa/bugs/): adversarial cases that try to break
## the developer's fixes. Complements test_qa_m3_meta.gd (which holds the original reproductions).
## covers: bug 008 009 010 011 012, INT-F02 F03 INT-E03 INT-J02 X3 X5 X6

const W := preload("res://tests/qa/m3_qa_world.gd")
const DIR := "user://qa_m3_retest"
const PATH := DIR + "/save.json"
const T0 := W.T0
const DAY := W.DAY

var _clock: FakeClock
var _lv: Array[LevelData] = []


func before_all() -> void:
	_lv = W.levels()


func before_each() -> void:
	_clock = FakeClock.new(T0)
	W.wipe(PATH)


func after_all() -> void:
	W.wipe(PATH)
	DirAccess.remove_absolute(W.abs_path(DIR))


func _m(ads: AdsService = null) -> Meta:
	return W.make_meta(PATH, _clock, ads)


## A private RulesConfig: W.rules() is a cached object shared by every test script, never mutate it.
func _fresh_rules() -> RulesConfig:
	return DataLoader.load_rules().with_features(true, true, true)


func _lose(m: Meta, i: int = 0) -> void:
	W.fail_round(m, _lv[i])


# ======================================================================= bug 009

func test_009_back_one_day_then_forward_never_grants_and_waits_at_most_one_interval() -> void:
	var m := _m()
	_clock.set_time(T0 + DAY)
	_lose(m)
	assert_eq(m.lives_now(), 2)
	_clock.set_time(T0)
	assert_eq(m.lives_now(), 2, "back: nothing granted")
	assert_lte(m.seconds_to_next_life(), 1200)
	assert_gt(m.seconds_to_next_life(), 0)
	_clock.set_time(T0 + 1199)
	assert_eq(m.lives_now(), 2, "one second short")
	_clock.set_time(T0 + 1200)
	assert_eq(m.lives_now(), 3, "exactly one interval after the re-anchor")
	assert_eq(m.seconds_to_next_life(), 0)


func test_009_correction_while_at_zero_lives_and_after_reload() -> void:
	var m := _m()
	_clock.set_time(T0 + 365 * DAY)
	for _i in 3:
		_lose(m)
	assert_eq(m.lives_now(), 0)
	_clock.set_time(T0)            # the player fixes a one-year error
	var r := _m()                  # killed and relaunched with the corrected clock, no read before
	assert_eq(r.lives_now(), 0, "reload after a back-step grants nothing")
	assert_lte(r.seconds_to_next_life(), 1200)
	_clock.set_time(T0 + 1200)
	assert_eq(r.lives_now(), 1)
	_clock.set_time(T0 + 3600)
	assert_eq(r.lives_now(), 3)


func test_009_no_back_step_of_any_size_ever_raises_the_count() -> void:
	for back in [1, 59, 600, 1199, 1200, 3600, DAY, 400 * DAY]:
		for lost in [1, 2, 3]:
			for elapsed in [0, 700, 1199, 1250, 2500]:
				_clock.set_time(T0)
				W.wipe(PATH)
				var m := _m()
				for _i in lost:
					_lose(m)
				_clock.set_time(T0 + int(elapsed))
				var before := m.lives_now()
				_clock.set_time(T0 + int(elapsed) - int(back))
				var after := m.lives_now()
				assert_lte(after, before, "back %d s after %d s with %d lost" % [back, elapsed, lost])
				# and the wait is never longer than one interval
				assert_lte(m.seconds_to_next_life(), 1200)


func test_009_only_the_partial_interval_is_lost_not_whole_lives() -> void:
	# Real elapsed time already earned one life; a later small back-step must not take it away.
	var m := _m()
	_lose(m); _lose(m)             # 1 life, anchor T0
	_clock.set_time(T0 + 1300)
	assert_eq(m.lives_now(), 2, "one life regenerated")
	_clock.set_time(T0 + 1300 - 5)   # tiny correction
	assert_eq(m.lives_now(), 2, "earned life kept")


func test_009_oscillation_exploit_is_bounded_by_the_forward_accepted_limitation() -> void:
	# Back then forward 20 min per cycle gives a life per cycle: same exposure as a plain forward jump (X1).
	var m := _m()
	_lose(m); _lose(m); _lose(m)
	var t := T0
	var gained := 0
	for _c in 3:
		_clock.set_time(t - DAY)
		var a := m.lives_now()
		_clock.set_time(t - DAY + 1200)
		gained += m.lives_now() - a
		t += 5   # "real" time hardly moves
	assert_lte(gained, 3, "never above max; only a clock moved forward can pay out")


# ======================================================================= bug 008 (accepted)

func _ad(ls: LivesService, now: int) -> bool:
	ls.lives = 0
	ls.regen_anchor_ts = now
	return ls.add_life_from_ad(now)


func test_008_accepted_exposure_per_round_trip_and_normal_cap_without_a_trip() -> void:
	var ls := LivesService.new(EconomyConfig.load_default())
	var d := 20000 * DAY
	var ok := 0
	for i in 8:
		if _ad(ls, d + 100 + i):
			ok += 1
	assert_eq(ok, 5, "no clock trip: the cap of 5 holds")
	# Each clock round trip (next day, then back) gives the older day one more partial cap.
	var extra := 0
	for trip in 3:
		assert_true(_ad(ls, d + (trip + 1) * DAY + 10), "first ad of a later day")
		for i in 8:
			if _ad(ls, d + 200 + i):
				extra += 1
	assert_gt(extra, 0, "accepted: reachable with a clock round trip")
	assert_eq(extra, 3 * 4, "4 more per trip (the counter of the later day is 1): documented, accepted")


# ======================================================================= bug 010

func test_010_cancel_then_late_callback_is_ignored_and_a_new_ad_works() -> void:
	var net := W.DeferredAds.new()
	var m := _m(net)
	_lose(m)
	assert_true(m.request_rewarded(AdsService.KIND_FREE_LIFE))
	assert_true(m.ad_in_flight())
	assert_false(m.can_offer_ad(AdsService.KIND_FREE_LIFE), "in flight: not offered again")
	m.cancel_pending_ad()
	assert_false(m.ad_in_flight())
	var seen: Array[String] = []
	assert_true(m.request_rewarded(AdsService.KIND_FREE_LIFE, func(_k: String, o: String) -> void: seen.append(o)))
	net.fire(AdsService.REWARDED, 0)   # the cancelled (stale) ad answers first
	assert_eq(m.lives_now(), 2, "stale callback applies nothing")
	assert_eq(seen.size(), 0, "stale callback reports nothing")
	assert_true(m.ad_in_flight(), "the live ad is still pending")
	net.fire(AdsService.REWARDED, 0)
	assert_eq(m.lives_now(), 3)
	assert_eq(seen, [AdsService.REWARDED] as Array[String])


func test_010_duplicate_callback_reports_once() -> void:
	var net := W.DeferredAds.new()
	var m := _m(net)
	_lose(m); _lose(m)
	var seen: Array[String] = []
	m.request_rewarded(AdsService.KIND_FREE_LIFE, func(_k: String, o: String) -> void: seen.append(o))
	var cb: Callable = net.pending[0]["cb"]
	net.fire(AdsService.REWARDED, 0)
	cb.call(AdsService.KIND_FREE_LIFE, AdsService.REWARDED)   # an adapter that answers twice
	assert_eq(seen.size(), 1)
	assert_eq(m.lives_now(), 2, "one life from one ad (2 lost -> 1 +1)")
	assert_false(m.ad_in_flight())


func test_010_reward_that_became_impossible_is_reported_failed() -> void:
	# The clock jumps forward during the ad: Khinkali are full when the reward arrives.
	var net := W.DeferredAds.new()
	var m := _m(net)
	_lose(m)
	var seen: Array[String] = []
	m.request_rewarded(AdsService.KIND_FREE_LIFE, func(_k: String, o: String) -> void: seen.append(o))
	_clock.set_time(T0 + 3 * 1200)
	net.fire(AdsService.REWARDED, 0)
	assert_eq(seen, [AdsService.FAILED] as Array[String])
	assert_eq(m.lives.ads_used_today(m.now()), 0, "no cap used for a reward that was not applied")


func test_010_declined_failed_offline_leave_the_state_untouched_and_free_the_flight_flag() -> void:
	for outcome in [AdsService.DECLINED, AdsService.FAILED, AdsService.OFFLINE]:
		W.wipe(PATH)
		var net := W.DeferredAds.new()
		var m := _m(net)
		_lose(m)
		var before := W.norm(m)
		var seen: Array[String] = []
		m.request_rewarded(AdsService.KIND_FREE_LIFE, func(_k: String, o: String) -> void: seen.append(o))
		net.fire(outcome, 0)
		assert_eq(seen, [outcome] as Array[String])
		assert_false(m.ad_in_flight(), outcome)
		assert_eq(W.norm(m), before, outcome)


func test_010_kill_during_an_ad_leaves_no_flight_flag_and_no_reward() -> void:
	var net := W.DeferredAds.new()
	var m := _m(net)
	_lose(m)
	m.request_rewarded(AdsService.KIND_FREE_LIFE)
	var r := _m(W.DeferredAds.new())
	assert_false(r.ad_in_flight())
	assert_eq(r.lives_now(), 2)


# ======================================================================= bug 011

func _start_and_play(m: Meta, lv: LevelData, n: int) -> Match3Game:
	m.progress.journey_complete = true
	var att := m.start_attempt(lv)
	var g := W.new_game(lv, att)
	for i in n:
		if not g.is_playing():
			break
		var cmd := W.pick(g, 3, 0, 0)
		if cmd.is_empty():
			break
		if not W.rejected(W.apply(g, cmd)):
			m.record_command(cmd)
	return g


func _reload_lv(i: int) -> LevelData:
	var lv := DataLoader.load_level(W.LEVEL_PATHS[i], W.rules())
	lv.id = _lv[i].id
	return lv


func test_011_changed_move_count_between_kill_and_resume_is_a_free_drop() -> void:
	var lv := _lv[1]
	var m := _m()
	_start_and_play(m, lv, 4)
	var streak := m.progress.fail_streak(lv.id)
	var changed := _reload_lv(1)
	changed.moves = lv.moves + 3
	var r := _m()
	var res := r.resume_attempt(changed)
	assert_eq(res.get("status"), Meta.STATUS_DROPPED_UPDATED)
	assert_eq(r.lives_now(), 3, "no Khinkali lost")
	assert_eq(r.progress.fail_streak(lv.id), streak, "streak unchanged (free quit)")
	assert_false(_m().attempts.has_attempt(), "the drop is persisted")
	assert_true(_m().resume_attempt(changed).is_empty(), "reported once")
	assert_false(r.start_attempt(changed).is_empty(), "the player can start the level again")


func test_011_changed_goal_grid_and_pool_each_drop() -> void:
	var lv := _lv[1]
	var m := _m()
	_start_and_play(m, lv, 4)
	var variants: Array[LevelData] = []
	var a := _reload_lv(1)
	a.tile_pool = a.tile_pool.duplicate()
	a.tile_pool[0] = (a.tile_pool[0] + 1) % 6
	variants.append(a)
	var b := _reload_lv(1); b.goals = b.goals.duplicate(true); b.goals[0]["target"] = int(b.goals[0].get("target", 1)) + 1 if b.goals[0].has("target") else 1
	variants.append(b)
	var c := _reload_lv(1); c.grid = c.grid.duplicate(); c.grid[0] = c.grid[0].reverse()
	variants.append(c)
	var d := _reload_lv(1); d.seed += 1
	variants.append(d)
	for i in variants.size():
		var r := _m()
		var res := r.resume_attempt(variants[i])
		if i == 2 and _reload_lv(1).grid[0] == variants[i].grid[0]:
			continue   # palindromic row: no change made
		assert_eq(res.get("status"), Meta.STATUS_DROPPED_UPDATED, "variant %d" % i)
		# restore the attempt for the next variant
		W.wipe(PATH)
		m = _m()
		_start_and_play(m, lv, 4)


func test_011_seed_pool_only_change_keeps_the_attempt_and_replays_identically() -> void:
	var lv := W.with_pool(_reload_lv(1), 9000)
	var m := _m()
	m.progress.journey_complete = true
	# fail twice so the assist plan picks a retry seed from the pool
	_start_and_play(m, lv, 3)
	m.quit_attempt()
	var att := m.start_attempt(lv)
	var g := W.new_game(lv, att)
	var cmds := 0
	for i in 5:
		var cmd := W.pick(g, 5, 0, 0)
		if cmd.is_empty() or not g.is_playing():
			break
		if not W.rejected(W.apply(g, cmd)):
			m.record_command(cmd)
			cmds += 1
	var repooled := W.with_pool(_reload_lv(1), 70000)   # an update re-measured the pool: other seeds
	var r := _m()
	var stored := r.resume_attempt(repooled)
	assert_false(stored.has("status"), "an assist-pool-only change must not drop open attempts")
	assert_eq(stored["commands"].size(), cmds)
	assert_eq(W.sig(W.replay(repooled, stored)), W.sig(g), "replay with the stored plan equals the live game")


func test_011_a_data_file_the_core_does_not_read_does_not_drop() -> void:
	var lv := _lv[1]
	var m := _m()
	_start_and_play(m, lv, 4)
	# cosmetic / view-only fields of the level and rules that never change a replay
	var cosmetic := _reload_lv(1)
	cosmetic.has_tutorial_hint = true
	cosmetic.tutorial_id = "tut_x"
	cosmetic.assist_enabled = false
	cosmetic.assist_seeds = [{"seed": 1, "rate": 0.5}]
	var rules2 := W.rules()
	var r := _m()
	assert_eq(DataFingerprint.of(cosmetic, rules2), DataFingerprint.of(lv, rules2), "tutorial / assist fields are outside the hash")
	assert_false(r.resume_attempt(cosmetic).has("status"))


func test_011_rules_value_the_core_reads_does_drop_and_view_only_rules_do_not() -> void:
	var lv := _lv[1]
	var base := DataFingerprint.of(lv, _fresh_rules())
	for field in ["spawn_bias_extra_max", "spawn_bias_min_need", "spawn_bias_max_lift_pp", "score_piece",
			"cascade_step_pct", "ad_extra_moves", "whip_crate_damage", "shuffle_max_attempts"]:
		var r := _fresh_rules()
		r.set(field, int(r.get(field)) + 1)
		assert_ne(DataFingerprint.of(lv, r), base, "%s changes the replay: must change the hash" % field)
	for field in ["hint_idle_ms", "assist_extra_moves_pct", "assist_extra_moves_cap", "assist_neutral_band_pts"]:
		var r2 := _fresh_rules()
		r2.set(field, int(r2.get(field)) + 1)
		assert_eq(DataFingerprint.of(lv, r2), base, "%s is view-only / plan-only: must not drop attempts" % field)
	var r3 := _fresh_rules()
	r3.assist_thresholds = [9, 99] as Array[int]
	assert_eq(DataFingerprint.of(lv, r3), base, "assist thresholds do not drop attempts")


func test_011_stored_attempt_without_a_hash_is_not_checked_legacy_save() -> void:
	var lv := _lv[1]
	var m := _m()
	_start_and_play(m, lv, 3)
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	doc["attempt"].erase("data_hash")
	W.write_text(PATH, JSON.stringify(doc))
	var changed := _reload_lv(1)
	changed.moves += 5
	var res := _m().resume_attempt(changed)
	assert_false(res.has("status"), "no hash stored: replay is not blocked (a pre-fix attempt); documented residual")


func test_011_kill_on_the_fail_screen_then_data_change_is_a_free_drop() -> void:
	var lv := W.short_level(1, 2, "a.x.02")
	var m := _m()
	m.progress.journey_complete = true
	var att := m.start_attempt(lv)
	var g := W.new_game(lv, att)
	for i in 6:
		if not g.is_playing():
			break
		var cmd := W.pick(g, 1, 0, 0)
		if cmd.is_empty():
			break
		if not W.rejected(W.apply(g, cmd)):
			m.record_command(cmd)
	if g.status != "lost":
		pending("policy did not lose the 2-move level")
		return
	m.level_lost()
	var changed := W.short_level(1, 3, "a.x.02")
	var r := _m()
	assert_eq(r.resume_attempt(changed).get("status"), Meta.STATUS_DROPPED_UPDATED)
	assert_eq(r.lives_now(), 3, "dropping on the fail screen is free (accepted dodge limited to updates)")


func test_011_too_long_command_list_dropped_once_and_free() -> void:
	var m := _m()
	m.progress.journey_complete = true
	_start_and_play(m, _lv[1], 2)
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	var cmds: Array = []
	for i in 301:
		cmds.append({"cmd": "swap", "from": [0, 0], "to": [1, 0]})
	doc["attempt"]["commands"] = cmds
	W.write_text(PATH, JSON.stringify(doc))
	var r := _m()
	assert_eq(r.resume_attempt(_lv[1]).get("status"), Meta.STATUS_DROPPED_TOO_LONG)
	assert_true(r.resume_attempt(_lv[1]).is_empty(), "reported once")
	assert_eq(r.lives_now(), 3)
	assert_false(_m().attempts.has_attempt(), "persisted")
	# exactly 300 is accepted, the 301st record is refused
	W.wipe(PATH)
	var m2 := _m()
	m2.progress.journey_complete = true
	m2.start_attempt(_lv[1])
	var accepted := 0
	for i in 305:
		if m2.record_command({"cmd": "swap", "from": [0, 0], "to": [1, 0]}):
			accepted += 1
	assert_eq(accepted, 300)
	assert_eq(_m().resume_attempt(_lv[1]).get("status"), null, "300 commands still resume")


# ======================================================================= bug 012 and X3

func _valid_doc(lost_pending: bool) -> Dictionary:
	W.wipe(PATH)
	var m := _m()
	m.progress.journey_complete = true
	m.boosters.counts["whip"] = 2
	m.set_setting("assist_enabled", false)
	var att := m.start_attempt(_lv[1])
	m.record_command({"cmd": "swap", "from": [0, 0], "to": [1, 0]})
	m.record_command({"cmd": "whip", "cell": [2, 2]})
	m.record_command({"cmd": "wind"})
	if lost_pending:
		m.level_lost()
	assert_false(att.is_empty())
	return JSON.parse_string(FileAccess.get_file_as_string(PATH))


func _collect_paths(node: Variant, prefix: Array, out: Array) -> void:
	out.append(prefix.duplicate())
	if typeof(node) == TYPE_DICTIONARY:
		for k in (node as Dictionary).keys():
			_collect_paths(node[k], prefix + [k], out)
	elif typeof(node) == TYPE_ARRAY:
		var n := mini((node as Array).size(), 3)
		for i in n:
			_collect_paths(node[i], prefix + [i], out)


func _with(doc: Dictionary, path: Array, v: Variant) -> Dictionary:
	var d: Dictionary = doc.duplicate(true)
	if path.is_empty():
		return d
	var cur: Variant = d
	for i in path.size() - 1:
		cur = cur[path[i]]
	cur[path[path.size() - 1]] = v
	return d


func test_012_fuzz_every_node_of_a_real_save_with_wrong_typed_values() -> void:
	var mutations: Array = [null, "x", "7", 1.5, -3, 1.0e300, true, [], [1, 2], {}, {"a": null}, [null], -1.0e300]
	var loads := 0
	for lp in [false, true]:
		var doc := _valid_doc(lp)
		var paths: Array = []
		_collect_paths(doc, [], paths)
		for p in paths:
			if (p as Array).is_empty():
				continue
			for mi in mutations.size():
				var bad := _with(doc, p, mutations[mi])
				W.write_text(PATH, JSON.stringify(bad))
				var m := _m()
				loads += 1
				var lv := m.lives_now()
				assert_true(lv >= 0 and lv <= 3, "lives in range for %s <- %s" % [str(p), str(mutations[mi])])
				m.seconds_to_next_life()
				m.can_start_round()
				m.plan_attempt(_lv[1])
				var res := m.resume_attempt(_lv[1])
				if m.attempts.has_attempt():
					m.quit_attempt()
				m.save()
				var again := _m()
				assert_true(again.lives_now() <= 3)
	gut.p("012 fuzz: %d loads of mutated saves, no script error" % loads)
	assert_gt(loads, 500)


func test_012_x3_a_failed_save_refuses_a_new_attempt_and_recovers() -> void:
	var m := _m()
	assert_false(m.start_attempt(_lv[0]).is_empty())
	m.quit_attempt()
	# make the directory unwritable
	var abs := W.abs_path(DIR)
	OS.execute("chmod", ["555", abs])
	m.set_setting("sound", false)
	var refused := m.start_attempt(_lv[0])
	OS.execute("chmod", ["755", abs])
	if m.last_save_ok:
		pending("directory stayed writable (running as root?)")
		return
	assert_eq(refused.get("error"), Meta.ERR_SAVE_FAILED)
	assert_false(m.attempts.has_attempt(), "no attempt was opened")
	assert_false(m.start_attempt(_lv[0]).is_empty(), "once saving works again the round starts")
