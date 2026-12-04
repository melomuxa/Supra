class_name Piece
extends RefCounted
## A thing in a cell (R-004). Pure data.

const LINE_H := "line_h"
const LINE_V := "line_v"
const BOMB := "bomb"
const BURST := "color_burst"
const FALCON := "falcon"
const SPECIALS: Array[String] = [LINE_H, LINE_V, BOMB, BURST, FALCON]

var id: int = 0
## 1..6; 0 for color_burst and crates.
var kind: int = 0
## "" = none; line_h / line_v / bomb / color_burst / falcon (specials are M2).
var special: String = ""
## > 0 => crate (M2 blocker).
var hp: int = 0
var locked: bool = false
## obstacles.md R-210: ingredient / River Cobblestone item 1..3 (kind 0, never matchable); 0 = none.
var ing: int = 0
## obstacles.md R-230: Grapevine overlay on a plain tile (not matchable, not swappable).
var vine: bool = false


func _init(p_id: int = 0, p_kind: int = 0, p_special: String = "", p_hp: int = 0,
		p_locked: bool = false, p_ing: int = 0, p_vine: bool = false) -> void:
	id = p_id
	kind = p_kind
	special = p_special
	hp = p_hp
	locked = p_locked
	ing = p_ing
	vine = p_vine


func is_crate() -> bool:
	return hp > 0


func is_special() -> bool:
	return special != ""


## null when there is no special (event payloads follow match-rules §14).
func is_line() -> bool:
	return special == LINE_H or special == LINE_V


func special_or_null() -> Variant:
	return null if special == "" else special


func is_ingredient() -> bool:
	return ing > 0


func clone() -> Piece:
	return Piece.new(id, kind, special, hp, locked, ing, vine)


## level_started piece (§14). "ingredient" / "vine" are additive v3 keys, present only when set.
func snapshot(cell: Vector2i) -> Dictionary:
	var d := {"id": id, "cell": [cell.x, cell.y], "kind": kind, "special": special_or_null(),
			"hp": hp, "locked": locked}
	if ing > 0:
		d["ingredient"] = ing
	if vine:
		d["vine"] = true
	return d
