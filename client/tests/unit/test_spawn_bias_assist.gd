extends GutTest
## M3 wave B1: the spawn bias (docs/design/m2-specs.md §2, T-310..T-316) and the assist plan in the
## core (§3, T-320..T-329), mirroring docs/design/tools/test_rules.py TestSpawnBias / TestAssist,
## plus a table of plans computed once with sim.py (plan_attempt + Game) that AssistPolicy /
## Meta.plan_attempt must reproduce exactly. Event-for-event parity: test_parity.gd (golden m3).

const H := preload("res://tests/unit/m3_helper.gd")

## Generated once by sim.py plan_attempt + Game(level, seed, assist): streak 0..7 -> [assist, run_seed, bias_extra, moves]
const SIM_PLANS_ON := {
	"kakheti.gurjaani.01": [[0, 1011, 0, 20], [0, 16849, 0, 20], [1, 40606, 0, 20], [2, 72282, 1, 20], [2, 88120, 1, 20], [3, 230662, 2, 22], [3, 16849, 2, 22], [3, 40606, 2, 22]],
	"kakheti.gurjaani.02": [[0, 1103, 0, 21], [0, 135726, 0, 21], [1, 151564, 0, 21], [2, 183240, 1, 21], [2, 214916, 1, 21], [3, 167402, 2, 24], [3, 135726, 2, 24], [3, 151564, 2, 24]],
	"kakheti.gurjaani.03": [[0, 1013, 0, 21], [0, 167312, 0, 21], [1, 175231, 0, 21], [2, 8932, 1, 21], [2, 88122, 1, 21], [3, 191069, 2, 24], [3, 167312, 2, 24], [3, 175231, 2, 24]],
	"kakheti.sagarejo.01": [[0, 1001, 0, 26], [0, 1001, 0, 26], [0, 1001, 0, 26], [0, 1001, 0, 26], [0, 1001, 0, 26], [0, 1001, 0, 26], [0, 1001, 0, 26], [0, 1001, 0, 26]],
	"kakheti.sagarejo.02": [[0, 1107, 0, 20], [0, 32783, 0, 20], [1, 48621, 0, 20], [2, 24864, 1, 20], [2, 56540, 1, 20], [3, 183244, 2, 22], [3, 32783, 2, 22], [3, 48621, 2, 22]],
	"kakheti.sagarejo.03": [[0, 1003, 0, 22], [0, 8922, 0, 22], [1, 16841, 0, 22], [2, 88112, 1, 22], [2, 159383, 1, 22], [3, 222735, 2, 25], [3, 8922, 2, 25], [3, 16841, 2, 25]],
	"kakheti.sagarejo.07": [[0, 3087, 0, 15], [0, 11006, 0, 15], [1, 66439, 0, 15], [2, 26844, 1, 15], [2, 208981, 1, 15], [3, 137710, 2, 17], [3, 11006, 2, 17], [3, 66439, 2, 17]],
	"kakheti.sighnaghi.01": [[0, 1026, 0, 21], [0, 24783, 0, 21], [1, 40621, 0, 21], [2, 40621, 1, 21], [2, 40621, 1, 21], [3, 40621, 2, 24], [3, 40621, 2, 24], [3, 40621, 2, 24]],
	"kakheti.sighnaghi.02": [[0, 1027, 0, 21], [0, 167326, 0, 21], [1, 24784, 0, 21], [2, 214840, 1, 21], [2, 24784, 1, 21], [3, 214840, 2, 24], [3, 24784, 2, 24], [3, 214840, 2, 24]],
	"kakheti.sighnaghi.03": [[0, 1023, 0, 21], [0, 16861, 0, 21], [1, 103970, 0, 21], [2, 167322, 1, 21], [2, 175241, 1, 21], [3, 230674, 2, 24], [3, 16861, 2, 24], [3, 103970, 2, 24]],
	"kakheti.telavi.01": [[0, 1033, 0, 20], [0, 32709, 0, 20], [1, 96061, 0, 20], [2, 103980, 1, 20], [2, 119818, 1, 20], [3, 96061, 2, 22], [3, 103980, 2, 22], [3, 119818, 2, 22]],
	"kartli.kaspi.07": [[0, 2076, 0, 12], [0, 41671, 0, 12], [1, 57509, 0, 12], [2, 89185, 1, 12], [2, 215889, 1, 12], [3, 223808, 2, 14], [3, 41671, 2, 14], [3, 57509, 2, 14]],
	"mtskheta_mtianeti.dusheti.04": [[0, 4045, 0, 28], [0, 202020, 0, 28], [1, 43640, 0, 28], [2, 51559, 1, 28], [2, 43640, 1, 28], [3, 51559, 2, 31], [3, 43640, 2, 31], [3, 51559, 2, 31]],
	"mtskheta_mtianeti.dusheti.07": [[0, 4076, 0, 25], [0, 138699, 0, 25], [1, 51590, 0, 25], [2, 202051, 1, 25], [2, 51590, 1, 25], [3, 202051, 2, 28], [3, 51590, 2, 28], [3, 202051, 2, 28]],
}
## Assist switch off (R-329): the same for every streak -> [assist, run_seed, bias_extra, moves]
const SIM_PLANS_OFF := {
	"kakheti.gurjaani.01": [0, 1011, 0, 20],
	"kakheti.gurjaani.02": [0, 1103, 0, 21],
	"kakheti.gurjaani.03": [0, 1013, 0, 21],
	"kakheti.sagarejo.01": [0, 1001, 0, 26],
	"kakheti.sagarejo.02": [0, 1107, 0, 20],
	"kakheti.sagarejo.03": [0, 1003, 0, 22],
	"kakheti.sagarejo.07": [0, 3087, 0, 15],
	"kakheti.sighnaghi.01": [0, 1026, 0, 21],
	"kakheti.sighnaghi.02": [0, 1027, 0, 21],
	"kakheti.sighnaghi.03": [0, 1023, 0, 21],
	"kakheti.telavi.01": [0, 1033, 0, 20],
	"kartli.kaspi.07": [0, 2076, 0, 12],
	"mtskheta_mtianeti.dusheti.04": [0, 4045, 0, 28],
	"mtskheta_mtianeti.dusheti.07": [0, 4076, 0, 25],
}

