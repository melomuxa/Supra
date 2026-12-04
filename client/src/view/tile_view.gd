class_name TileView
extends Node2D
## One piece on screen. PLACEHOLDER_ art: a distinct shape AND colour per kind
## (ViewDefaults.PLACEHOLDER_TILE_*), until the painter's sprites arrive (M5).
## M2: special markers are shape overlays (colour-blind safe), crates show hp as pips, a lock
## draws a padlock. Geometry is built in set_piece(); _draw only runs on redraw, never per frame.
## M2 wave 2: an ingredient (River Cobblestone) is a grey pebble with 1..3 notches (= item), a
## Grapevine draws a leafy net over the covered tile.

var piece_id: int = 0
var kind: int = 0
## "" or line_h / line_v / bomb / color_burst / falcon (match-rules §8).
var special: String = ""
## > 0 => crate with that hp.
var hp: int = 0
var locked: bool = false
## Ingredient item 1..3 (0 = not an ingredient).
var ing: int = 0
var vine: bool = false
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
var _ink: Color = Color.WHITE
var _edge: Color = Color.BLACK
## Overlay polygons (special marker), each drawn filled with ink and outlined with edge.
var _overlay: Array[PackedVector2Array] = []
## Grapevine geometry (built once per size): tendril polylines and leaf polygons.
var _vine_lines: Array[PackedVector2Array] = []
var _vine_leaves: Array[PackedVector2Array] = []


func setup(p_id: int, p_kind: int, size: float, outline_color: Color, outline_w: float,
		selected_w: float, p_special: String = "", p_hp: int = 0, p_locked: bool = false,
		p_ing: int = 0, p_vine: bool = false) -> void:
	piece_id = p_id
	_outline_color = outline_color
	_outline_w = outline_w
	_selected_w = selected_w
	_radius = size * 0.5
	_ink = Color(ViewDefaults.PLACEHOLDER_MARKER_INK)
	_edge = Color(ViewDefaults.PLACEHOLDER_MARKER_EDGE)
	_build_vine(_radius)
	set_piece(p_kind, p_special, p_hp, p_locked, p_ing, p_vine)


func set_kind(p_kind: int) -> void:
	set_piece(p_kind, special, hp, locked, ing, vine)


func set_special(p_special: String) -> void:
	set_piece(kind, p_special, hp, locked, ing, vine)


func set_vine(p_vine: bool) -> void:
	vine = p_vine
	queue_redraw()


func set_hp(p_hp: int) -> void:
	hp = p_hp
	queue_redraw()


func set_locked(p_locked: bool) -> void:
	locked = p_locked
	queue_redraw()


func set_piece(p_kind: int, p_special: String, p_hp: int, p_locked: bool, p_ing: int = 0,
		p_vine: bool = false) -> void:
	kind = p_kind
	special = p_special
	hp = p_hp
	locked = p_locked
	ing = p_ing
	vine = p_vine
	_shape = ViewDefaults.PLACEHOLDER_TILE_SHAPES.get(kind, "circle")
	_fill = Color(ViewDefaults.PLACEHOLDER_TILE_COLORS.get(kind, "#FFFFFF"))
	if hp > 0:
		_shape = "square"
		_fill = Color(ViewDefaults.PLACEHOLDER_CRATE_FILL)
	elif ing > 0:
		_shape = "pebble"
		_fill = Color(ViewDefaults.PLACEHOLDER_INGREDIENT_FILL)
	_points = _shape_points(_shape, _radius)
	_outline = _closed(_points)
	_overlay = _marker(special, _radius)
	queue_redraw()


func _draw() -> void:
	var w := _selected_w if selected else _outline_w
	if special == Piece.BURST:
		_draw_wheel(w)
	elif _shape == "circle":
		draw_circle(Vector2.ZERO, _radius * 0.92, _fill)
		draw_arc(Vector2.ZERO, _radius * 0.92, 0.0, TAU, 40, _outline_color, w, true)
	else:
		draw_colored_polygon(_points, _fill)
		draw_polyline(_outline, _outline_color, w, true)
	var m: Dictionary = ViewDefaults.MARKER
	var edge_w: float = m["edge_w"]
	if special == Piece.BOMB:
		# Qvevri Bomb: a thick ring inside the tile
		var ring_w: float = _radius * float(m["ring_w"])
		draw_arc(Vector2.ZERO, _radius * 0.62, 0.0, TAU, 32, _edge, ring_w + 2.0 * edge_w, true)
		draw_arc(Vector2.ZERO, _radius * 0.62, 0.0, TAU, 32, _ink, ring_w, true)
	for poly in _overlay:
		draw_colored_polygon(poly, _ink)
		draw_polyline(_closed(poly), _edge, edge_w, true)
	if hp > 0:
		_draw_crate(edge_w)
	if ing > 0:
		_draw_ingredient(edge_w)
	if locked:
		_draw_lock(edge_w)
	if vine:
		_draw_vine(edge_w)


