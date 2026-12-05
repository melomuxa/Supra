class_name RulesConfig
extends RefCounted
## Typed view of client/data/rules.json (every number of match-rules.md).
## There are no defaults here on purpose: a missing key is a data error (see `errors`).

var rules_version: String = ""
var feature_specials: bool = false
var feature_boosters: bool = false
var feature_blockers: bool = false
var min_dim: int = 0
var max_cols: int = 0
var max_rows: int = 0
var pool_min: int = 0
var pool_max: int = 0
var crate_max_hp: int = 0
var bomb_radius: int = 0
var bomb_bomb_radius: int = 0
var line_bomb_half_width: int = 0
var falcon_falcon_targets: int = 0
var whip_crate_damage: int = 0
var floor_max_hp: int = 0
var ad_extra_moves: int = 0
var hint_idle_ms: int = 0
var score_piece: int = 0
var score_crate_destroyed: int = 0
var score_floor_removed: int = 0
var score_lock_removed: int = 0
var score_leftover_move: int = 0
var cascade_step_pct: int = 0
var cascade_cap_pct: int = 0
var weights_min: int = 0
var weights_max: int = 0
var shuffle_max_attempts: int = 0
var initial_board_max_attempts: int = 0
var rng_warmup_discards: int = 0
var rng_zero_seed_replacement: int = 0
var rng_misc_seed_xor: int = 0
var rng_range_shift: int = 0
var cascade_step_limit: int = 0
## obstacles.md (Grapevine R-235/R-244, cut score R-238, ingredients R-217).
var vine_cap_default: int = 0
var vine_cap_max_pct: int = 0
var vine_cut_score: int = 0
var ingredient_max_on_board_default: int = 0
## m2-specs.md §2 `spawn_bias` and §3 `assist` (optional blocks: when absent the safe default is
## "no bias, no assist", A0 only; when present they are validated).
var has_spawn_bias: bool = false
var spawn_bias_extra_max: int = 0
var spawn_bias_min_need: int = 0
var spawn_bias_max_lift_pp: int = 0
var has_assist: bool = false
## thresholds[i] = the minimum fail_streak for assist level i (starts with 0, ascending).
var assist_thresholds: Array[int] = [0]
var assist_bias_extra: Array[int] = [0]
var assist_extra_moves_pct: int = 0
var assist_extra_moves_cap: int = 0
## Per assist level; empty = hint_idle_ms at every level.
var assist_hint_idle_ms: Array[int] = []
var assist_friendly_min_lift_pts: int = 0
var assist_neutral_band_pts: int = 0
var assist_max_total_lift_pts: int = 0
var assist_player_toggle: bool = true
var errors: PackedStringArray = PackedStringArray()


static func from_dict(d: Dictionary) -> RulesConfig:
	var r := RulesConfig.new()
	r.rules_version = str(r._get_path(d, "rules_version"))
	r.feature_specials = r._get_path(d, "features.specials") == true
	r.feature_boosters = r._get_path(d, "features.boosters") == true
	r.feature_blockers = r._get_path(d, "features.blockers") == true
	r.min_dim = r._int(d, "board.min_dim")
	r.max_cols = r._int(d, "board.max_cols")
	r.max_rows = r._int(d, "board.max_rows")
	r.pool_min = r._int(d, "tile_pool.min")
	r.pool_max = r._int(d, "tile_pool.max")
	r.crate_max_hp = r._int(d, "crate_max_hp")
	r.bomb_radius = r._int(d, "bomb_radius")
	r.bomb_bomb_radius = r._int(d, "bomb_bomb_radius")
	r.line_bomb_half_width = r._int(d, "line_bomb_half_width")
	r.falcon_falcon_targets = r._int(d, "falcon_falcon_targets")
	r.whip_crate_damage = r._int(d, "whip_crate_damage")
	r.floor_max_hp = r._int(d, "floor_max_hp")
	r.ad_extra_moves = r._int(d, "ad_extra_moves")
	r.hint_idle_ms = r._int(d, "hint_idle_ms")
	r.score_piece = r._int(d, "score.piece")
	r.score_crate_destroyed = r._int(d, "score.crate_destroyed")
	r.score_floor_removed = r._int(d, "score.floor_removed")
	r.score_lock_removed = r._int(d, "score.lock_removed")
	r.score_leftover_move = r._int(d, "score.leftover_move")
	r.cascade_step_pct = r._int(d, "score.cascade_step_pct")
	r.cascade_cap_pct = r._int(d, "score.cascade_cap_pct")
	r.weights_min = r._int(d, "weights.min")
	r.weights_max = r._int(d, "weights.max")
	r.shuffle_max_attempts = r._int(d, "shuffle_max_attempts")
	r.initial_board_max_attempts = r._int(d, "initial_board_max_attempts")
	r.rng_warmup_discards = r._int(d, "rng.warmup_discards")
	r.rng_zero_seed_replacement = r._int(d, "rng.zero_seed_replacement")
	r.rng_misc_seed_xor = r._int(d, "rng.misc_seed_xor")
	r.rng_range_shift = r._int(d, "rng.range_shift")
	r.cascade_step_limit = r._int(d, "cascade_step_limit")
	r.vine_cap_default = r._int(d, "obstacles.vine_cap_default")
	r.vine_cap_max_pct = r._int(d, "obstacles.vine_cap_max_pct")
	r.vine_cut_score = r._int(d, "obstacles.vine_cut_score")
	r.ingredient_max_on_board_default = r._int(d, "obstacles.ingredient_max_on_board_default")
	r._parse_assist(d)
	var algo: Variant = r._get_path(d, "rng.algorithm")
	if algo != null and str(algo) != "xorshift32":
		r.errors.append("rng.algorithm must be xorshift32")
	return r


