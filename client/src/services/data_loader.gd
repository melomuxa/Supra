class_name DataLoader
extends RefCounted
## Reads the data files in res://data (JSON + the string-table CSV). No game logic.

const DATA_DIR := "res://data"
const RULES_PATH := "res://data/rules.json"
const REGIONS_PATH := "res://data/regions.json"
const TILES_PATH := "res://data/tiles.json"
const MOTION_PATH := "res://data/motion.json"
const STRINGS_PATH := "res://data/i18n/strings.csv"
## Optional copy of docs/ux/tokens.json inside the project (requested from ux-ui-designer).
const UX_TOKENS_PATH := "res://data/ux/tokens.json"


## Parsed JSON object, or {} (with an error logged) when missing or malformed.
static func read_json(path: String, quiet_if_missing: bool = false) -> Dictionary:
	if not FileAccess.file_exists(path):
		if not quiet_if_missing:
			push_error("data file missing: %s" % path)
		return {}
	var text := FileAccess.get_file_as_string(path)
	var json := JSON.new()
	if json.parse(text) != OK:
		push_error("%s: JSON error at line %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return {}
	if typeof(json.data) != TYPE_DICTIONARY:
		push_error("%s: top level must be an object" % path)
		return {}
	return json.data


static func load_rules() -> RulesConfig:
	var r := RulesConfig.from_dict(read_json(RULES_PATH))
	for e in r.errors:
		push_error(e)
	return r


static func level_path(region: String, city: String, round_num: int) -> String:
	return "%s/levels/%s/%s/round_%02d.json" % [DATA_DIR, region, city, round_num]


static func load_level(path: String, rules: RulesConfig) -> LevelData:
	var lv := LevelData.from_dict(read_json(path), rules)
	for e in lv.errors:
		push_error("%s: %s" % [path, e])
	return lv


## Level files that exist, in journey order (regions.json order, then round).
## Each entry: {region, city, round, path}.
static func list_levels() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var regions: Dictionary = read_json(REGIONS_PATH)
	for reg in regions.get("regions", []):
		for city in reg.get("cities", []):
			for r in range(1, int(city.get("rounds", 0)) + 1):
				var path := level_path(str(reg["id"]), str(city["id"]), r)
				if FileAccess.file_exists(path):
					out.append({"region": str(reg["id"]), "city": str(city["id"]), "round": r,
							"path": path})
	return out


## Minimal RFC-4180 CSV parser (quoted fields, "" escapes, commas/newlines inside quotes).
## Our own loader on purpose: Godot's CSV translation importer would treat `notes` as a locale.
static func parse_csv(text: String) -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	var row := PackedStringArray()
	var field := ""
	var in_quotes := false
	var i := 0
	var n := text.length()
	while i < n:
		var ch := text[i]
		if in_quotes:
			if ch == "\"":
				if i + 1 < n and text[i + 1] == "\"":
					field += "\""
					i += 1
				else:
					in_quotes = false
			else:
				field += ch
		else:
			if ch == "\"":
				in_quotes = true
			elif ch == ",":
				row.append(field)
				field = ""
			elif ch == "\n" or ch == "\r":
				if ch == "\r" and i + 1 < n and text[i + 1] == "\n":
					i += 1
				row.append(field)
				field = ""
				if not (row.size() == 1 and row[0] == ""):
					rows.append(row)
				row = PackedStringArray()
			else:
				field += ch
		i += 1
	if field != "" or not row.is_empty():
		row.append(field)
		rows.append(row)
	return rows
