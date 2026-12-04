class_name BoardView
extends Node2D
## Draws the board from the level mask, owns the TileViews and turns touches into swap requests.
## It never touches game logic; the EventPlayer moves tiles according to the event list.
## M2: floor layers under the cells, effect flashes, and a target mode (Chokha Whip) in which a tap
## on a cell emits `cell_tapped` instead of selecting / swapping.
## M2 wave 2: the Grapevine telegraph (a pulsing marked cell, obstacles.md R-233).

signal swap_requested(from: Vector2i, to: Vector2i)
## Target mode only: a tap (press and release on the same cell).
signal cell_tapped(cell: Vector2i)
## Any pointer input on the board (restarts the idle-hint timer).
signal player_input

var cols: int = 0
var rows: int = 0
var pitch: float = 48.0
var input_enabled: bool = false
## Chokha Whip target mode: taps pick a cell, no selection or swap; the board is dimmed.
var target_mode: bool = false:
	set(v):
		target_mode = v
		_swipe.cancel()
		_set_selected(SwipeInput.NONE)
		_tiles_layer.modulate.a = ViewDefaults.TARGET_MODE_DIM if v else 1.0
## piece id -> TileView
var tiles: Dictionary = {}
## cell -> piece id (mirror of the logic board, updated by the EventPlayer)
var id_at: Dictionary = {}

var _playable: PackedByteArray = PackedByteArray()
## Floor layer hp per cell (R-003), mirrored from level_started / blocker_* events.
var _floor: PackedInt32Array = PackedInt32Array()
var _floor_color: Color
var _target_down: Vector2i = SwipeInput.NONE
var _swipe := SwipeInput.new()
var _tiles_layer: MaskLayer
var _fx_layer: Node2D
var _hint_tween: Tween = null
var _hint_cells: Array = []
## Grapevine telegraph mark (null = none) and its pulse.
var _telegraph: CellFlash = null
var _telegraph_tween: Tween = null
## Cell of the current telegraph, or null.
var telegraph_cell: Variant = null
var _cell_color: Color
var _board_color: Color
var _outline_color: Color
var _tile_size: float = 40.0
var _outline_w: float = 2.0
var _selected_w: float = 4.0


func _ready() -> void:
	_cell_color = UiTokens.color("colorCell")
	_board_color = UiTokens.color("colorBoard")
	_outline_color = UiTokens.color("colorTileOutline")
	_outline_w = UiTokens.num("tileOutline")
	_selected_w = ViewDefaults.UX["selectedOutline"]
	_floor_color = Color(ViewDefaults.PLACEHOLDER_FLOOR_FILL)
	_tiles_layer = MaskLayer.new()
	_tiles_layer.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	add_child(_tiles_layer)
	_fx_layer = Node2D.new()
	add_child(_fx_layer)


## Sets the grid geometry. `mask` is row-major 1 = playable.
func setup(p_cols: int, p_rows: int, mask: PackedByteArray, p_pitch: float) -> void:
	cols = p_cols
	rows = p_rows
	_playable = mask
	if _floor.size() != cols * rows:
		_floor.resize(cols * rows)
		_floor.fill(0)
	pitch = p_pitch
	_tile_size = pitch - 2.0 * UiTokens.num("tileInnerPadding")
	_tiles_layer.setup(cols, rows, mask, pitch)
	for c in id_at:
		var t: TileView = tiles.get(id_at[c])
		if t != null:
			t.position = cell_pos(c)
	queue_redraw()


func board_size() -> Vector2:
	return Vector2(cols * pitch, rows * pitch)


func cell_pos(c: Vector2i) -> Vector2:
	return Vector2((c.x + 0.5) * pitch, (c.y + 0.5) * pitch)


func cell_pos_v(v: Variant) -> Vector2:
	return cell_pos(Vector2i(int(v[0]), int(v[1])))


func pos_to_cell(p: Vector2) -> Vector2i:
	var c := Vector2i(floori(p.x / pitch), floori(p.y / pitch))
	if c.x < 0 or c.y < 0 or c.x >= cols or c.y >= rows or _playable[c.y * cols + c.x] == 0:
		return SwipeInput.NONE
	return c


