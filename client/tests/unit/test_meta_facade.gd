extends GutTest
## M3 group 3: the Meta facade (one atomic save for every change), settings, booster inventory
## and grants, rewarded-ads rules (stub adapter), mid-level resume after a kill.

const DIR := "user://test_meta_facade"
const PATH := DIR + "/save.json"
const T0 := 1800000000

var _clock: FakeClock
var _ads: StubAdsService
var _econ: EconomyConfig
var _rules: RulesConfig


func before_each() -> void:
	_clock = FakeClock.new(T0)
	_ads = StubAdsService.new()
	_econ = EconomyConfig.load_default()
	_rules = DataLoader.load_rules()
	SaveService.new(PATH).delete_all()


func after_each() -> void:
	SaveService.new(PATH).delete_all()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR))


func _journey() -> Array[Dictionary]:
	return [{"region": "a", "city": "x", "rounds": 2}, {"region": "a", "city": "y", "rounds": 1},
			{"region": "b", "city": "z", "rounds": 1}]


## A new process on the same save (what a kill + relaunch looks like).
func _meta() -> Meta:
	return Meta.create(PATH, _clock, _econ, _rules, _journey(), _ads)


func _lv(id: String, moves: int = 20) -> LevelData:
	var lv := LevelData.new()
	lv.id = id
	lv.seed = 42
	lv.moves = moves
	return lv


func _swap() -> Dictionary:
	return {"cmd": "swap", "from": [0, 0], "to": [0, 1]}


func _fail_once(m: Meta, id: String = "a.x.01") -> void:
	m.start_attempt(_lv(id))
	m.record_command(_swap())
	m.level_lost()
	m.leave_fail_screen()


func _win(m: Meta, id: String) -> Dictionary:
	m.start_attempt(_lv(id))
	m.record_command(_swap())
	return m.win_attempt(1000, 2)


# -------------------------------------------------------------- load / save

func test_fresh_start() -> void:
	var m := _meta()
	assert_eq(m.load_status, SaveService.STATUS_FRESH)
	assert_eq(m.lives_now(), _econ.lives_max)
	assert_true(m.settings.assist_enabled, "owner Q41: default on")
	assert_eq(m.boosters.count("whip"), 0)
	assert_eq(m.progress.pointer_id(), "a.x.01")


func test_load_from_uses_the_shipped_data() -> void:
	var m := Meta.load_from(PATH, _clock)
	assert_true(m.economy.is_valid())
	assert_eq(m.progress.pointer_id(), "kakheti.sagarejo.01")
	assert_true(m.ads is StubAdsService)


func test_state_survives_restart() -> void:
	var m := _meta()
	_fail_once(m)
	m.set_setting("music", false)
	var again := _meta()
	assert_eq(again.load_status, SaveService.STATUS_OK)
	assert_eq(again.lives_now(), _econ.lives_max - 1)
	assert_eq(again.progress.fail_streak("a.x.01"), 1)
	assert_false(again.settings.music)
	assert_eq(again.attempts.attempt_log.size(), 1)


func test_corrupt_save_never_refills_lives() -> void:
	var m := _meta()
	_fail_once(m)
	_fail_once(m)
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("{\"save_version\": 1, \"li")
	f.close()
	var again := _meta()
	assert_eq(again.load_status, SaveService.STATUS_FROM_BACKUP)
	assert_true(again.lives_now() < _econ.lives_max, "the backup, not a fresh save")


# ------------------------------------------------------------------ settings

func test_settings_defaults_roundtrip_and_bad_values() -> void:
	var m := _meta()
	assert_eq(m.settings.to_dict(), {"sound": true, "music": true, "haptics": true,
			"reduce_motion": false, "assist_enabled": true, "text_size": "normal"})
	m.set_setting("assist_enabled", false)
	m.set_setting("text_size", "large")
	m.set_setting("haptics", "no")
	var again := _meta()
	assert_false(again.settings.assist_enabled)
	assert_eq(again.settings.text_size, "large")
	assert_true(again.settings.haptics, "a mistyped value keeps the default")
	again.set_setting("text_size", "huge")
	assert_eq(again.settings.text_size, "normal")


func test_assist_switch_feeds_the_plan() -> void:
	var m := _meta()
	for i in 5:
		_fail_once(m)
		m.lives.load_dict({"lives": _econ.lives_max})
	var lv := _lv("a.x.01", 24)
	assert_eq(m.plan_attempt(lv)["assist"], 3)
	m.set_setting("assist_enabled", false)
	assert_eq(m.plan_attempt(lv)["assist"], 0)
	assert_eq(m.plan_attempt(lv)["moves"], 24)


# ----------------------------------------------------------------- attempts