## test_rules.py TestAssist.POOL
const POOL := [{"seed": 101, "rate": 0.60}, {"seed": 102, "rate": 0.62}, {"seed": 103, "rate": 0.58},
		{"seed": 104, "rate": 0.70}, {"seed": 105, "rate": 0.72}]


func _r() -> RulesConfig:
	return H.rules()


## test_rules.py _bias_level
func _bias_dict(extra: int = 0, moves: int = 24, seed_value: int = 4242, count: int = 30, assist: Variant = null) -> Dictionary:
	var grid: Array = []
	for _y in 7:
		grid.append("??????")
	var d := {"format_version": 2, "id": "t.t.01", "band": "medium", "seed": seed_value, "refill": "random",
			"board": {"cols": 6, "rows": 7, "grid": grid}, "tile_pool": [1, 2, 3, 4, 5], "moves": moves,
			"goals": [{"type": "collect_tile", "kind": 1, "count": count}],
			"stars": {"two": 2000, "three": 3000}}
	if extra != 0:
		d["spawn"] = {"goal_bias": {"extra": extra}}
	if assist != null:
		d["assist"] = assist
	return d


func _bias_level(extra: int = 0, moves: int = 24, seed_value: int = 4242, count: int = 30, assist: Variant = null) -> LevelData:
	var lv := LevelData.from_dict(_bias_dict(extra, moves, seed_value, count, assist), _r())
	assert_true(lv.is_valid(), str(lv.errors))
	return lv


func _game(lv: LevelData, plan: Dictionary = {}) -> Match3Game:
	var g := Match3Game.new(_r())
	g.start(lv, -1, plan)
	return g


## test_rules.py _play: start + n turns of the golden-style policy, every event.
func _play(lv: LevelData, plan: Dictionary, n: int) -> Array:
	var g := Match3Game.new(_r())
	var out: Array = g.start(lv, -1, plan)
	for _i in n:
		if g.status != Match3Game.STATUS_PLAYING:
			break
		var legal := g.legal_swaps()
		var mv: Array = legal[(g.turn * 7 + 3) % legal.size()]
		out.append_array(g.swap(mv[0], mv[1]))
	return H.normalise(out)


