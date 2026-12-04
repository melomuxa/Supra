class_name MatchFinder
extends RefCounted
## R-040..R-043: runs (+ squares when specials are on) -> groups -> shape. Pure logic.
## M1: no special is created whatever the shape (`special` and `spawn` stay null);
## spawn-cell selection (R-045..R-047) arrives with specials in M2.


## Returns groups ordered by first cell (row-major), each:
## {group_id, kind, cells: Array[Vector2i] row-major, runs, shape, special: null, spawn: null}.
static func find_groups(board: Board, squares: bool) -> Array[Dictionary]:
	var items: Array[Dictionary] = board.find_runs()
	if squares:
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
		var has_sq := false
		var longest := 0
		var runs: Array[Dictionary] = []
		for it in all_rs:
			var dir: String = it["dir"]
			if dir == "s":
				has_sq = true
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
		var shape := "line3"
		if longest >= 5:
			shape = "line5"
		elif has_h and has_v:
			shape = "cross"
		elif longest == 4:
			shape = "line4"
		elif has_sq:
			shape = "square"
		groups.append({"kind": int(all_rs[0]["kind"]), "cells": cells, "runs": runs,
				"shape": shape, "special": null, "spawn": null})
	groups.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return Board.row_major_less(a["cells"][0], b["cells"][0]))
	for i in groups.size():
		groups[i]["group_id"] = i
	return groups


static func _find(parent: Array[int], i: int) -> int:
	while parent[i] != i:
		parent[i] = parent[parent[i]]
		i = parent[i]
	return i
