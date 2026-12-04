class_name MatchFinder
extends RefCounted
## R-040..R-048: runs (+ squares when specials are on) -> groups -> shape, special, spawn cell.
## Pure logic. With specials off (M1) no special is created whatever the shape (`special` and
## `spawn` stay null) and squares are not matches.

const NO_CELL := Vector2i(-1, -1)


## Returns groups ordered by first cell (row-major), each:
## {group_id, kind, cells: Array[Vector2i] row-major, runs, squares, shape,
##  special: String or null, spawn: Vector2i or null}.
## `swap_from`/`swap_to` are the swapped cells for step 1 of a swap (R-045), else NO_CELL.
static func find_groups(board: Board, specials: bool, swap_from: Vector2i = NO_CELL,
		swap_to: Vector2i = NO_CELL) -> Array[Dictionary]:
	var items: Array[Dictionary] = board.find_runs()
	if specials:
		items.append_array(board.find_squares())
	var parent: Array[int] = []
	parent.resize(items.size())
	for i in items.size():
		parent[i] = i
	var owner: Dictionary = {}
	for i in items.size():
		for c in items[i]["cells"]:
			if owner.has(c):
				var ra := _find(parent, i)
				var rb := _find(parent, int(owner[c]))
				parent[ra] = rb
			else:
				owner[c] = i
	var comps: Dictionary = {}
	var comp_order: Array[int] = []
	for i in items.size():
		var r := _find(parent, i)
		if not comps.has(r):
			comps[r] = []
			comp_order.append(r)
		(comps[r] as Array).append(items[i])
	var groups: Array[Dictionary] = []
	for r in comp_order:
		var all_rs: Array = comps[r]
		var seen: Dictionary = {}
		var cells: Array[Vector2i] = []
		var has_h := false
		var has_v := false
		var longest := 0
		var runs: Array[Dictionary] = []
		var squares: Array[Dictionary] = []
		for it in all_rs:
			var dir: String = it["dir"]
			if dir == "s":
				squares.append(it)
			else:
				runs.append(it)
				longest = maxi(longest, (it["cells"] as Array).size())
				if dir == "h":
					has_h = true
				else:
					has_v = true
			for c in it["cells"]:
				if not seen.has(c):
					seen[c] = true
					cells.append(c)
		cells.sort_custom(Board.row_major_less)
		# R-042 overlap resolution: 5-line > L/T > 4-line > 2x2 > 3
		var shape := "line3"
		var special: Variant = null
		if longest >= 5:
			shape = "line5"
			special = Piece.BURST
		elif has_h and has_v:
			shape = "cross"
			special = Piece.BOMB
		elif longest == 4:
			shape = "line4"
			var horiz := true
			for run in runs:
				if (run["cells"] as Array).size() == 4:
					horiz = run["dir"] == "h"
					break
			# perpendicular to the run
			special = Piece.LINE_V if horiz else Piece.LINE_H
		elif not squares.is_empty():
			shape = "square"
			special = Piece.FALCON
		if not specials:
			special = null
		var spawn: Variant = null
		if special != null:
			spawn = _spawn_cell(board, runs, squares, cells, str(special), swap_from, swap_to)
		groups.append({"kind": int(all_rs[0]["kind"]), "cells": cells, "runs": runs,
				"squares": squares, "shape": shape, "special": special, "spawn": spawn})
	groups.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return Board.row_major_less(a["cells"][0], b["cells"][0]))
	for i in groups.size():
		groups[i]["group_id"] = i
	return groups


## R-045..R-047. Returns a Vector2i, or null when every group cell is locked.
static func _spawn_cell(board: Board, runs: Array[Dictionary], squares: Array[Dictionary],
		cells: Array[Vector2i], special: String, swap_from: Vector2i, swap_to: Vector2i) -> Variant:
	var pref := NO_CELL
	if swap_to != NO_CELL:
		for c in [swap_to, swap_from]:
			if cells.has(c):
				pref = c
				break
	if pref == NO_CELL:
		# R-046: horizontal runs before vertical, then by first cell row-major
		var ordered: Array[Dictionary] = runs.duplicate()
		ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var da := 0 if a["dir"] == "h" else 1
			var db := 0 if b["dir"] == "h" else 1
			if da != db:
				return da < db
			return Board.row_major_less(a["cells"][0], b["cells"][0]))
		match special:
			Piece.BURST:
				var best: Array = []
				for run in ordered:
					var cs: Array = run["cells"]
					if cs.size() >= 5 and (best.is_empty() or cs.size() > best.size()):
						best = cs
				pref = best[(best.size() - 1) / 2]
			Piece.BOMB:
				var hs: Dictionary = {}
				for run in runs:
					if run["dir"] == "h":
						for c in run["cells"]:
							hs[c] = true
				var both: Array[Vector2i] = []
				for run in runs:
					if run["dir"] == "v":
						for c in run["cells"]:
							if hs.has(c) and not both.has(c):
								both.append(c)
				both.sort_custom(Board.row_major_less)
				pref = both[0]
			Piece.FALCON:
				var first: Vector2i = squares[0]["cells"][0]
				for sq in squares:
					if Board.row_major_less(sq["cells"][0], first):
						first = sq["cells"][0]
				pref = first
			_:
				for run in ordered:
					if (run["cells"] as Array).size() == 4:
						pref = run["cells"][1]
						break
	if not board.at_c(pref).locked:
		return pref
	# R-047: nearest unlocked group cell (Manhattan), ties row-major
	var best_c: Variant = null
	var best_d := 0
	for c in cells:
		if board.at_c(c).locked:
			continue
		var d := absi(c.x - pref.x) + absi(c.y - pref.y)
		if best_c == null or d < best_d:
			best_c = c
			best_d = d
	return best_c


static func _find(parent: Array[int], i: int) -> int:
	while parent[i] != i:
		parent[i] = parent[parent[i]]
		i = parent[i]
	return i
