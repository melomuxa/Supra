class_name GameScreen
extends Control
## One level: HUD (score / target, moves, pause), the board, win / lose / pause popups,
## the idle hint (R-145) and the auto-shuffle message. All text comes from the string table.
## M2: booster bar (Chokha Whip with a tap-to-target mode, Mountain Wind) when the boosters gate
## is on; counts come from a DEV-ONLY stub until the M3 meta layer owns the inventory.

signal back_requested
signal level_requested(index: int)
## Fired after every played command (screenshot mode listens).
signal turn_finished
signal popup_shown(kind: String)
signal event_played(e: Dictionary)

var game: Match3Game
var level: LevelData
var level_index: int = -1
var busy: bool = false
## Per-game override of the rules.json feature gates (dev tools / tests), e.g. {"specials": true}.
var feature_overrides: Dictionary = {}
## DEV-ONLY booster inventory stub (M3 replaces it).
var boosters := DevBoosterStub.new()
## Chokha Whip target mode is active (waiting for a cell).
var whip_mode: bool = false

var _board: BoardView
var _player: EventPlayer
var _hint_timer: Timer
var _score_label: Label
var _target_label: Label
var _moves_label: Label
var _top_bar: HBoxContainer
var _strip: HBoxContainer
var _title_label: Label
var _toast: Label
var _toast_tween: Tween = null
var _callout: Label
var _popup_layer: Control
var _moves_made: int = 0
var _target: int = 0
var _top_inset: float = 0.0
var _bottom_inset: float = 0.0
var _booster_bar: HBoxContainer
var _whip_button: Button
var _wind_button: Button
var _banner: PanelContainer
var _banner_label: Label
var _banner_size: Vector2 = Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# A full-screen Control with the default STOP filter swallows real touches (InputEventScreenTouch)
	# before BoardView._unhandled_input sees them: found on the iOS Simulator, invisible with a mouse.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	resized.connect(_layout)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = UiTokens.color("colorBackground")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	# top bar: pause + level title
	_top_bar = HBoxContainer.new()
	_top_bar.add_theme_constant_override("separation", UiTokens.i("screenMarginX"))
	add_child(_top_bar)
	var pause := UiTheme.button(I18n.t("ui.paused"), "buttonMediumHeight")
	pause.name = "Pause"
	pause.autowrap_mode = TextServer.AUTOWRAP_OFF
	pause.custom_minimum_size.x = 0
	pause.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pause.pressed.connect(_on_pause)
	_top_bar.add_child(pause)
	_title_label = UiTheme.label("", "fontTitle", true)
	_title_label.name = "Title"
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_title_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title_label.clip_text = true
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(_title_label)
	# goal strip: score / target / moves, caption above a HUD number
	_strip = HBoxContainer.new()
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_strip)
	_score_label = _stat(I18n.t("ui.hud.score"))
	_target_label = _stat(I18n.t("ui.hud.target"))
	_moves_label = _stat(I18n.t("ui.hud.moves"))
	_board = BoardView.new()
	_board.name = "Board"
	add_child(_board)
	_board.swap_requested.connect(_on_swap_requested)
	_board.cell_tapped.connect(_on_cell_tapped)
	_board.player_input.connect(_restart_hint_timer)
	_player = EventPlayer.new()
	add_child(_player)
	_player.setup(_board, GameData.motion)
	_player.event_played.connect(_on_event_played)
	_player.special_shown.connect(_special_label)
	_callout = UiTheme.label("", "fontHeadline", true)
	_callout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_callout.modulate.a = 0.0
	add_child(_callout)
	_toast = UiTheme.label("", "fontBody", false, "colorTextOnPrimary")
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var toast_bg := StyleBoxFlat.new()
	toast_bg.bg_color = UiTokens.color("colorPrimary")
	toast_bg.set_corner_radius_all(UiTokens.i("radiusLg"))
	toast_bg.content_margin_left = UiTokens.num("screenMarginX")
	toast_bg.content_margin_right = UiTokens.num("screenMarginX")
	toast_bg.content_margin_top = UiTokens.num("popupGap")
	toast_bg.content_margin_bottom = UiTokens.num("popupGap")
	_toast.add_theme_stylebox_override("normal", toast_bg)
	_toast.modulate.a = 0.0
	add_child(_toast)
	_hint_timer = Timer.new()
	_hint_timer.one_shot = true
	_hint_timer.timeout.connect(_on_hint_timeout)
	add_child(_hint_timer)
	_build_booster_bar()
	_popup_layer = Control.new()
	_popup_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_popup_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_popup_layer)