func test_locked_level_and_no_lives_refuse_start() -> void:
	var m := _meta()
	assert_true(m.start_attempt(_lv("a.x.02")).is_empty(), "locked")
	for i in _econ.lives_max:
		_fail_once(m)
	assert_false(m.can_start_round())
	assert_true(m.start_attempt(_lv("a.x.01")).is_empty())
	_clock.advance(_econ.regen_seconds())
	assert_false(m.start_attempt(_lv("a.x.01")).is_empty())


## The mid-level resume rule: a kill after the first move restores (level, plan, commands);
## no life is lost by the kill and none is dodged.
func test_kill_mid_level_resumes_without_charge() -> void:
	var m := _meta()
	var plan := m.start_attempt(_lv("a.x.01"))
	m.record_command(_swap())
	m.record_command({"cmd": "swap", "from": [2, 2], "to": [3, 2]})
	var again := _meta()   # killed and relaunched
	var r := again.resume_attempt()
	assert_eq(r["level_id"], "a.x.01")
	assert_eq(r["run_seed"], plan["run_seed"])
	assert_eq(r["commands"].size(), 2)
	assert_eq(again.lives_now(), _econ.lives_max, "the kill costs nothing")
	assert_true(again.start_attempt(_lv("a.x.01")).is_empty(), "the open attempt must be finished")
	assert_true(again.quit_attempt()["charged"], "quitting the resumed attempt is a fail")
	assert_eq(_meta().lives_now(), _econ.lives_max - 1)
	assert_eq(_meta().resume_attempt(), {})


func test_kill_before_first_move_is_a_free_quit() -> void:
	var m := _meta()
	m.start_attempt(_lv("a.x.01"))
	m.save()
	var again := _meta()
	assert_eq(again.resume_attempt(), {})
	assert_eq(again.lives_now(), _econ.lives_max)


func test_kill_on_fail_screen_does_not_dodge_the_charge() -> void:
	var m := _meta()
	m.start_attempt(_lv("a.x.01"))
	m.record_command(_swap())
	m.level_lost()
	var again := _meta()
	assert_eq(again.resume_attempt()["state"], AttemptService.STATE_LOST_PENDING)
	assert_true(again.start_attempt(_lv("a.x.01")).is_empty())
	assert_false(again.leave_fail_screen().is_empty())
	assert_eq(_meta().lives_now(), _econ.lives_max - 1)


# ----------------------------------------------------------------- boosters

func test_booster_spent_in_the_same_save_as_the_command() -> void:
	var m := _meta()
	m.grant_tutorial_booster("whip")
	assert_eq(m.boosters.count("whip"), 1)
	m.start_attempt(_lv("a.x.01"))
	m.record_command({"cmd": "whip", "cell": [3, 3]})
	var again := _meta()
	assert_eq(again.boosters.count("whip"), 0)
	assert_eq(again.resume_attempt()["commands"], [{"cmd": "whip", "cell": [3, 3]}])


func test_tutorial_grants_once() -> void:
	var m := _meta()
	assert_eq(m.grant_tutorial_booster("wind")["added"], {"whip": 0, "wind": 1})
	assert_eq(m.grant_tutorial_booster("wind"), {})
	assert_eq(_meta().boosters.count("wind"), 1)
	assert_eq(_meta().grant_tutorial_booster("wind"), {}, "claimed survives restart")


func test_city_and_region_grants_on_the_boss_win() -> void:
	var m := _meta()
	assert_true(_win(m, "a.x.01")["grants"].is_empty())
	var r := _win(m, "a.x.02")
	assert_eq(r["grants"].size(), 1)
	assert_eq(r["grants"][0]["key"], "city_first_complete:a.x")
	assert_eq(m.boosters.count("whip"), 1)
	assert_true(_win(m, "a.x.02")["grants"].is_empty(), "replaying the boss grants nothing")
	r = _win(m, "a.y.01")
	assert_eq(r["grants"].size(), 2, "city y + region a")
	assert_eq(r["grants"][1]["key"], "region_first_complete:a")
	assert_eq(m.boosters.count("whip"), 3)
	assert_eq(m.boosters.count("wind"), 3)


func test_inventory_cap_and_lost_grants() -> void:
	var inv := BoosterInventory.new(_econ)
	inv.counts["whip"] = _econ.booster_cap
	var g := inv.grant("city_first_complete", "a.x")
	assert_eq(g["added"], {"whip": 0, "wind": 1})
	assert_eq(g["lost"], {"whip": 1, "wind": 0})
	assert_eq(inv.count("whip"), _econ.booster_cap)
	assert_true(inv.consume("whip"))
	assert_false(BoosterInventory.new(_econ).consume("wind"), "nothing to spend")
	inv.load_dict({"counts": {"whip": 99, "wind": -4}})
	assert_eq([inv.count("whip"), inv.count("wind")], [_econ.booster_cap, 0])


# ---------------------------------------------------------------------- ads

