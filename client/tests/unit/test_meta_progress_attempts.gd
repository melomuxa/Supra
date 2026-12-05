extends GutTest
## M3 group 2: ProgressState (pointer, best results, streaks) and AttemptService (free quit,
## fails, the fail screen, the +5 ad, the R-328 log, the mid-level resume record).

const T0 := 1800000000

var _econ: EconomyConfig


func before_each() -> void:
	_econ = EconomyConfig.load_default()


## Region a: cities x (3 rounds) and y (2 rounds); region b: city z (2 rounds).
func _journey() -> Array[Dictionary]:
	return [{"region": "a", "city": "x", "rounds": 3}, {"region": "a", "city": "y", "rounds": 2},
			{"region": "b", "city": "z", "rounds": 2}]


func _progress() -> ProgressState:
	return ProgressState.new(_journey())


func _plan() -> Dictionary:
	return {"assist": 1, "run_seed": 4242, "base_seed": 42, "bias_extra": 0, "moves": 20,
			"assist_moves": 0, "hint_idle_ms": 5000}


func _swap() -> Dictionary:
	return {"cmd": "swap", "from": Vector2i(1, 2), "to": Vector2i(1, 3)}


func _setup() -> Array:
	var p := _progress()
	var l := LivesService.new(_econ)
	return [p, l, AttemptService.new(p, l)]


# ---------------------------------------------------------------- progress

func test_level_ids() -> void:
	assert_eq(ProgressState.make_level_id("kakheti", "sagarejo", 7), "kakheti.sagarejo.07")
	assert_eq(ProgressState.parse_level_id("kakheti.sagarejo.07"),
			{"region": "kakheti", "city": "sagarejo", "round": 7})
	assert_eq(ProgressState.parse_level_id("bad.id"), {})


func test_journey_from_regions_json() -> void:
	var j := ProgressState.journey_from_regions(DataLoader.read_json(DataLoader.REGIONS_PATH))
	assert_true(j.size() >= 11, "launch: 11 cities")
	assert_eq(j[0], {"region": "kakheti", "city": "sagarejo", "rounds": 10})
	var p := ProgressState.new(j)
	assert_eq(p.pointer_id(), "kakheti.sagarejo.01")
	assert_true(p.is_unlocked("kakheti.sagarejo.01"))
	assert_false(p.is_unlocked("kakheti.sagarejo.02"))


func test_win_advances_pointer_across_cities_and_regions() -> void:
	var p := _progress()
	var ids := ["a.x.01", "a.x.02", "a.x.03", "a.y.01", "a.y.02", "b.z.01", "b.z.02"]
	for i in ids.size():
		assert_eq(p.pointer_id(), ids[i])
		var r := p.record_win(ids[i], 100, 1)
		assert_true(r["advanced"])
	assert_true(p.journey_complete)
	assert_true(p.is_unlocked("b.z.02"))


func test_losing_never_moves_pointer_back() -> void:
	var p := _progress()
	p.record_win("a.x.01", 100, 2)
	p.record_fail("a.x.02")
	p.record_fail("a.x.01")
	assert_eq(p.pointer_id(), "a.x.02")
	assert_eq(p.fail_streak("a.x.02"), 1)


func test_replay_keeps_best_and_does_not_advance() -> void:
	var p := _progress()
	p.record_win("a.x.01", 500, 3)
	p.record_win("a.x.02", 100, 1)
	var r := p.record_win("a.x.01", 200, 1)
	assert_false(r["advanced"])
	assert_false(r["first_win"])
	assert_eq(p.stars("a.x.01"), 3)
	assert_eq(p.best_score("a.x.01"), 500)
	assert_eq(p.pointer_id(), "a.x.03")


func test_city_and_region_completion_once() -> void:
	var p := _progress()
	for id in ["a.x.01", "a.x.02"]:
		p.record_win(id, 1, 1)
	var r := p.record_win("a.x.03", 1, 1)
	assert_eq(r["city_completed"], "a.x")
	assert_eq(r["region_completed"], "")
	assert_eq(p.record_win("a.x.03", 1, 1)["city_completed"], "", "a replay grants nothing")
	p.record_win("a.y.01", 1, 1)
	r = p.record_win("a.y.02", 1, 1)
	assert_eq(r["city_completed"], "a.y")
	assert_eq(r["region_completed"], "a")


