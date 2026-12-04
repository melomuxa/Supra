class_name LevelList
extends Control
## Dev level list for M1 (the map of Georgia replaces it in M4). Journey order from regions.json.

signal level_chosen(index: int)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = UiTokens.color("colorBackground")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := UiTokens.i("screenMarginX")
	margin.add_theme_constant_override("margin_left", m)
	margin.add_theme_constant_override("margin_right", m)
	margin.add_theme_constant_override("margin_top", UiTokens.i("safeTopMin") + m)
	margin.add_theme_constant_override("margin_bottom", UiTokens.i("safeBottomMin") + m)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", UiTokens.i("popupGap"))
	margin.add_child(col)
	var title := UiTheme.label(I18n.t("title"), "fontHeadline", true)
	title.custom_minimum_size.y = UiTokens.num("hudTopBarHeight")
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	col.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", UiTokens.i("popupGap"))
	scroll.add_child(list)
	var last_region := ""
	for i in GameData.levels.size():
		var entry: Dictionary = GameData.levels[i]
		if entry["region"] != last_region:
			last_region = entry["region"]
			list.add_child(UiTheme.label(I18n.t("region.%s" % last_region), "fontTitle", true,
					"colorTextSecondary"))
		var text := "%s · %s" % [I18n.t("city.%s" % entry["city"]), I18n.t("ui.level", {"n": entry["round"]})]
		var b := UiTheme.button(text, "listRowMinHeight")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(level_chosen.emit.bind(i))
		list.add_child(b)
