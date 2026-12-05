class_name UiToast
extends Label
## One-line toast (docs/ux/m3-screens.md §7: components.toast / resumeToast). Never takes input.

var _tween: Tween = null


func _init() -> void:
	uppercase = false
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.0
	add_theme_font_size_override("font_size", UiTokens.i("fontBody"))
	add_theme_color_override("font_color", UiTokens.color("colorTextOnPrimary"))
	var bg := StyleBoxFlat.new()
	bg.bg_color = UiTokens.color("colorPrimary")
	bg.set_corner_radius_all(UiTokens.i("radiusLg"))
	bg.content_margin_left = UiTokens.num("screenMarginX")
	bg.content_margin_right = UiTokens.num("screenMarginX")
	bg.content_margin_top = UiTokens.num("popupGap")
	bg.content_margin_bottom = UiTokens.num("popupGap")
	add_theme_stylebox_override("normal", bg)


## Shows `msg` for `ms` milliseconds (default the toast token), fading out unless reduce motion.
func show_text(msg: String, ms: int = -1) -> void:
	text = msg
	if _tween != null:
		_tween.kill()
	modulate.a = 1.0
	var dur := (ms if ms >= 0 else UiTokens.i("toastDurationMs")) / 1000.0
	_tween = create_tween()
	_tween.tween_interval(dur)
	if GameData.motion.reduce_motion:
		_tween.tween_property(self, "modulate:a", 0.0, 0.0)
	else:
		_tween.tween_property(self, "modulate:a", 0.0, GameData.motion.sec("score_popup.ms"))


func is_showing() -> bool:
	return modulate.a > 0.01


## Bottom-centre placement inside a parent of `area` size, `lift` above its bottom edge.
func place(area: Vector2, lift: float) -> void:
	var margin := UiTokens.num("screenMarginX")
	var w := minf(UiTokens.num("popupMaxWidth"), area.x - 2.0 * margin)
	size = Vector2(w, 0.0)
	position = Vector2((area.x - w) * 0.5, area.y - lift - UiTokens.num("buttonLargeHeight"))
