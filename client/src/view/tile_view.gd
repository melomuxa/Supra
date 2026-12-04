class_name TileView
extends Node2D
## One piece on screen. PLACEHOLDER_ art: a distinct shape AND colour per kind
## (ViewDefaults.PLACEHOLDER_TILE_*), until the painter's sprites arrive (M5).
## Geometry is built once in setup(); _draw only runs on redraw, never per frame.

var piece_id: int = 0
var kind: int = 0
var selected: bool = false:
	set(v):
		selected = v
		queue_redraw()

var _points: PackedVector2Array = PackedVector2Array()
var _outline: PackedVector2Array = PackedVector2Array()
var _radius: float = 0.0
var _shape: String = "circle"
var _fill: Color = Color.WHITE
var _outline_color: Color = Color.BLACK
var _outline_w: float = 2.0
var _selected_w: float = 4.0


func setup(p_id: int, p_kind: int, size: float, outline_color: Color, outline_w: float,
		selected_w: float) -> void:
	piece_id = p_id
	_outline_color = outline_color
	_outline_w = outline_w
	_selected_w = selected_w
	_radius = size * 0.5
	set_kind(p_kind)


func set_kind(p_kind: int) -> void:
	kind = p_kind
	_shape = ViewDefaults.PLACEHOLDER_TILE_SHAPES.get(kind, "circle")
	_fill = Color(ViewDefaults.PLACEHOLDER_TILE_COLORS.get(kind, "#FFFFFF"))
	_points = _shape_points(_shape, _radius)
	_outline = _points.duplicate()
	if not _outline.is_empty():
		_outline.append(_outline[0])
	queue_redraw()


func _draw() -> void:
	var w := _selected_w if selected else _outline_w
	if _shape == "circle":
		draw_circle(Vector2.ZERO, _radius * 0.92, _fill)
		draw_arc(Vector2.ZERO, _radius * 0.92, 0.0, TAU, 40, _outline_color, w, true)
	else:
		draw_colored_polygon(_points, _fill)
		draw_polyline(_outline, _outline_color, w, true)


static func _shape_points(shape: String, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	match shape:
		"square":
			var s := r * 0.8
			pts = PackedVector2Array([Vector2(-s, -s), Vector2(s, -s), Vector2(s, s), Vector2(-s, s)])
		"triangle":
			pts = _regular(3, r, -PI / 2.0)
			for i in pts.size():
				pts[i].y += r * 0.15
		"diamond":
			pts = _regular(4, r, -PI / 2.0)
		"hexagon":
			pts = _regular(6, r * 0.95, 0.0)
		"star":
			for i in 10:
				var a := -PI / 2.0 + i * PI / 5.0
				var rr := r if i % 2 == 0 else r * 0.45
				pts.append(Vector2(cos(a), sin(a)) * rr)
	return pts


static func _regular(n: int, r: float, start: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := start + i * TAU / n
		pts.append(Vector2(cos(a), sin(a)) * r)
	return pts
