class_name EventLog
extends RefCounted
## The logic event list (match-rules §14). Envelope: type, seq (from 1 per run), turn.
## Events are logical and instantaneous; the view decides durations.

## Event type names (§14), so the view and tests never spell them by hand.
const LEVEL_STARTED := "level_started"
const SWAP_REJECTED := "swap_rejected"
const SWAPPED := "swapped"
const MOVES_CHANGED := "moves_changed"
const BOOSTER_USED := "booster_used"
const BOOSTER_REJECTED := "booster_rejected"
const CASCADE_STEP := "cascade_step"
const COMBO_ACTIVATED := "combo_activated"
const MATCHED := "matched"
const SPECIAL_ACTIVATED := "special_activated"
const TILES_CLEARED := "tiles_cleared"
const BLOCKER_DAMAGED := "blocker_damaged"
const BLOCKER_CLEARED := "blocker_cleared"
const SPECIAL_CREATED := "special_created"
const SCORE_CHANGED := "score_changed"
const GOAL_PROGRESS := "goal_progress"
const TILES_FELL := "tiles_fell"
const TILES_SPAWNED := "tiles_spawned"
## obstacles.md §5 (v3): an ingredient left the board; the Grapevine telegraph / spread.
const INGREDIENT_DROPPED := "ingredient_dropped"
const VINE_TELEGRAPH := "vine_telegraph"
const VINE_SPREAD := "vine_spread"
const NO_MOVES := "no_moves"
const SHUFFLED := "shuffled"
const LEVEL_WON := "level_won"
const LEVEL_LOST := "level_lost"
const INPUT_READY := "input_ready"

var record: bool = true
var seq: int = 0
var _pending: Array[Dictionary] = []


func emit(type: String, turn: int, payload: Dictionary) -> void:
	if not record:
		return
	seq += 1
	var e: Dictionary = {"type": type, "seq": seq, "turn": turn}
	e.merge(payload)
	_pending.append(e)


## Hands over the events of the current command and starts a new list.
func drain() -> Array[Dictionary]:
	var out := _pending
	_pending = []
	return out


static func cell(c: Vector2i) -> Array:
	return [c.x, c.y]


static func of_type(events: Array[Dictionary], type: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in events:
		if e["type"] == type:
			out.append(e)
	return out
