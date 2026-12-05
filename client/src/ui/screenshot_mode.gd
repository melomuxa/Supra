class_name ScreenshotMode
extends Node
## Dev tool: loads a level, plays a scripted cascading move, auto-plays to the end with the hint
## and saves viewport PNGs (level list, board, mid-cascade, result). Needs a window (not --headless):
##   godot --path client -- --screenshots[=<absolute dir>] [--notch=59[,34]] [--text=xlarge]     (default: <repo>/build/screens)
## Optional user arg --level=<region.city.NN> picks the level (default kakheti.gurjaani.02).
## M3: Main gives this mode its own temp save, a FakeClock and a stub ad adapter, so Khinkali states
## (full / partial / out), the fail popup states, S12, pause + confirm, resume and Settings can be
## put on screen without touching the player's save.

const AUTOPLAY_TIME_SCALE := 8.0
const MAX_ATTEMPTS := 4

var _out: String = ""
var _main: Node
var _cascade_shot_taken: bool = false


## Reads the display user args. Main calls this BEFORE it builds the screens (bug 018: the override
## must be set before the first list is laid out). `--notch=59[,34]` fakes a Dynamic Island / home
## indicator; `--text=<small|normal|large|xlarge>` sets the text size of the screenshot save.
static func apply_args(meta: Meta) -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--notch="):
			var v := arg.get_slice("=", 1).split(",")
			SafeArea.override = Vector2(float(v[0]), float(v[1]) if v.size() > 1 else 34.0)
		elif arg.begins_with("--text=") and meta != null:
			meta.set_setting("text_size", arg.get_slice("=", 1))


func run(main: Node, dir: String) -> void:
	_main = main
	_out = dir if dir != "" else ProjectSettings.globalize_path("res://").path_join("../build/screens").simplify_path()
	DirAccess.make_dir_recursive_absolute(_out)
	await _frames(20)
	var meta: Meta = main.meta
	meta.dev_unlock_all()
	main.level_list().refresh()
	await _frames(3)
	await _capture("00_level_list.png")
	_set_lives(meta, 1, 400)
	main.level_list().khinkali_bar().tick()
	await _frames(3)
	await _capture("04_list_khinkali_partial.png")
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
		_set_lives(meta, 3, 0)
		main.open_level(index)
		await _until_idle(screen)
	await _m3_shots(main)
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


# ---------------------------------------------------------------- M3 screens

func _set_lives(meta: Meta, n: int, elapsed_s: int) -> void:
	meta.lives.lives = n
	meta.lives.regen_anchor_ts = meta.now() - elapsed_s


func _press(root: Node, node_name: String) -> void:
	var b := root.find_child(node_name, true, false) as Button
	if b != null:
		b.pressed.emit()
	else:
		push_warning("screenshot: no button %s" % node_name)


func _play_hints(screen: GameScreen, max_moves: int = 99) -> void:
	Engine.time_scale = AUTOPLAY_TIME_SCALE
	var n := 0
	while screen.game.is_playing() and n < max_moves:
		var h := screen.game.hint()
		screen.request_swap(h[0], h[1])
		await screen.turn_finished
		n += 1
	Engine.time_scale = 1.0


func _m3_shots(main: Node) -> void:
	var meta: Meta = main.meta
	var screen: GameScreen = main.game_screen()
	_set_lives(meta, 3, 0)
	main.show_list()
	# fail popup: state A (offer), then B (result with the lost glyph)
	main.level_list().visible = false
	screen.visible = true
	var lv := GameData.load_level(0)
	lv.moves = 2
	lv.goals = [{"type": "score", "target": 999999}]
	screen.start_level_data(lv)
	await _until_idle(screen)
	await _play_hints(screen)
	await _until_popup(screen)
	await _wait(0.6)
	await _capture("10_fail_offer.png")
	_press(screen, "NoThanks")
	await _wait(0.9)
	await _capture("11_fail_result.png")
	# S12 out of Khinkali: normal, then the daily cap reached
	main.show_list()
	_set_lives(meta, 0, 300)
	main.show_out_of_lives()
	await _frames(5)
	await _capture("12_s12_out.png")
	meta.lives.ad_day = (meta.now() + meta.clock.utc_offset_s()) / 86400
	meta.lives.ad_count = meta.economy.ad_life_daily_cap
	main.out_of_lives_popup().refresh()
	await _frames(5)
	await _capture("13_s12_cap_reached.png")
	main.show_list()
	# pause popup before / after the first move, and the costly-quit confirm
	_set_lives(meta, 3, 0)
	meta.lives.ad_count = 0
	main.open_level(0)
	await _until_idle(screen)
	await _frames(5)
	_press(screen, "Pause")
	await _frames(5)
	await _capture("14_pause_free.png")
	_press(screen, "Resume")
	await _frames(3)
	await _play_hints(screen, 1)
	await _frames(5)
	_press(screen, "Pause")
	await _frames(5)
	await _capture("15_pause_costs.png")
	_press(screen, "Leave")
	await _frames(5)
	await _capture("16_quit_confirm.png")
	_press(screen, "ConfirmStay")
	await _frames(3)
	# resume after a kill: a new Meta on the same save, a new Main (the old one is hidden)
	var clock: Clock = meta.clock
	var meta2 := Meta.load_from("user://screenshots_save.json", clock, StubAdsService.new())
	var main2: Control = load("res://src/ui/main.tscn").instantiate()
	main2.meta = meta2
	main.visible = false
	main.get_parent().add_child(main2)
	await _wait(1.2)
	await _capture("17_resume_toast.png")
	main2.show_settings()
	await _frames(5)
	await _capture("18_settings.png")
	meta2.set_setting("text_size", "xlarge")
	main2._on_setting_changed("text_size")
	await _frames(5)
	await _capture("19_settings_xlarge.png")
	meta2.set_setting("text_size", "normal")
	main2._on_setting_changed("text_size")
