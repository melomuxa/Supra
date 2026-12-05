class_name AdButton
extends Button
## A rewarded-ad button (docs/ux/m3-screens.md §1, §7): an ad badge (`ui.ad.label`) inside the
## button left of the label, a spinner while the ad loads (label and width unchanged), a 10 s load
## timeout. It only shows state; Meta decides eligibility (R-327: never reads the assist).

## The 10 s load timeout elapsed: the owner cancels the pending ad and shows `ui.ad.failed`.
signal timed_out

var loading: bool = false

var _inner: HBoxContainer
var _text: Label
var _spinner: Spinner
var _timer: Timer


## `width` = the button's width, so the wrapping label gets its height at once.
func setup(label_text: String, width: float) -> AdButton:
	text = ""
	custom_minimum_size = Vector2(width, UiTokens.num("adButtonMinHeight"))
	size_flags_horizontal = Control.SIZE_FILL
	var pad := UiTokens.num("popupGap")
	_inner = HBoxContainer.new()
	_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inner.add_theme_constant_override("separation", int(pad * 0.67))
	_inner.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_inner)
	var badge := _badge()
	_inner.add_child(badge)
	_text = UiTheme.label(label_text, "fontButton", true, "colorTextOnPrimary")
	_text.name = "Label"
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.custom_minimum_size.x = maxf(0.0, width - 2.0 * pad - badge.get_combined_minimum_size().x
			- float(_inner.get_theme_constant("separation")))
	_inner.add_child(_text)
	_spinner = Spinner.new()
	_spinner.custom_minimum_size = Vector2(UiTokens.num("adBadgeIcon"), UiTokens.num("adBadgeIcon"))
	_spinner.visible = false
	_spinner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inner.add_child(_spinner)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(func() -> void: timed_out.emit())
	add_child(_timer)
	_inner.anchor_right = 1.0
	_inner.anchor_bottom = 1.0
	_inner.offset_left = pad
	_inner.offset_right = -pad
	_inner.offset_top = pad
	_inner.offset_bottom = -pad
	_text.minimum_size_changed.connect(_refit)
	_refit()
	_refit.call_deferred()
	return self


func _badge() -> PanelContainer:
	var b := PanelContainer.new()
	b.name = "AdBadge"
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiTokens.color("colorSurface")
	sb.set_border_width_all(UiTokens.i("adBadgeBorder"))
	sb.border_color = UiTokens.color("colorBorder")
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(2)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	b.add_theme_stylebox_override("panel", sb)
	b.custom_minimum_size.y = UiTokens.num("adBadgeMinHeight")
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 4)
	b.add_child(row)
	var icon := AdIcon.new()   # PLACEHOLDER_ad_icon: a play triangle
	icon.name = "PLACEHOLDER_ad_icon"
	icon.custom_minimum_size = Vector2(UiTokens.num("adBadgeIcon"), UiTokens.num("adBadgeIcon"))
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var l := UiTheme.label(I18n.t("ui.ad.label"), "fontCaption", true, "colorTextPrimary")
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(l)
	return b


## Spinner on, button disabled, 10 s timeout armed; off clears all of it.
func set_loading(on: bool) -> void:
	if on == loading:
		return
	loading = on
	disabled = on
	_spinner.visible = on
	if on:
		_timer.start(UiTokens.num("adLoadingTimeoutMs") / 1000.0)
	else:
		_timer.stop()


## Offline / no ad ready: stays focusable (disabled look only), thick border, does nothing.
func set_unavailable(off: bool) -> void:
	disabled = off or loading
	var sb: StyleBox = get_theme_stylebox("disabled", "Button").duplicate()
	if sb is StyleBoxFlat:
		(sb as StyleBoxFlat).set_border_width_all(2 if off else 0)
		(sb as StyleBoxFlat).border_color = UiTokens.color("colorBorder")
	add_theme_stylebox_override("disabled", sb)
	_text.add_theme_color_override("font_color", UiTokens.color("colorTextSecondary") if disabled
			else UiTokens.color("colorTextOnPrimary"))


## The wrapping label decides the height: grow the button to fit it (min 56 pt).
func _refit() -> void:
	if _inner == null:
		return
	var pad := UiTokens.num("popupGap")
	custom_minimum_size.y = maxf(UiTokens.num("adButtonMinHeight"),
			_inner.get_combined_minimum_size().y + 2.0 * pad)


class Spinner extends Control:
	func _process(_dt: float) -> void:
		if visible:
			queue_redraw()

	func _draw() -> void:
		var t := Time.get_ticks_msec() / 1000.0
		var c := size * 0.5
		draw_arc(c, size.x * 0.5 - 1.5, t * TAU, t * TAU + PI * 1.4, 12,
				UiTokens.color("colorTextOnPrimary"), 2.0)


class AdIcon extends Control:
	func _draw() -> void:
		var s := size
		draw_colored_polygon(PackedVector2Array([Vector2(s.x * 0.2, s.y * 0.1),
				Vector2(s.x * 0.9, s.y * 0.5), Vector2(s.x * 0.2, s.y * 0.9)]),
				UiTokens.color("colorTextPrimary"))
