extends GutTest
## M3 wave A fixes (QA bugs 008-012, exploits X3/X5/X6/X11, wave B contract helpers):
## clock re-anchor lives in test_meta_save_lives.gd; the rest is here.

const DIR := "user://test_meta_fixes"
const PATH := DIR + "/save.json"
const T0 := 1800000000
const DAY := 86400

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
	for n in _nets:
		n.held.clear()
	_nets.clear()
	SaveService.new(PATH).delete_all()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR))


func _journey() -> Array[Dictionary]:
	return [{"region": "a", "city": "x", "rounds": 3}]


func _meta(ads: AdsService = null) -> Meta:
	return Meta.create(PATH, _clock, _econ, _rules, _journey(), ads if ads != null else _ads)


func _lv(id: String = "a.x.01", moves: int = 20) -> LevelData:
	var lv := LevelData.new()
	lv.id = id
	lv.seed = 42
	lv.moves = moves
	lv.cols = 5
	lv.rows = 5
	return lv


func _swap(i: int = 0) -> Dictionary:
	return {"cmd": "swap", "from": [i % 4, 0], "to": [i % 4 + 1, 0]}


func _write(doc: Dictionary) -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
		f = FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(doc))
	f.close()


# ------------------------------------------------------------- bug 011 / X5

func test_fingerprint_changes_with_level_and_rules_but_not_with_assist() -> void:
	var a := DataFingerprint.of(_lv(), _rules)
	assert_eq(a, DataFingerprint.of(_lv(), _rules), "stable")
	assert_ne(a, DataFingerprint.of(_lv("a.x.01", 21), _rules), "moves")
	var changed := _lv()
	changed.grid = PackedStringArray(["12345"])
	assert_ne(a, DataFingerprint.of(changed, _rules), "grid")
	var r2 := _rules.copy()
	r2.score_piece += 1
	assert_ne(a, DataFingerprint.of(_lv(), r2), "a rules value the core reads")
	var assisted := _lv()
	assisted.assist_seeds = [{"seed": 1, "rate": 0.5}]
	assisted.has_assist_block = true
	var r3 := _rules.copy()
	r3.assist_extra_moves_cap += 1
	assert_eq(a, DataFingerprint.of(assisted, r3), "assist data is frozen in the attempt, not hashed")


func test_resume_with_the_same_data_returns_the_attempt() -> void:
	var m := _meta()
	assert_false(m.start_attempt(_lv()).is_empty())
	m.record_command(_swap())
	var r := _meta().resume_attempt(_lv())
	assert_false(r.has("status"))
	assert_eq(r["commands"].size(), 1)
	assert_ne(str(r["data_hash"]), "")


func test_resume_after_a_data_update_is_a_free_quit() -> void:
	var m := _meta()
	m.start_attempt(_lv())
	m.record_command(_swap())
	var again := _meta()
	var r := again.resume_attempt(_lv("a.x.01", 25))
	assert_eq(r, {"status": Meta.STATUS_DROPPED_UPDATED})
	assert_false(again.attempts.has_attempt())
	assert_eq(again.lives_now(), 3, "no life lost")
	assert_eq(again.progress.fail_streak("a.x.01"), 0, "streak unchanged")
	assert_false(_meta().attempts.has_attempt(), "dropped for good (saved)")
	assert_eq(again.resume_attempt(_lv("a.x.01", 25)), {}, "reported once")


func test_resume_without_a_level_skips_the_check() -> void:
	var m := _meta()
	m.start_attempt(_lv())
	m.record_command(_swap())
	assert_false(_meta().resume_attempt().is_empty())


# ----------------------------------------------------------------------- X6

func test_command_list_is_capped_on_record() -> void:
	var m := _meta()
	m.start_attempt(_lv())
	for i in AttemptService.COMMANDS_MAX:
		assert_true(m.record_command(_swap(i)))
	assert_false(m.record_command(_swap()), "the 301st is refused")
	assert_eq(_meta().resume_attempt()["commands"].size(), AttemptService.COMMANDS_MAX)


func test_over_long_stored_list_is_dropped_as_a_free_quit() -> void:
	var m := _meta()
	m.start_attempt(_lv())
	m.record_command(_swap())
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	var cmds: Array = []
	for i in AttemptService.COMMANDS_MAX + 1:
		cmds.append(_swap(i))
	doc["attempt"]["commands"] = cmds
	_write(doc)
	var r := _meta()
	assert_false(r.attempts.has_attempt())
	assert_eq(r.resume_attempt(), {"status": Meta.STATUS_DROPPED_TOO_LONG})
	assert_eq(r.lives_now(), 3)
	assert_eq(r.progress.fail_streak("a.x.01"), 0)
	assert_eq(r.resume_attempt(), {})


# ----------------------------------------------------------------- bug 012

