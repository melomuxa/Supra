extends Control
## App root: owns the one `Meta` (saves, Khinkali, progress, boosters, ads) and moves between the
## level list, the board, S12 (out of Khinkali) and S13 (Settings). On a cold start it resumes an
## unfinished attempt (docs/ux/m3-screens.md §5). Android Back never quits from a board.
## User args: `--screenshots[=<dir>]` scripted screenshot mode (own temp save, fake clock),
## `--save=<path>` save file (default user://save.json), `--unlock-all` (debug builds: open every level).

## Inject a Meta (tests: FakeClock + temp save) BEFORE adding this node to the tree.
var meta: Meta = null
## Skip the cold-start resume (screenshot mode drives the flow itself).
var resume_on_start: bool = true

var _list: LevelList
var _game: GameScreen
var _settings: SettingsScreen = null
var _s12: OutOfLivesPopup = null
var _toast: UiToast
var _game_dirty: bool = false
var _screenshots: bool = false
## The attempt could not be resumed; why ("" = fine). Set by resume_from_save().
var resume_note: String = ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # see GameScreen._ready: let touches reach the board
	get_tree().quit_on_go_back = false
	var shot_dir := ""
	var save_path := SaveService.DEFAULT_PATH
	var unlock_all := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshots"):
			_screenshots = true
			shot_dir = arg.get_slice("=", 1) if arg.contains("=") else ""
		elif arg.begins_with("--save="):
			save_path = arg.get_slice("=", 1)
		elif arg == "--unlock-all":
			unlock_all = true
	if meta != null:
		_screenshots = false   # an injected Meta (tests, a second Main in screenshot mode) never scripts
	if meta == null:
		if _screenshots:
			var p := "user://screenshots_save.json"
			SaveService.new(p).delete_all()
			meta = Meta.load_from(p, FakeClock.new(1800000000), StubAdsService.new())
		else:
			meta = Meta.load_from(save_path)
	if unlock_all:
		meta.dev_unlock_all()
	if _screenshots:
		ScreenshotMode.apply_args(meta)   # notch override + text size before any screen is built
	apply_settings()
	_build()
	if _screenshots:
		resume_on_start = false
		var mode := ScreenshotMode.new()
		add_child(mode)
		mode.run(self, shot_dir)
	elif resume_on_start:
		resume_from_save.call_deferred()


func _build() -> void:
	theme = UiTheme.build()
	_game = _make_game()
	_list = LevelList.new().setup(meta)
	add_child(_list)
	_list.level_chosen.connect(open_level)
	_list.settings_requested.connect(show_settings)
	_list.out_of_lives_requested.connect(show_out_of_lives.bind(-1))
	_list.toast_requested.connect(toast)
	_toast = UiToast.new()
	_toast.name = "Toast"
	add_child(_toast)
	resized.connect(func() -> void: _toast.place(size, UiTokens.num("popupGap")))


func _make_game() -> GameScreen:
	var g := GameScreen.new()
	g.meta = meta
	g.visible = false
	add_child(g)
	move_child(g, 0)
	g.back_requested.connect(show_list)
	g.level_requested.connect(open_level)
	g.settings_requested.connect(show_settings)
	g.out_of_lives.connect(func(index: int) -> void: show_out_of_lives(index))
	g.start_refused.connect(_on_start_refused)
	return g


## Settings that act outside the Settings sheet: reduce motion (core view timings and tweens) and
## the text size scale. Sound, music and haptics are stored for the audio / haptics wave.
func apply_settings() -> void:
	GameData.motion.reduce_motion = meta.settings.reduce_motion
	UiTokens.set_text_size(meta.settings.text_size)


## Tells the player something in one line (3 s).
func toast(text: String, ms: int = -1) -> void:
	_toast.place(size, UiTokens.num("popupGap"))
	_toast.show_text(text, ms)


func toast_label() -> UiToast:
	return _toast


func game_screen() -> GameScreen:
	return _game