## Bottom bar (thumb zone): two booster slots, icon-less placeholders = Georgian name + count.
func _build_booster_bar() -> void:
	_booster_bar = HBoxContainer.new()
	_booster_bar.name = "BoosterBar"
	_booster_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_booster_bar.add_theme_constant_override("separation", UiTokens.i("popupGap"))
	_booster_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_booster_bar.visible = false
	add_child(_booster_bar)
	_whip_button = _booster_slot("BoosterWhip", _on_whip_pressed)
	_wind_button = _booster_slot("BoosterWind", _on_wind_pressed)
	# target-mode banner: [ui.booster.pick_target] + Cancel, over the top bar and goal strip.
	# Only Cancel takes input, so the banner can never swallow a tap meant for the board.
	_banner = PanelContainer.new()
	_banner.name = "WhipBanner"
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiTokens.color("colorSurface")
	sb.set_corner_radius_all(UiTokens.i("radiusLg"))
	sb.border_color = UiTokens.color("colorTextPrimary")
	sb.set_border_width_all(int(ViewDefaults.UX["selectedOutline"]))
	sb.set_content_margin_all(UiTokens.num("popupGap"))
	_banner.add_theme_stylebox_override("panel", sb)
	_banner.visible = false
	add_child(_banner)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UiTokens.i("popupGap"))
	_banner.add_child(row)
	_banner_label = UiTheme.label(I18n.t("ui.booster.pick_target"), "fontBody", true)
	_banner_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_banner_label)
	var cancel := UiTheme.button(I18n.t("ui.cancel"), "buttonMediumHeight")
	cancel.name = "WhipCancel"
	cancel.custom_minimum_size.x = 0
	cancel.autowrap_mode = TextServer.AUTOWRAP_OFF
	cancel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cancel.pressed.connect(cancel_whip)
	row.add_child(cancel)


func _booster_slot(node_name: String, on_press: Callable) -> Button:
	var b := UiTheme.button("", "boosterSlot")
	b.name = node_name
	b.custom_minimum_size.x = UiTokens.num("boosterSlot")
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(on_press)
	_booster_bar.add_child(b)
	return b


func _update_boosters() -> void:
	var on := game != null and game.boosters
	_booster_bar.visible = on
	if not on:
		return
	_set_slot(_whip_button, "booster.chokha_whip", boosters.count(Match3Game.BOOSTER_WHIP), whip_mode)
	_set_slot(_wind_button, "booster.mountain_wind", boosters.count(Match3Game.BOOSTER_WIND), false)


## Name and count (numerals only, no extra text); an empty slot looks disabled but still answers a
## tap with a hint (UX F07); the selected slot gets a thick outline (thickness, not colour).
func _set_slot(b: Button, name_key: String, n: int, selected: bool) -> void:
	b.text = "%s  %d" % [I18n.t(name_key), n]
	b.modulate.a = 1.0 if n > 0 else 0.5
	var w := int(ViewDefaults.UX["selectedOutline"]) + 1 if selected else 0
	for state in ["normal", "hover", "pressed"]:
		var src := b.get_theme_stylebox(state, "Button")
		if src is StyleBoxFlat:
			var box: StyleBoxFlat = src.duplicate()
			box.set_border_width_all(w)
			box.border_color = UiTokens.color("colorTextOnPrimary")
			b.add_theme_stylebox_override(state, box)


## One HUD stat column in the goal strip; returns the number label.
func _stat(caption: String) -> Label:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip.add_child(col)
	var cap := UiTheme.label(caption, "fontLabel", true, "colorTextSecondary")
	cap.autowrap_mode = TextServer.AUTOWRAP_OFF
	col.add_child(cap)
	var num := UiTheme.label("", "fontHudNumber", true)
	num.autowrap_mode = TextServer.AUTOWRAP_OFF
	col.add_child(num)
	return num