func _draw() -> void:
	if cols == 0:
		return
	var pad := 4.0
	draw_rect(Rect2(Vector2(-pad, -pad), board_size() + Vector2(pad, pad) * 2.0), _board_color)
	var inset := 1.0
	for y in rows:
		for x in cols:
			if _playable[y * cols + x] == 1:
				var r := Rect2(Vector2(x * pitch + inset, y * pitch + inset),
						Vector2(pitch - 2.0 * inset, pitch - 2.0 * inset))
				draw_rect(r, _cell_color)
				var hp: int = _floor[y * cols + x] if _floor.size() == cols * rows else 0
				if hp > 0:
					# PLACEHOLDER_ floor: tinted cell plus one nested frame per layer (count = hp)
					draw_rect(r, Color(_floor_color, 0.35 + 0.2 * hp))
					var step := pitch * 0.09
					for i in hp:
						draw_rect(r.grow(-step * (i + 0.5)), _outline_color, false, _outline_w * 0.75)


func floor_at(c: Vector2i) -> int:
	return _floor[c.y * cols + c.x]


func set_floor(c: Vector2i, hp: int) -> void:
	_floor[c.y * cols + c.x] = hp
	queue_redraw()


# ------------------------------------------------------------------ tiles

func clear_tiles() -> void:
	stop_hint()
	set_telegraph(null, null)
	for id in tiles:
		(tiles[id] as Node).queue_free()
	tiles.clear()
	id_at.clear()
	_swipe.cancel()


## Builds every tile and the floor from a level_started event.
func build(e: Dictionary) -> void:
	clear_tiles()
	_floor.resize(cols * rows)
	_floor.fill(0)
	for f in e.get("floor", []):
		_floor[int(f[1]) * cols + int(f[0])] = int(f[2])
	queue_redraw()
	for p in e["pieces"]:
		var c := Vector2i(int(p["cell"][0]), int(p["cell"][1]))
		var sp: Variant = p.get("special")
		var t := add_tile(int(p["id"]), int(p["kind"]), cell_pos(c), "" if sp == null else str(sp),
				int(p.get("hp", 0)), bool(p.get("locked", false)), int(p.get("ingredient", 0)),
				bool(p.get("vine", false)))
		id_at[c] = t.piece_id


func add_tile(id: int, kind: int, pos: Vector2, special: String = "", hp: int = 0,
		locked: bool = false, ing: int = 0, vine: bool = false) -> TileView:
	var t := TileView.new()
	t.setup(id, kind, _tile_size, _outline_color, _outline_w, _selected_w, special, hp, locked,
			ing, vine)
	t.position = pos
	_tiles_layer.add_child(t)
	tiles[id] = t
	return t


func tile(id: int) -> TileView:
	return tiles.get(id)


func tile_at(c: Vector2i) -> TileView:
	if not id_at.has(c):
		return null
	return tiles.get(id_at[c])


func remove_tile(id: int) -> void:
	var t: TileView = tiles.get(id)
	if t != null:
		tiles.erase(id)
		t.queue_free()


func fx_layer() -> Node2D:
	return _fx_layer


## Effect placeholder: the given cells light up and fade out over `sec` (one node per effect).
func flash_cells(cells: Array, sec: float) -> void:
	if cells.is_empty() or sec <= 0.0:
		return
	var f := CellFlash.new()
	f.setup(cells, pitch, Color(ViewDefaults.PLACEHOLDER_FLASH))
	_fx_layer.add_child(f)
	var tw := f.create_tween()
	tw.tween_property(f, "modulate:a", 0.0, sec).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(f.queue_free)


