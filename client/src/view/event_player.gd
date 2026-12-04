class_name EventPlayer
extends Node
## Plays a logic event list (match-rules §14) on a BoardView with motion.json timings.
## Emits `event_played` for every event (after its animation) so the HUD can follow.
## Falls and spawns of one step animate together.

signal event_played(e: Dictionary)
## Emitted when tiles of a step are cleared (for score popups): centroid in board coords.
signal cleared_at(center: Vector2)

var board: BoardView
var motion: MotionConfig
var playing: bool = false
var _last_clear_center: Vector2 = Vector2.ZERO


func setup(p_board: BoardView, p_motion: MotionConfig) -> void:
	board = p_board
	motion = p_motion


func last_clear_center() -> Vector2:
	return _last_clear_center


func play(events: Array[Dictionary]) -> void:
	playing = true
	var i := 0
	while i < events.size():
		var e: Dictionary = events[i]
		match str(e["type"]):
			EventLog.LEVEL_STARTED:
				board.build(e)
			EventLog.SWAPPED:
				await _swap(e)
			EventLog.SWAP_REJECTED:
				await _reject(e)
			EventLog.CASCADE_STEP:
				await _wait(motion.sec("cascade_step_pause_ms"))
			EventLog.TILES_CLEARED:
				await _clear(e)
			EventLog.TILES_FELL:
				var spawn: Dictionary = {}
				if i + 1 < events.size() and events[i + 1]["type"] == EventLog.TILES_SPAWNED:
					spawn = events[i + 1]
				await _fall_and_spawn(e, spawn)
				if not spawn.is_empty():
					event_played.emit(e)
					i += 1
					e = spawn
			EventLog.TILES_SPAWNED:
				await _fall_and_spawn({}, e)
			EventLog.SHUFFLED:
				await _shuffle(e)
			EventLog.LEVEL_WON, EventLog.LEVEL_LOST:
				await _wait(motion.sec("result_popup_delay_ms"))
		event_played.emit(e)
		i += 1
	playing = false


func _wait(sec: float) -> void:
	if sec > 0.0:
		await board.get_tree().create_timer(sec).timeout


func _run(tween: Tween, has_work: bool) -> void:
	if has_work:
		await tween.finished
	else:
		tween.kill()


func _cell(v: Variant) -> Vector2i:
	return Vector2i(int(v[0]), int(v[1]))


func _swap(e: Dictionary) -> void:
	var a := _cell(e["from"])
	var b := _cell(e["to"])
	var ta := board.tile(int(e["ids"][0]))
	var tb := board.tile(int(e["ids"][1]))
	board.id_at[b] = int(e["ids"][0])
	board.id_at[a] = int(e["ids"][1])
	var tw := board.create_tween().set_parallel(true)
	var d := motion.sec("swap.ms")
	var tr := motion.trans_type("swap.ease")
	var ea := motion.ease_type("swap.ease")
	if ta != null:
		tw.tween_property(ta, "position", board.cell_pos(b), d).set_trans(tr).set_ease(ea)
	if tb != null:
		tw.tween_property(tb, "position", board.cell_pos(a), d).set_trans(tr).set_ease(ea)
	await _run(tw, ta != null or tb != null)


## Swap there and back (half the duration each way).
func _reject(e: Dictionary) -> void:
	var a := _cell(e["from"])
	var b := _cell(e["to"])
	var ta := board.tile_at(a)
	var tb := board.tile_at(b)
	if ta == null or tb == null or absi(a.x - b.x) + absi(a.y - b.y) != 1:
		return
	var half := motion.sec("swap_reject.ms") * 0.5
	var tr := motion.trans_type("swap_reject.ease")
	var ea := motion.ease_type("swap_reject.ease")
	var pa := board.cell_pos(a)
	var pb := board.cell_pos(b)
	var tw := board.create_tween().set_parallel(true)
	tw.tween_property(ta, "position", pb, half).set_trans(tr).set_ease(ea)
	tw.tween_property(tb, "position", pa, half).set_trans(tr).set_ease(ea)
	tw.chain().tween_property(ta, "position", pa, half).set_trans(tr).set_ease(ea)
	tw.tween_property(tb, "position", pb, half).set_trans(tr).set_ease(ea)
	await tw.finished