## Safe-area insets in viewport units; tokens give the minimums (fallbackInsets).
func _insets() -> Vector2:
	var top := UiTokens.num("safeTopMin")
	var bottom := UiTokens.num("safeBottomMin")
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var win := Vector2(DisplayServer.window_get_size())
		var vp := get_viewport_rect().size
		if win.y > 0.0:
			var k := vp.y / win.y
			top = maxf(top, safe.position.y * k)
			bottom = maxf(bottom, (win.y - safe.end.y) * k)
	return Vector2(top, bottom)


func _layout() -> void:
	if not is_inside_tree():
		return
	var sz := size
	var ins := _insets()
	_top_inset = ins.x
	_bottom_inset = ins.y
	var margin := UiTokens.num("screenMarginX")
	var top_h := UiTokens.num("hudTopBarHeight")
	var strip_h := UiTokens.num("hudGoalStripHeight")
	var bottom_h := UiTokens.num("hudBottomBarHeight")
	_top_bar.position = Vector2(margin, _top_inset)
	_top_bar.size = Vector2(sz.x - 2.0 * margin, top_h)
	var strip_y := _top_inset + top_h
	_strip.position = Vector2(margin, strip_y)
	_strip.size = Vector2(sz.x - 2.0 * margin, strip_h)
	if level != null:
		var area_top := strip_y + strip_h
		var area_h := sz.y - area_top - bottom_h - _bottom_inset
		var area_w := sz.x - 2.0 * UiTokens.num("boardMarginX")
		var pitch := floorf(minf(area_w / level.cols, area_h / level.rows))
		if pitch < UiTokens.num("tilePitchMin"):
			push_warning("tile pitch %.0f below tokens tile.pitchMin" % pitch)
		var mask := PackedByteArray()
		for y in level.rows:
			for x in level.cols:
				mask.append(0 if level.grid[y][x] == "." else 1)
		_board.setup(level.cols, level.rows, mask, pitch)
		var bs := _board.board_size()
		_board.position = Vector2(floorf((sz.x - bs.x) * 0.5), floorf(area_top + (area_h - bs.y) * 0.5))
		_callout.position = Vector2(0.0, _board.position.y + bs.y * 0.5 - UiTokens.num("fontHeadline"))
		_callout.size = Vector2(sz.x, UiTokens.num("fontHeadline") * 2.0)
		var bar_y := sz.y - _bottom_inset - bottom_h
		var slot := UiTokens.num("boosterSlot")
		_booster_bar.position = Vector2(margin, bar_y + (bottom_h - slot) * 0.5)
		_booster_bar.size = Vector2(sz.x - 2.0 * margin, slot)
		# with the booster bar shown, the toast sits above it so it never covers a slot
		var toast_y := bar_y + UiTokens.num("popupGap")
		if game != null and game.boosters:
			toast_y = area_top + area_h - UiTokens.num("fontBody") * 3.0
		_toast.position = Vector2(margin, toast_y)
		_toast.size = Vector2(sz.x - 2.0 * margin, 0.0)
		# a wrapping label needs a real width inside an HBox, or it grows one word per line
		var cancel: Control = _banner.find_child("WhipCancel", true, false)
		var pad := UiTokens.num("popupGap")
		var label_w := maxf(0.0, sz.x - 2.0 * margin - 2.0 * pad
				- 2.0 * float(ViewDefaults.UX["selectedOutline"]) - pad - cancel.get_combined_minimum_size().x)
		_banner_label.custom_minimum_size.x = label_w
		_banner.position = Vector2(margin, _top_inset)
		_banner_size = Vector2(sz.x - 2.0 * margin, top_h + strip_h)
		# a wrapping label's minimum height follows its width, which is known only after the
		# container sorts: fit once more on the next frame (shrinking from a stale minimum)
		_fit_banner.call_deferred()


func _fit_banner() -> void:
	_banner.size = Vector2.ZERO
	_banner.size = _banner_size


# ================================================================ level flow

func start_level(index: int) -> void:
	level_index = index
	await _begin(GameData.load_level(index), _level_title(index))


