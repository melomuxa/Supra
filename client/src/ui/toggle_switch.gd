class_name ToggleSwitch
extends Button
## On/off switch for Settings (components.toggle: track 52 x 32, 48 pt hit area). State is shown by
## the knob position AND by the word `ui.on` / `ui.off` next to the track, never by colour alone.
## (The UX spec puts the word inside the track; Georgian "ჩართულია" does not fit in 52 pt, so the
## row shows it beside the track - proposal to UX in the report.)

var on: bool = false:
	set(v):
		on = v
		set_pressed_no_signal(v)
		queue_redraw()


func _init() -> void:
	toggle_mode = true
	flat = true
	var hit := UiTokens.num("toggleHit")
	custom_minimum_size = Vector2(UiTokens.num("toggleTrackWidth") + 8.0, hit)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(st, StyleBoxEmpty.new())
	toggled.connect(func(v: bool) -> void:
		on = v)


func _draw() -> void:
	var tw := UiTokens.num("toggleTrackWidth")
	var th := UiTokens.num("toggleTrackHeight")
	var rect := Rect2((size.x - tw) * 0.5, (size.y - th) * 0.5, tw, th)
	var box := StyleBoxFlat.new()
	box.bg_color = UiTokens.color("colorPrimary") if on else UiTokens.color("colorSecondary")
	box.set_corner_radius_all(int(th * 0.5))
	box.border_color = UiTokens.color("colorBorder")
	box.set_border_width_all(2)
	draw_style_box(box, rect)
	var kr := th * 0.5 - 4.0
	var kx := rect.end.x - th * 0.5 if on else rect.position.x + th * 0.5
	draw_circle(Vector2(kx, rect.position.y + th * 0.5), kr,
			UiTokens.color("colorSurface") if on else UiTokens.color("colorBorder"))
