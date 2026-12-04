class_name Board
extends RefCounted
## Grid of cells (match-rules §1). Holes, pieces, floor; run/square detection (§5).
## Coordinates: x right, y down, origin top-left. Pure logic.

var cols: int = 0
var rows: int = 0
## 1 = playable, 0 = hole (R-002). Index y * cols + x.
var playable: PackedByteArray = PackedByteArray()
## Piece or null per cell.
var pieces: Array[Piece] = []
## Floor layer hp per cell (R-003; M2 content, kept for the model).
var floor_hp: PackedInt32Array = PackedInt32Array()
## Playable cells in row-major order (cached).
var cells: Array[Vector2i] = []
## Per column: segments as Vector2i(y0, y1), top to bottom (R-006, cached).
var _segments: Array = []


func _init(p_cols: int = 0, p_rows: int = 0, mask: PackedByteArray = PackedByteArray()) -> void:
	cols = p_cols
	rows = p_rows
	if mask.is_empty():
		mask.resize(cols * rows)
		mask.fill(1)
	playable = mask
	pieces.resize(cols * rows)
	floor_hp.resize(cols * rows)
	_build_caches()


func _build_caches() -> void:
	cells.clear()
	for y in rows:
		for x in cols:
			if playable[y * cols + x] == 1:
				cells.append(Vector2i(x, y))
	_segments.clear()
	for x in cols:
		var segs: Array[Vector2i] = []
		var y := 0
		while y < rows:
			if playable[y * cols + x] == 1:
				var y0 := y
				while y + 1 < rows and playable[(y + 1) * cols + x] == 1:
					y += 1
				segs.append(Vector2i(y0, y))
			y += 1
		_segments.append(segs)


func clear_pieces() -> void:
	for i in pieces.size():
		pieces[i] = null


func in_grid(x: int, y: int) -> bool:
	return x >= 0 and x < cols and y >= 0 and y < rows


## In bounds and not a hole.
func is_playable(x: int, y: int) -> bool:
	return in_grid(x, y) and playable[y * cols + x] == 1


func at(x: int, y: int) -> Piece:
	if not in_grid(x, y):
		return null
	return pieces[y * cols + x]


func at_c(c: Vector2i) -> Piece:
	return at(c.x, c.y)


func put(c: Vector2i, p: Piece) -> void:
	pieces[c.y * cols + c.x] = p


func exchange(a: Vector2i, b: Vector2i) -> void:
	var ia := a.y * cols + a.x
	var ib := b.y * cols + b.x
	var tmp := pieces[ia]
	pieces[ia] = pieces[ib]
	pieces[ib] = tmp


func floor_at(c: Vector2i) -> int:
	return floor_hp[c.y * cols + c.x]


func set_floor(c: Vector2i, hp: int) -> void:
	floor_hp[c.y * cols + c.x] = hp


func segments(x: int) -> Array[Vector2i]:
	return _segments[x]


## Matchable kind at (x, y), or 0 (R-005: not crates, not color_burst, not empty; obstacles.md
## R-210 / R-230: not ingredients, not vined tiles).
func mk(x: int, y: int) -> int:
	if not in_grid(x, y):
		return 0
	var p := pieces[y * cols + x]
	if p == null or p.hp > 0 or p.special == "color_burst" or p.ing > 0 or p.vine:
		return 0
	return p.kind


## Would a piece of kind k at (x, y) complete a run >= 3 (or, if `squares`, a 2x2)?
## Used by the initial fill (R-021, squares always), safe refill (R-061) and re-roll (R-143).
func would_match(x: int, y: int, k: int, squares: bool) -> bool:
	if _line_len(x, y, k, 1, 0) >= 3 or _line_len(x, y, k, 0, 1) >= 3:
		return true
	if squares:
		for sx in [-1, 1]:
			for sy in [-1, 1]:
				if mk(x + sx, y) == k and mk(x, y + sy) == k and mk(x + sx, y + sy) == k:
					return true
	return false


## Is the piece at c part of a run (or square) right now? (R-033 swap test)
func match_at(c: Vector2i, squares: bool) -> bool:
	var k := mk(c.x, c.y)
	if k == 0:
		return false
	return would_match(c.x, c.y, k, squares)


