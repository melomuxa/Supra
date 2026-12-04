class_name Goals
extends RefCounted
## Goal helpers (match-rules §10). A goal is a Dictionary:
## {type, target|kind+count|blocker+count, progress, done}. M1 ships the score goal;
## collect_tile is exercised by tests; clear_blocker targets are counted for the M2 model.


static func make(level_goals: Array[Dictionary], board: Board) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for gd in level_goals:
		var g: Dictionary = gd.duplicate()
		g["progress"] = 0
		g["done"] = false
		out.append(g)
	finalize_targets(out, board)
	return out


## R-025: clear_blocker goals without count take it from the initial board.
static func finalize_targets(goals: Array[Dictionary], board: Board) -> void:
	for g in goals:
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


static func target(g: Dictionary) -> int:
	return int(g["target"]) if g["type"] == "score" else int(g["count"])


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