## Integer view of event fields (events are JSON-normalised: numbers are floats).
func _ints(e: Dictionary, keys: Array) -> Array:
	var out: Array = []
	for k in keys:
		out.append(int(e[k]))
	return out


func _started(events: Array) -> Dictionary:
	for e in events:
		if e["type"] == "level_started":
			return e
	return {}


# ------------------------------------------------------------------- T-310

func test_t310_bias_off_changes_nothing() -> void:
	var g := _game(_bias_level())
	assert_eq(g.bias_extra, 0)
	assert_eq(g.bias_snapshot(), [] as Array[int])
	var d := _bias_dict()
	d["spawn"] = {"goal_bias": {"extra": 0}}
	assert_eq(_game(LevelData.from_dict(d, _r())).bias_extra, 0)
	# the empty plan is today's game: same events as an explicit assist-0 plan on the file seed
	assert_eq(_play(_bias_level(0, 24, 4242, 40), {}, 10),
			_play(_bias_level(0, 24, 4242, 40), {"run_seed": 4242, "assist": 0}, 10))


# ------------------------------------------------------------------- T-311

func test_t311_initial_fill_and_shuffle_ignore_bias() -> void:
	var plain := _game(_bias_level())
	var biased := _game(_bias_level(3), {"assist": 3})
	assert_eq(biased.bias_extra, 3)
	assert_eq(H.ascii(plain), H.ascii(biased))
	assert_eq(plain.fill_rng.state, biased.fill_rng.state)
	plain.wind()
	biased.wind()
	assert_eq(H.ascii(plain), H.ascii(biased))
	assert_eq(plain.misc_rng.state, biased.misc_rng.state)


# ------------------------------------------------------------------- T-312

func test_t312_need_snapshot_and_auto_off() -> void:
	var g := H.from_ascii(H.pattern(5), {"pool": [1, 2, 3, 4], "bias_extra": 1,
			"goals": [{"type": "collect_tile", "kind": 1, "count": 10}]})
	assert_eq(g.bias_snapshot(), [2, 1, 1, 1] as Array[int])
	g.goals[0]["progress"] = 6   # need 4: still biased
	assert_eq(g.bias_snapshot(), [2, 1, 1, 1] as Array[int])
	g.goals[0]["progress"] = 7   # need 3: off
	assert_eq(g.bias_snapshot(), [] as Array[int])
	g.goals[0]["progress"] = 12
	g.goals[0]["done"] = true
	assert_eq(g.bias_snapshot(), [] as Array[int])
	var g2 := H.from_ascii(H.pattern(5), {"pool": [1, 2, 3, 4], "bias_extra": 2,
			"goals": [{"type": "score", "target": 999}]})
	assert_eq(g2.bias_snapshot(), [] as Array[int], "a score goal never biases")
	var g3 := H.from_ascii(H.pattern(5), {"pool": [1, 2, 3, 4], "bias_extra": 2,
			"goals": [{"type": "collect_tile", "kind": 6, "count": 30}]})
	assert_eq(g3.bias_snapshot(), [] as Array[int], "a kind outside the pool never biases")


# ------------------------------------------------------------------- T-313

func _draws(g: Match3Game, w: Array[int], n: int) -> Array[int]:
	g.fill_rng = Xorshift32.from_rules(1, _r())
	g._refill_w = w.duplicate()
	var out: Array[int] = []
	for _i in n:
		out.append(g.draw_weighted([1, 2, 3] as Array[int]))
	g._refill_w.clear()
	return out


