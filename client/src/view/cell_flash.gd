class_name CellFlash
extends Node2D
## PLACEHOLDER_ effect: highlights a set of board cells once (drawn on creation, faded by a tween).

var _rects: Array[Rect2] = []
var _color: Color = Color.WHITE
var _edge: Color = Color.TRANSPARENT
var _edge_w: float = 0.0


## `cells`: Vector2i or [x, y] entries.
func setup(cells: Array, pitch: float, color: Color) -> void:
	_color = color
	var inset := pitch * 0.06
	for v in cells:
		var c := Vector2i(int(v[0]), int(v[1])) if typeof(v) == TYPE_ARRAY else (v as Vector2i)
		_rects.append(Rect2(Vector2(c.x * pitch + inset, c.y * pitch + inset),
				Vector2(pitch - 2.0 * inset, pitch - 2.0 * inset)))
	queue_redraw()


## Optional frame around every cell (e.g. the Grapevine telegraph).
func set_outline(color: Color, width: float) -> void:
	_edge = color
	_edge_w = width
	queue_redraw()


func _draw() -> void:
	for r in _rects:
		draw_rect(r, _color)
		if _edge_w > 0.0:
			draw_rect(r, _edge, false, _edge_w)