func level_list() -> LevelList:
	return _list


func out_of_lives_popup() -> OutOfLivesPopup:
	return _s12


func settings_screen() -> SettingsScreen:
	return _settings


# ------------------------------------------------------------------ navigation

## Back on the list. An attempt can never stay open after the board is left: a safety net ends it
## through `quit_attempt()` (docs/tech/meta-layer.md UI contract 3).
func show_list(charged: bool = false) -> void:
	if meta.attempts.has_attempt():
		charged = bool(meta.quit_attempt()["charged"]) or charged
	_close_s12()
	_game.visible = false
	_list.visible = true
	_list.refresh()
	if charged:
		toast(I18n.t("ui.fail.khinkali_lost"))


func open_level(index: int) -> void:
	if not meta.progress.is_unlocked(LevelList.level_id_of(index)):
		return
	if not meta.can_start_round():
		show_out_of_lives(index)
		return
	_close_s12()
	if _game_dirty:
		_game.queue_free()
		remove_child(_game)
		_game = _make_game()
		_game_dirty = false
	_list.visible = false
	_game.visible = true
	_game.start_level(index)


func _on_start_refused(reason: String) -> void:
	var idx := _game.level_index
	show_list()
	match reason:
		"no_lives":
			show_out_of_lives(idx)
		"save_failed":
			toast(I18n.t("ui.error.save_retry"))


## Cold start: a stored attempt is replayed headlessly and the board is shown directly (no list
## flash). A dropped one (data updated / too long) is a free quit with a one-line toast.
func resume_from_save() -> void:
	await get_tree().process_frame
	if _game.game != null or _game.visible:
		return   # the player (or a test) already started a level: nothing to resume
	var a := meta.resume_attempt()
	if a.is_empty():
		return
	var index := -1
	if not a.has("status"):
		for i in GameData.levels.size():
			if LevelList.level_id_of(i) == str(a.get("level_id", "")):
				index = i
		if index >= 0:
			var lv := GameData.load_level(index)
			a = meta.resume_attempt(lv)
			if not a.has("status"):
				_list.visible = false
				_game.visible = true
				await _game.resume_level_data(lv, a)
				return
		else:
			a = meta.drop_unreplayable()
	resume_note = str(a.get("status", "dropped"))
	_list.refresh()
	toast(I18n.t("ui.error.generic"))


func show_out_of_lives(retry_index: int = -1) -> void:
	_close_s12()
	_s12 = OutOfLivesPopup.new().setup(meta, size.x)
	add_child(_s12)
	move_child(_s12, get_child_count() - 2)   # under the toast
	_s12.toast_requested.connect(toast)
	_s12.closed.connect(func() -> void:
		var from_board := _game.visible
		_close_s12()
		if from_board:
			show_list())
	_s12.play_requested.connect(func() -> void:
		_close_s12()
		if retry_index >= 0:
			open_level(retry_index))


func _close_s12() -> void:
	if _s12 != null:
		_s12.queue_free()
		remove_child(_s12)
		_s12 = null


func show_settings() -> void:
	if _settings != null:
		return
	_settings = SettingsScreen.new().setup(meta)
	add_child(_settings)
	move_child(_settings, get_child_count() - 2)
	_settings.closed.connect(close_settings)
	_settings.toast_requested.connect(toast)
	_settings.changed.connect(_on_setting_changed)


func close_settings() -> void:
	if _settings != null:
		_settings.queue_free()
		remove_child(_settings)
		_settings = null


func _on_setting_changed(key: String) -> void:
	apply_settings()
	if key == "text_size":
		theme = UiTheme.build()
		_game_dirty = true
		_list.rebuild()
		if _settings != null:
			_settings.rebuild()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back()


## Android Back: close what is on top; on a board it opens the pause popup, never quits.
func handle_back() -> void:
	if _settings != null:
		close_settings()
	elif _s12 != null:
		_s12.closed.emit()
	elif _game.visible:
		_game.handle_back()
