extends GutTest
## M3 group 2: AssistPolicy (docs/design/m2-specs.md §3: T-320, T-321, T-322 computation, T-327,
## T-329) and the level / rules parsing of the assist blocks.

const LEVEL := "res://data/levels/kakheti/sagarejo/round_02.json"

var _rules: RulesConfig


func before_all() -> void:
	_rules = DataLoader.load_rules()


func _level(assist: Variant = null, tweak: Dictionary = {}) -> LevelData:
	var d: Dictionary = DataLoader.read_json(LEVEL)
	d.erase("assist")
	d.erase("tutorial")
	if assist != null:
		d["assist"] = assist
	d.merge(tweak, true)
	return LevelData.from_dict(d, _rules)


func _pool(rates: Array) -> Dictionary:
	var seeds: Array = []
	for i in rates.size():
		seeds.append({"seed": 11 + i, "rate": rates[i]})
	return {"enabled": true, "seeds": seeds}


# ------------------------------------------------------------------ parsing

func test_rules_assist_and_spawn_bias_blocks_parse() -> void:
	assert_true(_rules.is_valid(), str(_rules.errors))
	assert_true(_rules.has_assist and _rules.has_spawn_bias)
	assert_eq(_rules.assist_thresholds, [0, 2, 3, 5] as Array[int])
	assert_eq(_rules.assist_bias_extra, [0, 0, 1, 2] as Array[int])
	assert_eq(_rules.assist_hint_idle_ms.size(), 4)
	assert_eq(_rules.spawn_bias_extra_max, 3)
	assert_true(_rules.assist_player_toggle)


func test_rules_without_assist_blocks_is_safe() -> void:
	var d: Dictionary = DataLoader.read_json(DataLoader.RULES_PATH)
	d.erase("assist")
	d.erase("spawn_bias")
	var r := RulesConfig.from_dict(d)
	assert_true(r.is_valid(), str(r.errors))
	assert_false(r.has_assist)
	assert_eq(AssistPolicy.assist_level(9, r), 0)
	var p := AssistPolicy.plan(_level(_pool([0.6, 0.7, 0.8])), 9, true, r)
	assert_eq(p["assist"], 0)
	assert_eq(p["run_seed"], p["base_seed"])
	assert_eq(p["hint_idle_ms"], r.hint_idle_ms)


func test_rules_bad_assist_block_is_reported() -> void:
	var d: Dictionary = DataLoader.read_json(DataLoader.RULES_PATH)
	d["assist"]["thresholds"] = [1, 1]
	assert_false(RulesConfig.from_dict(d).is_valid())


func test_level_assist_block_parses() -> void:
	var lv := _level(_pool([0.6, 0.7]))
	assert_true(lv.is_valid(), str(lv.errors))
	assert_true(lv.has_assist_block and lv.assist_enabled)
	assert_eq(lv.assist_seeds.size(), 2)
	assert_eq(lv.assist_seeds[1], {"seed": 12, "rate": 0.7})


func test_level_without_assist_block_still_works() -> void:
	var lv := _level()
	assert_true(lv.is_valid(), str(lv.errors))
	assert_true(lv.assist_enabled)
	assert_true(lv.assist_seeds.is_empty())


func test_level_assist_disabled_and_bad_blocks() -> void:
	assert_false(_level({"enabled": false}).assist_enabled)
	assert_false(_level({"enabled": "yes"}).is_valid())
	assert_false(_level({"seeds": [{"seed": 1}]}).is_valid())
	assert_false(_level({"seeds": [{"seed": 1, "rate": 1.5}]}).is_valid())
	assert_false(_level([1, 2]).is_valid())


func test_tutorial_levels_are_never_assisted() -> void:
	var real := DataLoader.load_level("res://data/levels/kakheti/sagarejo/round_01.json", _rules)
	assert_true(real.is_valid(), str(real.errors))
	assert_false(real.assist_enabled, "tutorial round without a block")
	var tut := {"tutorial": {"id": "x"}}
	assert_false(_level({"enabled": false}, tut).assist_enabled)
	assert_true(_level({"enabled": false}, tut).is_valid())
	assert_false(_level({"enabled": true}, tut).is_valid(), "R-325: required off on tutorials")


# ------------------------------------------------------------------- T-320

func test_t320_assist_level_table() -> void:
	var expect := {0: 0, 1: 0, 2: 1, 3: 2, 4: 2, 5: 3, 9: 3}
	for streak in expect:
		assert_eq(AssistPolicy.assist_level(streak, _rules), expect[streak], "streak %d" % streak)
		assert_eq(AssistPolicy.assist_level(streak, _rules), AssistPolicy.assist_level(streak, _rules))


func test_t321_monotone() -> void:
	var prev := 0
	for streak in 21:
		var a := AssistPolicy.assist_level(streak, _rules)
		assert_true(a >= prev, "streak %d" % streak)
		prev = a


func test_t322_extra_moves_computation() -> void:
	assert_eq(AssistPolicy.extra_moves(24, 3, _rules), 3, "10 % of 24 = 2.4 -> 3, cap 3")
	assert_eq(AssistPolicy.extra_moves(18, 3, _rules), 2, "1.8 -> 2")
	assert_eq(AssistPolicy.extra_moves(40, 3, _rules), 3, "4 capped at 3")
	assert_eq(AssistPolicy.extra_moves(20, 3, _rules), 2, "exactly 2")
	for a in [0, 1, 2]:
		assert_eq(AssistPolicy.extra_moves(24, a, _rules), 0, "A%d adds no moves" % a)
	var p := AssistPolicy.plan(_level(null, {"moves": 24}), 5, true, _rules)
	assert_eq(p["assist"], 3)
	assert_eq(p["moves"], 27)
	assert_eq(p["assist_moves"], 3)


