class_name Match3Game
extends RefCounted
## The rules engine: one level run (match-rules.md v0.2, M1 core scope).
## Pure and deterministic: no Node, no timers, no rendering, no unseeded randomness.
## Every command returns the complete ordered event list (§14) for the view to play back.
##
## M1 scope: board, RNG, initial board, swap, runs, turns, gravity, weighted refill,
## cascades, scoring, goals, win/lose, R-127 continue, shuffle, hint.
## M2 hooks (specials, combos, boosters, crate damage) are marked "M2" and not implemented.

const STATUS_PLAYING := "playing"
const STATUS_WON := "won"
const STATUS_LOST := "lost"
const STATUS_INVALID := "invalid"

const REASON_NOT_ACCEPTING := "not_accepting_input"
const REASON_HOLE := "hole"
const REASON_NOT_ADJACENT := "not_adjacent"
const REASON_IMMOVABLE := "immovable"
const REASON_NO_MATCH := "no_match"

var rules: RulesConfig
var level: LevelData = null
var level_id: String = ""
var board: Board
var pool: Array[int] = []
var weights: Array[int] = []
var seed: int = 0
var fill_rng: Xorshift32
var misc_rng: Xorshift32
var refill_mode: String = "random"
var moves_left: int = 0
var score: int = 0
var turn: int = 0
var status: String = STATUS_PLAYING
var stars: int = 0
var star_two: int = -1
var star_three: int = -1
var next_id: int = 1
var goals: Array[Dictionary] = []
var extra_moves_used: bool = false
## Squares/specials gate (rules.json features.specials). Always false in M1.
var specials: bool = false
## Steps in the last resolved turn (1 = no cascade).
var last_steps: int = 0
## Why start() failed (status "invalid"); the caller reports it. Empty otherwise.
var invalid_reason: String = ""
## Set if a turn hit cascade_step_limit (implementation error guard, R-050).
var cascade_guard_tripped: bool = false
var elog: EventLog = EventLog.new()

## R-063 test hook: scripted refill kinds, consumed before the RNG. Debug builds only.
var _refill_script: Array[int] = []

# --- per-step scratch (R-051..R-058) ---
var _step_removed: int = 0
var _step_bonus: int = 0
var _wave_cleared: Array = []
var _wave_locks: Array[Vector2i] = []
var _wave_floor: Array = []


func _init(p_rules: RulesConfig) -> void:
	rules = p_rules
	if rules.feature_specials:
		push_error("rules.json features.specials = true, but specials are M2; running with M1 rules")
	specials = false


# ============================================================== setup

## Builds the initial board (R-020..R-024) and returns [level_started].
## seed_override < 0 uses the level's seed. On failure status = "invalid" and [] is returned.
func start(p_level: LevelData, seed_override: int = -1) -> Array[Dictionary]:
	level = p_level
	level_id = p_level.id
	pool = p_level.tile_pool.duplicate()
	weights = p_level.weights.duplicate()
	seed = p_level.seed if seed_override < 0 else seed_override
	init_rngs()
	refill_mode = p_level.refill
	moves_left = p_level.moves
	score = 0
	turn = 0
	status = STATUS_PLAYING
	stars = 0
	star_two = p_level.star_two
	star_three = p_level.star_three
	next_id = 1
	extra_moves_used = false
	var mask := PackedByteArray()
	for y in p_level.rows:
		for x in p_level.cols:
			mask.append(0 if p_level.grid[y][x] == "." else 1)
	board = Board.new(p_level.cols, p_level.rows, mask)
	if not p_level.floor_grid.is_empty():
		for y in p_level.rows:
			for x in p_level.cols:
				var ch: String = p_level.floor_grid[y][x]
				if ch != ".":
					board.set_floor(Vector2i(x, y), int(ch))
	if not _generate_initial():
		status = STATUS_INVALID
		invalid_reason = "level_invalid: initial board generation failed for %s" % level_id
		return []
	goals = Goals.make(p_level.goals, board)
	emit_level_started()
	return elog.drain()