func test_t313_vectors_and_draw_count() -> void:
	var g := H.from_ascii(H.pattern(5), {"pool": [1, 2, 3], "bias_extra": 1, "seed": 1,
			"goals": [{"type": "collect_tile", "kind": 1, "count": 10}]})
	var w := g.bias_snapshot()
	assert_eq(w, [2, 1, 1] as Array[int])
	assert_eq(_draws(g, w, 8), [1, 3, 2, 3, 3, 1, 3, 1] as Array[int], "T-313 biased vector")
	assert_eq(_draws(g, [] as Array[int], 8), [2, 3, 2, 2, 2, 3, 1, 1] as Array[int], "uniform vector unchanged")
	var gw := H.from_ascii(H.pattern(5), {"pool": [1, 2, 3], "weights": [3, 1, 2], "seed": 1})
	gw.fill_rng = Xorshift32.from_rules(1, _r())
	var out: Array[int] = []
	for _i in 8:
		out.append(gw.draw_weighted([1, 2, 3] as Array[int]))
	assert_eq(out, [1, 3, 3, 1, 1, 1, 2, 2] as Array[int], "static weights vector unchanged")
	# one rand_int per refilled tile with or without bias: the stream position matches
	var states: Array[int] = []
	for e in [0, 1]:
		var h := H.from_ascii(H.pattern(6), {"pool": [1, 2, 3, 4], "bias_extra": e, "seed": 5,
				"goals": [{"type": "collect_tile", "kind": 1, "count": 20}]})
		for c in [Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3), Vector2i(3, 3), Vector2i(3, 4)]:
			h.board.put(c, null)
		h.gravity_refill(1)
		states.append(h.fill_rng.state)
	assert_eq(states[0], states[1])


func test_t313_bias_applies_under_safe_refill_over_the_candidates() -> void:
	# same e, same draw count, the safe filter only restricts the candidate list (R-313, D-317)
	var a := H.from_ascii(H.pattern(6), {"pool": [1, 2, 3, 4], "bias_extra": 1, "seed": 9, "refill": "safe",
			"goals": [{"type": "collect_tile", "kind": 2, "count": 20}]})
	var b := H.from_ascii(H.pattern(6), {"pool": [1, 2, 3, 4], "bias_extra": 0, "seed": 9, "refill": "safe",
			"goals": [{"type": "collect_tile", "kind": 2, "count": 20}]})
	for g in [a, b]:
		for c in [Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(4, 0), Vector2i(4, 1)]:
			g.board.put(c, null)
		g.gravity_refill(1)
	assert_eq(a.fill_rng.state, b.fill_rng.state, "same number of draws")
	assert_eq(a.bias_snapshot(), [1, 2, 1, 1] as Array[int], "lift over the whole pool: 4 kinds, e=1")


# ------------------------------------------------------------------- T-314

func _bw(w: Array, biased: Array, e: int) -> Array:
	var wi: Array[int] = []
	for v in w:
		wi.append(int(v))
	var bi: Array[int] = []
	for v in biased:
		bi.append(int(v))
	var out: Array[int] = []
	var used := SpawnBias.weights(wi, bi, e, _r(), out)
	return [out, used]


func test_t314_lift_cap() -> void:
	assert_eq(_bw([1, 1, 1, 1, 1], [0], 1), [[2, 1, 1, 1, 1], 1])
	assert_eq(_bw([1, 1, 1, 1, 1], [0], 2), [[2, 1, 1, 1, 1], 1], "e=2 reduced to 1")
	assert_eq(_bw([1, 1, 1, 1, 1], [0], 3), [[2, 1, 1, 1, 1], 1])
	assert_eq(_bw([1, 1, 1, 1, 1], [0, 1], 2), [[2, 2, 1, 1, 1], 1], "two biased, e=2 reduced to 1")
	assert_eq(_bw([1, 1, 1], [0], 3), [[2, 1, 1], 1], "3 kinds: 2/4 - 1/3 = 16.7 pts")
	assert_eq(_bw([1, 1, 1, 1, 1, 1], [0], 2), [[2, 1, 1, 1, 1, 1], 1], "3/8 - 1/6 = 20.8 pts > 20")
	assert_eq(_bw([1, 1, 1], [], 3), [[1, 1, 1], 0], "nothing biased")
	assert_eq(_bw([19, 1, 1], [0], 3), [[20, 1, 1], 3], "w' clamped at weights.max")
	var r: Array = _bw([1, 1, 1, 1, 1, 1, 1, 1, 1, 1], [0], 3)
	assert_eq([r[0][0], r[1]], [3, 2], "3/12 - 1/10 = 15 pts ok at e=2; e=3 -> 20.77 -> reduced")
	assert_eq(_bw([1, 1, 1, 1], [0], 1), [[2, 1, 1, 1], 1], "2/5 - 1/4 = 15 pts")
	assert_eq(_bw([3, 1, 1], [1], 1), [[3, 2, 1], 1], "2/6 - 1/5 = 13.3 pts")
	assert_eq(_bw([1, 1, 1, 1, 1], [0], 0), [[1, 1, 1, 1, 1], 0], "e=0")


