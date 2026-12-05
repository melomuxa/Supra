class_name GameScreen
extends Control
## One level: HUD (score / target, moves, pause), the board, win / lose / pause popups,
## the idle hint (R-145) and the auto-shuffle message. All text comes from the string table.
## M2: booster bar (Chokha Whip with a tap-to-target mode, Mountain Wind) when the boosters gate
## is on; counts come from a DEV-ONLY stub until the M3 meta layer owns the inventory.

## Leaving the board for the list. `charged` = the leave cost a Khinkali (a quit after the first move).
signal back_requested(charged: bool)
signal level_requested(index: int)
## Fired after every played command (screenshot mode listens).
signal turn_finished
signal popup_shown(kind: String)
signal event_played(e: Dictionary)
## Settings button of the pause popup (Main opens the sheet above the board; Back returns here).
signal settings_requested
## Retry at 0 Khinkali: Main opens S12 (`index` = the level to start after "play now").
signal out_of_lives(index: int)
## `Meta.start_attempt` refused: "no_lives" | "locked" | "save_failed" | "refused".
signal start_refused(reason: String)

var game: Match3Game
var level: LevelData
var level_index: int = -1
var busy: bool = false
## Per-game override of the rules.json feature gates (dev tools / tests), e.g. {"specials": true}.
var feature_overrides: Dictionary = {}
## The meta layer (attempts, Khinkali, boosters, ads, saves). Inject before the first level.
## null = sandbox (view tests and dev tools): no attempts, no saving, 2 of each booster per level.
var meta: Meta = null
## Booster counts the board reads: the real inventory, or the sandbox one.
var boosters: BoosterInventory:
	get:
		return meta.boosters if meta != null else _sandbox_inventory()
## Chokha Whip target mode is active (waiting for a cell).
var whip_mode: bool = false
## A command could not be recorded (over the cap): the round is stopped, leaving still works.
var round_broken: bool = false

const SANDBOX_BOOSTERS := 2

var _sandbox: BoosterInventory = null
var _hint_ms: int = 0
var _hud_bar: KhinkaliBar = null
var _popup_kind: String = ""
var _fail_state: String = ""
var _fail_box: VBoxContainer = null
var _ad_btn: AdButton = null
var _ad_status: Label = null
var _confirm: Control = null
var _board: BoardView
var _player: EventPlayer
var _hint_timer: Timer
var _score_label: Label
var _target_label: Label
var _moves_label: Label
var _top_bar: HBoxContainer
var _strip: HBoxContainer
var _title_label: Label
var _full_title: String = ""
var _round_title: String = ""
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
	_title_label = UiTheme.label("", "fontBody", true)
	_title_label.name = "Title"
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_title_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_title_label.clip_text = true   # `_fit_title` picks a text that fits; clip is only a safety net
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
	# one step smaller than the button text (fontLabel): the slot stays inside the bottom band
	b.add_theme_font_size_override("font_size", UiTokens.i("fontLabel"))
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


## Safe-area insets in viewport units (see SafeArea): x = top, y = bottom.
func _insets() -> Vector2:
	return SafeArea.insets(get_viewport_rect().size.y)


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
	var bar_w := sz.x - 2.0 * margin
	var slot_h := _slot_height(bar_w)
	bottom_h = maxf(bottom_h, slot_h + UiTokens.num("popupGap"))   # the band grows with the text, the board yields
	_top_bar.position = Vector2(margin, _top_inset)
	_top_bar.size = Vector2(sz.x - 2.0 * margin, top_h)
	_fit_title()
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
		_whip_button.custom_minimum_size.y = slot_h
		_wind_button.custom_minimum_size.y = slot_h
		_booster_bar.position = Vector2(margin, bar_y + (bottom_h - slot_h) * 0.5)
		_booster_bar.size = Vector2(bar_w, slot_h)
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


## The HUD title never truncates (UX m3-screens 1 fallback, deterministic by text width):
## 1. "City · Round N" beside the compact Khinkali bar; 2. else the same without the bar;
## 3. else only "Round N". The bar is hidden only in 2 and 3 (the list and pause still show it).
## Slot height: the token, or taller when the longest label (name + 2-digit count) wraps at this
## text size. Measured with the font, so it does not depend on layout order.
func _slot_height(bar_w: float) -> float:
	var h := UiTokens.num("boosterSlot")
	var font := _whip_button.get_theme_font("font")
	var fs := _whip_button.get_theme_font_size("font_size")
	var sbx := _whip_button.get_theme_stylebox("normal")
	var avail := (bar_w - UiTokens.num("popupGap")) * 0.5 - sbx.get_minimum_size().x
	for key in ["booster.chokha_whip", "booster.mountain_wind"]:
		var txt := "%s  99" % I18n.t(key)
		var ms := font.get_multiline_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, maxf(avail, 1.0), fs,
				-1, TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE)
		h = maxf(h, ceilf(ms.y) + sbx.get_minimum_size().y)
	return h