func _clear(e: Dictionary) -> void:
	var tiles: Array = e["tiles"]
	var d := motion.sec("clear.ms")
	var stagger := motion.sec("clear.stagger_ms")
	var tr := motion.trans_type("clear.ease")
	var ea := motion.ease_type("clear.ease")
	var tw := board.create_tween().set_parallel(true)
	var gone: Array[TileView] = []
	var center := Vector2.ZERO
	for i in tiles.size():
		var info: Dictionary = tiles[i]
		var c := _cell(info["cell"])
		center += board.cell_pos(c)
		var t := board.tile(int(info["id"]))
		if board.id_at.get(c, -1) == int(info["id"]):
			board.id_at.erase(c)
		if t == null:
			continue
		board.tiles.erase(t.piece_id)
		gone.append(t)
		tw.tween_property(t, "scale", Vector2.ZERO, d).set_trans(tr).set_ease(ea).set_delay(i * stagger)
	if not tiles.is_empty():
		_last_clear_center = center / tiles.size()
		cleared_at.emit(_last_clear_center)
	await _run(tw, not gone.is_empty())
	for t in gone:
		t.queue_free()


func _fall_and_spawn(fell: Dictionary, spawned: Dictionary) -> void:
	var tw := board.create_tween().set_parallel(true)
	var work := false
	var bounce := motion.bounce_enabled()
	var b_px := motion.num("fall.bounce_px")
	var b_sec := motion.sec("fall.bounce_ms")
	if not fell.is_empty():
		var tr := motion.trans_type("fall.ease")
		var ea := motion.ease_type("fall.ease")
		for mv in fell["moves"]:
			var from := _cell(mv["from"])
			var id := int(mv["id"])
			if board.id_at.get(from, -1) == id:
				board.id_at.erase(from)
		for mv in fell["moves"]:
			var to := _cell(mv["to"])
			var id := int(mv["id"])
			board.id_at[to] = id
			var t := board.tile(id)
			if t == null:
				continue
			var dist := float(to.y - _cell(mv["from"]).y)
			_add_drop(tw, t, board.cell_pos(to), motion.fall_sec(dist), tr, ea, bounce, b_px, b_sec)
			work = true
	if not spawned.is_empty():
		var tr2 := motion.trans_type("spawn.ease")
		var ea2 := motion.ease_type("spawn.ease")
		for info in spawned["tiles"]:
			var cell := _cell(info["cell"])
			var from := _cell(info["from"])
			var t := board.add_tile(int(info["id"]), int(info["kind"]), board.cell_pos(from))
			board.id_at[cell] = t.piece_id
			var dist := float(cell.y - from.y)
			_add_drop(tw, t, board.cell_pos(cell), motion.fall_sec(dist), tr2, ea2, bounce, b_px, b_sec)
			work = true
	await _run(tw, work)


func _add_drop(tw: Tween, t: Node2D, target: Vector2, d: float, tr: Tween.TransitionType,
		ea: Tween.EaseType, bounce: bool, b_px: float, b_sec: float) -> void:
	tw.tween_property(t, "position", target, d).set_trans(tr).set_ease(ea)
	if bounce and b_px > 0.0 and b_sec > 0.0:
		var up := target - Vector2(0.0, b_px)
		tw.tween_property(t, "position", up, b_sec * 0.5).set_delay(d) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(t, "position", target, b_sec * 0.5).set_delay(d + b_sec * 0.5) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _shuffle(e: Dictionary) -> void:
	var d := motion.sec("shuffle.ms")
	var tr := motion.trans_type("shuffle.ease")
	var ea := motion.ease_type("shuffle.ease")
	var tw := board.create_tween().set_parallel(true)
	var work := false
	if e["mode"] == "permute":
		var moved: Dictionary = {}
		for mv in e["moves"]:
			moved[int(mv["id"])] = _cell(mv["to"])
		for id in moved:
			board.id_at[moved[id]] = id
			var t := board.tile(id)
			if t != null:
				tw.tween_property(t, "position", board.cell_pos(moved[id]), d).set_trans(tr).set_ease(ea)
				work = true
	else:
		for ch in e["changes"]:
			var t := board.tile(int(ch["id"]))
			if t != null:
				t.set_kind(int(ch["kind"]))
				t.scale = Vector2.ZERO
				tw.tween_property(t, "scale", Vector2.ONE, d).set_trans(tr).set_ease(ea)
				work = true
	await _run(tw, work)