# ------------------------------------------------------------------- T-315

func test_t315_author_plus_assist() -> void:
	assert_eq(SpawnBias.effective_extra(1, 2, _r()), 3)
	assert_eq(SpawnBias.effective_extra(3, 2, _r()), 3)
	assert_eq(SpawnBias.effective_extra(2, 0, _r()), 2)
	assert_eq(_game(_bias_level(1), {"assist": 3}).bias_extra, 3)
	assert_eq(_game(_bias_level(1), {"assist": 2}).bias_extra, 2)
	assert_eq(_game(_bias_level(3), {"assist": 3}).bias_extra, 3)
	var g := _game(_bias_level(1), {"assist": 3})   # 5 kinds, one biased: e=3 is cut to 1 per refill
	assert_eq(g.bias_snapshot(), [2, 1, 1, 1, 1] as Array[int])


func test_s38_goal_bias_validation() -> void:
	assert_eq(_bias_level(1).goal_bias_extra, 1)
	var d := _bias_dict(4)
	assert_false(LevelData.from_dict(d, _r()).is_valid(), "extra above extra_max")
	d = _bias_dict(1)
	d["goals"] = [{"type": "score", "target": 100}]
	assert_false(LevelData.from_dict(d, _r()).is_valid(), "needs a collect_tile goal")
	d = _bias_dict(1)
	d["band"] = "breather"
	assert_false(LevelData.from_dict(d, _r()).is_valid(), "not on breather levels")
	d = _bias_dict(0)
	d["band"] = "tutorial"
	d["spawn"] = {"goal_bias": {"extra": 0}}
	d["assist"] = {"enabled": false}
	assert_true(LevelData.from_dict(d, _r()).is_valid(), "extra 0 is allowed everywhere")


# ------------------------------------------------------------------- T-316

func test_t316_replay_with_bias() -> void:
	var lv := _bias_level(1, 24, 4242, 40)
	var a := _play(lv, {"run_seed": 777, "assist": 3}, 14)
	var b := _play(lv, {"run_seed": 777, "assist": 3}, 14)
	assert_eq(a, b)
	var spawned := false
	for e in a:
		spawned = spawned or e["type"] == "tiles_spawned"
	assert_true(spawned)
	assert_ne(JSON.stringify(_play(_bias_level(0, 24, 4242, 40), {"run_seed": 777}, 14)), JSON.stringify(a),
			"the bias really changes the refills")


# ------------------------------------------------------------------- T-320 / T-321 (AssistPolicy, as sim)

func test_t320_t321_levels_table_and_monotone() -> void:
	var want := {0: 0, 1: 0, 2: 1, 3: 2, 4: 2, 5: 3, 9: 3}
	for s in want:
		assert_eq(AssistPolicy.assist_level(s, _r()), want[s], "streak %d" % s)
	var prev := 0
	for s in 21:
		var a := AssistPolicy.assist_level(s, _r())
		assert_true(a >= prev)
		prev = a
	assert_eq(AssistPolicy.assist_level(20, _r()), 3)


# ------------------------------------------------------------------- T-322

func test_t322_extra_moves_in_level_started() -> void:
	assert_eq(SpawnBias.assist_moves(24, 3, _r()), 3)
	assert_eq(SpawnBias.assist_moves(18, 3, _r()), 2)
	assert_eq(SpawnBias.assist_moves(60, 3, _r()), 3)
	assert_eq(SpawnBias.assist_moves(10, 3, _r()), 1)
	assert_eq(SpawnBias.assist_moves(24, 2, _r()), 0)
	for pair in [[0, 24], [1, 24], [2, 24], [3, 27]]:
		var g := Match3Game.new(_r())
		var ls: Dictionary = g.start(_bias_level(0, 24), -1, {"assist": pair[0]})[0]
		assert_eq(ls["moves"], pair[1], "A%d" % pair[0])
		assert_eq(g.moves_left, pair[1])


