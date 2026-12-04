class_name SwipeInput
extends RefCounted
## Turns pointer gestures into swap requests: swipe (drag past a threshold) or tap-tap
## (select a tile, then tap an orthogonal neighbour). No engine input here, so it is testable.

const NONE := Vector2i(-1, -1)

var selected: Vector2i = NONE
var _down_cell: Vector2i = NONE
var _down_pos: Vector2 = Vector2.ZERO
var _swiped: bool = false


## Pointer pressed on a board cell (NONE if outside the board / on a hole).
func press(cell: Vector2i, pos: Vector2) -> void:
	_down_cell = cell
	_down_pos = pos
	_swiped = false
	if cell == NONE:
		selected = NONE


## Pointer moved. Returns [from, to] once the drag passes `threshold` px, else [].
func drag(pos: Vector2, threshold: float) -> Array:
	if _down_cell == NONE or _swiped:
		return []
	var d := pos - _down_pos
	if d.length() < threshold:
		return []
	_swiped = true
	selected = NONE
	var dir := Vector2i(int(signf(d.x)), 0) if absf(d.x) >= absf(d.y) else Vector2i(0, int(signf(d.y)))
	return [_down_cell, _down_cell + dir]


## Pointer released over `cell`. Returns [from, to] for a completed tap-tap, else [].
func release(cell: Vector2i) -> Array:
	var down := _down_cell
	_down_cell = NONE
	if _swiped or down == NONE or cell != down:
		return []
	if selected == NONE:
		selected = cell
		return []
	if selected == cell:
		selected = NONE
		return []
	if absi(selected.x - cell.x) + absi(selected.y - cell.y) == 1:
		var from := selected
		selected = NONE
		return [from, cell]
	selected = cell
	return []


func cancel() -> void:
	_down_cell = NONE
	selected = NONE
