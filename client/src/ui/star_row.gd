class_name StarRow
extends Control
## Three stars (earned = filled, others = outline). Drawn, so no glyph/font dependency.

var stars: int = 0:
	set(v):
		stars = v
		queue_redraw()


func _draw() -> void:
	var r := minf(size.y * 0.45, size.x / 8.0)
	var gap := r * 2.4
	var cx := size.x * 0.5
	var fill := UiTokens.color("colorPrimary")
	var line := UiTokens.color("colorBorder")
	for i in 3:
		var c := Vector2(cx + (i - 1) * gap, size.y * 0.5)
		var pts := PackedVector2Array()
		for k in 10:
			var a := -PI / 2.0 + k * PI / 5.0
			pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.45))
		if i < stars:
			draw_colored_polygon(pts, fill)
		pts.append(pts[0])
		draw_polyline(pts, line, UiTokens.num("tileOutline"), true)