# ------------------------------------------------------------------- T-323

func test_t323_leftover_bonus_excludes_assist_moves() -> void:
	for row in [[5, 0, 4, 400], [5, 2, 4, 200], [3, 3, 2, 0], [8, 3, 7, 400]]:
		var g := H.from_ascii(H.B3, {"goals": [{"type": "collect_tile", "kind": 1, "count": 3}],
				"script": [4, 1, 2], "moves": row[0], "assist_moves": row[1]})
		var won := H.ev(g.swap(Vector2i(2, 2), Vector2i(3, 2)), "level_won")
		assert_eq(won.size(), 1)
		assert_eq([won[0]["moves_left"], won[0]["bonus_score"]], [row[2], row[3]], str(row))
	var g2 := _game(_bias_level(0, 12), {"assist": 3})
	assert_eq([g2.star_two, g2.star_three], [2000, 3000], "stars thresholds unchanged")


# ------------------------------------------------------------------- T-324

func test_t324_assist_bias_levels_and_hint() -> void:
	var got: Array = []
	for a in 4:
		got.append(_game(_bias_level(), {"assist": a}).bias_extra)
	assert_eq(got, [0, 0, 1, 2])
	assert_eq(_game(_bias_level(), {"assist": 3}).bias_snapshot(), [2, 1, 1, 1, 1] as Array[int], "cut to 1 by R-314")
	var ms: Array = []
	for a in 4:
		ms.append(AssistPolicy.hint_idle_ms(a))
	assert_eq(ms, [5000, 5000, 3000, 1500], "view-only, one-argument form for the UI")
	assert_eq(AssistPolicy.hint_idle_ms(2, _r()), 3000)


# ------------------------------------------------------------------- T-325

func test_t325_level_started_fields_replay() -> void:
	var lv := _bias_level(1, 24, 4242, 40)
	var first := _play(lv, {"run_seed": 9090, "assist": 3}, 12)
	var ls := _started(first)
	assert_eq(_ints(ls, ["assist", "seed", "base_seed", "bias_extra", "moves"]), [3, 9090, 4242, 3, 27])
	var logged := {"run_seed": int(ls["seed"]), "assist": int(ls["assist"]), "bias_extra": int(ls["bias_extra"]),
			"assist_moves": int(ls["moves"]) - lv.moves}
	assert_eq(_play(lv, logged, 12), first, "the logged values reproduce the run")
	var plain := _started(_play(lv, {}, 0))
	assert_eq(_ints(plain, ["assist", "seed", "base_seed", "moves"]), [0, 4242, 4242, 24])


func test_plan_from_meta_and_stored_attempt_start_the_same_game() -> void:
	var lv := _bias_level(1, 24, 4242, 40, {"enabled": true, "seeds": POOL})
	var plan := AssistPolicy.plan(lv, 5, true, _r())
	var stored := {"run_seed": plan["run_seed"], "assist": plan["assist"], "bias_extra": plan["bias_extra"],
			"assist_moves": plan["assist_moves"], "effective_moves": plan["moves"]}
	assert_eq(_play(lv, plan, 10), _play(lv, H.normalise(stored), 10), "fresh start == resume replay")
	var ls := _started(_play(lv, plan, 0))
	assert_eq(_ints(ls, ["assist", "seed", "bias_extra", "moves"]),
			[plan["assist"], plan["run_seed"], plan["bias_extra"], plan["moves"]])
	assert_eq(_play(lv, plan, 0), _play(lv, {"run_seed": plan["run_seed"], "assist": plan["assist"]}, 0),
			"explicit fields == derived from the assist level")


# ------------------------------------------------------------------- T-326