func is_valid() -> bool:
	return errors.is_empty()


## A copy that tests may modify (e.g. T-084 sets shuffle_max_attempts = 0).
func copy() -> RulesConfig:
	var r := RulesConfig.new()
	for prop in get_property_list():
		if prop["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			r.set(prop["name"], get(prop["name"]))
	r.errors = errors.duplicate()
	return r


## A copy with the three milestone gates set from code (tests, golden replays, dev tools),
## like the Python reference's `Game(level, specials=...)`. rules.json itself is never changed.
func with_features(specials: bool, boosters: bool, blockers: bool) -> RulesConfig:
	var r := copy()
	r.feature_specials = specials
	r.feature_boosters = boosters
	r.feature_blockers = blockers
	return r


## The optional m2-specs blocks: absent = safe defaults (no error); present = every key required.
func _parse_assist(d: Dictionary) -> void:
	if typeof(d.get("spawn_bias")) == TYPE_DICTIONARY:
		has_spawn_bias = true
		spawn_bias_extra_max = _int(d, "spawn_bias.extra_max")
		spawn_bias_min_need = _int(d, "spawn_bias.min_need")
		spawn_bias_max_lift_pp = _int(d, "spawn_bias.max_lift_pp")
	if typeof(d.get("assist")) != TYPE_DICTIONARY:
		return
	has_assist = true
	assist_thresholds = _int_list(d, "assist.thresholds")
	assist_bias_extra = _int_list(d, "assist.bias_extra")
	assist_hint_idle_ms = _int_list(d, "assist.hint_idle_ms_by_level")
	assist_extra_moves_pct = _int(d, "assist.extra_moves_pct")
	assist_extra_moves_cap = _int(d, "assist.extra_moves_cap")
	assist_friendly_min_lift_pts = _int(d, "assist.friendly_min_lift_pts")
	assist_neutral_band_pts = _int(d, "assist.neutral_band_pts")
	assist_max_total_lift_pts = _int(d, "assist.max_total_lift_pts")
	var toggle: Variant = _get_path(d, "assist.player_toggle")
	assist_player_toggle = not (typeof(toggle) == TYPE_BOOL and not toggle)
	if assist_thresholds.is_empty() or assist_thresholds[0] != 0:
		errors.append("rules.json: assist.thresholds must start with 0")
	for i in range(1, assist_thresholds.size()):
		if assist_thresholds[i] <= assist_thresholds[i - 1]:
			errors.append("rules.json: assist.thresholds must be strictly ascending")
	if assist_bias_extra.size() != assist_thresholds.size() \
			or assist_hint_idle_ms.size() != assist_thresholds.size():
		errors.append("rules.json: assist.bias_extra / hint_idle_ms_by_level need one entry per level")
	if assist_thresholds.is_empty():
		assist_thresholds = [0]


func _int_list(d: Dictionary, path: String) -> Array[int]:
	var out: Array[int] = []
	var v: Variant = _get_path(d, path)
	if typeof(v) == TYPE_ARRAY:
		for x in v:
			out.append(int(x))
	elif v != null:
		errors.append("rules.json: '%s' must be a list" % path)
	return out


func _get_path(d: Dictionary, path: String) -> Variant:
	var cur: Variant = d
	for part in path.split("."):
		if typeof(cur) != TYPE_DICTIONARY or not (cur as Dictionary).has(part):
			errors.append("rules.json: missing key '%s'" % path)
			return null
		cur = (cur as Dictionary)[part]
	return cur


func _int(d: Dictionary, path: String) -> int:
	var v: Variant = _get_path(d, path)
	if v == null:
		return 0
	return int(v)
