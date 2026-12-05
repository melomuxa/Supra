class_name AttemptService
extends RefCounted
## One attempt at a level: start -> commands -> win | fail | free quit (owner Q14/Q14b/Q35,
## economy.md §1, m2-specs R-320/R-328). Holds the frozen assist plan, the command list for the
## mid-level resume (docs/tech/meta-layer.md) and the local attempt log.
##
## - The "first move" is the first swap. Boosters before it are recorded (and replayed on resume)
##   but do not make quitting a fail.
## - Quit before the first move: free (no life, streak unchanged, not logged).
## - Quit after it: fail (−1 life, streak +1).
## - Out of moves (`level_lost`): the attempt waits on the fail screen; it becomes a fail only
##   when the player leaves without using the +5 moves ad (R-320). Using the ad continues it.
## - Win (also after the +5 ad): streak reset, best result kept, pointer advanced.

const CMD_SWAP := "swap"
const CMD_WHIP := "whip"
const CMD_WIND := "wind"
const CMD_CONTINUE := "continue"
const STATE_PLAYING := "playing"
const STATE_LOST_PENDING := "lost_pending"
const RESULT_WON := "won"
const RESULT_LOST := "lost"
const RESULT_QUIT := "quit"
## Technical bound on the local log (INT-J05: the save must not grow without limit).
const LOG_MAX := 200
## A stored command list longer than this is not replayed (X6): it is dropped as unreplayable.
## Real levels take far fewer commands (moves <= ~50 plus a few boosters).
const COMMANDS_MAX := 300
## `last_drop` values: why a stored attempt was discarded without a charge ("" = none).
const DROP_UPDATED := "updated"
const DROP_TOO_LONG := "too_long"

var progress: ProgressState
var lives: LivesService
## {} = no attempt. Fields: level_id, attempt_no, fail_streak, assist, run_seed, base_seed,
## effective_moves, bias_extra, assist_moves, hint_idle_ms, state, swaps, commands,
## ad_extra_moves (count), ad_life_used.
var current: Dictionary = {}
var attempt_log: Array[Dictionary] = []
## Set when an attempt was dropped as unreplayable (free quit) and not yet reported to the UI.
var last_drop: String = ""


func _init(p_progress: ProgressState, p_lives: LivesService) -> void:
	progress = p_progress
	lives = p_lives


func has_attempt() -> bool:
	return not current.is_empty()


## Starts an attempt with a plan from AssistPolicy.plan(). {} when refused (no life, or an
## attempt is already open: resume or finish it first).
func start(level_id: String, plan: Dictionary, now: int) -> Dictionary:
	if has_attempt() or not lives.can_start_round(now):
		return {}
	current = {"level_id": level_id, "attempt_no": progress.begin_attempt(level_id),
			"fail_streak": progress.fail_streak(level_id), "assist": int(plan.get("assist", 0)),
			"run_seed": int(plan.get("run_seed", 0)), "base_seed": int(plan.get("base_seed", 0)),
			"effective_moves": int(plan.get("moves", 0)), "bias_extra": int(plan.get("bias_extra", 0)),
			"assist_moves": int(plan.get("assist_moves", 0)), "hint_idle_ms": int(plan.get("hint_idle_ms", 0)),
			"state": STATE_PLAYING, "swaps": 0, "commands": [], "ad_extra_moves": 0, "ad_life_used": false,
			"data_hash": str(plan.get("data_hash", ""))}
	return current


## Records an accepted core command ({"cmd": "swap", "from": [x, y], "to": [x, y]},
## {"cmd": "whip", "cell": [x, y]}, {"cmd": "wind"}). "continue" is added by apply_extra_moves_ad.
func record_command(cmd: Dictionary) -> bool:
	if not has_attempt() or current["state"] != STATE_PLAYING:
		return false
	var c := normalise_command(cmd)
	if c.is_empty() or c["cmd"] == CMD_CONTINUE:
		return false
	if (current["commands"] as Array).size() >= COMMANDS_MAX:
		return false
	(current["commands"] as Array).append(c)
	if c["cmd"] == CMD_SWAP:
		current["swaps"] = int(current["swaps"]) + 1
	return true


func first_move_made() -> bool:
	return has_attempt() and int(current["swaps"]) > 0


## The core reported level_lost: the fail screen is showing, nothing is charged yet.
func mark_lost() -> void:
	if has_attempt():
		current["state"] = STATE_LOST_PENDING


func can_use_extra_moves_ad(per_round: int) -> bool:
	return has_attempt() and current["state"] == STATE_LOST_PENDING and int(current["ad_extra_moves"]) < per_round


## After a rewarded +5 moves ad: the attempt continues (the UI then calls Game.continue_level()).
func apply_extra_moves_ad(per_round: int) -> bool:
	if not can_use_extra_moves_ad(per_round):
		return false
	current["ad_extra_moves"] = int(current["ad_extra_moves"]) + 1
	current["state"] = STATE_PLAYING
	(current["commands"] as Array).append({"cmd": CMD_CONTINUE})
	return true


## Recorded for QA only (R-328): the current attempt, else the latest logged one.
func mark_ad_life_used() -> void:
	if has_attempt():
		current["ad_life_used"] = true
	elif not attempt_log.is_empty():
		attempt_log[attempt_log.size() - 1]["ad_life_used"] = true


## Leaving the fail screen without the +5 ad = a fail. Returns the log entry ({} if not lost).
func leave_fail_screen(now: int) -> Dictionary:
	if not has_attempt() or current["state"] != STATE_LOST_PENDING:
		return {}
	return _fail(now, RESULT_LOST)


