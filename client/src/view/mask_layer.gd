class_name MaskLayer
extends Node2D
## Parent of the tiles. Draws the playable cells as a clip mask (clip_children = ONLY), so tiles
## entering from a segment top above a hole are clipped to the board shape (match-rules §14).

var _cols: int = 0
var _rows: int = 0
var _mask: PackedByteArray = PackedByteArray()
var _pitch: float = 0.0


func setup(cols: int, rows: int, mask: PackedByteArray, pitch: float) -> void:
	_cols = cols
	_rows = rows
	_mask = mask
	_pitch = pitch
	queue_redraw()


func _draw() -> void:
	for y in _rows:
		for x in _cols:
			if _mask[y * _cols + x] == 1:
				draw_rect(Rect2(x * _pitch, y * _pitch, _pitch, _pitch), Color.WHITE)