## DEV / tests: plays a level that is not in the level index (e.g. a crafted M2 demo board).
## `lv` must already be parsed with rules whose gates allow its content.
func start_level_data(lv: LevelData) -> void:
	level_index = -1
	await _begin(lv, "")


func _begin(lv: LevelData, title: String) -> void:
	_close_popups()
	level = lv
	game = Match3Game.new(GameData.rules, feature_overrides)
	_moves_made = 0
	busy = true
	_set_whip_mode(false)
	boosters.reset()
	_board.input_enabled = false
	_title_label.text = title
	_layout()
	var events := game.start(level)
	if game.status == Match3Game.STATUS_INVALID:
		push_error(game.invalid_reason)
		busy = false
		return
	_target = 0
	for g in level.goals:
		if g["type"] == "score":
			_target = int(g["target"])
	_board.clear_tiles()
	await _player.play(events)
	_update_hud()
	_update_boosters()
	_set_ready()


func _level_title(index: int) -> String:
	var entry: Dictionary = GameData.levels[index]
	return "%s · %s" % [I18n.t("city.%s" % entry["city"]), I18n.t("ui.level", {"n": entry["round"]})]


func _update_hud() -> void:
	_score_label.text = str(game.score)
	_target_label.text = _target_text()
	_moves_label.text = str(game.moves_left)
	# low moves: an outline cue, not colour alone (tokens: status never by colour only)
	var low := game.moves_left <= UiTokens.i("lowMovesThreshold")
	_moves_label.add_theme_constant_override("outline_size", UiTokens.i("tileOutline") * 2 if low else 0)
	_moves_label.add_theme_color_override("font_outline_color", UiTokens.color("colorSurface"))


## The score target, or (no score goal) "current/target" per goal: numbers only, a PLACEHOLDER_
## until the UX goal strip with goal icons (drop / vine / crate) lands.
func _target_text() -> String:
	if _target > 0 or game == null:
		return str(_target)
	var parts := PackedStringArray()
	for g in game.goals:
		var cur := int(g["progress"]) if g["type"] == Goals.VINE_LIMIT else Goals.current(g)
		parts.append("%d/%d" % [cur, Goals.target(g)])
	return " · ".join(parts)


func _set_ready() -> void:
	busy = false
	_board.input_enabled = game.is_playing()
	if game.is_playing():
		_restart_hint_timer()


## Plays one swap (input from the board, or a script in screenshot mode).
func request_swap(a: Vector2i, b: Vector2i) -> void:
	if busy or game == null or not game.is_playing():
		return
	busy = true
	_board.input_enabled = false
	_board.stop_hint()
	_board.clear_selection()
	_hint_timer.stop()
	var events := game.swap(a, b)
	if not EventLog.of_type(events, EventLog.SWAPPED).is_empty():
		_moves_made += 1
	await _player.play(events)
	_set_ready()
	turn_finished.emit()


func _on_swap_requested(a: Vector2i, b: Vector2i) -> void:
	request_swap(a, b)


# ================================================================ boosters (R-150..R-152)

func _can_command() -> bool:
	return not busy and game != null and game.is_playing() and game.boosters


func _on_whip_pressed() -> void:
	if not _can_command():
		return
	if whip_mode:
		cancel_whip()
	elif boosters.count(Match3Game.BOOSTER_WHIP) <= 0:
		show_toast(I18n.t("ui.booster.none_left"))
	else:
		_hint_timer.stop()
		_board.stop_hint()
		_set_whip_mode(true)


func cancel_whip() -> void:
	_set_whip_mode(false)
	_restart_hint_timer()


func _set_whip_mode(on: bool) -> void:
	whip_mode = on
	_board.target_mode = on
	_banner.visible = on
	if on:
		_layout()
	_update_boosters()


func _on_cell_tapped(cell: Vector2i) -> void:
	if whip_mode:
		request_whip(cell)


func _on_wind_pressed() -> void:
	if not _can_command():
		return
	if whip_mode:
		_set_whip_mode(false)
	if boosters.count(Match3Game.BOOSTER_WIND) <= 0:
		show_toast(I18n.t("ui.booster.none_left"))
		return
	request_wind()