func _fit_title() -> void:
	if _title_label == null or _full_title == "":
		return
	var font := _title_label.get_theme_font("font")
	var fs := _title_label.get_theme_font_size("font_size")
	var pause: Control = _top_bar.get_node("Pause")
	var sep := float(_top_bar.get_theme_constant("separation"))
	var free := _top_bar.size.x - pause.get_combined_minimum_size().x - sep
	var bar_w := 0.0
	if _hud_bar != null:
		bar_w = _hud_bar.get_combined_minimum_size().x + sep
	var full_w := font.get_string_size(_full_title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 2.0
	var text := _full_title
	var bar_on := true
	if full_w > free - bar_w:
		bar_on = false
		if full_w > free:
			text = _round_title
	_title_label.text = text
	if _hud_bar != null:
		_hud_bar.visible = bar_on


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


func _sandbox_inventory() -> BoosterInventory:
	if _sandbox == null:
		_sandbox = BoosterInventory.new(EconomyConfig.load_default())
	return _sandbox


func _begin(lv: LevelData, title: String) -> void:
	_close_popups()
	var plan: Dictionary = {}
	if meta != null:
		if meta.attempts.has_attempt():
			meta.quit_attempt()   # contract: an attempt never stays open after leaving the board
		plan = meta.start_attempt(lv)
		if plan.is_empty():
			start_refused.emit("no_lives" if not meta.can_start_round() else "refused")
			return
		if str(plan.get("error", "")) == Meta.ERR_SAVE_FAILED:
			start_refused.emit("save_failed")
			return
		_hint_ms = AssistPolicy.hint_idle_ms(int(plan.get("assist", 0)), meta.rules)
	else:
		_hint_ms = GameData.rules.hint_idle_ms
		for id in BoosterInventory.IDS:
			boosters.counts[id] = SANDBOX_BOOSTERS
	_ensure_hud_bar()
	level = lv
	game = Match3Game.new(GameData.rules, feature_overrides)
	_moves_made = 0
	round_broken = false
	busy = true
	_set_whip_mode(false)
	_board.input_enabled = false
	_set_title(title)
	_layout()
	var events := game.start(level, -1, plan)
	if game.status == Match3Game.STATUS_INVALID:
		push_error(game.invalid_reason)
		busy = false
		return
	_target = _score_target()
	_board.clear_tiles()
	await _player.play(events)
	_update_hud()
	_update_boosters()
	_set_ready()


func _score_target() -> int:
	var t := 0
	for g in level.goals:
		if g["type"] == "score":
			t = int(g["target"])
	return t


func _ensure_hud_bar() -> void:
	if meta == null or _hud_bar != null:
		return
	_hud_bar = KhinkaliBar.new().setup(meta, true, false)
	_hud_bar.name = "HudKhinkaliBar"
	_hud_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_top_bar.add_child(_hud_bar)


## Cold start with an unfinished attempt (docs/ux/m3-screens.md §5): replays the stored commands
## through the core with no animation, closes a replay that already ended, and shows the board as
## it is now. Returns "playing" | "won" | "lost". `attempt` is `Meta.resume_attempt(lv)`.
func resume_level_data(lv: LevelData, attempt: Dictionary, title: String = "") -> String:
	_close_popups()
	_ensure_hud_bar()
	level = lv
	level_index = _index_of(lv.id)
	game = Match3Game.new(GameData.rules, feature_overrides)
	busy = true
	_set_whip_mode(false)
	round_broken = false
	_board.input_enabled = false
	_set_title(title if title != "" or level_index < 0 else _level_title(level_index))
	_layout()
	game.start(level, -1, attempt)
	if game.status == Match3Game.STATUS_INVALID:
		push_error(game.invalid_reason)
		busy = false
		return Match3Game.STATUS_INVALID
	for cmd in attempt.get("commands", []):
		_replay_command(cmd)
	_moves_made = game.swaps
	_hint_ms = AssistPolicy.hint_idle_ms(int(attempt.get("assist", 0)), meta.rules)
	var ended := meta.finish_if_replay_ended(game.status, game.score, game.stars)
	_target = _score_target()
	game.elog.drain()
	game.emit_level_started()   # the board as it is now, as one level_started event
	_board.clear_tiles()
	await _player.play(game.elog.drain())
	_board.set_telegraph(game.sprout, GameData.motion)   # the core's pending Grapevine mark (R-233)
	_update_hud()
	_update_boosters()
	busy = false
	var st := str(ended.get("status", Match3Game.STATUS_PLAYING))
	match st:
		Match3Game.STATUS_WON:
			_show_win(game.score, game.stars)
		Match3Game.STATUS_LOST:
			_open_fail_flow()
		_:
			if game.status == Match3Game.STATUS_LOST:   # lost state already stored: fail screen again
				_open_fail_flow()
				return Match3Game.STATUS_LOST
			_set_ready()
			if level_index >= 0:
				show_toast(I18n.t("ui.resume.toast", {"n": int(GameData.levels[level_index]["round"])}),
						UiTokens.i("resumeToastMs"))
	return st


func _replay_command(cmd: Dictionary) -> void:
	match str(cmd.get("cmd", "")):
		AttemptService.CMD_SWAP:
			game.swap(Vector2i(int(cmd["from"][0]), int(cmd["from"][1])),
					Vector2i(int(cmd["to"][0]), int(cmd["to"][1])))
		AttemptService.CMD_WHIP:
			game.whip(Vector2i(int(cmd["cell"][0]), int(cmd["cell"][1])))
		AttemptService.CMD_WIND:
			game.wind()
		AttemptService.CMD_CONTINUE:
			game.continue_level()
	game.elog.drain()


static func _index_of(level_id: String) -> int:
	for i in GameData.levels.size():
		if LevelList.level_id_of(i) == level_id:
			return i
	return -1


## Stores the full title and the round-only fallback, then fits it to the top bar.
func _set_title(title: String) -> void:
	_full_title = title
	_round_title = title.get_slice(" · ", 1) if title.contains(" · ") else title
	_title_label.text = title
	_fit_title()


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
	_board.input_enabled = game.is_playing() and not round_broken
	if game.is_playing() and not round_broken:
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
		# the accepted command is saved in this same frame, before any animation (UI contract 1)
		_record({"cmd": AttemptService.CMD_SWAP, "from": [a.x, a.y], "to": [b.x, b.y]})
	await _player.play(events)
	_set_ready()
	turn_finished.emit()


## Saves an accepted command (autosave per turn). False = refused or over the cap: the round stops.
func _record(cmd: Dictionary) -> bool:
	if meta == null or meta.record_command(cmd):
		return true
	round_broken = true
	show_toast(I18n.t("ui.error.generic"))
	return false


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
	await _play_command(game.whip(cell), Match3Game.BOOSTER_WHIP, {"cmd": AttemptService.CMD_WHIP,
			"cell": [cell.x, cell.y]})


## Plays Mountain Wind. Spends one only if accepted.
func request_wind() -> void:
	if not _can_command():
		return
	await _play_command(game.wind(), Match3Game.BOOSTER_WIND, {"cmd": AttemptService.CMD_WIND})


func _play_command(events: Array[Dictionary], booster: String, cmd: Dictionary) -> void:
	busy = true
	_board.input_enabled = false
	_board.stop_hint()
	_board.clear_selection()
	_hint_timer.stop()
	if not EventLog.of_type(events, EventLog.BOOSTER_USED).is_empty():
		# Meta spends the booster in the same atomic save as the command; the sandbox spends locally
		if meta != null:
			_record(cmd)
		else:
			boosters.consume(booster)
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
			_on_level_won(e)
		EventLog.LEVEL_LOST:
			_update_hud()
			_on_level_lost()
	event_played.emit(e)


# ================================================================ hint

func _restart_hint_timer() -> void:
	_hint_timer.stop()
	if game != null and game.is_playing() and not busy:
		_hint_timer.start(_hint_ms / 1000.0)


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

func show_toast(text: String, ms: int = -1) -> void:
	_toast.text = text
	if _toast_tween != null:
		_toast_tween.kill()
	_toast.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval((ms if ms >= 0 else UiTokens.i("toastDurationMs")) / 1000.0)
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
		_popup_layer.remove_child(c)
	_popup_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup_kind = ""
	_fail_state = ""
	_fail_box = null
	_ad_btn = null
	_ad_status = null
	_confirm = null


func _popup_width() -> float:
	return PopupFrame.width_for(size.x)


func _popup(kind: String, title: String, lines: Array[String], buttons: Array) -> VBoxContainer:
	_close_popups()
	_popup_kind = kind
	_popup_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var root := Control.new()
	root.name = "Popup_%s" % kind
	_popup_layer.add_child(root)
	var box := PopupFrame.build(root, _popup_width())
	if title != "":
		box.add_child(UiTheme.label(title, "fontHeadline", true))
	for line in lines:
		box.add_child(UiTheme.label(line, "fontBody"))
	for b in buttons:
		var btn := UiTheme.button(str(b[0]))
		btn.pressed.connect(b[1])
		PopupFrame.footer(box).add_child(btn)
	popup_shown.emit(kind)
	return box


func is_popup_open() -> bool:
	return _popup_kind != ""


func popup_kind() -> String:
	return _popup_kind


func fail_state() -> String:
	return _fail_state


func has_first_move() -> bool:
	return meta.attempts.first_move_made() if meta != null else _moves_made > 0


# ---------------------------------------------------------------- pause

func _on_pause() -> void:
	if game == null or busy or not game.is_playing() or is_popup_open():
		return
	if whip_mode:
		_set_whip_mode(false)
	_hint_timer.stop()
	_board.stop_hint()
	_board.input_enabled = false
	var box := _popup("pause", I18n.t("ui.paused"), [] as Array[String], [])
	if meta != null:
		var bar := KhinkaliBar.new().setup(meta, false, true)
		bar.alignment = FlowContainer.ALIGNMENT_CENTER
		box.add_child(bar)
		var costs := has_first_move()
		var cap := UiTheme.label(I18n.t("ui.pause.quit_costs" if costs else "ui.pause.quit_free"),
				"fontBody", false, "colorTextSecondary")
		cap.name = "QuitCaption"
		box.add_child(cap)
	var resume := UiTheme.button(I18n.t("ui.resume"))
	resume.name = "Resume"
	resume.pressed.connect(_on_resume)
	PopupFrame.footer(box).add_child(resume)
	if meta != null:
		var st := UiTheme.make_secondary(UiTheme.button(I18n.t("ui.settings")))
		st.name = "Settings"
		st.pressed.connect(func() -> void: settings_requested.emit())
		PopupFrame.footer(box).add_child(st)
	var leave := UiTheme.make_destructive(UiTheme.button(I18n.t("ui.quit_level")))
	leave.name = "Leave"
	leave.pressed.connect(_on_leave_pressed)
	PopupFrame.footer(box).add_child(leave)


func _on_resume() -> void:
	_close_popups()
	_set_ready()


## Before the first move: free and at once. After it: the costly-quit confirm (S27).
func _on_leave_pressed() -> void:
	if meta != null and has_first_move():
		_show_confirm()
	else:
		_leave(false)


func _show_confirm() -> void:
	if _confirm != null:
		return
	_confirm = Control.new()
	_confirm.name = "QuitConfirm"
	_popup_layer.add_child(_confirm)
	var w := PopupFrame.width_for(size.x, "confirmMaxWidth")
	var box := PopupFrame.build(_confirm, w)
	box.add_child(UiTheme.label(I18n.t("ui.quit.confirm_title"), "fontHeadline", true))
	box.add_child(UiTheme.label(I18n.t("ui.pause.quit_costs"), "fontBody"))
	var quit := UiTheme.make_destructive(UiTheme.button(I18n.t("ui.quit_level")))
	quit.name = "ConfirmQuit"
	quit.pressed.connect(func() -> void: _leave(true))
	PopupFrame.footer(box).add_child(quit)
	var stay := UiTheme.button(I18n.t("ui.resume"))
	stay.name = "ConfirmStay"
	stay.pressed.connect(_on_resume)
	PopupFrame.footer(box).add_child(stay)
	popup_shown.emit("confirm")


## The one way off the board: ends the open attempt (`quit_attempt`: free before the first move,
## a fail after it), then asks Main for the list.
func _leave(_confirmed: bool) -> void:
	var charged := false
	if meta != null:
		meta.cancel_pending_ad()
		charged = bool(meta.quit_attempt()["charged"])
	_close_popups()
	back_requested.emit(charged)


func _on_back() -> void:
	_leave(false)


func _on_retry() -> void:
	if level_index < 0:
		start_level_data(level)
	else:
		start_level(level_index)


func _on_next() -> void:
	level_requested.emit(level_index + 1)


## Android Back / a close path: never quits the app from the board; the attempt is always ended.
func handle_back() -> void:
	if _confirm != null:
		_on_resume()
		return
	match _popup_kind:
		"lose_offer":
			_on_fail_decline()
		"lose_result", "win", "lose":
			_leave(false)
		"pause":
			_on_resume()
		_:
			_on_pause()


# ---------------------------------------------------------------- win

func _on_level_won(e: Dictionary) -> void:
	_hint_timer.stop()
	_set_whip_mode(false)
	_board.input_enabled = false
	if meta != null:
		meta.win_attempt(int(e["score"]), int(e["stars"]))
	_show_win(int(e["score"]), int(e["stars"]))


func _show_win(score: int, stars: int) -> void:
	var box := _popup("win", I18n.t("ui.win.title"),
			[I18n.t("ui.win.praise"), I18n.t("ui.win.score", {"score": score})] as Array[String], [])
	var row := StarRow.new()
	row.stars = stars
	row.custom_minimum_size = Vector2(0, UiTokens.num("buttonLargeHeight"))
	box.add_child(row)
	box.move_child(row, 1)
	var has_next := level_index >= 0 and level_index + 1 < GameData.levels.size()
	if has_next and meta != null:
		has_next = meta.progress.is_unlocked(LevelList.level_id_of(level_index + 1))
	if has_next:
		var nb := UiTheme.button(I18n.t("ui.next_level"))
		nb.name = "Next"
		nb.pressed.connect(_on_next)
		PopupFrame.footer(box).add_child(nb)
	var rb := UiTheme.make_secondary(UiTheme.button(I18n.t("ui.retry")))
	rb.name = "Retry"
	rb.pressed.connect(_on_retry)
	PopupFrame.footer(box).add_child(rb)
	var bb := UiTheme.make_secondary(UiTheme.button(I18n.t("ui.back")))
	bb.name = "Back"
	bb.pressed.connect(_on_back)
	PopupFrame.footer(box).add_child(bb)


# ---------------------------------------------------------------- fail flow (S11 A / B)

func _on_level_lost() -> void:
	_hint_timer.stop()
	_set_whip_mode(false)
	_board.input_enabled = false
	if meta != null:
		meta.level_lost()
	_open_fail_flow()


## State A (offer) only when the +5 ad is unused AND an ad can be shown; otherwise straight to B.
func _open_fail_flow() -> void:
	if meta != null and meta.can_offer_ad(AdsService.KIND_EXTRA_MOVES):
		_show_fail_offer()
	else:
		_show_fail_result()


func _fail_frame(kind: String) -> VBoxContainer:
	if _fail_box != null and is_instance_valid(_fail_box) and _popup_kind.begins_with("lose"):
		PopupFrame.clear(_fail_box)
		_popup_kind = kind
		popup_shown.emit(kind)
		return _fail_box
	_fail_box = _popup(kind, "", [] as Array[String], [])
	return _fail_box


## The shortfall lines both states show (points short, or the goals left).
func _fail_summary(box: VBoxContainer) -> void:
	box.add_child(UiTheme.label(I18n.t("ui.fail.title"), "fontHeadline", true))
	box.add_child(UiTheme.label(I18n.t("ui.fail.encourage"), "fontBody"))
	if _target > 0:
		if _target > game.score:
			box.add_child(UiTheme.label(I18n.t("ui.fail.points_short", {"n": _target - game.score}), "fontBody"))
	else:
		box.add_child(UiTheme.label(I18n.t("ui.fail.goals_left"), "fontBody"))
		box.add_child(UiTheme.label(_target_text(), "fontTitle", true))


func _show_fail_offer() -> void:
	var box := _fail_frame("lose_offer")
	_fail_state = "offer"
	var close := CloseButton.new()
	close.pressed.connect(_on_fail_decline)
	box.add_child(close)
	_fail_summary(box)
	box.add_child(UiTheme.label(I18n.t("ui.fail.extra_moves_offer"), "fontBody"))
	_ad_btn = AdButton.new().setup(I18n.t("ui.ad.watch_moves"), PopupFrame.inner_width(_popup_width()))
	_ad_btn.name = "AdButton"
	_ad_btn.pressed.connect(_on_offer_ad_pressed)
	_ad_btn.timed_out.connect(_on_offer_ad_timeout)
	PopupFrame.footer(box).add_child(_ad_btn)
	_ad_status = UiTheme.label("", "fontCaption", false, "colorTextSecondary")
	_ad_status.name = "AdStatus"
	PopupFrame.footer(box).add_child(_ad_status)
	var no := UiTheme.make_secondary(UiTheme.button(I18n.t("ui.ad.no_thanks")))
	no.name = "NoThanks"
	no.pressed.connect(_on_fail_decline)
	PopupFrame.footer(box).add_child(no)


func _on_offer_ad_pressed() -> void:
	_ad_status.text = ""
	_ad_btn.set_loading(true)   # first: the stub answers inside request_rewarded
	if not meta.request_rewarded(AdsService.KIND_EXTRA_MOVES, _on_offer_ad_done):
		_ad_btn.set_loading(false)


func _on_offer_ad_done(_kind: String, outcome: String) -> void:
	if _fail_state != "offer":
		return
	_ad_btn.set_loading(false)
	match outcome:
		AdsService.REWARDED:
			_apply_extra_moves()
		AdsService.DECLINED:
			_ad_status.text = I18n.t("ui.ad.not_finished")
		_:
			_ad_status.text = I18n.t("ui.ad.failed")


func _on_offer_ad_timeout() -> void:
	meta.cancel_pending_ad()
	_ad_btn.set_loading(false)
	_ad_status.text = I18n.t("ui.ad.failed")


## The reward is saved (Meta recorded the "continue" command): +5 moves, play on.
func _apply_extra_moves() -> void:
	_close_popups()
	busy = true
	var events := game.continue_level()
	show_toast(I18n.t("ui.ad.moves_added"))
	await _player.play(events)
	_update_hud()
	_set_ready()
	turn_finished.emit()


## Leaving state A without the reward (No thanks, X, Android Back) is the fail.
func _on_fail_decline() -> void:
	if _fail_state != "offer":
		return
	meta.cancel_pending_ad()
	_show_fail_result()


## State B. The Khinkali is taken (and saved) BEFORE this is drawn.
func _show_fail_result() -> void:
	var before := 0
	var charged := false
	if meta != null:
		before = meta.lives_now()
		charged = not meta.leave_fail_screen().is_empty()
		if not meta.last_save_ok:
			show_toast(I18n.t("ui.error.save_retry"))
	var box := _fail_frame("lose_result")
	_fail_state = "result"
	var close := CloseButton.new()
	close.pressed.connect(_leave.bind(false))
	box.add_child(close)
	_fail_summary(box)
	if meta != null:
		var bar := KhinkaliBar.new().setup(meta, false, true)
		bar.alignment = FlowContainer.ALIGNMENT_CENTER
		box.add_child(bar)
		if charged:
			bar.show_lost(before)
			box.add_child(UiTheme.label(I18n.t("ui.fail.khinkali_lost"), "fontBody"))
		if meta.lives_now() <= 0:
			box.add_child(UiTheme.label(I18n.t("ui.khinkali.empty.body"), "fontBody"))
		if _fail_count() == 1:
			box.add_child(UiTheme.label(I18n.t("ui.fail.first"), "fontBody", false, "colorTextSecondary"))
	var retry := UiTheme.button(I18n.t("ui.retry"))
	retry.name = "Retry"
	retry.pressed.connect(_on_fail_retry)
	PopupFrame.footer(box).add_child(retry)
	var back := UiTheme.make_secondary(UiTheme.button(I18n.t("ui.to_map" if meta != null else "ui.back")))
	back.name = "BackToMap"
	back.pressed.connect(_leave.bind(false))
	PopupFrame.footer(box).add_child(back)


## Failed attempts in the local log (first-ever fail: exactly this one).
func _fail_count() -> int:
	var n := 0
	for e in meta.attempts.attempt_log:
		if str(e.get("result", "")) != AttemptService.RESULT_WON:
			n += 1
	return n


## Retry never disappears; at 0 Khinkali it opens S12 instead of a round.
func _on_fail_retry() -> void:
	if meta != null and meta.lives_now() <= 0:
		out_of_lives.emit(level_index)
	else:
		_on_retry()
