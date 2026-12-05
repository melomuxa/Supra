class_name LevelList
extends Control
## Temporary dev level list (the map of Georgia replaces it in M4). Journey order from regions.json.
## M3: a pinned top bar with the Khinkali bar (tap at 0 opens S12) and the Settings gear; locked
## levels (`Meta.progress.is_unlocked`) are disabled. Debug builds only: dev buttons to unlock every
## level and to grant 2 Whip + 2 Wind (no booster tutorial level exists until M4, D-320).

signal level_chosen(index: int)
signal settings_requested
signal out_of_lives_requested
signal toast_requested(text: String)

const DEV_BOOSTERS := 2

var meta: Meta
var _bar: KhinkaliBar
var _rows: VBoxContainer
var _dev_buttons: Array[Button] = []


func setup(p_meta: Meta) -> LevelList:
	meta = p_meta
	return self


func _ready() -> void:
	name = "LevelList"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()


func _build() -> void:
	for c in get_children():
		c.queue_free()
	_dev_buttons.clear()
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
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", UiTokens.i("popupGap"))
	margin.add_child(col)
	# top bar (pinned): Khinkali bar left, gear right
	var top := HBoxContainer.new()
	top.name = "TopBar"
	top.custom_minimum_size.y = UiTokens.num("mapTopBarHeight")
	col.add_child(top)
	_bar = KhinkaliBar.new().setup(meta, false, true)
	_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.make_tappable()
	_bar.tapped.connect(_on_bar_tapped)
	_bar.gained.connect(func() -> void: toast_requested.emit(I18n.t("ui.khinkali.new")))
	top.add_child(_bar)
	var gear := GearButton.new()
	gear.pressed.connect(func() -> void: settings_requested.emit())
	gear.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(gear)
	var title := UiTheme.label(I18n.t("title"), "fontHeadline", true)
	title.custom_minimum_size.y = UiTokens.num("hudTopBarHeight")
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	col.add_child(title)
	if OS.is_debug_build():
		col.add_child(_dev_row())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", UiTokens.i("popupGap"))
	scroll.add_child(_rows)
	_fill_rows()


## Debug builds only. English labels are deliberate: these buttons are not in release builds.
func _dev_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "DevRow"
	row.add_theme_constant_override("separation", UiTokens.i("popupGap"))
	var unlock := UiTheme.button("DEV: unlock all", "buttonMediumHeight")
	unlock.name = "DevUnlockAll"
	unlock.custom_minimum_size.x = 0
	unlock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unlock.pressed.connect(func() -> void:
		meta.dev_unlock_all()
		refresh())
	row.add_child(unlock)
	var boost := UiTheme.button("DEV: +2 whip +2 wind", "buttonMediumHeight")
	boost.name = "DevBoosters"
	boost.custom_minimum_size.x = 0
	boost.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boost.pressed.connect(func() -> void: meta.dev_grant_boosters(DEV_BOOSTERS))
	row.add_child(boost)
	_dev_buttons = [unlock, boost]
	return row


func _fill_rows() -> void:
	var last_region := ""
	for i in GameData.levels.size():
		var entry: Dictionary = GameData.levels[i]
		if entry["region"] != last_region:
			last_region = entry["region"]
			_rows.add_child(UiTheme.label(I18n.t("region.%s" % last_region), "fontTitle", true,
					"colorTextSecondary"))
		var text := "%s · %s" % [I18n.t("city.%s" % entry["city"]), I18n.t("ui.level", {"n": entry["round"]})]
		var lid := level_id_of(i)
		var open := meta == null or meta.progress.is_unlocked(lid)
		if not open:
			text += " · " + I18n.t("ui.map.locked")
		var b := UiTheme.button(text, "listRowMinHeight")
		b.name = row_name(i)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = not open
		b.pressed.connect(level_chosen.emit.bind(i))
		_rows.add_child(b)


## Re-reads the progress (after a level, an unlock) and the Khinkali bar.
func refresh() -> void:
	if _rows == null:
		return
	for c in _rows.get_children():
		c.queue_free()
		_rows.remove_child(c)
	_fill_rows()
	_bar.refresh(false)


## Rebuilds everything (a text size change).
func rebuild() -> void:
	_build()


func khinkali_bar() -> KhinkaliBar:
	return _bar


## Node name of a level row (node names cannot hold dots).
static func row_name(index: int) -> String:
	return "Level_%s" % level_id_of(index).replace(".", "_")


static func level_id_of(index: int) -> String:
	var e: Dictionary = GameData.levels[index]
	return ProgressState.make_level_id(str(e["region"]), str(e["city"]), int(e["round"]))


func _on_bar_tapped() -> void:
	if meta.lives_now() <= 0:
		out_of_lives_requested.emit()


class GearButton extends Button:
	func _init() -> void:
		name = "Settings"
		flat = true
		var hit := UiTokens.num("iconButtonHit")
		custom_minimum_size = Vector2(hit, hit)
		tooltip_text = I18n.t("ui.settings")
		set("accessibility_name", I18n.t("ui.settings"))
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())

	func _draw() -> void:
		var c := size * 0.5
		var col := UiTokens.color("colorTextPrimary")
		draw_arc(c, 9.0, 0.0, TAU, 24, col, 3.0)
		for k in 8:
			var a := TAU * k / 8.0
			draw_line(c + Vector2(cos(a), sin(a)) * 10.0, c + Vector2(cos(a), sin(a)) * 15.0, col, 4.0)


func _refresh_safe_area() -> void:
	var margin := get_node_or_null("SafeMargin") as MarginContainer
	if margin != null:
		SafeArea.apply_margins(margin, UiTokens.i("screenMarginX"))