func test_free_life_ad_rules() -> void:
	var m := _meta()
	assert_false(m.request_rewarded(AdsService.KIND_FREE_LIFE), "only below max")
	assert_true(_ads.requests.is_empty())
	_fail_once(m)
	for outcome in [AdsService.DECLINED, AdsService.FAILED, AdsService.OFFLINE]:
		_ads.outcome = outcome
		var got: Array = []
		assert_true(m.request_rewarded(AdsService.KIND_FREE_LIFE, func(k: String, o: String) -> void: got.append(o)))
		assert_eq(got, [outcome])
		assert_eq(m.lives_now(), _econ.lives_max - 1, outcome)
	_ads.outcome = AdsService.REWARDED
	assert_true(m.request_rewarded(AdsService.KIND_FREE_LIFE))
	assert_eq(_meta().lives_now(), _econ.lives_max, "saved")
	assert_true(m.attempts.attempt_log.back()["ad_life_used"], "recorded for QA")


func test_free_life_daily_cap_through_meta() -> void:
	var m := _meta()
	for i in _econ.ad_life_daily_cap:
		_fail_once(m)
		assert_true(m.request_rewarded(AdsService.KIND_FREE_LIFE), "ad %d" % i)
	_fail_once(m)
	assert_false(m.can_offer_ad(AdsService.KIND_FREE_LIFE))
	assert_false(m.request_rewarded(AdsService.KIND_FREE_LIFE))
	_clock.set_time(T0 - 86400)
	assert_false(_meta().can_offer_ad(AdsService.KIND_FREE_LIFE), "clock back keeps the count")
	_clock.set_time(T0 + 86400)
	var next := _meta()
	_fail_once(next)   # regen refilled overnight; below max again
	assert_true(next.can_offer_ad(AdsService.KIND_FREE_LIFE), "next day")


func test_extra_moves_ad_once_per_round() -> void:
	var m := _meta()
	assert_false(m.request_rewarded(AdsService.KIND_EXTRA_MOVES), "no attempt")
	m.start_attempt(_lv("a.x.01"))
	m.record_command(_swap())
	assert_false(m.can_offer_ad(AdsService.KIND_EXTRA_MOVES), "only on the fail screen")
	m.level_lost()
	_ads.outcome = AdsService.DECLINED
	assert_true(m.request_rewarded(AdsService.KIND_EXTRA_MOVES))
	assert_eq(m.attempts.current["state"], AttemptService.STATE_LOST_PENDING, "declined: still lost")
	_ads.outcome = AdsService.REWARDED
	assert_true(m.request_rewarded(AdsService.KIND_EXTRA_MOVES))
	assert_eq(_meta().resume_attempt()["commands"].back(), {"cmd": "continue"}, "saved")
	m.record_command(_swap())
	m.level_lost()
	assert_false(m.request_rewarded(AdsService.KIND_EXTRA_MOVES), "once per round")
	m.leave_fail_screen()
	assert_true(m.attempts.attempt_log.back()["ad_extra_moves_used"])


func test_unavailable_ad_is_not_offered() -> void:
	var m := _meta()
	_fail_once(m)
	_ads.available = false
	assert_true(m.ad_eligible(AdsService.KIND_FREE_LIFE))
	assert_false(m.can_offer_ad(AdsService.KIND_FREE_LIFE))


## T-326: watching, declining or skipping an ad changes neither the streak nor the assist.
func test_t326_ads_never_touch_the_assist() -> void:
	var m := _meta()
	for i in 2:
		_fail_once(m)
	var lv := _lv("a.x.01", 24)
	var before := m.plan_attempt(lv)
	m.start_attempt(lv)
	m.record_command(_swap())
	m.level_lost()
	_ads.outcome = AdsService.DECLINED
	m.request_rewarded(AdsService.KIND_EXTRA_MOVES)
	m.request_rewarded(AdsService.KIND_FREE_LIFE)
	_ads.outcome = AdsService.REWARDED
	m.request_rewarded(AdsService.KIND_FREE_LIFE)
	m.request_rewarded(AdsService.KIND_EXTRA_MOVES)
	assert_eq(m.progress.fail_streak("a.x.01"), 2)
	assert_eq(m.attempts.current["assist"], before["assist"])
	m.win_attempt(500, 1)
	assert_eq(m.progress.fail_streak("a.x.01"), 0)


# ------------------------------------------------------------------ signals

func test_signals() -> void:
	var m := _meta()
	watch_signals(m)
	_fail_once(m)
	assert_signal_emitted_with_parameters(m, "lives_changed", [_econ.lives_max - 1])
	_win(m, "a.x.01")
	assert_signal_emitted(m, "progress_changed")
	_clock.advance(_econ.regen_seconds())
	m.lives_now()
	assert_signal_emit_count(m, "lives_changed", 2)