func init_rngs() -> void:
	fill_rng = Xorshift32.from_rules(seed, rules)
	misc_rng = Xorshift32.from_rules(seed ^ rules.rng_misc_seed_xor, rules)


func emit_level_started() -> void:
	var ps: Array = []
	var fl: Array = []
	for c in board.cells:
		var p := board.at_c(c)
		if p != null:
			ps.append(p.snapshot(c))
		if board.floor_at(c) > 0:
			fl.append([c.x, c.y, board.floor_at(c)])
	elog.emit(EventLog.LEVEL_STARTED, turn, {"level_id": level_id, "seed": seed, "assist": 0,
			"cols": board.cols, "rows": board.rows, "moves": moves_left,
			"goals": Goals.snapshot(goals), "pieces": ps, "floor": fl})


func new_piece(kind: int = 0, special: String = "", hp: int = 0, locked: bool = false) -> Piece:
	var p := Piece.new(next_id, kind, special, hp, locked)
	next_id += 1
	return p


## R-063: inject a scripted refill sequence (tests only; refused in release builds).
func set_refill_script(kinds: Array[int]) -> void:
	if not OS.is_debug_build():
		push_error("set_refill_script is a test hook and is disabled in release builds")
		return
	_refill_script = kinds.duplicate()


# --------------------------------------------------------- initial board

## R-021..R-023: row-major fill with the run/square filter and the weighted draw;
## accept iff no run, no square, >= 1 valid move. Up to initial_board_max_attempts.
func _generate_initial() -> bool:
	var grid := level.grid
	var has_random := false
	for row in grid:
		if row.contains("?"):
			has_random = true
	var attempts: int = rules.initial_board_max_attempts if has_random else 1
	for _attempt in attempts:
		next_id = 1
		board.clear_pieces()
		var pending: Array[Vector2i] = []
		for y in board.rows:
			for x in board.cols:
				var ch: String = grid[y][x]
				var c := Vector2i(x, y)
				if ch == ".":
					continue
				elif ch == "?":
					pending.append(c)
				elif "123456".contains(ch):
					board.put(c, new_piece(int(ch)))
				else:
					board.put(c, new_piece(0, "", "abc".find(ch) + 1))
		for sp in level.pieces:   # M2 content (preset specials), rejected by LevelData in M1
			var pc := Vector2i(int(sp["x"]), int(sp["y"]))
			pending.erase(pc)
			board.put(pc, new_piece(int(sp["kind"]), str(sp["special"])))
		var ok := true
		for c in pending:
			var cands: Array[int] = []
			for k in pool:
				if not board.would_match(c.x, c.y, k, true):
					cands.append(k)
			if cands.is_empty():
				ok = false
				break
			board.put(c, new_piece(draw_weighted(cands)))
		if not ok:
			continue
		for lk in level.locks:
			board.at_c(lk).locked = true
		if board.find_runs().is_empty() and board.find_squares().is_empty() and has_valid_move():
			return true
	return false


## R-021b weighted draw from the fill stream over `cands` (pool order).
func draw_weighted(cands: Array[int]) -> int:
	var total := 0
	for k in cands:
		total += _weight(k)
	var r := fill_rng.rand_int(total)
	for k in cands:
		var w := _weight(k)
		if r < w:
			return k
		r -= w
	assert(false, "weighted draw: unreachable")
	return cands[0]


func _weight(k: int) -> int:
	if weights.is_empty():
		return 1
	return weights[pool.find(k)]


# ================================================================ swaps

## R-031 rejection reason, or "" if the swap is valid (R-033).
func swap_reason(a: Vector2i, b: Vector2i) -> String:
	if status != STATUS_PLAYING:
		return REASON_NOT_ACCEPTING
	if not (board.is_playable(a.x, a.y) and board.is_playable(b.x, b.y)):
		return REASON_HOLE
	if absi(a.x - b.x) + absi(a.y - b.y) != 1:
		return REASON_NOT_ADJACENT
	var pa := board.at_c(a)
	var pb := board.at_c(b)
	if pa == null or pb == null or pa.is_crate() or pb.is_crate() or pa.locked or pb.locked:
		return REASON_IMMOVABLE
	if pa.special == "color_burst" or pb.special == "color_burst":
		return ""
	if pa.is_special() and pb.is_special():
		return ""
	board.exchange(a, b)
	var ok := board.match_at(a, specials) or board.match_at(b, specials)
	board.exchange(a, b)
	return "" if ok else REASON_NO_MATCH