func test_win_resets_streak() -> void:
	var p := _progress()
	p.record_fail("a.x.01")
	p.record_fail("a.x.01")
	p.record_win("a.x.01", 1, 1)
	assert_eq(p.fail_streak("a.x.01"), 0)


func test_progress_roundtrip_and_bad_pointer() -> void:
	var p := _progress()
	p.record_win("a.x.01", 300, 2)
	p.record_fail("a.x.02")
	var q := _progress()
	q.load_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	assert_eq(q.pointer_id(), "a.x.02")
	assert_eq(q.fail_streak("a.x.02"), 1)
	assert_eq(q.best_score("a.x.01"), 300)
	var bad := _progress()
	bad.load_dict({"pointer": {"region": "gone", "city": "x", "round": 4}, "journey_complete": "yes"})
	assert_eq(bad.pointer_id(), "a.x.01")
	assert_false(bad.journey_complete)


# ---------------------------------------------------------------- attempts

func test_quit_before_first_move_is_free() -> void:
	var s := _setup()
	var p: ProgressState = s[0]
	var l: LivesService = s[1]
	var a: AttemptService = s[2]
	a.start("a.x.01", _plan(), T0)
	assert_true(a.record_command({"cmd": "wind"}), "a booster is not the first move")
	var r := a.quit(T0)
	assert_false(r["charged"])
	assert_eq(l.lives, 3)
	assert_eq(p.fail_streak("a.x.01"), 0)
	assert_true(a.attempt_log.is_empty())
	assert_false(a.has_attempt())


func test_quit_after_first_move_is_a_fail() -> void:
	var s := _setup()
	var a: AttemptService = s[2]
	a.start("a.x.01", _plan(), T0)
	a.record_command(_swap())
	var r := a.quit(T0)
	assert_true(r["charged"])
	assert_eq((s[1] as LivesService).lives, 2)
	assert_eq((s[0] as ProgressState).fail_streak("a.x.01"), 1)
	assert_eq(r["log"]["result"], AttemptService.RESULT_QUIT)


## Q35: a Khinkali is lost on every failed round, from round 1.
func test_fail_screen_charges_only_on_leaving() -> void:
	var s := _setup()
	var l: LivesService = s[1]
	var a: AttemptService = s[2]
	a.start("a.x.01", _plan(), T0)
	a.record_command(_swap())
	a.mark_lost()
	assert_eq(l.lives, 3, "level_lost is not the charge (R-127)")
	assert_false(a.record_command(_swap()), "no commands on the fail screen")
	var e := a.leave_fail_screen(T0)
	assert_eq(l.lives, 2)
	assert_eq(e["result"], AttemptService.RESULT_LOST)
	assert_eq((s[0] as ProgressState).fail_streak("a.x.01"), 1)


func test_extra_moves_ad_once_then_win_resets_streak() -> void:
	var s := _setup()
	var p: ProgressState = s[0]
	var a: AttemptService = s[2]
	p.record_fail("a.x.01")
	p.record_fail("a.x.01")
	a.start("a.x.01", _plan(), T0)
	a.record_command(_swap())
	a.mark_lost()
	assert_true(a.apply_extra_moves_ad(_econ.ad_extra_moves_per_round))
	assert_eq(a.current["commands"].back(), {"cmd": "continue"})
	a.record_command(_swap())
	a.mark_lost()
	assert_false(a.can_use_extra_moves_ad(_econ.ad_extra_moves_per_round), "once per round")
	assert_false(a.apply_extra_moves_ad(_econ.ad_extra_moves_per_round))
	a.current["state"] = AttemptService.STATE_PLAYING   # (test shortcut) suppose the last move won
	var r := a.win(900, 2)
	assert_eq(p.fail_streak("a.x.01"), 0, "R-320: a win after the +5 ad resets the streak")
	assert_true(r["log"]["ad_extra_moves_used"])
	assert_eq((s[1] as LivesService).lives, 3, "a win costs nothing")