func test_null_and_wrong_typed_leaves_do_not_raise() -> void:
	var docs: Array[Dictionary] = [
		{"save_version": 1, "lives": {"lives": null, "regen_anchor_ts": [1], "ad_day": {}, "ad_count": null},
			"progress": {"pointer": {"region": null, "city": 5, "round": null}, "journey_complete": null,
				"levels": {"a.x.01": {"stars": null, "best_score": [], "wins": {}, "attempts": "x", "fail_streak": true},
					"a.x.02": null}, "cities_done": [null, 3, "a.x"], "regions_done": null},
			"settings": {"sound": null, "text_size": 4, "music": [], "assist_enabled": 0},
			"boosters": {"counts": {"whip": null, "wind": "7"}, "claimed": [null, {}, "k"]},
			"attempt": {"level_id": null, "commands": null}, "attempt_log": [null, 1]},
		{"save_version": 1, "lives": {"lives": 1e300, "regen_anchor_ts": -1e300, "ad_day": 1e30, "ad_count": "9"},
			"progress": {"pointer": null, "levels": []}, "settings": {}, "boosters": {"counts": [], "claimed": {}},
			"attempt": {"level_id": "a.x.01", "run_seed": null, "state": 7, "ad_life_used": "yes",
				"commands": [null, 5, {"cmd": null}, {"cmd": "swap", "from": null, "to": [1, 0]},
					{"cmd": "swap", "from": "ab", "to": [1, 0]}, {"cmd": "swap", "from": [null, 1], "to": [0, 0]},
					{"cmd": "swap", "from": [0], "to": [1, 0]}, {"cmd": "whip", "cell": {}},
					{"cmd": "whip", "cell": [1, 1]}, {"cmd": "wind"}]}},
		{"save_version": 1, "lives": {}, "progress": {}, "settings": {}, "boosters": {}, "attempt": []},
	]
	for doc in docs:
		_write(doc)
		var m := _meta()
		assert_eq(m.load_status, SaveService.STATUS_OK)
		assert_between(m.lives_now(), 0, 3)
		assert_true(m.save(), "the loaded state saves again")
	_write(docs[1])
	var a := _meta().resume_attempt()
	assert_eq(a["commands"], [{"cmd": "whip", "cell": [1, 1]}, {"cmd": "wind"}], "only well-formed commands survive")
	assert_eq(a["run_seed"], 0)


func test_economy_with_null_leaves_reports_errors_instead_of_crashing() -> void:
	var e := EconomyConfig.from_dict({"lives": {"max": null, "regen_minutes": "x"}, "ads": {"free_life": 5, "extra_moves": null},
			"boosters": {"inventory_cap": [], "grants": {"g": null, "h": {"whip": null, "once": []}}}})
	assert_false(e.is_valid())
	var d := EconomyConfig.from_dict({"ads": null, "boosters": {"grants": 7}})
	assert_false(d.is_valid())


func test_safe_read() -> void:
	assert_eq(SafeRead.to_int(null, 7), 7)
	assert_eq(SafeRead.to_int(2.9), 2)
	assert_eq(SafeRead.to_int("12"), 12)
	assert_eq(SafeRead.to_int("1.5", 3), 3)
	assert_eq(SafeRead.to_int(INF, 4), 4)
	assert_eq(SafeRead.to_int(NAN, 4), 4)
	assert_eq(SafeRead.to_int(true, 4), 4)
	assert_eq(SafeRead.to_str(null, "d"), "d")
	assert_false(SafeRead.to_bool(1))


# ----------------------------------------------------------------- bug 010

## Every Deferred net of a test; after_each empties them: each held lambda captures the net itself,
## a reference cycle that otherwise leaks the net, the Meta and its services at exit.
var _nets: Array = []

class Deferred extends AdsService:
	var held: Array[Callable] = []

	func is_available(_kind: String) -> bool:
		return true

	func request_rewarded(kind: String, on_done: Callable) -> void:
		held.append(func(outcome: String) -> void: _finish(kind, outcome, on_done))


func _lose_round(m: Meta) -> void:
	m.start_attempt(_lv())
	m.record_command(_swap())
	m.level_lost()
	m.leave_fail_screen()


func test_second_request_while_pending_is_refused_and_duplicates_are_ignored() -> void:
	var net := Deferred.new()
	_nets.append(net)
	var m := _meta(net)
	_lose_round(m)
	var seen: Array[String] = []
	assert_true(m.request_rewarded(AdsService.KIND_FREE_LIFE, func(_k: String, o: String) -> void: seen.append(o)))
	assert_true(m.ad_in_flight())
	assert_false(m.can_offer_ad(AdsService.KIND_FREE_LIFE))
	assert_false(m.request_rewarded(AdsService.KIND_FREE_LIFE))
	assert_false(m.request_rewarded(AdsService.KIND_EXTRA_MOVES))
	net.held[0].call(AdsService.REWARDED)
	net.held[0].call(AdsService.REWARDED)   # a duplicate callback
	assert_eq(seen, [AdsService.REWARDED] as Array[String], "reported once")
	assert_eq(m.lives_now(), 3)
	assert_eq(m.lives.ad_count, 1, "applied once")
	assert_false(m.ad_in_flight())