## River Cobblestone placeholder: `ing` notches across the pebble tell the items apart.
func _draw_ingredient(edge_w: float) -> void:
	var edge := Color(ViewDefaults.PLACEHOLDER_INGREDIENT_EDGE)
	var gap := _radius * 0.32
	var x0 := -gap * (ing - 1) * 0.5
	var h := _radius * 0.32
	for i in ing:
		var x := x0 + i * gap
		draw_line(Vector2(x, -h), Vector2(x, h), _ink, edge_w * 4.0, true)
		draw_line(Vector2(x, -h), Vector2(x, h), edge, edge_w * 2.0, true)


## Grapevine placeholder: ONE curved tendril up the left side of the tile ending in a curl, with
## leaves pointing into the tile. No crossing strokes anywhere (cultural rule on
## `obstacle.grapevine`: no cross-shaped vine). Colour-blind safe: a light halo under a dark stem
## and dark-outlined leaves read on every tile colour; the shape is the cue, not the green.
func _draw_vine(edge_w: float) -> void:
	var ink := Color(ViewDefaults.PLACEHOLDER_VINE_INK)
	var leaf := Color(ViewDefaults.PLACEHOLDER_VINE_LEAF)
	for line in _vine_lines:
		draw_polyline(line, _ink, edge_w * 5.0, true)
		draw_polyline(line, ink, edge_w * 3.0, true)
	for poly in _vine_leaves:
		var outline := _closed(poly)
		draw_polyline(outline, _ink, edge_w * 3.0, true)
		draw_colored_polygon(poly, leaf)
		draw_polyline(outline, ink, edge_w * 1.5, true)


## Vine geometry (tile radius r): a stem from the lower left up the left edge (gentle S, never
## doubling back), a shrinking-radius spiral curl at its top (a spiral cannot cross itself), and
## 3 teardrop leaves attached on the stem's right side, below the curl (nothing overlaps).
func _build_vine(r: float) -> void:
	_vine_lines = []
	_vine_leaves = []
	var stem := PackedVector2Array()
	var n := 10
	for i in n + 1:
		var t := float(i) / n
		stem.append(Vector2(-0.62 * r + sin(t * PI) * 0.1 * r, lerpf(0.78, -0.42, t) * r))
	var end := stem[n]
	var curl_r := 0.22 * r
	var centre := end + Vector2(curl_r, 0.0)
	var steps := 14
	for i in range(1, steps + 1):
		var t := float(i) / steps
		var a := PI + t * 1.55 * PI
		stem.append(centre + Vector2(cos(a), sin(a)) * curl_r * (1.0 - 0.6 * t))
	_vine_lines.append(stem)
	for k: int in [1, 4, 7]:   # below the curl and 0.36 r apart, so nothing overlaps
		var base := stem[k]
		var tip := base + Vector2(0.5, 0.12) * r
		var mid := (base + tip) * 0.5
		var nrm := (tip - base).orthogonal().normalized() * 0.15 * r
		_vine_leaves.append(PackedVector2Array([base, mid + nrm, tip, mid - nrm]))


## Do any two non-adjacent segments of the vine strokes cross? (tests; must stay false)
func vine_strokes_cross() -> bool:
	var segs: Array[PackedVector2Array] = []
	for line in _vine_lines:
		for i in line.size() - 1:
			segs.append(PackedVector2Array([line[i], line[i + 1]]))
	for i in segs.size():
		for j in range(i + 2, segs.size()):
			if Geometry2D.segment_intersects_segment(segs[i][0], segs[i][1], segs[j][0], segs[j][1]) != null:
				return true
	return false