## Plays the Chokha Whip on `cell` (target mode, or a script). Spends one only if accepted.
func request_whip(cell: Vector2i) -> void:
	if not _can_command():
		return
	_set_whip_mode(false)
	await _play_command(game.whip(cell), Match3Game.BOOSTER_WHIP)


## Plays Mountain Wind. Spends one only if accepted.
func request_wind() -> void:
	if not _can_command():
		return
	await _play_command(game.wind(), Match3Game.BOOSTER_WIND)


func _play_command(events: Array[Dictionary], booster: String) -> void:
	busy = true
	_board.input_enabled = false
	_board.stop_hint()
	_board.clear_selection()
	_hint_timer.stop()
	if not EventLog.of_type(events, EventLog.BOOSTER_USED).is_empty():
		boosters.spend(booster)
		_update_boosters()
	await _player.play(events)
	_set_ready()
	turn_finished.emit()


func _on_event_played(e: Dictionary) -> void:
	match str(e["type"]):
		EventLog.MOVES_CHANGED, EventLog.SCORE_CHANGED, EventLog.GOAL_PROGRESS, EventLog.INPUT_READY:
			_update_hud()
			if e["type"] == EventLog.SCORE_CHANGED:
				_score_popup(int(e["delta"]))
		EventLog.CASCADE_STEP:
			_show_callout(int(e["step"]))
		EventLog.NO_MOVES:
			show_toast(I18n.t("ui.board.shuffling"))
		EventLog.LEVEL_WON:
			_update_hud()
			_show_result(true, e)
		EventLog.LEVEL_LOST:
			_update_hud()
			_show_result(false, e)
	event_played.emit(e)


# ================================================================ hint

func _restart_hint_timer() -> void:
	_hint_timer.stop()
	if game != null and game.is_playing() and not busy:
		_hint_timer.start(GameData.rules.hint_idle_ms / 1000.0)


func _on_hint_timeout() -> void:
	if busy or whip_mode or game == null or not game.is_playing():
		return
	var h: Array = []
	if _moves_made == 0 and level.has_tutorial_hint:
		h = [level.tutorial_hint_from, level.tutorial_hint_to]
	else:
		h = game.hint()
	if h.is_empty():
		return
	_board.show_hint(h[0], h[1], GameData.motion)
	show_toast(I18n.t("ui.hint.idle"))


# ================================================================ feedback

func show_toast(text: String) -> void:
	_toast.text = text
	if _toast_tween != null:
		_toast_tween.kill()
	_toast.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(UiTokens.num("toastDurationMs") / 1000.0)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, GameData.motion.sec("score_popup.ms"))


func _show_callout(step: int) -> void:
	var idx := clampi(step - 1, 1, 3)
	_callout.text = I18n.t("ui.combo.%d" % idx)
	_callout.modulate.a = 1.0
	_callout.scale = Vector2.ONE
	var tw := create_tween()
	tw.tween_property(_callout, "modulate:a", 0.0, GameData.motion.sec("score_popup.ms")).set_delay(
			GameData.motion.sec("score_popup.ms"))


## Names a special in Georgian (string table) where it appears or fires: the text cue next to
## the shape marker.
func _special_label(special: String, center: Vector2) -> void:
	var key: String = ViewDefaults.SPECIAL_NAME_KEYS.get(special, "")
	if key == "":
		return
	var m := GameData.motion
	var l := UiTheme.label(I18n.t(key), "fontLabel", true, "colorTextOnPrimary")
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	var bg := StyleBoxFlat.new()
	bg.bg_color = UiTokens.color("colorPrimary")
	bg.set_corner_radius_all(UiTokens.i("radiusLg"))
	bg.content_margin_left = UiTokens.num("popupGap")
	bg.content_margin_right = UiTokens.num("popupGap")
	l.add_theme_stylebox_override("normal", bg)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.fx_layer().add_child(l)
	l.reset_size()
	l.position = center - l.size * 0.5
	var tw := l.create_tween().set_parallel(true)
	var d := m.sec("special.label_ms")
	tw.tween_property(l, "position:y", l.position.y - m.num("special.label_rise_px"), d) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, d).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(l.queue_free)