func test_rewarded_but_not_applied_reports_failed() -> void:
	var net := Deferred.new()
	_nets.append(net)
	var m := _meta(net)
	m.start_attempt(_lv())
	m.record_command(_swap())
	m.level_lost()
	var seen: Array[String] = []
	assert_true(m.request_rewarded(AdsService.KIND_EXTRA_MOVES, func(_k: String, o: String) -> void: seen.append(o)))
	m.leave_fail_screen()
	net.held[0].call(AdsService.REWARDED)
	assert_eq(seen, [AdsService.FAILED] as Array[String])
	assert_false(m.attempts.has_attempt())


func test_cancel_pending_ad_ignores_the_late_callback_and_allows_a_new_request() -> void:
	var net := Deferred.new()
	_nets.append(net)
	var m := _meta(net)
	_lose_round(m)
	var seen: Array[String] = []
	m.request_rewarded(AdsService.KIND_FREE_LIFE, func(_k: String, o: String) -> void: seen.append(o))
	m.cancel_pending_ad()
	assert_true(m.request_rewarded(AdsService.KIND_FREE_LIFE))
	net.held[0].call(AdsService.REWARDED)   # stale: ignored
	assert_eq(seen.size(), 0)
	assert_eq(m.lives.ad_count, 0)
	assert_true(m.ad_in_flight(), "the new request is still pending")
	net.held[1].call(AdsService.REWARDED)
	assert_eq(m.lives.ad_count, 1)


# ------------------------------------------------------------------- X3

func test_start_is_refused_while_the_last_save_failed() -> void:
	var m := _meta()
	_lose_round(m)
	m.save_service.crash_at = "after_tmp"   # fault injection: every write fails
	assert_false(m.save())
	assert_false(m.last_save_ok)
	var r := m.start_attempt(_lv())
	assert_eq(r, {"error": Meta.ERR_SAVE_FAILED})
	assert_false(m.attempts.has_attempt())
	m.save_service.crash_at = ""
	assert_false(m.start_attempt(_lv()).is_empty(), "a successful retry save lets the attempt start")
	assert_true(m.last_save_ok)


# ------------------------------------------------------------------- X11

func test_ads_left_today_uses_the_clock_offset_from_the_start() -> void:
	var clock := FakeClock.new(T0)
	clock.offset_s = 10 * 3600
	var m := Meta.create(PATH, clock, _econ, _rules, _journey(), _ads)
	assert_eq(m.lives.utc_offset_s, 10 * 3600, "set on load")
	assert_eq(m.ads_left_today(), 5)
	_lose_round(m)
	assert_true(m.request_rewarded(AdsService.KIND_FREE_LIFE))
	assert_eq(m.ads_left_today(), 4)
	clock.set_time(T0 + 2 * DAY)
	assert_eq(m.ads_left_today(), 5, "a new local day")


# --------------------------------------------------------- wave B helpers

func test_finish_if_replay_ended() -> void:
	var m := _meta()
	assert_eq(m.finish_if_replay_ended("won", 10, 1), {}, "nothing stored")
	m.start_attempt(_lv())
	m.record_command(_swap())
	var r := _meta()
	assert_eq(r.finish_if_replay_ended("playing"), {})
	assert_true(r.attempts.has_attempt(), "a still-playing replay stays open")
	# lost: fail screen state, no charge yet
	var l := _meta()
	var res := l.finish_if_replay_ended("lost")
	assert_eq(res["status"], "lost")
	assert_eq(l.attempts.current["state"], AttemptService.STATE_LOST_PENDING)
	assert_eq(l.lives_now(), 3)
	assert_eq(_meta().resume_attempt()["state"], AttemptService.STATE_LOST_PENDING, "saved")
	assert_eq(l.finish_if_replay_ended("lost")["status"], "lost", "idempotent")
	l.leave_fail_screen()
	assert_eq(l.lives_now(), 2, "leaving charges once")
	# won
	var w := _meta()
	w.start_attempt(_lv())
	w.record_command(_swap())
	var won := _meta().finish_if_replay_ended("won", 500, 2)
	assert_eq(won["status"], "won")
	assert_eq(won["result"]["progress"]["advanced"], true)
	assert_eq(_meta().progress.pointer_id(), "a.x.02")
	assert_false(_meta().attempts.has_attempt())


func test_quit_attempt_is_safe_without_a_command_or_an_attempt() -> void:
	var m := _meta()
	assert_false(m.quit_attempt()["charged"], "no attempt")
	m.start_attempt(_lv())
	assert_false(m.quit_attempt()["charged"], "no command: free")
	assert_eq(m.lives_now(), 3)
	assert_false(m.start_attempt(_lv()).is_empty(), "and the next start works")


# ------------------------------------------------------------------ dedupe

func test_rules_and_economy_agree_on_the_extra_moves_number() -> void:
	var e := EconomyConfig.from_dict(DataLoader.read_json(EconomyConfig.PATH))
	assert_eq(e.ad_extra_moves, _rules.ad_extra_moves,
			"rules.json ad_extra_moves and economy.json ads.extra_moves.moves must be the same number")
	var odd := _rules.copy()
	odd.ad_extra_moves = 9
	var m := Meta.create(PATH, _clock, EconomyConfig.load_default(), odd, _journey(), _ads)
	assert_eq(m.economy.ad_extra_moves, 9, "the core's value wins")