func _line_len(x: int, y: int, k: int, dx: int, dy: int) -> int:
	var n := 1
	for s in [1, -1]:
		var cx: int = x + dx * s
		var cy: int = y + dy * s
		while mk(cx, cy) == k:
			n += 1
			cx += dx * s
			cy += dy * s
	return n


## R-040: all maximal runs >= 3. Horizontal (row-major) first, then vertical (column-major).
## Each run: {"dir": "h"|"v", "kind": int, "cells": Array[Vector2i]} (cells ascending).
func find_runs() -> Array[Dictionary]:
	var runs: Array[Dictionary] = []
	for y in rows:
		var x := 0
		while x < cols:
			var k := mk(x, y)
			if k != 0:
				var x2 := x
				while mk(x2 + 1, y) == k:
					x2 += 1
				if x2 - x + 1 >= 3:
					var cs: Array[Vector2i] = []
					for i in range(x, x2 + 1):
						cs.append(Vector2i(i, y))
					runs.append({"dir": "h", "kind": k, "cells": cs})
				x = x2 + 1
			else:
				x += 1
	for x in cols:
		var y := 0
		while y < rows:
			var k := mk(x, y)
			if k != 0:
				var y2 := y
				while mk(x, y2 + 1) == k:
					y2 += 1
				if y2 - y + 1 >= 3:
					var cs: Array[Vector2i] = []
					for j in range(y, y2 + 1):
						cs.append(Vector2i(x, j))
					runs.append({"dir": "v", "kind": k, "cells": cs})
				y = y2 + 1
			else:
				y += 1
	return runs


## R-040b: every 2x2 block of one matchable kind, by top-left cell row-major.
func find_squares() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for y in rows - 1:
		for x in cols - 1:
			var k := mk(x, y)
			if k != 0 and mk(x + 1, y) == k and mk(x, y + 1) == k and mk(x + 1, y + 1) == k:
				var cs: Array[Vector2i] = [Vector2i(x, y), Vector2i(x + 1, y), Vector2i(x, y + 1),
						Vector2i(x + 1, y + 1)]
				out.append({"dir": "s", "kind": k, "cells": cs})
	return out


## A match exists: a run >= 3, or (squares on, M2) a 2x2 square.
func has_match(squares: bool) -> bool:
	return not find_runs().is_empty() or (squares and not find_squares().is_empty())


## Playable cells with Chebyshev distance <= r from c, row-major (bomb area, R-055 clipped).
func square(c: Vector2i, r: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(c.y - r, c.y + r + 1):
		for x in range(c.x - r, c.x + r + 1):
			if is_playable(x, y):
				out.append(Vector2i(x, y))
	return out


## Playable cells of row y, left to right.
func row_cells(y: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for x in cols:
		if is_playable(x, y):
			out.append(Vector2i(x, y))
	return out


## Playable cells of column x, top to bottom.
func col_cells(x: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in rows:
		if is_playable(x, y):
			out.append(Vector2i(x, y))
	return out


func clone() -> Board:
	var b := Board.new()
	b.cols = cols
	b.rows = rows
	b.playable = playable
	b.floor_hp = floor_hp.duplicate()
	b.cells = cells
	b._segments = _segments
	b.pieces.resize(pieces.size())
	for i in pieces.size():
		b.pieces[i] = pieces[i].clone() if pieces[i] != null else null
	return b


## Debug/test text form, same tokens as the Python reference's ascii().
func ascii() -> PackedStringArray:
	var out := PackedStringArray()
	for y in rows:
		var row := PackedStringArray()
		for x in cols:
			var p := at(x, y)
			if not is_playable(x, y):
				row.append(".")
			elif p == null:
				row.append("_")
			elif p.is_crate():
				row.append("c%d" % p.hp)
			elif p.ing > 0:
				row.append("i%d" % p.ing)
			elif p.special == "color_burst":
				row.append("*")
			else:
				var t := str(p.kind)
				match p.special:
					"line_h": t += "H"
					"line_v": t += "V"
					"bomb": t += "B"
					"falcon": t += "F"
				if p.locked:
					t += "!"
				if p.vine:
					t += "~"
				row.append(t)
		out.append(" ".join(row))
	return out


static func row_major_less(a: Vector2i, b: Vector2i) -> bool:
	return a.y < b.y or (a.y == b.y and a.x < b.x)
