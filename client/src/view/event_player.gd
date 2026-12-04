class_name EventPlayer
extends Node
## Plays a logic event list (match-rules §14) on a BoardView with motion.json timings.
## Emits `event_played` for every event (after its animation) so the HUD can follow.
## Falls and spawns of one step animate together. M2 events (specials, combos, blockers,
## boosters) get PLACEHOLDER_ effects timed by motion.json `special` / `combo` / `blocker` / `booster`;
## obstacles (Grapevine telegraph / spread / cut, ingredient exits) by motion.json `obstacle`.

signal event_played(e: Dictionary)
## Emitted when tiles of a step are cleared (for score popups): centroid in board coords.
signal cleared_at(center: Vector2)
## A special was created (match or combo conversion) or activated: the HUD may name it.
signal special_shown(special: String, center: Vector2)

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
			EventLog.INGREDIENT_DROPPED:
				await _ingredient_dropped(e)
			EventLog.VINE_TELEGRAPH:
				board.set_telegraph(e["cell"], motion)
			EventLog.VINE_SPREAD:
				_vine_spread(e)
			EventLog.SPECIAL_CREATED:
				await _special_created(e)
			EventLog.SPECIAL_ACTIVATED:
				await _special_activated(e)
			EventLog.COMBO_ACTIVATED:
				board.flash_cells(e["targets"], motion.sec("special.flash_ms"))
				var center := _cell(e["center"])
				var tc := board.tile_at(center)
				if tc != null:
					_pulse(tc, motion.num("special.created_pop_scale"), motion.sec("combo.ms"))
				await _wait(motion.sec("combo.ms"))
			EventLog.BLOCKER_DAMAGED:
				await _blocker_damaged(e)
			EventLog.BLOCKER_CLEARED:
				await _blocker_cleared(e)
			EventLog.BOOSTER_USED:
				if e["cell"] != null:
					board.flash_cells([e["cell"]], motion.sec("booster.whip_ms"))
					await _wait(motion.sec("booster.whip_ms"))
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
			_add_drop(tw, t, board.cell_pos(to), motion.fall_sec(dist), tr, ea, bounce,
					_bounce_px(t, b_px), b_sec)
			work = true
	if not spawned.is_empty():
		var tr2 := motion.trans_type("spawn.ease")
		var ea2 := motion.ease_type("spawn.ease")
		for info in spawned["tiles"]:
			var cell := _cell(info["cell"])
			var from := _cell(info["from"])
			var t := board.add_tile(int(info["id"]), int(info["kind"]), board.cell_pos(from), "", 0,
					false, int(info.get("ingredient", 0)))
			board.id_at[cell] = t.piece_id
			var dist := float(cell.y - from.y)
			_add_drop(tw, t, board.cell_pos(cell), motion.fall_sec(dist), tr2, ea2, bounce,
					_bounce_px(t, b_px), b_sec)
			work = true
	await _run(tw, work)


## River Cobblestone settles heavier (motion-spec: bounce 8 px).
func _bounce_px(t: TileView, tile_px: float) -> float:
	return motion.num("obstacle.ingredient_bounce_px") if t.ing > 0 else tile_px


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


# ------------------------------------------------------------------ M2 placeholder effects

func _pulse(t: Node2D, s: float, d: float) -> void:
	t.scale = Vector2(s, s)
	var tw := t.create_tween()
	tw.tween_property(t, "scale", Vector2.ONE, d).set_trans(motion.trans_type("special.ease")) \
			.set_ease(motion.ease_type("special.ease"))


func _special_created(e: Dictionary) -> void:
	var d := motion.sec("special.convert_ms" if e["source"] == "combo" else "special.created_ms")
	var s := motion.num("special.created_pop_scale")
	var center := Vector2.ZERO
	var first := ""
	for info in e["pieces"]:
		var c := _cell(info["cell"])
		var id := int(info["id"])
		var sp := str(info["special"])
		var t := board.tile(id)
		if t != null:
			# combo conversion: the tile keeps its id and becomes a special
			t.set_special(sp)
		else:
			t = board.add_tile(id, int(info["kind"]), board.cell_pos(c), sp)
			board.id_at[c] = id
		_pulse(t, s, d)
		center += board.cell_pos(c)
		first = sp
	if not e["pieces"].is_empty():
		special_shown.emit(first, center / float(e["pieces"].size()))
	await _wait(d)


