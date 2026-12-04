class_name BoardView
extends Node2D
## Draws the board from the level mask, owns the TileViews and turns touches into swap requests.
## It never touches game logic; the EventPlayer moves tiles according to the event list.

signal swap_requested(from: Vector2i, to: Vector2i)
## Any pointer input on the board (restarts the idle-hint timer).
signal player_input

var cols: int = 0
var rows: int = 0
var pitch: float = 48.0
var input_enabled: bool = false
## piece id -> TileView
var tiles: Dictionary = {}
## cell -> piece id (mirror of the logic board, updated by the EventPlayer)
var id_at: Dictionary = {}

var _playable: PackedByteArray = PackedByteArray()
var _swipe := SwipeInput.new()
var _tiles_layer: MaskLayer
var _fx_layer: Node2D
var _hint_tween: Tween = null
var _hint_cells: Array = []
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
				draw_rect(Rect2(Vector2(x * pitch + inset, y * pitch + inset),
						Vector2(pitch - 2.0 * inset, pitch - 2.0 * inset)), _cell_color)


# ------------------------------------------------------------------ tiles

func clear_tiles() -> void:
	stop_hint()
	for id in tiles:
		(tiles[id] as Node).queue_free()
	tiles.clear()
	id_at.clear()
	_swipe.cancel()


## Builds every tile from a level_started event.
func build(e: Dictionary) -> void:
	clear_tiles()
	for p in e["pieces"]:
		var c := Vector2i(int(p["cell"][0]), int(p["cell"][1]))
		var t := add_tile(int(p["id"]), int(p["kind"]), cell_pos(c))
		id_at[c] = t.piece_id


func add_tile(id: int, kind: int, pos: Vector2) -> TileView:
	var t := TileView.new()
	t.setup(id, kind, _tile_size, _outline_color, _outline_w, _selected_w)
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


func _to_local_canvas(p: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * p


func _emit(pair: Array) -> void:
	if pair.is_empty():
		return
	get_viewport().set_input_as_handled()
	swap_requested.emit(pair[0], pair[1])
