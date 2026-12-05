class_name DataFingerprint
extends RefCounted
## A short hash of everything that changes how a stored command list replays: the level file
## content and the rules values the core reads. Stored with an attempt; a mismatch on resume means
## an app update changed the data, and the attempt is dropped as a free quit (bug 011).
## Included (M3): the level's spawn.goal_bias (`goal_bias_extra`) and rules.json `spawn_bias`
## (extra_max, min_need, max_lift_pp: the R-314 cap is applied per refill, so they change a replay).
## Not included: the assist data, i.e. the level's `assist` block (enabled + seed pool) and rules.json
## `assist` (thresholds, bias_extra, extra_moves_*, hint delays). The stored attempt freezes the plan
## that came out of them (run_seed, assist, bias_extra, assist_moves) and the resume replays with that
## plan, so an update that only re-measures the seed pool must not drop open attempts. UX hints and
## tutorial text ids are not included either.

## Properties that never change a replay.
const SKIP_PREFIXES: Array[String] = ["assist", "has_assist", "has_tutorial", "tutorial", "errors", "hint_idle"]


static func of(lv: LevelData, rules: RulesConfig) -> String:
	var text := "L{%s}R{%s}" % [_dump(lv), _dump(rules)]
	return text.sha256_text().substr(0, 16)


static func _dump(obj: Object) -> String:
	var parts: Array[String] = []
	for prop in obj.get_property_list():
		if not (int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var name: String = prop["name"]
		if _skipped(name):
			continue
		parts.append("%s=%s" % [name, str(obj.get(name))])
	parts.sort()
	return ";".join(parts)


static func _skipped(name: String) -> bool:
	for p in SKIP_PREFIXES:
		if name.begins_with(p):
			return true
	return false
