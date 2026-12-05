class_name SettingsScreen
extends Control
## S13 Settings (docs/ux/m3-screens.md §4): sound, music, haptics, reduce motion, text size,
## and the assist switch. Values live in `Meta.settings` and are saved by `Meta.set_setting`.
## If a save fails the toggle goes back to its old position and a toast is requested.
## Rows: label (wraps, never truncated) + state word + switch; optional description under the label.

signal closed
## A setting changed and was saved (Main applies reduce motion / text size).
signal changed(key: String)
signal toast_requested(text: String)

var meta: Meta

var _col: VBoxContainer
var _switches: Dictionary = {}
var _size_buttons: Dictionary = {}


func setup(p_meta: Meta) -> SettingsScreen:
	meta = p_meta
	name = "SettingsScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	return self


## Rebuilds all rows (a text size change re-lays the whole sheet).
func _build() -> void:
	for c in get_children():
		c.queue_free()
	_switches.clear()
	_size_buttons.clear()
	var bg := ColorRect.new()
	bg.color = UiTokens.color("colorBackground")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := UiTokens.i("screenMarginX")
	margin.add_theme_constant_override("margin_left", m)
	margin.add_theme_constant_override("margin_right", m)
	margin.name = "SafeMargin"
	SafeArea.apply_margins(margin, m)
	if not tree_entered.is_connected(_refresh_safe_area):
		tree_entered.connect(_refresh_safe_area)
	add_child(margin)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", UiTokens.i("popupGap"))
	margin.add_child(outer)
	var head := VBoxContainer.new()   # Back above the title: a long Georgian title never fights it
	head.add_theme_constant_override("separation", 0)
	outer.add_child(head)
	var back := UiTheme.button(I18n.t("ui.back"), "buttonMediumHeight")
	back.name = "Back"
	back.custom_minimum_size.x = 0
	back.autowrap_mode = TextServer.AUTOWRAP_OFF
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func() -> void: closed.emit())
	head.add_child(back)
	var title := UiTheme.label(I18n.t("ui.settings"), "fontTitle", true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	_col = VBoxContainer.new()
	_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_col.add_theme_constant_override("separation", 0)
	scroll.add_child(_col)
	_row_toggle("sound", "ui.settings.sound")
	_row_toggle("music", "ui.settings.music")
	_row_toggle("haptics", "ui.settings.haptics")
	_row_toggle("reduce_motion", "ui.settings.reduce_motion")
	_row_text_size()
	_row_toggle("assist_enabled", "ui.settings.assist", "ui.settings.assist.desc")


func _row_box() -> VBoxContainer:
	var row := VBoxContainer.new()
	row.custom_minimum_size.y = UiTokens.num("settingsRowMinHeight")
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 2)
	_col.add_child(row)
	return row


func _row_toggle(key: String, label_key: String, desc_key: String = "") -> void:
	var row := _row_box()
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", UiTokens.i("popupGap"))
	row.add_child(line)
	var l := UiTheme.label(I18n.t(label_key), "fontBody", false)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.x = 80.0
	line.add_child(l)
	var state := UiTheme.label("", "fontCaption", false, "colorTextSecondary")
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	state.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	state.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.add_child(state)
	var sw := ToggleSwitch.new()
	sw.name = "Toggle_%s" % key
	sw.on = bool(meta.settings.to_dict()[key])
	state.text = I18n.t("ui.on") if sw.on else I18n.t("ui.off")
	sw.tooltip_text = I18n.t(label_key)
	line.add_child(sw)
	if desc_key != "":
		var d := UiTheme.label(I18n.t(desc_key), "fontCaption", false, "colorTextSecondary")
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(d)
	row.add_child(HSeparator.new())
	_switches[key] = sw
	sw.toggled.connect(func(v: bool) -> void:
		_apply(key, v, sw, state))


func _row_text_size() -> void:
	var row := _row_box()
	var l := UiTheme.label(I18n.t("ui.settings.text_size"), "fontBody", false)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(l)
	# stacked, not side by side: a Georgian option never breaks mid-word, at any text size
	var seg := VBoxContainer.new()
	seg.name = "TextSize"
	seg.add_theme_constant_override("separation", 4)
	row.add_child(seg)
	var group := ButtonGroup.new()
	var current := meta.settings.text_size
	for sz in SettingsState.TEXT_SIZES:
		var b := UiTheme.button(I18n.t("ui.settings.text_size.%s" % sz), "buttonMediumHeight")
		b.name = "Size_%s" % sz
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size.x = 0
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_pressed_no_signal(sz == current)
		_style_segment(b, sz == current)
		b.pressed.connect(_apply_size.bind(sz))
		seg.add_child(b)
		_size_buttons[sz] = b
	row.add_child(HSeparator.new())


func _style_segment(b: Button, selected: bool) -> void:
	for st in ["normal", "hover", "pressed"]:
		var src := b.get_theme_stylebox(st, "Button")
		if src is StyleBoxFlat:
			var box: StyleBoxFlat = src.duplicate()
			box.bg_color = UiTokens.color("colorPrimary") if selected else UiTokens.color("colorSecondary")
			box.set_border_width_all(4 if selected else 1)
			box.border_color = UiTokens.color("colorBorder")
			b.add_theme_stylebox_override(st, box)
	var fc := UiTokens.color("colorTextOnPrimary") if selected else UiTokens.color("colorTextPrimary")
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, fc)


func _apply(key: String, v: bool, sw: ToggleSwitch, state: Label) -> void:
	var old: Variant = meta.settings.to_dict()[key]
	meta.set_setting(key, v)
	if not meta.last_save_ok:
		meta.set_setting(key, old)   # the toggle goes back; the retry may fail too, state stays coherent
		sw.on = bool(old)
		toast_requested.emit(I18n.t("ui.error.save_retry"))
		return
	state.text = I18n.t("ui.on") if v else I18n.t("ui.off")
	changed.emit(key)


func _apply_size(sz: String) -> void:
	var old := meta.settings.text_size
	meta.set_setting("text_size", sz)
	if not meta.last_save_ok:
		meta.set_setting("text_size", old)
		toast_requested.emit(I18n.t("ui.error.save_retry"))
		return
	changed.emit("text_size")
	# Main re-applies the scale and calls rebuild(); a standalone sheet restyles itself
	for k in _size_buttons:
		_style_segment(_size_buttons[k], k == sz)


func rebuild() -> void:
	_build()


func switch_for(key: String) -> ToggleSwitch:
	return _switches.get(key)


func size_button(sz: String) -> Button:
	return _size_buttons.get(sz)


func _refresh_safe_area() -> void:
	var margin := get_node_or_null("SafeMargin") as MarginContainer
	if margin != null:
		SafeArea.apply_margins(margin, UiTokens.i("screenMarginX"))
