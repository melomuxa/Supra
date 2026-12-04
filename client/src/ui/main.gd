extends Control
## App root: level list <-> game screen. With the user arg `--screenshots[=<dir>]` it runs the
## scripted screenshot mode instead (see ScreenshotMode).

var _list: LevelList
var _game: GameScreen


func _ready() -> void:
	theme = UiTheme.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # see GameScreen._ready: let touches reach the board
	_game = GameScreen.new()
	_game.visible = false
	add_child(_game)
	_game.back_requested.connect(show_list)
	_game.level_requested.connect(open_level)
	_list = LevelList.new()
	add_child(_list)
	_list.level_chosen.connect(open_level)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshots"):
			var dir := ""
			if arg.contains("="):
				dir = arg.get_slice("=", 1)
			var mode := ScreenshotMode.new()
			add_child(mode)
			mode.run(self, dir)


func show_list() -> void:
	_game.visible = false
	_list.visible = true


func open_level(index: int) -> void:
	_list.visible = false
	_game.visible = true
	_game.start_level(index)


func game_screen() -> GameScreen:
	return _game
