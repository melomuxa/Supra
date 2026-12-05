class_name AssistPolicy
extends RefCounted
## DDA assist, help only (docs/design/m2-specs.md §3, R-320..R-329). Pure functions of the
## per-level fail streak, the level's `assist` block and rules.json `assist`; no RNG, no ads,
## no state. The meta layer computes a plan once at attempt start and freezes it (R-321).
## Bit-exact port of docs/design/tools/sim.py `assist_level`, `select_run_seed`, `plan_attempt`
## (tests: test_meta_assist.gd, incl. a table of sim.py results). The moves / bias maths is shared
## with the core (SpawnBias), so the plan and the game can never disagree.

## rules.json for the one-argument hint_idle_ms(level) the UI calls.
static var _default_rules: RulesConfig = null

## R-321: the highest level whose threshold the streak reaches (monotone by construction).
static func assist_level(fail_streak: int, cfg: RulesConfig) -> int:
	var lvl := 0
	for i in cfg.assist_thresholds.size():
		if fail_streak >= cfg.assist_thresholds[i]:
			lvl = i
	return lvl


## R-323: assist_extra for the spawn bias (the core caps the combined value, R-314/R-315).
static func assist_bias_extra(level: int, cfg: RulesConfig) -> int:
	return SpawnBias.assist_extra(level, cfg)


static func top_level(cfg: RulesConfig) -> int:
	return cfg.assist_thresholds.size() - 1


## R-322: bonus moves, top level only: ceil(base × pct / 100) capped (integers only).
static func extra_moves(base_moves: int, level: int, cfg: RulesConfig) -> int:
	return SpawnBias.assist_moves(base_moves, level, cfg)


## R-322: idle time before the hint shows, by assist level (view-only constant from rules.json
## assist.hint_idle_ms_by_level; R-145 stays pure). The UI calls hint_idle_ms(plan["assist"]);
## `cfg` defaults to res://data/rules.json.
static func hint_idle_ms(level: int, cfg: RulesConfig = null) -> int:
	if cfg == null:
		if _default_rules == null:
			_default_rules = DataLoader.load_rules()
		cfg = _default_rules
	if level < 0 or level >= cfg.assist_hint_idle_ms.size():
		return cfg.hint_idle_ms
	return cfg.assist_hint_idle_ms[level]


## Is the assist active for this level and player (R-325 level switch, R-329 player switch)?
static func is_active(lv: LevelData, player_assist_on: bool, cfg: RulesConfig) -> bool:
	if not cfg.has_assist or not lv.assist_enabled:
		return false
	return player_assist_on or not cfg.assist_player_toggle


## R-325: the run seed. Streak 0 (first attempt, or after a win) = file seed. A retry picks
## eligible[(fail_streak − 1) mod len] in file order: the neutral class (|rate − median| ≤ band)
## at A0, the friendly class (rate ≥ median + min lift) at A1+; an empty friendly class uses the
## neutral one (never a harder seed than A0), an empty neutral class the file seed. No pool or
## assist off = file seed.
static func select_run_seed(lv: LevelData, fail_streak: int, player_assist_on: bool, cfg: RulesConfig) -> int:
	if fail_streak <= 0 or lv.assist_seeds.is_empty() or not is_active(lv, player_assist_on, cfg):
		return lv.seed
	var eligible: Array[int] = []
	if assist_level(fail_streak, cfg) > 0:
		eligible = friendly_seeds(lv, cfg)
	if eligible.is_empty():
		eligible = neutral_seeds(lv, cfg)
	if eligible.is_empty():
		return lv.seed
	return eligible[(fail_streak - 1) % eligible.size()]


## Seeds within ±neutral_band_pts of the median rate, in file order.
static func neutral_seeds(lv: LevelData, cfg: RulesConfig) -> Array[int]:
	var out: Array[int] = []
	var med2 := _median2_bp(lv)
	for e in lv.assist_seeds:
		if absi(2 * _bp(e["rate"]) - med2) <= 2 * cfg.assist_neutral_band_pts * 100:
			out.append(int(e["seed"]))
	return out


## Seeds at least friendly_min_lift_pts above the median rate, in file order.
static func friendly_seeds(lv: LevelData, cfg: RulesConfig) -> Array[int]:
	var out: Array[int] = []
	var med2 := _median2_bp(lv)
	for e in lv.assist_seeds:
		if 2 * _bp(e["rate"]) - med2 >= 2 * cfg.assist_friendly_min_lift_pts * 100:
			out.append(int(e["seed"]))
	return out


## The full frozen plan for one attempt (R-321, R-324 replay fields), = sim.py plan_attempt plus
## what Game(level, seed, assist) derives from it:
## {assist, run_seed, base_seed, assist_extra (R-323), bias_extra (effective e, R-315: author
## goal_bias + assist_extra, capped), moves (effective), assist_moves, hint_idle_ms}.
## Pass it as is to Match3Game.start(lv, -1, plan).
static func plan(lv: LevelData, fail_streak: int, player_assist_on: bool, cfg: RulesConfig) -> Dictionary:
	var a := assist_level(fail_streak, cfg) if is_active(lv, player_assist_on, cfg) else 0
	var bonus := extra_moves(lv.moves, a, cfg)
	var ax := assist_bias_extra(a, cfg)
	return {"assist": a, "run_seed": select_run_seed(lv, fail_streak, player_assist_on, cfg),
			"base_seed": lv.seed, "assist_extra": ax,
			"bias_extra": SpawnBias.effective_extra(lv.goal_bias_extra, ax, cfg),
			"moves": lv.moves + bonus, "assist_moves": bonus, "hint_idle_ms": hint_idle_ms(a, cfg)}


## Rate as integer basis points (0.62 -> 6200), so the bands compare exactly. Python's round()
## (half to even), like the reference's int(round(rate * 10000)).
static func _bp(rate: Variant) -> int:
	var f := float(rate) * 10000.0
	var fl := floorf(f)
	if f - fl == 0.5:
		return int(fl) if int(fl) % 2 == 0 else int(fl) + 1
	return roundi(f)


## Twice the median in basis points (stays an integer for an even count).
static func _median2_bp(lv: LevelData) -> int:
	var rates: Array[int] = []
	for e in lv.assist_seeds:
		rates.append(_bp(e["rate"]))
	rates.sort()
	var n := rates.size()
	@warning_ignore("integer_division")
	var mid := n / 2
	if n % 2 == 1:
		return 2 * rates[mid]
	return rates[mid - 1] + rates[mid]