## R-140: all valid swaps, cells row-major, right neighbour then the one below.
func legal_swaps() -> Array:
	var out: Array = []
	for c in board.cells:
		for n in [Vector2i(c.x + 1, c.y), Vector2i(c.x, c.y + 1)]:
			if board.is_playable(n.x, n.y) and swap_reason(c, n) == "":
				out.append([c, n])
	return out


func has_valid_move() -> bool:
	for c in board.cells:
		for n in [Vector2i(c.x + 1, c.y), Vector2i(c.x, c.y + 1)]:
			if board.is_playable(n.x, n.y) and swap_reason(c, n) == "":
				return true
	return false


# ============================================================= commands

## R-030..R-036: `from` = dragged cell, `to` = where it was dragged. Returns the turn's events.
func swap(from: Vector2i, to: Vector2i) -> Array[Dictionary]:
	var reason := swap_reason(from, to)
	if reason != "":
		elog.emit(EventLog.SWAP_REJECTED, turn,
				{"from": EventLog.cell(from), "to": EventLog.cell(to), "reason": reason})
		return elog.drain()
	turn += 1
	moves_left -= 1
	var pa := board.at_c(from)
	var pb := board.at_c(to)
	board.exchange(from, to)
	elog.emit(EventLog.SWAPPED, turn, {"from": EventLog.cell(from), "to": EventLog.cell(to),
			"ids": [pa.id, pb.id], "moves_left": moves_left})
	elog.emit(EventLog.MOVES_CHANGED, turn, {"moves_left": moves_left, "delta": -1, "reason": "swap"})
	# M2: special+special and burst swaps resolve as combos (§8).
	_resolve()
	_end_turn()
	return elog.drain()


## R-127 "ad_extra_moves": +ad_extra_moves moves after a loss, once per round.
## Called by the meta layer after a rewarded ad. Refused calls return [].
func continue_level() -> Array[Dictionary]:
	if status != STATUS_LOST or extra_moves_used:
		return elog.drain()
	extra_moves_used = true
	status = STATUS_PLAYING
	turn += 1
	moves_left += rules.ad_extra_moves
	elog.emit(EventLog.MOVES_CHANGED, turn, {"moves_left": moves_left,
			"delta": rules.ad_extra_moves, "reason": "ad_extra_moves"})
	_end_turn()
	return elog.drain()


## R-145: the best valid move as [from, to], or [] when none / not playing.
## Pure: no RNG draw, no state change, no move cost.
func hint() -> Array:
	if status != STATUS_PLAYING:
		return []
	var best: Array = []
	var best_v := -1
	for c in board.cells:
		for n: Vector2i in [Vector2i(c.x + 1, c.y), Vector2i(c.x, c.y + 1)]:
			if not board.is_playable(n.x, n.y) or swap_reason(c, n) != "":
				continue
			var v := hint_value(c, n)
			if v > best_v:
				best = [c, n]
				best_v = v
	return best


## R-145 value of a valid swap: 1000 for combo/burst swaps; else distinct cells in the
## step-1 groups + 3 per group that would create a special (never in M1).
func hint_value(a: Vector2i, b: Vector2i) -> int:
	var pa := board.at_c(a)
	var pb := board.at_c(b)
	if pa.special == "color_burst" or pb.special == "color_burst" or (pa.is_special() and pb.is_special()):
		return 1000
	board.exchange(a, b)
	var gs := MatchFinder.find_groups(board, specials)
	board.exchange(a, b)
	var seen: Dictionary = {}
	var n_special := 0
	for g in gs:
		for c in g["cells"]:
			seen[c] = true
		if g["special"] != null:
			n_special += 1
	return seen.size() + 3 * n_special


# ============================================================ resolving

