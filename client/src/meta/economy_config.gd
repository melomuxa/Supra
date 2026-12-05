class_name EconomyConfig
extends RefCounted
## Typed view of client/data/economy.json (designer-owned). Like RulesConfig: a missing key is a
## data error (see `errors`); values are never invented here.

const PATH := "res://data/economy.json"
const NO_CAP := -1
const PERIOD_LOCAL := "local_calendar_day"
const PERIOD_UTC := "utc_day"

var lives_max: int = 0
var regen_minutes: int = 0
var ad_extra_moves: int = 0
var ad_extra_moves_per_round: int = 0
var ad_life_amount: int = 0
var ad_life_only_below_max: bool = true
## NO_CAP when the file says null.
var ad_life_daily_cap: int = NO_CAP
## "local_calendar_day" (the device's day, the designer's default) or "utc_day".
var ad_life_cap_period: String = PERIOD_LOCAL
var booster_cap: int = 0
## grant key -> {"whip": int, "wind": int, "once": String ("true" | "per_city" | "per_region")}
var grants: Dictionary = {}
var errors: PackedStringArray = PackedStringArray()


static func load_default() -> EconomyConfig:
	var e := EconomyConfig.from_dict(DataLoader.read_json(PATH))
	for msg in e.errors:
		push_error(msg)
	return e


static func from_dict(d: Dictionary) -> EconomyConfig:
	var e := EconomyConfig.new()
	e.lives_max = e._int(d, "lives.max")
	e.regen_minutes = e._int(d, "lives.regen_minutes")
	e.ad_extra_moves = e._int(d, "ads.extra_moves.moves")
	e.ad_extra_moves_per_round = e._int(d, "ads.extra_moves.per_round")
	e.ad_life_amount = e._int(d, "ads.free_life.lives")
	var below: Variant = e._at(d, "ads.free_life.only_when_below_max")
	e.ad_life_only_below_max = not (typeof(below) == TYPE_BOOL and not below)
	var cap: Variant = e._at(d, "ads.free_life.daily_cap", true)
	e.ad_life_daily_cap = NO_CAP if cap == null else SafeRead.to_int(cap, NO_CAP)
	var fl := SafeRead.to_dict(SafeRead.to_dict(d.get("ads")).get("free_life"))
	if fl.has("daily_cap_period"):
		e.ad_life_cap_period = SafeRead.get_str(fl, "daily_cap_period")
		if e.ad_life_cap_period != PERIOD_LOCAL and e.ad_life_cap_period != PERIOD_UTC:
			e.errors.append("economy.json: ads.free_life.daily_cap_period must be %s or %s" % [PERIOD_LOCAL, PERIOD_UTC])
	e.booster_cap = e._int(d, "boosters.inventory_cap")
	var g: Variant = e._at(d, "boosters.grants")
	if typeof(g) == TYPE_DICTIONARY:
		for key in g:
			var entry := SafeRead.to_dict(g[key])
			var once: Variant = entry.get("once", true)
			e.grants[str(key)] = {"whip": SafeRead.get_int(entry, "whip"), "wind": SafeRead.get_int(entry, "wind"),
					"once": "true" if typeof(once) == TYPE_BOOL and once else SafeRead.to_str(once)}
	if e.lives_max < 1:
		e.errors.append("economy.json: lives.max must be >= 1")
	if e.regen_minutes < 1:
		e.errors.append("economy.json: lives.regen_minutes must be >= 1")
	return e


## The "+5 moves" number lives in rules.json (`ad_extra_moves`, read by the core); economy.json
## mirrors it. Meta calls this so the core's value is the one used everywhere.
func adopt_rules(r: RulesConfig) -> void:
	ad_extra_moves = r.ad_extra_moves


func is_valid() -> bool:
	return errors.is_empty()


func regen_seconds() -> int:
	return regen_minutes * 60


func _at(d: Dictionary, path: String, null_ok: bool = false) -> Variant:
	var cur: Variant = d
	for part in path.split("."):
		if typeof(cur) != TYPE_DICTIONARY or not (cur as Dictionary).has(part):
			errors.append("economy.json: missing key '%s'" % path)
			return null
		cur = (cur as Dictionary)[part]
	if cur == null and not null_ok:
		errors.append("economy.json: '%s' is null" % path)
	return cur


func _int(d: Dictionary, path: String) -> int:
	var v: Variant = _at(d, path)
	return 0 if v == null else SafeRead.to_int(v)