## Grapevine telegraph (R-233): marks `cell` ([x, y], Vector2i or null = none) until the next
## vine event. The mark pulses (motion.json obstacle.telegraph_*); `motion` may be null to clear.
func set_telegraph(cell: Variant, motion: MotionConfig) -> void:
	if _telegraph_tween != null:
		_telegraph_tween.kill()
		_telegraph_tween = null
	if _telegraph != null:
		_telegraph.queue_free()
		_telegraph = null
	telegraph_cell = null
	if cell == null:
		return
	var c := Vector2i(int(cell[0]), int(cell[1])) if typeof(cell) == TYPE_ARRAY else (cell as Vector2i)
	telegraph_cell = c
	_telegraph = CellFlash.new()
	_telegraph.setup([c], pitch, Color(ViewDefaults.PLACEHOLDER_TELEGRAPH))
	_telegraph.set_outline(Color(ViewDefaults.PLACEHOLDER_TELEGRAPH_EDGE), _outline_w * 1.5)
	_fx_layer.add_child(_telegraph)
	if motion == null:
		return
	var half := motion.sec("obstacle.telegraph_pulse_ms") * 0.5
	if half <= 0.0:
		return
	_telegraph_tween = _telegraph.create_tween().set_loops()
	_telegraph_tween.tween_property(_telegraph, "modulate:a", motion.num("obstacle.telegraph_alpha_min"),
			half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_telegraph_tween.tween_property(_telegraph, "modulate:a", 1.0, half) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


# ------------------------------------------------------------------ hint / selection

func show_hint(a: Vector2i, b: Vector2i, motion: MotionConfig) -> void:
	stop_hint()
	var ta := tile_at(a)
	var tb := tile_at(b)
	if ta == null or tb == null:
		return
	_hint_cells = [ta, tb]
	var half := motion.sec("hint.pulse_ms") * 0.5
	var s := motion.num("hint.scale")
	_hint_tween = create_tween().set_loops()
	_hint_tween.set_parallel(true)
	for t in _hint_cells:
		_hint_tween.tween_property(t, "scale", Vector2(s, s), half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_hint_tween.chain()
	for t in _hint_cells:
		_hint_tween.tween_property(t, "scale", Vector2.ONE, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func stop_hint() -> void:
	if _hint_tween != null:
		_hint_tween.kill()
		_hint_tween = null
	for t in _hint_cells:
		if is_instance_valid(t):
			(t as Node2D).scale = Vector2.ONE
	_hint_cells = []


func _set_selected(c: Vector2i) -> void:
	for id in tiles:
		var t: TileView = tiles[id]
		if t.selected:
			t.selected = false
			t.scale = Vector2.ONE
	if c != SwipeInput.NONE:
		var t := tile_at(c)
		if t != null:
			t.selected = true
			var s: float = ViewDefaults.UX["selectedScale"]
			t.scale = Vector2(s, s)


func clear_selection() -> void:
	_swipe.cancel()
	_set_selected(SwipeInput.NONE)


# ------------------------------------------------------------------ input

func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled or cols == 0:
		return
	if target_mode:
		_target_input(event)
		return
	if event is InputEventScreenTouch:
		var local := _to_local_canvas(event.position)
		var cell := pos_to_cell(local)
		if event.pressed:
			if cell == SwipeInput.NONE and not Rect2(Vector2.ZERO, board_size()).has_point(local):
				return
			player_input.emit()
			stop_hint()
			_swipe.press(cell, local)
			_set_selected(_swipe.selected)
		else:
			_emit(_swipe.release(cell))
			_set_selected(_swipe.selected)
	elif event is InputEventScreenDrag:
		var local := _to_local_canvas(event.position)
		_emit(_swipe.drag(local, pitch * ViewDefaults.SWIPE_THRESHOLD_PITCH))
		_set_selected(_swipe.selected)


## Target mode: press and release on the same playable cell picks it.
func _target_input(event: InputEvent) -> void:
	if not event is InputEventScreenTouch:
		return
	var local := _to_local_canvas(event.position)
	var cell := pos_to_cell(local)
	if event.pressed:
		_target_down = cell
		if cell != SwipeInput.NONE:
			player_input.emit()
			get_viewport().set_input_as_handled()
		return
	var down := _target_down
	_target_down = SwipeInput.NONE
	if cell != SwipeInput.NONE and cell == down:
		get_viewport().set_input_as_handled()
		cell_tapped.emit(cell)


func _to_local_canvas(p: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * p


func _emit(pair: Array) -> void:
	if pair.is_empty():
		return
	get_viewport().set_input_as_handled()
	swap_requested.emit(pair[0], pair[1])