## R-050: steps until detection finds nothing; cascade_step before every step >= 2.
func _resolve() -> void:
	var step := 1
	while true:
		var groups := MatchFinder.find_groups(board, specials)
		if groups.is_empty():
			break
		if step > rules.cascade_step_limit:
			cascade_guard_tripped = true
			push_error("cascade_step_limit exceeded (implementation guard)")
			break
		if step >= 2:
			elog.emit(EventLog.CASCADE_STEP, turn, {"step": step, "multiplier_pct": mult_pct(step)})
		_do_step(step, groups)
		step += 1
	last_steps = step - 1


## R-070
func mult_pct(step: int) -> int:
	return mini(100 + rules.cascade_step_pct * (step - 1), rules.cascade_cap_pct)


## One step: matched -> clear (wave 0) -> [M2: chain, crates, specials] -> score -> goals
## -> gravity -> refill.
func _do_step(step: int, groups: Array[Dictionary]) -> void:
	_step_removed = 0
	_step_bonus = 0
	_reset_wave()
	var goals_before: Array[int] = []
	for g in goals:
		goals_before.append(int(g["progress"]))
	var gev: Array = []
	var all_cells: Dictionary = {}
	for g in groups:
		var cs: Array = []
		for c in g["cells"]:
			cs.append(EventLog.cell(c))
			all_cells[c] = true
		gev.append({"group_id": g["group_id"], "kind": g["kind"], "shape": g["shape"],
				"cells": cs, "creates": g["special"], "spawn": g["spawn"]})
	elog.emit(EventLog.MATCHED, turn, {"step": step, "groups": gev})
	var cells: Array[Vector2i] = []
	for c in all_cells:
		cells.append(c)
	cells.sort_custom(Board.row_major_less)
	for c in cells:
		_hit(c, "match")
	_flush_wave(step, 0, "match", null)
	# M2: activation queue (R-054), crate damage (R-058), new specials (R-048/R-056).
	var delta := _step_removed * rules.score_piece * mult_pct(step) / 100 + _step_bonus
	if delta != 0:
		score += delta
		elog.emit(EventLog.SCORE_CHANGED, turn, {"step": step, "delta": delta, "score": score})
	for i in goals.size():
		var g := goals[i]
		if g["type"] == "score":
			g["progress"] = score
		if int(g["progress"]) != goals_before[i]:
			g["done"] = int(g["progress"]) >= Goals.target(g)
			elog.emit(EventLog.GOAL_PROGRESS, turn, {"step": step, "goal_index": i,
					"goal_type": g["type"], "current": Goals.current(g),
					"target": Goals.target(g), "completed": g["done"]})
	_gravity_refill(step)


## R-053 hit primitive (M1 part): tiles are removed; a lock absorbs the hit.
## M2: crate damage marking and special activation queueing.
func _hit(c: Vector2i, cause: String) -> void:
	if not board.is_playable(c.x, c.y):
		return
	var p := board.at_c(c)
	if p == null or p.is_crate():
		return
	if p.locked:
		p.locked = false
		_wave_locks.append(c)
		_step_bonus += rules.score_lock_removed
		_count_blocker("lock")
		return
	_remove_piece(c, cause)


func _remove_piece(c: Vector2i, cause: String) -> void:
	var p := board.at_c(c)
	board.put(c, null)
	_step_removed += 1
	_wave_cleared.append({"id": p.id, "cell": EventLog.cell(c), "kind": p.kind,
			"special": p.special_or_null(), "cause": cause})
	if p.kind != 0:
		for g in goals:
			if g["type"] == "collect_tile" and int(g["kind"]) == p.kind:
				g["progress"] = int(g["progress"]) + 1
	_floor_hit(c)


## R-100 (floor layers are M2 content; the primitive is kept so the model stays whole).
func _floor_hit(c: Vector2i) -> void:
	var hp := board.floor_at(c)
	if hp > 0:
		hp -= 1
		board.set_floor(c, hp)
		_wave_floor.append([c, hp])
		if hp == 0:
			_step_bonus += rules.score_floor_removed
			_count_blocker("floor")


