class_name ProgressState
extends RefCounted
## The journey (owner spec §1): pointer (region, city, round) = the next round to play, per-level
## best results and the per-level consecutive fail streak (the assist input, m2-specs R-320).
## Losing never moves the pointer back; the first win of the pointer round advances it; replays
## keep the best result. The journey order is regions.json (cities in order, `rounds` each).

## Ordered journey: [{region, city, rounds}]
var journey: Array[Dictionary] = []
var region: String = ""
var city: String = ""
var round_num: int = 1
var journey_complete: bool = false
## level_id -> {"stars": int, "best_score": int, "wins": int, "attempts": int, "fail_streak": int}
var levels: Dictionary = {}
## "region.city" keys / region ids completed at least once (first-completion grants, album).
var cities_done: Array[String] = []
var regions_done: Array[String] = []


func _init(p_journey: Array[Dictionary] = []) -> void:
	journey = p_journey
	if not journey.is_empty():
		region = journey[0]["region"]
		city = journey[0]["city"]
		round_num = 1


## The journey from regions.json (DataLoader.read_json(DataLoader.REGIONS_PATH)).
static func journey_from_regions(d: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for reg in d.get("regions", []):
		for c in reg.get("cities", []):
			out.append({"region": str(reg["id"]), "city": str(c["id"]), "rounds": int(c.get("rounds", 0))})
	return out


static func make_level_id(p_region: String, p_city: String, p_round: int) -> String:
	return "%s.%s.%02d" % [p_region, p_city, p_round]


## {"region", "city", "round"} or {} when the id is malformed.
static func parse_level_id(level_id: String) -> Dictionary:
	var parts := level_id.split(".")
	if parts.size() != 3 or not parts[2].is_valid_int():
		return {}
	return {"region": parts[0], "city": parts[1], "round": int(parts[2])}


func pointer_id() -> String:
	return make_level_id(region, city, round_num)


## Position of a level in the journey (0-based over all rounds), -1 if not in the journey.
func ordinal(level_id: String) -> int:
	var p := parse_level_id(level_id)
	if p.is_empty():
		return -1
	var base := 0
	for c in journey:
		if c["region"] == p["region"] and c["city"] == p["city"]:
			if p["round"] < 1 or p["round"] > int(c["rounds"]):
				return -1
			return base + int(p["round"]) - 1
		base += int(c["rounds"])
	return -1


func is_unlocked(level_id: String) -> bool:
	var o := ordinal(level_id)
	if o < 0:
		return false
	return journey_complete or o <= ordinal(pointer_id())


func record(level_id: String) -> Dictionary:
	if not levels.has(level_id):
		levels[level_id] = {"stars": 0, "best_score": 0, "wins": 0, "attempts": 0, "fail_streak": 0}
	return levels[level_id]


func fail_streak(level_id: String) -> int:
	return int(levels[level_id]["fail_streak"]) if levels.has(level_id) else 0


func stars(level_id: String) -> int:
	return int(levels[level_id]["stars"]) if levels.has(level_id) else 0


func best_score(level_id: String) -> int:
	return int(levels[level_id]["best_score"]) if levels.has(level_id) else 0


## Attempt number for the next start (1-based) and the counter bump.
func begin_attempt(level_id: String) -> int:
	var r := record(level_id)
	r["attempts"] = int(r["attempts"]) + 1
	return int(r["attempts"])


func record_fail(level_id: String) -> void:
	var r := record(level_id)
	r["fail_streak"] = int(r["fail_streak"]) + 1


## A win: best result kept, streak reset, pointer advanced if this was the pointer round.
## Returns {"advanced": bool, "city_completed": String ("" or "region.city", first time only),
## "region_completed": String ("" or region id, first time only), "first_win": bool}.
func record_win(level_id: String, score: int, p_stars: int) -> Dictionary:
	var r := record(level_id)
	var first_win := int(r["wins"]) == 0
	r["wins"] = int(r["wins"]) + 1
	r["fail_streak"] = 0
	r["stars"] = maxi(int(r["stars"]), p_stars)
	r["best_score"] = maxi(int(r["best_score"]), score)
	var out := {"advanced": false, "city_completed": "", "region_completed": "", "first_win": first_win}
	var o := ordinal(level_id)
	if o >= 0 and not journey_complete and o == ordinal(pointer_id()):
		_advance()
		out["advanced"] = true
	var p := parse_level_id(level_id)
	var c := _city_entry(p.get("region", ""), p.get("city", ""))
	if not c.is_empty() and int(p["round"]) == int(c["rounds"]):
		var key := "%s.%s" % [p["region"], p["city"]]
		if not cities_done.has(key):
			cities_done.append(key)
			out["city_completed"] = key
			if _region_done(str(p["region"])) and not regions_done.has(str(p["region"])):
				regions_done.append(str(p["region"]))
				out["region_completed"] = str(p["region"])
	return out


func to_dict() -> Dictionary:
	return {"pointer": {"region": region, "city": city, "round": round_num},
			"journey_complete": journey_complete, "levels": levels.duplicate(true),
			"cities_done": Array(cities_done), "regions_done": Array(regions_done)}


## Defensive load. A pointer that is not in the journey (data renamed) falls back to the first
## level; the per-level records are kept.
func load_dict(d: Dictionary) -> void:
	var p := SafeRead.to_dict(d.get("pointer"))
	var pid := make_level_id(SafeRead.get_str(p, "region"), SafeRead.get_str(p, "city"),
			SafeRead.get_int(p, "round", 1))
	if not p.is_empty() and ordinal(pid) >= 0:
		region = SafeRead.get_str(p, "region")
		city = SafeRead.get_str(p, "city")
		round_num = SafeRead.get_int(p, "round", 1)
	journey_complete = SafeRead.get_bool(d, "journey_complete", false)
	levels = {}
	var lv := SafeRead.to_dict(d.get("levels"))
	for id in lv:
		if typeof(lv[id]) != TYPE_DICTIONARY:
			continue
		var src: Dictionary = lv[id]
		levels[str(id)] = {"stars": maxi(0, SafeRead.get_int(src, "stars")),
				"best_score": maxi(0, SafeRead.get_int(src, "best_score")),
				"wins": maxi(0, SafeRead.get_int(src, "wins")),
				"attempts": maxi(0, SafeRead.get_int(src, "attempts")),
				"fail_streak": maxi(0, SafeRead.get_int(src, "fail_streak"))}
	cities_done = _strings(d.get("cities_done", []))
	regions_done = _strings(d.get("regions_done", []))


func _advance() -> void:
	var o := ordinal(pointer_id()) + 1
	var base := 0
	for c in journey:
		var n := int(c["rounds"])
		if o < base + n:
			region = c["region"]
			city = c["city"]
			round_num = o - base + 1
			return
		base += n
	journey_complete = true


func _city_entry(p_region: String, p_city: String) -> Dictionary:
	for c in journey:
		if c["region"] == p_region and c["city"] == p_city:
			return c
	return {}


func _region_done(p_region: String) -> bool:
	for c in journey:
		if c["region"] == p_region and not cities_done.has("%s.%s" % [c["region"], c["city"]]):
			return false
	return true


static func _strings(v: Variant) -> Array[String]:
	var out: Array[String] = []
	if typeof(v) == TYPE_ARRAY:
		for s in v:
			if typeof(s) == TYPE_STRING:
				out.append(s)
	return out