func _score_popup(delta: int) -> void:
	var l := UiTheme.label("+%d" % delta, "fontTitle", true)
	l.size = Vector2(UiTokens.num("buttonMinWidth"), UiTokens.num("fontTitle") * 2.0)
	var c := _player.last_clear_center()
	l.position = c - l.size * 0.5
	_board.fx_layer().add_child(l)
	var tw := l.create_tween().set_parallel(true)
	var d := GameData.motion.sec("score_popup.ms")
	tw.tween_property(l, "position:y", l.position.y - GameData.motion.num("score_popup.rise_px"), d) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, d).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(l.queue_free)


# ================================================================ popups

func _close_popups() -> void:
	for c in _popup_layer.get_children():
		c.queue_free()
	_popup_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _popup(kind: String, title: String, lines: Array[String], buttons: Array) -> VBoxContainer:
	_close_popups()
	_popup_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var scrim := ColorRect.new()
	scrim.color = Color(UiTokens.color("colorTextPrimary"), 0.6)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_popup_layer.add_child(scrim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_popup_layer.add_child(center)
	var panel := PanelContainer.new()
	var w := minf(UiTokens.num("popupMaxWidth"), size.x - 2.0 * UiTokens.num("screenMarginX"))
	panel.custom_minimum_size = Vector2(w, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiTokens.color("colorSurface")
	sb.set_corner_radius_all(UiTokens.i("radiusLg"))
	sb.set_content_margin_all(UiTokens.num("popupPadding"))
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", UiTokens.i("popupGap"))
	panel.add_child(box)
	box.add_child(UiTheme.label(title, "fontHeadline", true))
	for line in lines:
		box.add_child(UiTheme.label(line, "fontBody"))
	for b in buttons:
		var btn := UiTheme.button(str(b[0]))
		btn.pressed.connect(b[1])
		box.add_child(btn)
	popup_shown.emit(kind)
	return box


func _on_pause() -> void:
	if game == null or busy or not game.is_playing():
		return
	if whip_mode:
		_set_whip_mode(false)
	_hint_timer.stop()
	_board.stop_hint()
	_board.input_enabled = false
	_popup("pause", I18n.t("ui.paused"), [] as Array[String], [
		[I18n.t("ui.resume"), _on_resume],
		[I18n.t("ui.retry"), _on_retry],
		[I18n.t("ui.quit_level"), _on_back],
	])


func _on_resume() -> void:
	_close_popups()
	_set_ready()


func _on_retry() -> void:
	if level_index < 0:
		start_level_data(level)
	else:
		start_level(level_index)


func _on_back() -> void:
	_close_popups()
	back_requested.emit()


func _on_next() -> void:
	level_requested.emit(level_index + 1)


func _show_result(won: bool, e: Dictionary) -> void:
	_hint_timer.stop()
	_set_whip_mode(false)
	_board.input_enabled = false
	if won:
		var box := _popup("win", I18n.t("ui.win.title"),
				[I18n.t("ui.win.praise"), I18n.t("ui.win.score", {"score": int(e["score"])})] as Array[String], [])
		var stars := StarRow.new()
		stars.stars = int(e["stars"])
		stars.custom_minimum_size = Vector2(0, UiTokens.num("buttonLargeHeight"))
		box.add_child(stars)
		box.move_child(stars, 1)
		var buttons: Array = []
		if level_index >= 0 and level_index + 1 < GameData.levels.size():
			buttons.append([I18n.t("ui.next_level"), _on_next])
		buttons.append([I18n.t("ui.retry"), _on_retry])
		buttons.append([I18n.t("ui.back"), _on_back])
		for b in buttons:
			var btn := UiTheme.button(str(b[0]))
			btn.pressed.connect(b[1])
			box.add_child(btn)
	else:
		var lines: Array[String] = [I18n.t("ui.fail.encourage")]
		if _target > game.score:
			lines.append(I18n.t("ui.fail.points_short", {"n": _target - game.score}))
		_popup("lose", I18n.t("ui.fail.title"), lines, [
			[I18n.t("ui.retry"), _on_retry],
			[I18n.t("ui.back"), _on_back],
		])