func _special_activated(e: Dictionary) -> void:
	var c := _cell(e["cell"])
	var sp := str(e["special"])
	var targets: Array = e["targets"]
	if sp == Piece.FALCON and not targets.is_empty():
		# the Mimino flies from its cell to its target
		var bird := TileView.new()
		var size := board.pitch - 2.0 * UiTokens.num("tileInnerPadding")
		bird.setup(-1, int(e["kind"]), size * 0.6, Color(ViewDefaults.PLACEHOLDER_MARKER_EDGE),
				UiTokens.num("tileOutline"), UiTokens.num("tileOutline"), Piece.FALCON)
		bird.position = board.cell_pos(c)
		board.fx_layer().add_child(bird)
		var fd := motion.sec("special.falcon_flight_ms")
		var tw := bird.create_tween()
		tw.tween_property(bird, "position", board.cell_pos_v(targets[0]), fd) \
				.set_trans(motion.trans_type("special.ease")).set_ease(motion.ease_type("special.ease"))
		tw.tween_callback(bird.queue_free)
		await _wait(fd)
	board.flash_cells(targets, motion.sec("special.flash_ms"))
	special_shown.emit(sp, board.cell_pos(c))
	await _wait(motion.sec("special.activate_ms"))


func _blocker_damaged(e: Dictionary) -> void:
	var c := _cell(e["cell"])
	var hp := int(e["hp_after"])
	if e["blocker"] == "floor":
		board.set_floor(c, hp)
		return
	var t := board.tile(int(e["id"]))
	if t == null:
		return
	t.set_hp(hp)
	if hp > 0:
		_pulse(t, motion.num("blocker.hit_scale"), motion.sec("blocker.hit_ms"))
		await _wait(motion.sec("blocker.hit_ms"))


func _blocker_cleared(e: Dictionary) -> void:
	var c := _cell(e["cell"])
	match str(e["blocker"]):
		"floor":
			board.set_floor(c, 0)
		"lock":
			var t := board.tile_at(c)
			if t != null:
				t.set_locked(false)
				_pulse(t, motion.num("blocker.hit_scale"), motion.sec("blocker.hit_ms"))
		"vine":
			# the cut: the tile stays (or the whip removed it earlier in the same wave)
			var t := board.tile(int(e["id"]))
			if t != null:
				t.set_vine(false)
				_pulse(t, motion.num("blocker.hit_scale"), motion.sec("obstacle.vine_cut_ms"))
		"crate":
			var id := int(e["id"])
			var t := board.tile(id)
			if board.id_at.get(c, -1) == id:
				board.id_at.erase(c)
			if t == null:
				return
			board.tiles.erase(id)
			var d := motion.sec("blocker.clear_ms")
			var tw := t.create_tween()
			tw.tween_property(t, "scale", Vector2.ZERO, d).set_trans(motion.trans_type("clear.ease")) \
					.set_ease(motion.ease_type("clear.ease"))
			tw.tween_callback(t.queue_free)
			await _wait(d)


# ------------------------------------------------------------------ obstacles (obstacles.md)

## R-213: the ingredient leaves through the bottom of its column.
func _ingredient_dropped(e: Dictionary) -> void:
	var c := _cell(e["cell"])
	var id := int(e["id"])
	var t := board.tile(id)
	if board.id_at.get(c, -1) == id:
		board.id_at.erase(c)
	if t == null:
		return
	board.tiles.erase(id)
	var d := motion.sec("obstacle.ingredient_exit_ms")
	var tw := t.create_tween().set_parallel(true)
	tw.tween_property(t, "position", board.cell_pos(c) + Vector2(0.0, board.pitch * 0.5), d) \
			.set_trans(motion.trans_type("obstacle.ease")).set_ease(motion.ease_type("obstacle.ease"))
	tw.tween_property(t, "modulate:a", 0.0, d)
	tw.chain().tween_callback(t.queue_free)
	await _wait(d)


## R-233: the telegraphed tile becomes vined. Non-blocking (motion-spec: spread at turn end).
func _vine_spread(e: Dictionary) -> void:
	board.set_telegraph(null, null)
	var t := board.tile(int(e["id"]))
	if t == null:
		return
	t.set_vine(true)
	_pulse(t, motion.num("special.created_pop_scale"), motion.sec("obstacle.vine_grow_ms"))