func test_t326_plan_frozen_through_the_ad_continue() -> void:
	var g := _game(_bias_level(0, 3, 4242, 999), {"assist": 2})
	for _i in 5:
		if g.status != Match3Game.STATUS_PLAYING:
			break
		var legal := g.legal_swaps()
		var mv: Array = legal[(g.turn * 7 + 3) % legal.size()]
		g.swap(mv[0], mv[1])
	assert_eq(g.status, Match3Game.STATUS_LOST)
	var before := [g.assist, g.seed, g.bias_extra, g.assist_moves]
	g.continue_level()
	assert_eq([g.assist, g.seed, g.bias_extra, g.assist_moves], before)


# ------------------------------------------------------------------- T-327

func test_t327_seed_selection_as_sim() -> void:
	assert_eq(AssistPolicy.select_run_seed(_bias_level(), 3, true, _r()), 4242, "no pool")
	var lv := _bias_level(0, 24, 4242, 30, {"enabled": true, "seeds": POOL})
	var got: Array = []
	for s in [0, 1, 2, 3, 4, 5, 6]:
		got.append(AssistPolicy.select_run_seed(lv, s, true, _r()))
	assert_eq(got, [4242, 101, 105, 104, 105, 104, 105])
	assert_eq(AssistPolicy.select_run_seed(lv, 3, false, _r()), 4242, "player switch off")
	var off := _bias_level(0, 24, 4242, 30, {"enabled": false, "seeds": POOL})
	assert_eq(AssistPolicy.select_run_seed(off, 3, true, _r()), 4242)
	var edge := _bias_level(0, 24, 4242, 30, {"enabled": true, "seeds": [
			{"seed": 1, "rate": 0.60}, {"seed": 2, "rate": 0.60}, {"seed": 3, "rate": 0.64}, {"seed": 4, "rate": 0.65}]})
	assert_eq(AssistPolicy.select_run_seed(edge, 2, true, _r()), 2, "no friendly seed: the neutral class")
	assert_eq(AssistPolicy.select_run_seed(edge, 1, true, _r()), 1)
	var none := _bias_level(0, 24, 4242, 30, {"enabled": true, "seeds": [{"seed": 1, "rate": 0.10}, {"seed": 2, "rate": 0.90}]})
	assert_eq(AssistPolicy.select_run_seed(none, 1, true, _r()), 4242)
	var p := AssistPolicy.plan(lv, 5, true, _r())
	assert_eq([p["assist"], p["run_seed"]], [3, 104])
	var q := AssistPolicy.plan(lv, 5, false, _r())
	assert_eq([q["assist"], q["run_seed"]], [0, 4242])


func test_t327_rate_rounding_is_pythons() -> void:
	# Python round() is half-to-even; rates are compared in integer 1e-4 units
	assert_eq(AssistPolicy._bp(0.62), 6200)
	assert_eq(AssistPolicy._bp(0.95), 9500)
	assert_eq(AssistPolicy._bp(0.00125), 12, "12.5 -> 12 (even)")
	assert_eq(AssistPolicy._bp(0.00375), 38, "37.5 -> 38 (even)")


# ------------------------------------------------------------------- T-328

func test_t328_attempt_record_fields_from_the_plan() -> void:
	var lv := _bias_level(0, 3, 4242, 999)
	var plan := AssistPolicy.plan(lv, 5, true, _r())
	plan["run_seed"] = 101   # as the reference test: Game(lv, seed=101, assist=3)
	var g := _game(lv, plan)
	assert_eq([g.assist, g.seed, g.moves_left, g.bias_extra], [3, 101, 4, 2])
	var prog := ProgressState.new([{"region": "t", "city": "t", "rounds": 1}])
	var att := AttemptService.new(prog, LivesService.new(EconomyConfig.load_default()))
	att.start(lv.id, plan, 1800000000)
	att.mark_lost()
	var e := att.leave_fail_screen(1800000000)
	assert_eq([e["assist"], e["run_seed"], e["effective_moves"], e["bias_extra"]], [3, 101, 4, 2])


# ------------------------------------------------------------------- T-329