func _count_blocker(blocker: String) -> void:
	for g in goals:
		if g["type"] == "clear_blocker" and g["blocker"] == blocker:
			g["progress"] = int(g["progress"]) + 1


func _reset_wave() -> void:
	_wave_cleared = []
	_wave_locks = []
	_wave_floor = []


func _flush_wave(step: int, wave: int, cause: String, source_id: Variant) -> void:
	if not _wave_cleared.is_empty():
		elog.emit(EventLog.TILES_CLEARED, turn, {"step": step, "wave": wave, "cause": cause,
				"source_id": source_id, "tiles": _wave_cleared})
	for c in _wave_locks:
		elog.emit(EventLog.BLOCKER_CLEARED, turn, {"step": step, "wave": wave, "blocker": "lock",
				"cell": EventLog.cell(c)})
	for f in _wave_floor:
		var fc: Vector2i = f[0]
		var hp: int = f[1]
		if hp == 0:
			elog.emit(EventLog.BLOCKER_CLEARED, turn, {"step": step, "wave": wave,
					"blocker": "floor", "cell": EventLog.cell(fc)})
		else:
			elog.emit(EventLog.BLOCKER_DAMAGED, turn, {"step": step, "wave": wave,
					"blocker": "floor", "cell": EventLog.cell(fc), "hp_after": hp})
	_reset_wave()


## R-059 gravity per segment (bottom to top), then R-060/R-061 refill.
func gravity_refill(step: int) -> void:
	_gravity_refill(step)


func _gravity_refill(step: int) -> void:
	var moves: Array = []
	for x in board.cols:
		for seg in board.segments(x):
			var w := seg.y
			for y in range(seg.y, seg.x - 1, -1):
				var p := board.at(x, y)
				if p != null:
					if y != w:
						board.put(Vector2i(x, w), p)
						board.put(Vector2i(x, y), null)
						moves.append({"id": p.id, "from": [x, y], "to": [x, w]})
					w -= 1
	if not moves.is_empty():
		elog.emit(EventLog.TILES_FELL, turn, {"step": step, "moves": moves})
	var spawned: Array = []
	for x in board.cols:
		for seg in board.segments(x):
			var y0 := seg.x
			var empties: Array[int] = []
			for y in range(seg.y, y0 - 1, -1):
				if board.at(x, y) == null:
					empties.append(y)
			var n := empties.size()
			for y in empties:   # bottom-up
				var k := _draw_kind(x, y)
				var p := new_piece(k)
				board.put(Vector2i(x, y), p)
				spawned.append({"id": p.id, "kind": k, "cell": [x, y],
						"from": [x, y0 - (n - (y - y0))]})
	if not spawned.is_empty():
		elog.emit(EventLog.TILES_SPAWNED, turn, {"step": step, "tiles": spawned})


func _draw_kind(x: int, y: int) -> int:
	if not _refill_script.is_empty():
		return _refill_script.pop_front()
	if refill_mode == "safe":
		var cands: Array[int] = []
		for k in pool:
			if not board.would_match(x, y, k, specials):
				cands.append(k)
		if not cands.is_empty():
			return draw_weighted(cands)
	return draw_weighted(pool)


# ========================================================== end of turn

## R-124: (1) all goals -> win; (2) no moves left -> lose; (3) no valid move -> shuffle;
## (4) input_ready while playing.
func end_turn() -> void:
	_end_turn()


func _end_turn() -> void:
	if Goals.all_done(goals):
		var bonus := moves_left * rules.score_leftover_move
		if bonus != 0:
			score += bonus
			for g in goals:
				if g["type"] == "score":
					g["progress"] = score
		stars = 1
		if star_two >= 0 and score >= star_two:
			stars += 1
		if star_three >= 0 and score >= star_three:
			stars += 1
		status = STATUS_WON
		elog.emit(EventLog.LEVEL_WON, turn, {"score": score, "stars": stars,
				"moves_left": moves_left, "bonus_score": bonus})
		return
	if moves_left <= 0:
		status = STATUS_LOST
		var gs: Array = []
		for g in goals:
			gs.append({"type": g["type"], "current": Goals.current(g), "target": Goals.target(g)})
		elog.emit(EventLog.LEVEL_LOST, turn, {"reason": "out_of_moves", "score": score, "goals": gs})
		return
	if not has_valid_move():
		elog.emit(EventLog.NO_MOVES, turn, {"turn": turn})
		shuffle()
	elog.emit(EventLog.INPUT_READY, turn, {"moves_left": moves_left, "score": score})