func _draw_wheel(w: float) -> void:
	# Feast Tamada (color_burst): a six-colour wheel with a star in the middle
	var r := _radius * 0.92
	var n := ViewDefaults.PLACEHOLDER_TILE_COLORS.size()
	for i in n:
		var a0 := -PI / 2.0 + i * TAU / n
		var a1 := a0 + TAU / n
		var pts := PackedVector2Array([Vector2.ZERO])
		for k in 7:
			var a := lerpf(a0, a1, k / 6.0)
			pts.append(Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(pts, Color(ViewDefaults.PLACEHOLDER_TILE_COLORS[i + 1]))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, _outline_color, w, true)
	var star := _shape_points("star", _radius * 0.5)
	draw_colored_polygon(star, _ink)
	draw_polyline(_closed(star), _edge, ViewDefaults.MARKER["edge_w"], true)


func _draw_crate(edge_w: float) -> void:
	var s := _radius * 0.8
	var plank := Color(ViewDefaults.PLACEHOLDER_CRATE_PLANK)
	draw_line(Vector2(-s, -s), Vector2(s, s), plank, edge_w * 2.0, true)
	draw_line(Vector2(s, -s), Vector2(-s, s), plank, edge_w * 2.0, true)
	var pr: float = _radius * float(ViewDefaults.MARKER["pip_r"])
	var gap := pr * 2.6
	var x0 := -gap * (hp - 1) * 0.5
	for i in hp:
		var c := Vector2(x0 + i * gap, s * 0.62)
		draw_circle(c, pr + edge_w, _edge)
		draw_circle(c, pr, _ink)


func _draw_lock(edge_w: float) -> void:
	var bw: float = _radius * float(ViewDefaults.MARKER["lock_w"])
	var body := Rect2(Vector2(_radius * 0.92 - bw, _radius * 0.92 - bw * 0.8), Vector2(bw, bw * 0.8))
	var fill := Color(ViewDefaults.PLACEHOLDER_LOCK_FILL)
	var shackle_c := Vector2(body.position.x + bw * 0.5, body.position.y)
	draw_arc(shackle_c, bw * 0.3, PI, TAU, 12, _ink, edge_w * 3.0, true)
	draw_arc(shackle_c, bw * 0.3, PI, TAU, 12, fill, edge_w * 1.5, true)
	draw_rect(body.grow(edge_w), _ink)
	draw_rect(body, fill)


## Overlay polygons of a special marker (centre (0,0), radius r).
static func _marker(sp: String, r: float) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var m: Dictionary = ViewDefaults.MARKER
	match sp:
		Piece.LINE_H:
			out.append(_arrow_bar(r, float(m["bar_half_w"]) * r, float(m["arrow"]) * r, false))
		Piece.LINE_V:
			out.append(_arrow_bar(r, float(m["bar_half_w"]) * r, float(m["arrow"]) * r, true))
		Piece.FALCON:
			# Mimino: two swept wings (a wide chevron)
			var w: float = float(m["wing_w"]) * r
			var span := r * 0.78
			out.append(PackedVector2Array([Vector2(-span, -r * 0.2), Vector2(0, r * 0.25),
					Vector2(span, -r * 0.2), Vector2(span, -r * 0.2 + w * 1.6),
					Vector2(0, r * 0.25 + w * 1.6), Vector2(-span, -r * 0.2 + w * 1.6)]))
	return out


## A double-headed arrow along x (or y when `vertical`).
static func _arrow_bar(r: float, hw: float, head: float, vertical: bool) -> PackedVector2Array:
	var half_len := r * 0.8
	var pts := PackedVector2Array([
		Vector2(-half_len, 0), Vector2(-half_len + head, -head * 0.9), Vector2(-half_len + head, -hw),
		Vector2(half_len - head, -hw), Vector2(half_len - head, -head * 0.9), Vector2(half_len, 0),
		Vector2(half_len - head, head * 0.9), Vector2(half_len - head, hw), Vector2(-half_len + head, hw),
		Vector2(-half_len + head, head * 0.9)])
	if vertical:
		for i in pts.size():
			pts[i] = Vector2(pts[i].y, pts[i].x)
	return pts


static func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out := pts.duplicate()
	if not out.is_empty():
		out.append(out[0])
	return out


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
		"pebble":
			for i in 14:
				var a := i * TAU / 14.0
				pts.append(Vector2(cos(a) * r * 0.9, sin(a) * r * 0.66 + r * 0.06))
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