func test_t329_toggle_off_equals_no_assist() -> void:
	var lv := _bias_level(0, 24, 4242, 40, {"enabled": true, "seeds": POOL})
	var p := AssistPolicy.plan(lv, 7, false, _r())
	assert_eq([p["assist"], p["run_seed"]], [0, 4242])
	assert_eq(_play(lv, p, 12), _play(_bias_level(0, 24, 4242, 40), {}, 12))


# ------------------------------------------------------- the sim.py plan table (single source of truth)

func test_assist_policy_and_meta_match_sim_plan_attempt_on_every_level() -> void:
	var levels: Dictionary = {}
	for entry in DataLoader.list_levels():
		var lv := DataLoader.load_level(entry["path"], _r())
		assert_true(lv.is_valid(), "%s: %s" % [lv.id, str(lv.errors)])
		levels[lv.id] = lv
	assert_eq(levels.size(), SIM_PLANS_ON.size(), "regenerate the table when a level is added")
	var n := 0
	for id: String in SIM_PLANS_ON:
		assert_true(levels.has(id), id)
		if not levels.has(id):
			continue
		var lv: LevelData = levels[id]
		var rows: Array = SIM_PLANS_ON[id]
		for streak in rows.size():
			var p := AssistPolicy.plan(lv, streak, true, _r())
			assert_eq([p["assist"], p["run_seed"], p["bias_extra"], p["moves"]], rows[streak], "%s streak %d" % [id, streak])
			var g := _game(lv, p)
			assert_eq([g.assist, g.seed, g.bias_extra, g.moves_left], rows[streak], "%s streak %d: core" % [id, streak])
			var o := AssistPolicy.plan(lv, streak, false, _r())
			assert_eq([o["assist"], o["run_seed"], o["bias_extra"], o["moves"]], SIM_PLANS_OFF[id], "%s streak %d off" % [id, streak])
			n += 1
	gut.p("plan table: %d (level, streak) rows x 2 switches" % n)


func test_meta_plan_attempt_reads_the_streak_and_the_switch() -> void:
	var dir := "user://test_spawn_bias_assist"
	var path := dir + "/save.json"
	SaveService.new(path).delete_all()
	var lv := DataLoader.load_level("res://data/levels/kakheti/sagarejo/round_07.json", _r())
	var m := Meta.create(path, FakeClock.new(1800000000), EconomyConfig.load_default(), _r(),
			[{"region": "kakheti", "city": "sagarejo", "rounds": 10}])
	for streak in 8:
		var p := m.plan_attempt(lv)
		assert_eq([p["assist"], p["run_seed"], p["bias_extra"], p["moves"]], SIM_PLANS_ON[lv.id][streak], "streak %d" % streak)
		m.progress.record_fail(lv.id)
	m.settings.assist_enabled = false
	var q := m.plan_attempt(lv)
	assert_eq([q["assist"], q["run_seed"], q["bias_extra"], q["moves"]], SIM_PLANS_OFF[lv.id])
	SaveService.new(path).delete_all()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))


# ---------------------------------------------------- data fingerprint (task 7, docs/tech/meta-layer.md)

func test_fingerprint_covers_goal_bias_and_spawn_bias_rules_not_the_pool() -> void:
	var base := DataFingerprint.of(_bias_level(1), _r())
	assert_ne(base, DataFingerprint.of(_bias_level(0), _r()), "goal_bias is level content the core reads")
	var r2 := _r().copy()
	r2.spawn_bias_max_lift_pp += 1
	assert_ne(base, DataFingerprint.of(_bias_level(1), r2), "spawn_bias.max_lift_pp")
	var r3 := _r().copy()
	r3.spawn_bias_min_need += 1
	assert_ne(base, DataFingerprint.of(_bias_level(1), r3), "spawn_bias.min_need")
	var pooled := _bias_level(1, 24, 4242, 30, {"enabled": true, "seeds": POOL})
	assert_eq(base, DataFingerprint.of(pooled, _r()), "a re-measured seed pool keeps open attempts")
	var r4 := _r().copy()
	r4.assist_extra_moves_pct += 5
	assert_eq(base, DataFingerprint.of(_bias_level(1), r4), "assist rules: the plan is frozen in the attempt")
	assert_ne(base, DataFingerprint.of(_bias_level(1, 25), _r()), "moves")