## Quit from pause / back. Returns {"charged": bool, "log": Dictionary}.
func quit(now: int) -> Dictionary:
	if not has_attempt():
		return {"charged": false, "log": {}}
	if current["state"] == STATE_LOST_PENDING:
		return {"charged": true, "log": _fail(now, RESULT_LOST)}
	if not first_move_made():
		current = {}
		return {"charged": false, "log": {}}
	return {"charged": true, "log": _fail(now, RESULT_QUIT)}


## The core reported level_won. Returns {"log": entry, "progress": ProgressState.record_win()}.
func win(score: int, stars: int) -> Dictionary:
	if not has_attempt():
		return {}
	var result := progress.record_win(current["level_id"], score, stars)
	var entry := _log_entry(RESULT_WON, stars)
	current = {}
	return {"log": entry, "progress": result}


## The stored mid-level attempt for a cold start: {level_id, run_seed, base_seed, assist,
## effective_moves, bias_extra, assist_moves, hint_idle_ms, state, commands} or {}.
## The caller replays `commands` through the core with the same plan (no life lost or dodged).
func resume_attempt() -> Dictionary:
	if not has_attempt():
		return {}
	var out := current.duplicate(true)
	return out


## Drops the stored attempt without a charge. Only for a level that can no longer be loaded
## or replayed (data changed between builds); never a player action.
func drop_unreplayable(reason: String = DROP_UPDATED) -> void:
	if has_attempt():
		last_drop = reason
	current = {}


func to_dict() -> Dictionary:
	# Persisted only once it has a command: a kill before that is a free quit anyway.
	if not has_attempt() or (current["commands"] as Array).is_empty():
		return {}
	return current.duplicate(true)


func load_dict(attempt: Variant, p_log: Variant) -> void:
	current = {}
	last_drop = ""
	if typeof(attempt) == TYPE_DICTIONARY and (attempt as Dictionary).has("level_id"):
		var n := _normalise_attempt(attempt)
		if n.get("too_long", false):
			last_drop = DROP_TOO_LONG   # a free quit: nothing is charged, nothing is stored again
		elif str(n["level_id"]) != "":
			current = n
	attempt_log = []
	if typeof(p_log) == TYPE_ARRAY:
		for e in p_log:
			if typeof(e) == TYPE_DICTIONARY:
				attempt_log.append(e)


func _fail(now: int, result: String) -> Dictionary:
	lives.lose_life(now)
	progress.record_fail(current["level_id"])
	var entry := _log_entry(result, 0)
	current = {}
	return entry


## R-328 record. ad_* are recorded for QA, never read by the assist.
func _log_entry(result: String, stars: int) -> Dictionary:
	var e := {"level_id": current["level_id"], "attempt_no": current["attempt_no"],
			"fail_streak": current["fail_streak"], "assist": current["assist"],
			"run_seed": current["run_seed"], "effective_moves": current["effective_moves"],
			"bias_extra": current["bias_extra"], "result": result, "moves_used": current["swaps"],
			"stars": stars, "ad_extra_moves_used": int(current["ad_extra_moves"]) > 0,
			"ad_life_used": current["ad_life_used"]}
	attempt_log.append(e)
	while attempt_log.size() > LOG_MAX:
		attempt_log.pop_front()
	return e


## JSON gives floats; commands come back with int cells.
static func normalise_command(cmd: Dictionary) -> Dictionary:
	var kind := SafeRead.get_str(cmd, "cmd")
	match kind:
		CMD_SWAP:
			var a := _cell(cmd.get("from"))
			var b := _cell(cmd.get("to"))
			if a.is_empty() or b.is_empty():
				return {}
			return {"cmd": kind, "from": a, "to": b}
		CMD_WHIP:
			var c := _cell(cmd.get("cell"))
			if c.is_empty():
				return {}
			return {"cmd": kind, "cell": c}
		CMD_WIND, CMD_CONTINUE:
			return {"cmd": kind}
	return {}


## [x, y] as ints, or [] when `v` is not a cell.
static func _cell(v: Variant) -> Array:
	if typeof(v) == TYPE_VECTOR2I:
		return [(v as Vector2i).x, (v as Vector2i).y]
	if typeof(v) != TYPE_ARRAY or (v as Array).size() != 2:
		return []
	var x: Variant = v[0]
	var y: Variant = v[1]
	if (typeof(x) != TYPE_INT and typeof(x) != TYPE_FLOAT) or (typeof(y) != TYPE_INT and typeof(y) != TYPE_FLOAT):
		return []
	return [SafeRead.to_int(x), SafeRead.to_int(y)]


static func _normalise_attempt(a: Dictionary) -> Dictionary:
	var out := {}
	for key in ["attempt_no", "fail_streak", "assist", "run_seed", "base_seed", "effective_moves",
			"bias_extra", "assist_moves", "hint_idle_ms", "swaps", "ad_extra_moves"]:
		out[key] = SafeRead.get_int(a, key)
	out["level_id"] = SafeRead.get_str(a, "level_id")
	out["state"] = STATE_LOST_PENDING if SafeRead.get_str(a, "state") == STATE_LOST_PENDING else STATE_PLAYING
	out["ad_life_used"] = SafeRead.get_bool(a, "ad_life_used")
	out["data_hash"] = SafeRead.get_str(a, "data_hash")
	var cmds: Array = []
	var raw := SafeRead.to_array(a.get("commands"))
	if raw.size() > COMMANDS_MAX:
		out["too_long"] = true
	for c in raw:
		if typeof(c) == TYPE_DICTIONARY:
			var n := normalise_command(c)
			if not n.is_empty():
				cmds.append(n)
	out["commands"] = cmds
	return out