func test_extra_moves_ad_only_on_fail_screen() -> void:
	var a: AttemptService = _setup()[2]
	assert_false(a.can_use_extra_moves_ad(1), "no attempt")
	a.start("a.x.01", _plan(), T0)
	assert_false(a.can_use_extra_moves_ad(1), "still playing")


func test_cannot_start_without_life_or_twice() -> void:
	var s := _setup()
	var l: LivesService = s[1]
	var a: AttemptService = s[2]
	assert_false(a.start("a.x.01", _plan(), T0).is_empty())
	assert_true(a.start("a.x.01", _plan(), T0).is_empty(), "one open attempt at a time")
	a.quit(T0)
	for i in 3:
		l.lose_life(T0)
	assert_true(a.start("a.x.01", _plan(), T0).is_empty())
	assert_false(a.start("a.x.01", _plan(), T0 + _econ.regen_seconds()).is_empty(), "after regen")


## T-328
func test_t328_log_record_complete_after_a_lost_attempt() -> void:
	var a: AttemptService = _setup()[2]
	a.start("a.x.01", _plan(), T0)
	a.record_command(_swap())
	a.record_command(_swap())
	a.mark_lost()
	a.mark_ad_life_used()
	var e := a.leave_fail_screen(T0)
	assert_eq(e, {"level_id": "a.x.01", "attempt_no": 1, "fail_streak": 0, "assist": 1,
			"run_seed": 4242, "effective_moves": 20, "bias_extra": 0, "result": "lost",
			"moves_used": 2, "stars": 0, "ad_extra_moves_used": false, "ad_life_used": true})
	assert_eq(a.attempt_log.size(), 1)


func test_attempt_numbers_and_streak_at_start() -> void:
	var a: AttemptService = _setup()[2]
	for i in 3:
		a.start("a.x.01", _plan(), T0)
		a.record_command(_swap())
		a.quit(T0)
	assert_eq(a.attempt_log[2]["attempt_no"], 3)
	assert_eq(a.attempt_log[2]["fail_streak"], 2)


func test_log_is_bounded() -> void:
	var a: AttemptService = _setup()[2]
	for i in AttemptService.LOG_MAX + 5:
		a.start("a.x.01", _plan(), T0)
		a.record_command(_swap())
		a.current["state"] = AttemptService.STATE_PLAYING
		a.win(1, 1)
	assert_eq(a.attempt_log.size(), AttemptService.LOG_MAX)


func test_resume_record_roundtrip() -> void:
	var s := _setup()
	var a: AttemptService = s[2]
	assert_eq(a.resume_attempt(), {})
	a.start("a.x.01", _plan(), T0)
	assert_eq(a.to_dict(), {}, "not persisted before the first command")
	a.record_command(_swap())
	a.record_command({"cmd": "whip", "cell": [4, 5]})
	var stored: Variant = JSON.parse_string(JSON.stringify(a.to_dict()))
	var b := AttemptService.new(s[0], s[1])
	b.load_dict(stored, [])
	var r := b.resume_attempt()
	assert_eq(r["level_id"], "a.x.01")
	assert_eq(r["run_seed"], 4242)
	assert_eq(r["assist"], 1)
	assert_eq(r["effective_moves"], 20)
	assert_eq(r["commands"], [{"cmd": "swap", "from": [1, 2], "to": [1, 3]},
			{"cmd": "whip", "cell": [4, 5]}])
	assert_true(b.first_move_made())
	assert_true(b.quit(T0)["charged"], "a resumed attempt after the first move still costs on quit")


func test_bad_commands_are_refused() -> void:
	var a: AttemptService = _setup()[2]
	a.start("a.x.01", _plan(), T0)
	assert_false(a.record_command({"cmd": "teleport"}))
	assert_false(a.record_command({"cmd": "swap", "from": [0, 0]}))
	assert_false(a.record_command({"cmd": "continue"}), "only the ad adds continue")
	assert_false(a.first_move_made())
