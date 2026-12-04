class_name Goals
extends RefCounted
## Goal helpers (match-rules §10). A goal is a Dictionary:
## {type, target|kind+count|blocker+count|item?+count|max, progress, done}.
## obstacles.md §4 adds drop_ingredient (R-218), clear_blocker "vine" (R-242, `all` = the target
## grows with each spread) and vine_limit (R-243: a condition, progress = vines on the board).

const VINE_LIMIT := "vine_limit"
const DROP_INGREDIENT := "drop_ingredient"


## `schedule`: the level's ingredient spawn entries ({item, ...}); `vine_total`: vines on the
## initial board. Both feed the default targets (R-218, R-242).
static func make(level_goals: Array[Dictionary], board: Board, schedule: Array[Dictionary] = [],
		vine_total: int = 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for gd in level_goals:
		var g: Dictionary = gd.duplicate()
		g["progress"] = 0
		g["done"] = false
		out.append(g)
	finalize_targets(out, board, schedule, vine_total)
	return out


## R-025: clear_blocker goals without count take it from the initial board; R-218 / R-242 /
## R-243 for the obstacle goals (same order as the reference's _finalize_goal_targets).
static func finalize_targets(goals: Array[Dictionary], board: Board, schedule: Array[Dictionary] = [],
		vine_total: int = 0) -> void:
	for g in goals:
		if g["type"] == DROP_INGREDIENT and not g.has("count"):
			var n := 0
			for c in board.cells:
				var p := board.at_c(c)
				if p != null and p.ing > 0 and _item_matches(g, p.ing):
					n += 1
			for e in schedule:
				if _item_matches(g, int(e["item"])):
					n += 1
			g["count"] = n
		elif g["type"] == VINE_LIMIT:
			var v := 0
			for c in board.cells:
				var p := board.at_c(c)
				if p != null and p.vine:
					v += 1
			g["progress"] = v
			g["done"] = v <= int(g["max"])
		elif g["type"] == "clear_blocker" and g["blocker"] == "vine" and not g.has("count"):
			g["count"] = vine_total
			g["all"] = true
		if g["type"] == "clear_blocker" and not g.has("count"):
			var n := 0
			for c in board.cells:
				var p := board.at_c(c)
				match str(g["blocker"]):
					"floor":
						if board.floor_at(c) > 0:
							n += 1
					"crate":
						if p != null and p.is_crate():
							n += 1
					_:
						if p != null and p.locked:
							n += 1
			g["count"] = n


## A drop_ingredient goal without `item` counts every item.
static func _item_matches(g: Dictionary, item: int) -> bool:
	return not g.has("item") or int(g["item"]) == item


static func item_matches(g: Dictionary, item: int) -> bool:
	return _item_matches(g, item)


static func target(g: Dictionary) -> int:
	if g["type"] == VINE_LIMIT:
		return int(g["max"])
	return int(g["target"]) if g["type"] == "score" else int(g["count"])


## Capped at the target (goal_progress, level_lost). vine_limit's goal_progress is uncapped
## (R-243): the caller passes the raw progress for it.
static func current(g: Dictionary) -> int:
	return mini(int(g["progress"]), target(g))


static func all_done(goals: Array[Dictionary]) -> bool:
	if goals.is_empty():
		return false
	for g in goals:
		if not g["done"]:
			return false
	return true


## Snapshot for level_started (§14).
static func snapshot(goals: Array[Dictionary]) -> Array:
	var out: Array = []
	for g in goals:
		out.append(g.duplicate())
	return out