## R-142 permute shuffle (misc stream), then the R-143 re-roll fallback. Result: no match
## and >= 1 valid move (R-144). Crates and locked tiles never move.
func shuffle() -> void:
	for attempt in range(1, rules.shuffle_max_attempts + 1):
		var cells: Array[Vector2i] = []
		var ps: Array[Piece] = []
		for c in board.cells:
			var p := board.at_c(c)
			if p != null and not p.is_crate() and not p.locked:
				cells.append(c)
				ps.append(p)
		var before: Dictionary = {}
		for i in ps.size():
			before[ps[i].id] = cells[i]
		for i in range(ps.size() - 1, 0, -1):
			var j := misc_rng.rand_int(i + 1)
			var tmp := ps[i]
			ps[i] = ps[j]
			ps[j] = tmp
		for i in ps.size():
			board.put(cells[i], ps[i])
		if not board.has_match(specials) and has_valid_move():
			var mv: Array = []
			for i in ps.size():
				var was: Vector2i = before[ps[i].id]
				if was != cells[i]:
					mv.append({"id": ps[i].id, "from": EventLog.cell(was), "to": EventLog.cell(cells[i])})
			elog.emit(EventLog.SHUFFLED, turn, {"mode": "permute", "attempt": attempt, "moves": mv})
			return
	# R-143 fallback: re-roll the kinds of plain unlocked tiles, row-major, from misc.
	# `changes` is relative to the board before the shuffle (the Python sim compares against
	# the previous failed attempt; the spec's intent is the pre-shuffle board).
	var original: Dictionary = {}
	for c in board.cells:
		var p := board.at_c(c)
		if p != null:
			original[c] = p.kind
	for attempt in range(1, rules.initial_board_max_attempts + 1):
		var plain: Array[Vector2i] = []
		for c in board.cells:
			var p := board.at_c(c)
			if p != null and not p.is_crate() and not p.locked and not p.is_special():
				plain.append(c)
		for c in plain:
			board.at_c(c).kind = 0
		var ok := true
		for c in plain:
			var cands: Array[int] = []
			for k in pool:
				if not board.would_match(c.x, c.y, k, specials):
					cands.append(k)
			if cands.is_empty():
				ok = false
				break
			board.at_c(c).kind = cands[misc_rng.rand_int(cands.size())]
		if ok and not board.has_match(specials) and has_valid_move():
			var changes: Array = []
			for c in plain:
				var p := board.at_c(c)
				if int(original[c]) != p.kind:
					changes.append({"id": p.id, "cell": EventLog.cell(c), "kind": p.kind})
			elog.emit(EventLog.SHUFFLED, turn, {"mode": "reroll", "attempt": attempt, "changes": changes})
			return
	push_error("shuffle failed (implementation error, R-143)")


# ============================================================ utilities

func clone() -> Match3Game:
	var g := Match3Game.new(rules)
	g.level = level
	g.level_id = level_id
	g.board = board.clone()
	g.pool = pool.duplicate()
	g.weights = weights.duplicate()
	g.seed = seed
	g.fill_rng = fill_rng.clone()
	g.misc_rng = misc_rng.clone()
	g.refill_mode = refill_mode
	g.moves_left = moves_left
	g.score = score
	g.turn = turn
	g.status = status
	g.stars = stars
	g.star_two = star_two
	g.star_three = star_three
	g.next_id = next_id
	g.extra_moves_used = extra_moves_used
	g.goals = []
	for goal in goals:
		g.goals.append(goal.duplicate())
	g._refill_script = _refill_script.duplicate()
	g.elog.record = false
	return g


func piece(c: Vector2i) -> Piece:
	return board.at_c(c)


func is_playing() -> bool:
	return status == STATUS_PLAYING
