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
