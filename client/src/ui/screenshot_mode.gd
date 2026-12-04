class_name ScreenshotMode
extends Node
## Dev tool: loads a level, plays a scripted cascading move, auto-plays to the end with the hint
## and saves viewport PNGs (level list, board, mid-cascade, result). Needs a window (not --headless):
##   godot --path client -- --screenshots[=<absolute dir>]     (default: <repo>/build/screens)
## Optional user arg --level=<region.city.NN> picks the level (default kakheti.gurjaani.02).

const AUTOPLAY_TIME_SCALE := 8.0
const MAX_ATTEMPTS := 4

var _out: String = ""
var _main: Node
var _cascade_shot_taken: bool = false


func run(main: Node, dir: String) -> void:
	_main = main
	_out = dir if dir != "" else ProjectSettings.globalize_path("res://").path_join("../build/screens").simplify_path()
	DirAccess.make_dir_recursive_absolute(_out)
	await _frames(20)
	await _capture("00_level_list.png")
	var index := _pick_level()
	var screen: GameScreen = main.game_screen()
	screen.event_played.connect(_on_event)
	main.open_level(index)
	await _until_idle(screen)
	await _frames(10)
	await _capture("01_board.png")
	var mv := _best_cascade_move(screen.game)
	screen.request_swap(mv[0], mv[1])
	await screen.turn_finished
	await _frames(10)
	await _capture("01b_after_first_move.png")
	for attempt in MAX_ATTEMPTS:
		Engine.time_scale = AUTOPLAY_TIME_SCALE
		while screen.game.is_playing():
			var h := screen.game.hint()
			screen.request_swap(h[0], h[1])
			await screen.turn_finished
		Engine.time_scale = 1.0
		await _until_popup(screen)
		await _wait(0.6)
		if screen.game.status == Match3Game.STATUS_WON:
			await _capture("03_win.png")
			break
		await _capture("03_lose_attempt%d.png" % (attempt + 1))
		main.open_level(index)
		await _until_idle(screen)
	print("screenshots saved to ", _out)
	get_tree().quit()


func _pick_level() -> int:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--level="):
			var want := arg.get_slice("=", 1)
			for i in GameData.levels.size():
				var e: Dictionary = GameData.levels[i]
				if "%s.%s.%02d" % [e["region"], e["city"], e["round"]] == want:
					return i
	for i in GameData.levels.size():
		if GameData.levels[i]["city"] == "gurjaani" and int(GameData.levels[i]["round"]) == 2:
			return i
	return 0


## The valid move whose full turn (previewed on a clone, so deterministic) cascades the most.
func _best_cascade_move(game: Match3Game) -> Array:
	var best: Array = game.legal_swaps()[0]
	var best_steps := 0
	for mv in game.legal_swaps():
		var c := game.clone()
		c.swap(mv[0], mv[1])
		if c.last_steps > best_steps:
			best_steps = c.last_steps
			best = mv
	return best


func _on_event(e: Dictionary) -> void:
	if e["type"] == EventLog.CASCADE_STEP and not _cascade_shot_taken:
		_cascade_shot_taken = true
		await _wait(GameData.motion.sec("clear.ms") * 0.5)
		await _capture("02_mid_cascade.png")


func _until_idle(screen: GameScreen) -> void:
	while screen.busy:
		await _frames(1)


func _until_popup(screen: GameScreen) -> void:
	await _frames(1)
	while screen.busy or screen._popup_layer.get_child_count() == 0:
		await _frames(1)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _capture(file: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := _out.path_join(file)
	img.save_png(path)
	print("saved ", path)