func test_t324_bias_and_hint_by_level() -> void:
	assert_eq([AssistPolicy.assist_bias_extra(0, _rules), AssistPolicy.assist_bias_extra(1, _rules),
			AssistPolicy.assist_bias_extra(2, _rules), AssistPolicy.assist_bias_extra(3, _rules)], [0, 0, 1, 2])
	assert_eq(AssistPolicy.hint_idle_ms(2, _rules), 3000)
	assert_eq(AssistPolicy.hint_idle_ms(3, _rules), 1500)


# ------------------------------------------------------------------- T-327

func test_t327_no_pool_keeps_file_seed() -> void:
	var lv := _level()
	for streak in 8:
		assert_eq(AssistPolicy.select_run_seed(lv, streak, true, _rules), lv.seed)


func test_t327_pools_and_wraparound() -> void:
	# median of [58,60,62,64,70,75] = 63: neutral 59..67 -> 11 (60), 12 (62), 16 (64);
	# friendly >= 68 -> 13 (70), 15 (75)
	var lv := _level(_pool([0.60, 0.62, 0.70, 0.58, 0.75, 0.64]))
	assert_eq(AssistPolicy.neutral_seeds(lv, _rules), [11, 12, 16] as Array[int])
	assert_eq(AssistPolicy.friendly_seeds(lv, _rules), [13, 15] as Array[int])
	assert_eq(AssistPolicy.select_run_seed(lv, 0, true, _rules), lv.seed, "attempt 1 = file seed")
	assert_eq(AssistPolicy.select_run_seed(lv, 1, true, _rules), 11, "A0 retry: neutral[0]")
	assert_eq(AssistPolicy.select_run_seed(lv, 2, true, _rules), 15, "A1: friendly[1 mod 2]")
	assert_eq(AssistPolicy.select_run_seed(lv, 3, true, _rules), 13, "A2: friendly[2 mod 2]")
	assert_eq(AssistPolicy.select_run_seed(lv, 4, true, _rules), 15, "wrap-around")


func test_t327_band_edges_are_exact() -> void:
	# median 50: 46 and 54 are exactly ±4 (neutral), 55 is exactly +5 (friendly), 45 neither.
	var lv := _level(_pool([0.50, 0.46, 0.54, 0.55, 0.45]))
	assert_eq(AssistPolicy.neutral_seeds(lv, _rules), [11, 12, 13] as Array[int])
	assert_eq(AssistPolicy.friendly_seeds(lv, _rules), [14] as Array[int])


## R-325 (designer, 2026-12-05): an empty friendly class uses the neutral class at A1..A3.
func test_t327_empty_friendly_class_uses_neutral() -> void:
	var lv := _level(_pool([0.60, 0.61, 0.62]))
	assert_true(AssistPolicy.friendly_seeds(lv, _rules).is_empty())
	assert_eq(AssistPolicy.select_run_seed(lv, 1, true, _rules), 11)
	assert_eq(AssistPolicy.select_run_seed(lv, 2, true, _rules), 12, "neutral[1 mod 3]")
	assert_eq(AssistPolicy.select_run_seed(lv, 5, true, _rules), 12, "neutral[4 mod 3]")


func test_t327_no_eligible_seed_keeps_file_seed() -> void:
	var lv := _level(_pool([0.30, 0.50, 0.90, 0.10]))
	# sorted 10,30,50,90 -> median 40: neutral none (30 = -10, 50 = +10); friendly 50, 90
	assert_true(AssistPolicy.neutral_seeds(lv, _rules).is_empty())
	assert_eq(AssistPolicy.select_run_seed(lv, 1, true, _rules), lv.seed, "A0 retry, empty neutral")
	assert_eq(AssistPolicy.select_run_seed(lv, 2, true, _rules), 13, "A1: friendly[1 mod 2]")


func test_level_switch_off_gives_file_seed_and_a0() -> void:
	var lv := _level({"enabled": false, "seeds": [{"seed": 77, "rate": 0.9}, {"seed": 78, "rate": 0.1}]})
	var p := AssistPolicy.plan(lv, 7, true, _rules)
	assert_eq(p, AssistPolicy.plan(lv, 0, true, _rules))
	assert_eq(p["assist"], 0)
	assert_eq(p["run_seed"], lv.seed)


# ------------------------------------------------------------------- T-329

func test_t329_player_switch_off_is_the_no_assist_run() -> void:
	var lv := _level(_pool([0.60, 0.62, 0.70, 0.58, 0.75, 0.64]), {"moves": 24})
	var off := AssistPolicy.plan(lv, 7, false, _rules)
	assert_eq(off, AssistPolicy.plan(lv, 0, true, _rules))
	assert_eq(off["assist"], 0)
	assert_eq(off["run_seed"], lv.seed)
	assert_eq(off["moves"], 24)
	assert_eq(off["bias_extra"], 0)


func test_player_switch_ignored_when_rules_have_no_toggle() -> void:
	var r := _rules.copy()
	r.assist_player_toggle = false
	var lv := _level(null, {"moves": 24})
	assert_eq(AssistPolicy.plan(lv, 5, false, r)["assist"], 3)


func test_plan_carries_replay_fields() -> void:
	var lv := _level(_pool([0.60, 0.70]))
	var p := AssistPolicy.plan(lv, 3, true, _rules)
	for key in ["assist", "run_seed", "base_seed", "bias_extra", "moves", "assist_moves", "hint_idle_ms"]:
		assert_true(p.has(key), key)
	assert_eq(p["base_seed"], lv.seed)
	assert_eq(p, AssistPolicy.plan(lv, 3, true, _rules), "pure: same input, same plan")
