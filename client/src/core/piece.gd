class_name Piece
extends RefCounted
## A thing in a cell (R-004). Pure data.

var id: int = 0
## 1..6; 0 for color_burst and crates.
var kind: int = 0
## "" = none; line_h / line_v / bomb / color_burst / falcon (specials are M2).
var special: String = ""
## > 0 => crate (M2 blocker).
var hp: int = 0
var locked: bool = false


func _init(p_id: int = 0, p_kind: int = 0, p_special: String = "", p_hp: int = 0,
		p_locked: bool = false) -> void:
	id = p_id
	kind = p_kind
	special = p_special
	hp = p_hp
	locked = p_locked


func is_crate() -> bool:
	return hp > 0


func is_special() -> bool:
	return special != ""


## null when there is no special (event payloads follow match-rules §14).
func special_or_null() -> Variant:
	return null if special == "" else special


func clone() -> Piece:
	return Piece.new(id, kind, special, hp, locked)


func snapshot(cell: Vector2i) -> Dictionary:
	return {"id": id, "cell": [cell.x, cell.y], "kind": kind, "special": special_or_null(),
			"hp": hp, "locked": locked}
