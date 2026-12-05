class_name Match3Game
extends RefCounted
## The rules engine: one level run (match-rules.md v0.3, obstacles.md).
## Pure and deterministic: no Node, no timers, no rendering, no unseeded randomness.
## Every command returns the complete ordered event list (§14) for the view to play back.
## Follows the Python reference docs/design/tools/sim.py event for event (golden replays).
##
## M1: board, RNG, initial board, swap, runs, turns, gravity, weighted refill, cascades,
## scoring, goals, win/lose, R-127 continue, shuffle, hint.
## M2 (behind rules.json `features`, overridable per game): squares + specials (§8), the
## activation chain, combos, Falcon targeting, boosters whip/wind (§12), and the blocker
## primitives floor / crate / lock (§9).
## M2 wave 2 (obstacles.md): Clay Qvevri (crate hp 2), ingredients / River Cobblestone (exit at the
## bottom, spawn schedule, drop goal) and Grapevine (telegraph, spread, cut, cap, vine goals).
## M3 (m2-specs.md §2/§3): the attempt plan (run seed, assist level, spawn-bias extra, assist
## moves) applied by start(), the goal-aware spawn bias in refills, assist moves out of R-072.

const STATUS_PLAYING := "playing"
const STATUS_WON := "won"
const STATUS_LOST := "lost"
const STATUS_INVALID := "invalid"

const REASON_NOT_ACCEPTING := "not_accepting_input"
const REASON_HOLE := "hole"
const REASON_NOT_ADJACENT := "not_adjacent"
const REASON_IMMOVABLE := "immovable"
const REASON_NO_MATCH := "no_match"

const BOOSTER_WHIP := "whip"
const BOOSTER_WIND := "wind"

const CAUSE_MATCH := "match"
const CAUSE_SPECIAL := "special"
const CAUSE_COMBO := "combo"
const CAUSE_BOOSTER := "booster"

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
## Milestone gates (rules.json `features`), overridable per game (see _init).
## specials: squares are matches, shapes create specials, special/burst swaps are combos.
var specials: bool = false
## boosters: whip() / wind() are accepted (otherwise booster_rejected).
var boosters: bool = false
## blockers: crates / floor / locks in level data. Enforced where levels load (LevelData, S-20);
## the hit primitives always handle them, as in the reference.
var blockers: bool = false
## Steps in the last resolved turn (1 = no cascade).
var last_steps: int = 0
## Why start() failed (status "invalid"); the caller reports it. Empty otherwise.
var invalid_reason: String = ""
## Set if a turn hit cascade_step_limit (implementation error guard, R-050).
var cascade_guard_tripped: bool = false
var elog: EventLog = EventLog.new()

# --- M3 attempt plan (m2-specs.md R-315, R-322, R-324); frozen for the run ---
## Assist level 0..3 (R-321). The core never reads a fail streak.
var assist: int = 0
## The level file's seed (`seed` is the run seed actually used, R-324).
var base_seed: int = 0
## R-315 effective spawn-bias extra (0 = off); R-314 may lower it per refill.
var bias_extra: int = 0
## R-322 assist bonus moves (already in moves_left at start); excluded from the R-072 bonus.
var assist_moves: int = 0
## R-313 weights of the refill in progress (pool-aligned); empty = the static weights.
var _refill_w: Array[int] = []
## Scratch for the per-refill need snapshot (reused: a refill allocates nothing new).
var _bias_idx: Array[int] = []
var _bias_base: Array[int] = []

# --- obstacles.md state (v3); inert unless the level uses ingredients or Grapevine ---
## Accepted swaps (R-217 schedule clock; R-232 vine turns). Boosters and the ad do not count.
var swaps: int = 0
## The level has ingredients (initial or scheduled): exits run after gravity (R-213).
var has_ing: bool = false
## R-217 entries {after_move, x, item, done}, file order.
var ing_schedule: Array[Dictionary] = []
var ing_max: int = 0
## The level uses Grapevine (vines or vine_cap given).
var vine_on: bool = false
var vine_cap: int = 0
## Vines that ever existed (initial + spread): the `all` target of clear_blocker vine (R-242).
var vine_total: int = 0
## R-233 telegraphed cell (Vector2i) or null.
var sprout: Variant = null
## R-233 `cut_this_turn`: a vine was cut during the current swap's turn.
var vine_cut_turn: bool = false

## R-063 test hook: scripted refill kinds, consumed before the RNG. Debug builds only.
var _refill_script: Array[int] = []

# --- per-step scratch (R-051..R-058) ---
var _step_removed: int = 0
var _step_bonus: int = 0
var _wave_cleared: Array = []
var _wave_locks: Array[Vector2i] = []
var _wave_floor: Array = []
## Vines cut in the current wave: entries [cell: Vector2i, id: int].
var _wave_vines: Array = []
## R-054 activation queue: entries [cell: Vector2i, piece: Piece, trigger: String], FIFO.
var _queue: Array = []
var _queue_head: int = 0
## piece id -> true: each id enters the queue at most once per step.
var _queued: Dictionary = {}
## R-058: crates marked by direct effect hits (cell -> true).
var _damage_cells: Dictionary = {}
## R-058: cells where a piece was removed this step.
var _vacated: Array[Vector2i] = []


## `features` overrides the rules.json gates for this game only, like the reference's
## `Game(level, specials=...)`: keys "specials", "boosters", "blockers" (bool).
func _init(p_rules: RulesConfig, features: Dictionary = {}) -> void:
	rules = p_rules
	specials = bool(features.get("specials", rules.feature_specials))
	boosters = bool(features.get("boosters", rules.feature_boosters))
	blockers = bool(features.get("blockers", rules.feature_blockers))


# ============================================================== setup

## Builds the initial board (R-020..R-024) and returns [level_started].
## `plan` = the frozen attempt plan (AssistPolicy.plan / Meta.start_attempt, or a stored attempt on
## resume; docs/tech/meta-layer.md). Keys, all optional:
##   run_seed      the run seed (R-324/R-325); default the level's seed
##   assist        assist level 0..3 (R-321); default 0
##   bias_extra    effective spawn-bias extra (R-315); default min(extra_max, goal_bias + assist_extra)
##   assist_moves  bonus moves (R-322); default from `assist` (top level only)
## Other keys (moves, effective_moves, hint_idle_ms, ...) are ignored. An empty plan = assist 0,
## file seed, the author's goal_bias only. seed_override >= 0 wins over plan.run_seed (tests, sweeps).
## Same level + plan + commands give the same events, on a fresh start and on a replay.
## On failure status = "invalid" and [] is returned.
func start(p_level: LevelData, seed_override: int = -1, plan: Dictionary = {}) -> Array[Dictionary]:
	level = p_level
	level_id = p_level.id
	pool = p_level.tile_pool.duplicate()
	weights = p_level.weights.duplicate()
	base_seed = p_level.seed
	if seed_override >= 0:
		seed = seed_override
	else:
		seed = int(plan.get("run_seed", p_level.seed))
	assist = int(plan.get("assist", 0))
	if plan.has("bias_extra"):
		bias_extra = maxi(0, int(plan["bias_extra"]))
	else:
		bias_extra = SpawnBias.effective_extra(p_level.goal_bias_extra, SpawnBias.assist_extra(assist, rules), rules)
	if plan.has("assist_moves"):
		assist_moves = maxi(0, int(plan["assist_moves"]))
	else:
		assist_moves = SpawnBias.assist_moves(p_level.moves, assist, rules)
	_refill_w.clear()
	init_rngs()
	refill_mode = p_level.refill
	moves_left = p_level.moves + assist_moves
	score = 0
	turn = 0
	status = STATUS_PLAYING
	stars = 0
	star_two = p_level.star_two
	star_three = p_level.star_three
	next_id = 1
	extra_moves_used = false
	reset_obstacles()
	_load_obstacles(p_level)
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
	make_goals(p_level.goals)
	emit_level_started()
	return elog.drain()


## Default obstacle state (the reference's _init_obstacle_state).
func reset_obstacles() -> void:
	swaps = 0
	has_ing = false
	ing_schedule = []
	ing_max = 0
	vine_on = false
	vine_cap = 0
	vine_total = 0
	sprout = null
	vine_cut_turn = false


func _load_obstacles(lv: LevelData) -> void:
	if lv.has_ing_spawn:
		for e in lv.ing_schedule:
			var d: Dictionary = e.duplicate()
			d["done"] = false
			ing_schedule.append(d)
		ing_max = lv.effective_ing_max(rules)
	if not lv.vines.is_empty() or lv.vine_cap >= 0:
		vine_on = true
		vine_cap = lv.effective_vine_cap(rules)


## Ingredient schedule set from code (tests; the reference's from_ascii `schedule`).
## p_max < 0 = rules default.
func set_ingredient_schedule(entries: Array, p_max: int = -1) -> void:
	ing_schedule = []
	for e in entries:
		ing_schedule.append({"after_move": int(e["after_move"]), "x": int(e["x"]),
				"item": int(e["item"]), "done": false})
	ing_max = p_max if p_max >= 0 else rules.ingredient_max_on_board_default


## Grapevine switched on from code (tests; the reference's from_ascii `vine_cap`).
func set_vine_cap(cap: int) -> void:
	vine_on = true
	vine_cap = cap


## has_ing / vine_total from the board, then the goals with their default targets (R-218, R-242).
func make_goals(level_goals: Array[Dictionary]) -> void:
	has_ing = not ing_schedule.is_empty() or not ingredient_cells().is_empty()
	vine_total = vine_count()
	goals = Goals.make(level_goals, board, ing_schedule, vine_total)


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
	elog.emit(EventLog.LEVEL_STARTED, turn, {"level_id": level_id, "seed": seed, "base_seed": base_seed,
			"assist": assist, "bias_extra": bias_extra, "cols": board.cols, "rows": board.rows, "moves": moves_left,
			"goals": Goals.snapshot(goals), "pieces": ps, "floor": fl})


func new_piece(kind: int = 0, special: String = "", hp: int = 0, locked: bool = false,
		ing: int = 0, vine: bool = false) -> Piece:
	var p := Piece.new(next_id, kind, special, hp, locked, ing, vine)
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
				elif LevelData.INGREDIENT_CHARS.contains(ch):   # R-216
					board.put(c, new_piece(0, "", 0, false, LevelData.INGREDIENT_CHARS.find(ch) + 1))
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
		for vc in level.vines:   # R-230 / R-237: after the fill, like locks
			board.at_c(vc).vine = true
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


## The draw weight of kind k: the refill's biased weights while a refill runs (R-313), else the
## static spawn.weights (default 1). The initial fill and shuffles never see the bias (R-311).
func _weight(k: int) -> int:
	if not _refill_w.is_empty():
		return _refill_w[pool.find(k)]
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
	if pa == null or pb == null or pa.is_crate() or pb.is_crate() or pa.locked or pb.locked \
			or pa.vine or pb.vine:
		return REASON_IMMOVABLE
	if (pa.ing > 0 or pb.ing > 0) and (pa.special == Piece.BURST or pb.special == Piece.BURST):
		return REASON_NO_MATCH   # R-211: a burst needs a tile to name a kind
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
## Special+special and burst swaps resolve as combos (§8, R-050).
func swap(from: Vector2i, to: Vector2i) -> Array[Dictionary]:
	var reason := swap_reason(from, to)
	if reason != "":
		elog.emit(EventLog.SWAP_REJECTED, turn,
				{"from": EventLog.cell(from), "to": EventLog.cell(to), "reason": reason})
		return elog.drain()
	turn += 1
	moves_left -= 1
	swaps += 1
	vine_cut_turn = false
	var pa := board.at_c(from)
	var pb := board.at_c(to)
	var combo := combo_name(pa, pb)
	board.exchange(from, to)
	elog.emit(EventLog.SWAPPED, turn, {"from": EventLog.cell(from), "to": EventLog.cell(to),
			"ids": [pa.id, pb.id], "moves_left": moves_left})
	elog.emit(EventLog.MOVES_CHANGED, turn, {"moves_left": moves_left, "delta": -1, "reason": "swap"})
	if combo != "":
		_resolve(PLAN_COMBO, from, to, combo)
	else:
		_resolve(PLAN_MATCH, from, to, "")
	_end_turn(true)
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


## R-151 Chokha Whip: remove the piece in `cell` (lock or not; specials activate); a crate takes
## whip_crate_damage. Costs no move. The inventory is the meta layer's business (R-150).
func whip(cell: Vector2i) -> Array[Dictionary]:
	if not boosters or status != STATUS_PLAYING or not board.is_playable(cell.x, cell.y) \
			or board.at_c(cell) == null or board.at_c(cell).ing > 0:   # R-212: ingredients are immune
		elog.emit(EventLog.BOOSTER_REJECTED, turn, {"booster": BOOSTER_WHIP, "cell": EventLog.cell(cell)})
		return elog.drain()
	turn += 1
	elog.emit(EventLog.BOOSTER_USED, turn, {"booster": BOOSTER_WHIP, "cell": EventLog.cell(cell)})
	_resolve(PLAN_BOOSTER, cell, cell, BOOSTER_WHIP)
	_end_turn()
	return elog.drain()


## R-152 Mountain Wind: the R-142 shuffle (R-143 fallback) even when moves exist. No move, no score.
func wind() -> Array[Dictionary]:
	if not boosters or status != STATUS_PLAYING:
		elog.emit(EventLog.BOOSTER_REJECTED, turn, {"booster": BOOSTER_WIND, "cell": null})
		return elog.drain()
	turn += 1
	elog.emit(EventLog.BOOSTER_USED, turn, {"booster": BOOSTER_WIND, "cell": null})
	shuffle()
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
## step-1 groups + 3 per group that would create a special.
func hint_value(a: Vector2i, b: Vector2i) -> int:
	var pa := board.at_c(a)
	var pb := board.at_c(b)
	if pa.special == Piece.BURST or pb.special == Piece.BURST or (pa.is_special() and pb.is_special()):
		return 1000
	board.exchange(a, b)
	var gs := MatchFinder.find_groups(board, specials, a, b)
	board.exchange(a, b)
	var seen: Dictionary = {}
	var n_special := 0
	for g in gs:
		for c in g["cells"]:
			seen[c] = true
		if g["special"] != null:
			n_special += 1
	return seen.size() + 3 * n_special


## R-090..R-099: combo id of a swap of `p` and `q` (unordered), or "" if it is not a combo.
static func combo_name(p: Piece, q: Piece) -> String:
	if p.special == Piece.BURST or q.special == Piece.BURST:
		if p.special == Piece.BURST and q.special == Piece.BURST:
			return "burst+burst"
		var other := q if p.special == Piece.BURST else p
		if other.is_line():
			return "burst+line"
		if other.special == Piece.BOMB:
			return "burst+bomb"
		if other.special == Piece.FALCON:
			return "burst+falcon"
		return "burst+tile"
	if not (p.is_special() and q.is_special()):
		return ""
	var a := "line" if p.is_line() else p.special
	var b := "line" if q.is_line() else q.special
	var lines := int(a == "line") + int(b == "line")
	var bombs := int(a == Piece.BOMB) + int(b == Piece.BOMB)
	var falcons := int(a == Piece.FALCON) + int(b == Piece.FALCON)
	if lines == 2:
		return "line+line"
	if lines == 1 and bombs == 1:
		return "line+bomb"
	if bombs == 2:
		return "bomb+bomb"
	if falcons == 2:
		return "falcon+falcon"
	if falcons == 1 and lines == 1:
		return "falcon+line"
	return "falcon+bomb"


# ============================================================ resolving

const PLAN_MATCH := 0
const PLAN_COMBO := 1
const PLAN_BOOSTER := 2


## R-050: step 1 is the command's own effect (match groups, combo or booster); later steps are
## cascades, each preceded by cascade_step. Ends when detection finds no group.
## For a swap a/b are from/to; for the whip both are the target cell.
func _resolve(plan: int, a: Vector2i, b: Vector2i, name: String) -> void:
	var step := 1
	while true:
		var groups: Array[Dictionary] = []
		var step_plan := plan if step == 1 else PLAN_MATCH
		if step_plan == PLAN_MATCH:
			if step == 1 and plan == PLAN_MATCH:
				groups = MatchFinder.find_groups(board, specials, a, b)
			else:
				groups = MatchFinder.find_groups(board, specials)
			if groups.is_empty():
				break
		if step > rules.cascade_step_limit:
			cascade_guard_tripped = true
			push_error("cascade_step_limit exceeded (implementation guard)")
			break
		if step >= 2:
			elog.emit(EventLog.CASCADE_STEP, turn, {"step": step, "multiplier_pct": mult_pct(step)})
		_do_step(step, step_plan, groups, a, b, name)
		step += 1
	last_steps = step - 1


## R-070
func mult_pct(step: int) -> int:
	return mini(100 + rules.cascade_step_pct * (step - 1), rules.cascade_cap_pct)


## One step: [matched | combo | booster] -> wave 0 -> activation chain (R-054) -> crate damage
## (R-058) -> new specials (R-056) -> score -> goals -> gravity -> refill.
func _do_step(step: int, plan: int, groups: Array[Dictionary], a: Vector2i, b: Vector2i,
		name: String) -> void:
	_step_removed = 0
	_step_bonus = 0
	_reset_wave()
	_queue = []
	_queue_head = 0
	_queued = {}
	_damage_cells = {}
	_vacated = []
	var goals_before: Array[int] = []
	for g in goals:
		goals_before.append(int(g["progress"]))
	var spawns: Array[Dictionary] = []
	var wave := 0
	var wave0_cause := CAUSE_MATCH
	if plan == PLAN_MATCH:
		var gev: Array = []
		var all_cells: Dictionary = {}
		for g in groups:
			var cs: Array = []
			for c in g["cells"]:
				cs.append(EventLog.cell(c))
				all_cells[c] = true
			var sp: Variant = null if g["spawn"] == null else EventLog.cell(g["spawn"])
			gev.append({"group_id": g["group_id"], "kind": g["kind"], "shape": g["shape"],
					"cells": cs, "creates": g["special"], "spawn": sp})
		elog.emit(EventLog.MATCHED, turn, {"step": step, "groups": gev})
		var cells: Array[Vector2i] = []
		for c in all_cells:
			cells.append(c)
		cells.sort_custom(Board.row_major_less)
		for c in cells:
			_hit(c, CAUSE_MATCH)
		for g in groups:
			if g["special"] != null and g["spawn"] != null:
				spawns.append(g)
	elif plan == PLAN_COMBO:
		wave0_cause = CAUSE_COMBO
		_start_combo(step, name, a, b)
	else:
		wave0_cause = CAUSE_BOOSTER
		_whip_hit(a)
	_flush_wave(step, wave, wave0_cause, null)
	# R-054 activation chain (FIFO); no gravity between waves
	while _queue_head < _queue.size():
		var entry: Array = _queue[_queue_head]
		_queue_head += 1
		var c: Vector2i = entry[0]
		var sp: Piece = entry[1]
		var trig: String = entry[2]
		wave += 1
		if board.at_c(c) == sp:   # queued by combo conversion, still on the board
			_remove_piece(c, CAUSE_SPECIAL)
		var target_kind: Variant = null
		var targets: Array[Vector2i] = []
		if sp.special == Piece.BURST:
			target_kind = _burst_chain_kind()
			if target_kind != null:
				targets = _cells_of_kind(int(target_kind))
		else:
			targets = _targets(c, sp)
		var tev: Array = []
		for t in targets:
			tev.append(EventLog.cell(t))
		elog.emit(EventLog.SPECIAL_ACTIVATED, turn, {"step": step, "wave": wave, "id": sp.id,
				"special": sp.special, "kind": sp.kind, "cell": EventLog.cell(c),
				"target_kind": target_kind, "trigger": trig, "targets": tev})
		for t in targets:
			_hit(t, CAUSE_SPECIAL)
		_flush_wave(step, wave, CAUSE_SPECIAL, sp.id)
	_apply_crate_damage(step, wave)
	# R-048 / R-056: new specials after the chain and the crate damage
	for g in spawns:
		var sc: Vector2i = g["spawn"]
		if board.at_c(sc) == null:
			var sk: int = 0 if g["special"] == Piece.BURST else int(g["kind"])
			var np := new_piece(sk, str(g["special"]))
			board.put(sc, np)
			elog.emit(EventLog.SPECIAL_CREATED, turn, {"step": step, "source": CAUSE_MATCH,
					"group_id": g["group_id"], "pieces": [{"id": np.id, "cell": EventLog.cell(sc),
					"special": np.special, "kind": np.kind}]})
	var delta := _step_removed * rules.score_piece * mult_pct(step) / 100 + _step_bonus
	if delta != 0:
		score += delta
		elog.emit(EventLog.SCORE_CHANGED, turn, {"step": step, "delta": delta, "score": score})
	for i in goals.size():
		var g := goals[i]
		if g["type"] == "score":
			g["progress"] = score
		elif g["type"] == Goals.VINE_LIMIT:
			g["progress"] = vine_count()
		if int(g["progress"]) != goals_before[i]:
			var cur: int
			if g["type"] == Goals.VINE_LIMIT:   # R-243: a condition, not sticky, not capped
				g["done"] = int(g["progress"]) <= int(g["max"])
				cur = int(g["progress"])
			else:
				g["done"] = int(g["progress"]) >= Goals.target(g)
				cur = Goals.current(g)
			elog.emit(EventLog.GOAL_PROGRESS, turn, {"step": step, "goal_index": i,
					"goal_type": g["type"], "current": cur,
					"target": Goals.target(g), "completed": g["done"]})
	_gravity_refill(step)


## R-053 hit primitive: the only way anything is cleared.
func _hit(c: Vector2i, cause: String) -> void:
	if not board.is_playable(c.x, c.y):
		return
	var p := board.at_c(c)
	if p == null or p.ing > 0:   # R-212: ingredients are immune
		return
	if p.is_crate():
		if cause != CAUSE_MATCH:
			_damage_cells[c] = true
		return
	if p.vine:   # R-238: a hit cuts the vine, the tile stays
		_cut_vine(c, p)
		return
	if p.locked:
		p.locked = false
		_wave_locks.append(c)
		_step_bonus += rules.score_lock_removed
		_count_blocker("lock")
		return
	_remove_piece(c, cause)
	_enqueue(c, p, cause)


func _enqueue(c: Vector2i, p: Piece, trigger: String) -> void:
	if p.is_special() and not _queued.has(p.id):
		_queued[p.id] = true
		_queue.append([c, p, trigger])


func _remove_piece(c: Vector2i, cause: String) -> void:
	var p := board.at_c(c)
	board.put(c, null)
	_step_removed += 1
	_vacated.append(c)
	_wave_cleared.append({"id": p.id, "cell": EventLog.cell(c), "kind": p.kind,
			"special": p.special_or_null(), "cause": cause})
	if p.kind != 0:
		for g in goals:
			if g["type"] == "collect_tile" and int(g["kind"]) == p.kind:
				g["progress"] = int(g["progress"]) + 1
	_floor_hit(c)


## R-100 floor layer: 1 damage per piece removed from the cell.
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


## R-238 / R-239: remove the vine overlay (the tile stays), count it, remember the cut.
func _cut_vine(c: Vector2i, p: Piece) -> void:
	p.vine = false
	vine_cut_turn = true
	_wave_vines.append([c, p.id])
	_step_bonus += rules.vine_cut_score
	_count_blocker("vine")


## R-238b: a vine orthogonally next to a cell vacated this step is cut (once per step).
func _cut_adjacent_vines() -> void:
	if not vine_on:
		return
	var seen: Dictionary = {}
	for v in _vacated:
		for n: Vector2i in [Vector2i(v.x + 1, v.y), Vector2i(v.x - 1, v.y), Vector2i(v.x, v.y + 1),
				Vector2i(v.x, v.y - 1)]:
			if seen.has(n) or not board.is_playable(n.x, n.y):
				continue
			var q := board.at_c(n)
			if q != null and q.vine:
				seen[n] = true
	var cells: Array[Vector2i] = []
	for c in seen:
		cells.append(c)
	cells.sort_custom(Board.row_major_less)
	for c in cells:
		_cut_vine(c, board.at_c(c))


## R-151: the whip's own hit (step 1, wave 0).
func _whip_hit(c: Vector2i) -> void:
	var p := board.at_c(c)
	if p.is_crate():
		p.hp = maxi(0, p.hp - rules.whip_crate_damage)
		elog.emit(EventLog.BLOCKER_DAMAGED, turn, {"step": 1, "blocker": "crate",
				"cell": EventLog.cell(c), "hp_after": p.hp, "id": p.id})
		if p.hp == 0:
			_destroy_crate(c, 1)
		return
	p.locked = false
	if p.vine:   # R-239: the whip removes vine and tile together
		_cut_vine(c, p)
	_remove_piece(c, CAUSE_BOOSTER)
	_enqueue(c, p, CAUSE_BOOSTER)


func _destroy_crate(c: Vector2i, step: int) -> void:
	var p := board.at_c(c)
	board.put(c, null)
	_step_bonus += rules.score_crate_destroyed
	_count_blocker("crate")
	elog.emit(EventLog.BLOCKER_CLEARED, turn, {"step": step, "blocker": "crate",
			"cell": EventLog.cell(c), "id": p.id})
	_floor_hit(c)


## R-058: every crate hit by an effect or next to a vacated cell takes exactly 1 damage.
func _apply_crate_damage(step: int, wave: int) -> void:
	var dmg: Dictionary = _damage_cells.duplicate()
	for v in _vacated:
		for n: Vector2i in [Vector2i(v.x + 1, v.y), Vector2i(v.x - 1, v.y), Vector2i(v.x, v.y + 1),
				Vector2i(v.x, v.y - 1)]:
			if board.is_playable(n.x, n.y):
				var q := board.at_c(n)
				if q != null and q.is_crate():
					dmg[n] = true
	var cells: Array[Vector2i] = []
	for c in dmg:
		cells.append(c)
	cells.sort_custom(Board.row_major_less)
	for c in cells:
		var p := board.at_c(c)
		if p == null or not p.is_crate():
			continue
		p.hp -= 1
		elog.emit(EventLog.BLOCKER_DAMAGED, turn, {"step": step, "wave": null, "blocker": "crate",
				"cell": EventLog.cell(c), "hp_after": p.hp, "id": p.id})
		if p.hp <= 0:
			_destroy_crate(c, step)
	_cut_adjacent_vines()
	# floor events caused by crate destruction (and vines cut next to vacated cells)
	_flush_wave(step, wave + 1, "blocker", null)


# ------------------------------------------------------- special effect targets

## Targets of a line / bomb / falcon activated at `c` (R-055 clipped, row-major).
func _targets(c: Vector2i, sp: Piece) -> Array[Vector2i]:
	match sp.special:
		Piece.LINE_H:
			return board.row_cells(c.y)
		Piece.LINE_V:
			return board.col_cells(c.x)
		Piece.BOMB:
			return board.square(c, rules.bomb_radius)
		Piece.FALCON:
			var t: Variant = falcon_pick(_damage_cells)
			var out: Array[Vector2i] = []
			if t != null:
				out.append(t)
			return out
	push_error("unknown special %s" % sp.special)
	return []


## R-081 chain burst: the most frequent matchable kind on the board (ties: lowest), or null.
func _burst_chain_kind() -> Variant:
	var counts: Dictionary = {}
	for c in board.cells:
		var k := board.mk(c.x, c.y)
		if k != 0:
			counts[k] = int(counts.get(k, 0)) + 1
	var best: Variant = null
	var best_n := 0
	for k: int in counts:
		var n: int = counts[k]
		if best == null or n > best_n or (n == best_n and k < int(best)):
			best = k
			best_n = n
	return best


## Cells whose matchable kind is k, row-major.
func _cells_of_kind(k: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in board.cells:
		if board.mk(c.x, c.y) == k:
			out.append(c)
	return out


## R-0F1 Falcon targeting on the current board. `taken`: cells (keys) that must not be chosen.
## Returns a Vector2i, or null when nothing is left. Step (3) draws once from `misc`.
func falcon_pick(taken: Dictionary) -> Variant:
	# (1) goal blockers: first incomplete clear_blocker goal with a candidate; lowest hp, row-major
	for g in goals:
		if g["done"] or g["type"] != "clear_blocker":
			continue
		var best: Variant = null
		var best_hp := 0
		for c in board.cells:
			var p := board.at_c(c)
			if p == null or taken.has(c):
				continue
			var hp := -1
			match str(g["blocker"]):
				"crate":
					if p.is_crate():
						hp = p.hp
				"lock":
					if p.locked:
						hp = 0
				"vine":   # R-241: prefer the vine next to the sprout
					if p.vine:
						hp = 0 if _next_to_sprout(c) else 1
				"floor":
					if board.floor_at(c) > 0 and _falcon_hittable(c, taken):
						hp = board.floor_at(c)
			if hp >= 0 and (best == null or hp < best_hp):
				best = c
				best_hp = hp
		if best != null:
			return best
	# (1b) R-219: unblock an ingredient: per incomplete drop goal, its ingredients lowest first
	# (largest y) then leftmost; the candidate is the cell right below
	for g in goals:
		if g["done"] or g["type"] != Goals.DROP_INGREDIENT:
			continue
		var ings: Array[Vector2i] = []
		for c in board.cells:
			var p := board.at_c(c)
			if p != null and p.ing > 0 and Goals.item_matches(g, p.ing):
				ings.append(c)
		ings.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			return a.y > b.y or (a.y == b.y and a.x < b.x))
		for c in ings:
			var below := Vector2i(c.x, c.y + 1)
			var q: Piece = board.at_c(below) if board.is_playable(below.x, below.y) else null
			if q == null or taken.has(below) or q.ing > 0 or q.vine or q.locked \
					or q.special == Piece.FALCON:
				continue
			if q.is_crate() and q.hp > 1:
				continue
			return below
	# (2) goal tiles: incomplete collect_tile goal with the most still needed (ties: lower index);
	# its unlocked pieces of that kind, lowest row (largest y), then leftmost
	var order: Array[int] = []
	for i in goals.size():
		var g := goals[i]
		if g["type"] == "collect_tile" and not g["done"]:
			order.append(i)
	order.sort_custom(func(i: int, j: int) -> bool:
		var ni := int(goals[i]["count"]) - int(goals[i]["progress"])
		var nj := int(goals[j]["count"]) - int(goals[j]["progress"])
		if ni != nj:
			return ni > nj
		return i < j)
	for i in order:
		var kind := int(goals[i]["kind"])
		var best: Variant = null
		for c in board.cells:
			if _falcon_hittable(c, taken) and board.at_c(c).kind == kind:
				var bc: Vector2i = c if best == null else best
				if best == null or c.y > bc.y or (c.y == bc.y and c.x < bc.x):
					best = c
		if best != null:
			return best
	# (3) seeded pick among plain unlocked non-special tiles, row-major
	var cands: Array[Vector2i] = []
	for c in board.cells:
		if _falcon_hittable(c, taken) and not board.at_c(c).is_special():
			cands.append(c)
	if cands.is_empty():
		return null
	return cands[misc_rng.rand_int(cands.size())]


func _falcon_hittable(c: Vector2i, taken: Dictionary) -> bool:
	var p := board.at_c(c)
	return not taken.has(c) and p != null and not p.is_crate() and not p.locked \
			and p.ing == 0 and not p.vine and p.special != Piece.FALCON


func _next_to_sprout(c: Vector2i) -> bool:
	if sprout == null:
		return false
	var s: Vector2i = sprout
	return absi(c.x - s.x) + absi(c.y - s.y) == 1


## §8 combo, step 1. The pieces are already exchanged: the dragged piece sits on `b` (the centre).
func _start_combo(step: int, name: String, a: Vector2i, b: Vector2i) -> void:
	var pd := board.at_c(b)
	var po := board.at_c(a)
	var center := b
	var ids := [pd.id, po.id]
	var raw: Array[Vector2i] = []
	var kind: Variant = null
	match name:
		"line+line":
			for x in board.cols:
				raw.append(Vector2i(x, center.y))
			for y in board.rows:
				raw.append(Vector2i(center.x, y))
		"line+bomb":
			var h := rules.line_bomb_half_width
			for y in board.rows:
				for x in board.cols:
					if absi(y - center.y) <= h or absi(x - center.x) <= h:
						raw.append(Vector2i(x, y))
		"bomb+bomb":
			raw = board.square(center, rules.bomb_bomb_radius)
		"burst+tile":
			var tile := po if pd.special == Piece.BURST else pd
			kind = tile.kind
			raw = _cells_of_kind(tile.kind)
		"burst+burst":
			raw = board.cells.duplicate()
		"falcon+falcon":
			var taken: Dictionary = _damage_cells.duplicate()
			taken[a] = true
			taken[b] = true
			for _i in rules.falcon_falcon_targets:
				var t: Variant = falcon_pick(taken)
				if t != null:
					raw.append(t)
					taken[t] = true
		"falcon+line", "falcon+bomb":
			var line := po if pd.special == Piece.FALCON else pd
			var taken: Dictionary = _damage_cells.duplicate()
			taken[a] = true
			taken[b] = true
			var t: Variant = falcon_pick(taken)
			if t != null:
				var tc: Vector2i = t
				if name == "falcon+bomb":
					raw = board.square(tc, rules.bomb_radius)
				elif line.special == Piece.LINE_H:
					for x in board.cols:
						raw.append(Vector2i(x, tc.y))
				else:
					for y in board.rows:
						raw.append(Vector2i(tc.x, y))
		"burst+line", "burst+bomb", "burst+falcon":
			var sp_piece := po if pd.special == Piece.BURST else pd
			kind = sp_piece.kind
	# clip to playable cells, unique, row-major
	var seen: Dictionary = {}
	var targets: Array[Vector2i] = []
	for t in raw:
		if board.is_playable(t.x, t.y) and not seen.has(t):
			seen[t] = true
			targets.append(t)
	targets.sort_custom(Board.row_major_less)
	var converts := name == "burst+line" or name == "burst+bomb" or name == "burst+falcon"
	# R-097: consume the swapped pieces without activating them individually
	var consume: Array[Vector2i] = [b, a]
	if converts:
		consume = []
		for c: Vector2i in [a, b]:
			if board.at_c(c).special == Piece.BURST:
				consume.append(c)
	for c in consume:
		_queued[board.at_c(c).id] = true
		_remove_piece(c, CAUSE_COMBO)
	var tev: Array = []
	for t in targets:
		tev.append(EventLog.cell(t))
	elog.emit(EventLog.COMBO_ACTIVATED, turn, {"step": step, "combo": name, "ids": ids,
			"center": EventLog.cell(center), "kind": kind, "targets": tev})
	if converts:
		# R-094 / R-095 / R-099c: plain unlocked tiles of the kind become specials
		var kd: int = kind
		var conv: Array[Vector2i] = []
		for c in board.cells:
			var p := board.at_c(c)
			if p != null and p.kind == kd and not p.is_crate() and not p.locked and not p.vine \
					and not p.is_special():
				conv.append(c)
		var created: Array = []
		for c in conv:
			var p := board.at_c(c)
			if name == "burst+bomb":
				p.special = Piece.BOMB
			elif name == "burst+falcon":
				p.special = Piece.FALCON
			else:
				p.special = Piece.LINE_H if misc_rng.rand_int(2) == 0 else Piece.LINE_V
			created.append({"id": p.id, "cell": EventLog.cell(c), "special": p.special, "kind": p.kind})
		if not created.is_empty():
			elog.emit(EventLog.SPECIAL_CREATED, turn, {"step": step, "source": CAUSE_COMBO,
					"group_id": null, "pieces": created})
		# the converted pieces and the swapped special are queued, row-major
		var qcells: Array[Vector2i] = conv.duplicate()
		for c: Vector2i in [a, b]:
			var p := board.at_c(c)
			if p != null and p.is_special() and p.special != Piece.BURST and not qcells.has(c):
				qcells.append(c)
		qcells.sort_custom(Board.row_major_less)
		for c in qcells:
			var p := board.at_c(c)
			_queued[p.id] = true
			_queue.append([c, p, CAUSE_COMBO])
		return
	for t in targets:
		_hit(t, CAUSE_SPECIAL)


func _reset_wave() -> void:
	_wave_cleared = []
	_wave_locks = []
	_wave_floor = []
	_wave_vines = []


func _flush_wave(step: int, wave: int, cause: String, source_id: Variant) -> void:
	if not _wave_cleared.is_empty():
		elog.emit(EventLog.TILES_CLEARED, turn, {"step": step, "wave": wave, "cause": cause,
				"source_id": source_id, "tiles": _wave_cleared})
	for c in _wave_locks:
		elog.emit(EventLog.BLOCKER_CLEARED, turn, {"step": step, "wave": wave, "blocker": "lock",
				"cell": EventLog.cell(c)})
	for v in _wave_vines:
		elog.emit(EventLog.BLOCKER_CLEARED, turn, {"step": step, "wave": wave, "blocker": "vine",
				"cell": EventLog.cell(v[0]), "id": v[1]})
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


## R-059 one gravity pass over every segment; returns the moves.
func _gravity_pass() -> Array:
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
	return moves


## R-213 / R-214: ingredients resting on the bottom cell of their segment leave the board;
## gravity again; repeat until none is left on a bottom cell.
func _ingredient_exits(step: int) -> void:
	while true:
		var out: Array[Vector2i] = []
		for x in board.cols:
			for seg in board.segments(x):
				var p := board.at(x, seg.y)
				if p != null and p.ing > 0:
					out.append(Vector2i(x, seg.y))
		if out.is_empty():
			return
		for c in out:
			var p := board.at_c(c)
			board.put(c, null)
			elog.emit(EventLog.INGREDIENT_DROPPED, turn, {"step": step, "id": p.id, "item": p.ing,
					"cell": EventLog.cell(c)})
			for i in goals.size():
				var g := goals[i]
				if g["type"] == Goals.DROP_INGREDIENT and Goals.item_matches(g, p.ing):
					g["progress"] = int(g["progress"]) + 1
					g["done"] = int(g["progress"]) >= int(g["count"])
					elog.emit(EventLog.GOAL_PROGRESS, turn, {"step": step, "goal_index": i,
							"goal_type": g["type"], "current": Goals.current(g),
							"target": Goals.target(g), "completed": g["done"]})
		var moves := _gravity_pass()
		if not moves.is_empty():
			elog.emit(EventLog.TILES_FELL, turn, {"step": step, "moves": moves})


## R-217: the first due, unplaced schedule entry for column x, or null.
func _due_ingredient(x: int) -> Variant:
	if ing_schedule.is_empty() or ingredient_cells().size() >= ing_max:
		return null
	for e in ing_schedule:
		if not e["done"] and int(e["x"]) == x and int(e["after_move"]) <= swaps:
			return e
	return null


## R-059 gravity, R-213 exits, then R-060/R-061 refill (R-217: a due ingredient is the topmost
## new piece of its segment and consumes no fill draw).
func _gravity_refill(step: int) -> void:
	var moves := _gravity_pass()
	if not moves.is_empty():
		elog.emit(EventLog.TILES_FELL, turn, {"step": step, "moves": moves})
	if has_ing:
		_ingredient_exits(step)
	_bias_snapshot()   # R-312: one need snapshot per refill
	var spawned: Array = []
	for x in board.cols:
		for seg in board.segments(x):
			var y0 := seg.x
			var empties: Array[int] = []
			for y in range(seg.y, y0 - 1, -1):
				if board.at(x, y) == null:
					empties.append(y)
			var n := empties.size()
			var due: Variant = _due_ingredient(x) if has_ing and n > 0 else null
			for y in empties:   # bottom-up
				if due != null and y == empties[n - 1]:
					var e: Dictionary = due
					e["done"] = true
					var ip := new_piece(0, "", 0, false, int(e["item"]))
					board.put(Vector2i(x, y), ip)
					spawned.append({"id": ip.id, "kind": 0, "cell": [x, y],
							"from": [x, y0 - (n - (y - y0))], "ingredient": ip.ing})
					continue
				var k := _draw_kind(x, y)
				var p := new_piece(k)
				board.put(Vector2i(x, y), p)
				spawned.append({"id": p.id, "kind": k, "cell": [x, y],
						"from": [x, y0 - (n - (y - y0))]})
	_refill_w.clear()
	if not spawned.is_empty():
		elog.emit(EventLog.TILES_SPAWNED, turn, {"step": step, "tiles": spawned})


## R-312..R-316: fills _refill_w with this refill's effective weights w', or leaves it empty (= the
## static weights). Biased kind = an incomplete collect_tile goal whose kind is in the pool with
## need = count − min(progress, count) >= spawn_bias.min_need. Never looks at the board. Same
## number of draws as without bias: only the weights change (R-313).
func _bias_snapshot() -> void:
	_refill_w.clear()
	if bias_extra <= 0:
		return
	_bias_idx.clear()
	for g in goals:
		if g["type"] != "collect_tile":
			continue
		var i := pool.find(int(g["kind"]))
		if i < 0:
			continue
		var cnt := int(g["count"])
		var need := cnt - mini(int(g["progress"]), cnt)
		if need >= rules.spawn_bias_min_need and not _bias_idx.has(i):
			_bias_idx.append(i)
	if _bias_idx.is_empty():
		return
	_bias_base.resize(pool.size())
	for i in pool.size():
		_bias_base[i] = 1 if weights.is_empty() else weights[i]
	if SpawnBias.weights(_bias_base, _bias_idx, bias_extra, rules, _refill_w) == 0:
		_refill_w.clear()


## Test hook (T-312/T-313): the weights the next refill would use; [] = the static weights.
func bias_snapshot() -> Array[int]:
	_bias_snapshot()
	var out := _refill_w.duplicate()
	_refill_w.clear()
	return out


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

## R-124: (1) all goals -> win; (2) no moves left -> lose; (2b) after a swap: the Grapevine
## step (R-232); (3) no valid move -> shuffle; (4) input_ready while playing.
func end_turn() -> void:
	_end_turn()


func _end_turn(swap_turn: bool = false) -> void:
	if Goals.all_done(goals):
		# R-072 / R-322: assist bonus moves never count towards the leftover bonus (no bought stars)
		var bonus := maxi(0, moves_left - assist_moves) * rules.score_leftover_move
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
	if swap_turn and vine_on:
		vine_step()
	if not has_valid_move():
		elog.emit(EventLog.NO_MOVES, turn, {"turn": turn})
		shuffle()
	elog.emit(EventLog.INPUT_READY, turn, {"moves_left": moves_left, "score": score})


# ------------------------------------------------------------- Grapevine

## R-234: a plain, unlocked, unvined tile (no special, not a crate or ingredient) with an
## orthogonal neighbour that carries a vine.
func spreadable(c: Vector2i) -> bool:
	var p: Piece = board.at_c(c) if board.is_playable(c.x, c.y) else null
	if p == null or p.kind == 0 or p.is_special() or p.locked or p.vine or p.is_crate() or p.ing > 0:
		return false
	for n: Vector2i in [Vector2i(c.x + 1, c.y), Vector2i(c.x - 1, c.y), Vector2i(c.x, c.y + 1),
			Vector2i(c.x, c.y - 1)]:
		if board.is_playable(n.x, n.y):
			var q := board.at_c(n)
			if q != null and q.vine:
				return true
	return false


## R-232..R-235 turn-end step: (a) resolve last turn's telegraph, (b) telegraph the next cell.
## The only random draw of the Grapevine is from `misc`.
func vine_step() -> void:
	var on := vine_count()
	if sprout != null:
		var c: Vector2i = sprout
		var ok := spreadable(c)
		if not (vine_cut_turn and ok):   # a cut this turn postpones the spread (sprout stays)
			sprout = null
			if ok and not vine_cut_turn and on < vine_cap:
				var p := board.at_c(c)
				p.vine = true
				vine_total += 1
				on += 1
				for g in goals:
					if g["type"] == "clear_blocker" and g["blocker"] == "vine" and g.get("all", false):
						g["count"] = vine_total
						g["done"] = false
				elog.emit(EventLog.VINE_SPREAD, turn, {"cell": EventLog.cell(c), "id": p.id, "vines": on})
				_vine_goals()
			else:
				elog.emit(EventLog.VINE_TELEGRAPH, turn, {"cell": null})   # the marked cell is void
	if sprout == null and on > 0 and on < vine_cap:
		var cands: Array[Vector2i] = []
		for c in board.cells:
			if spreadable(c):
				cands.append(c)
		if not cands.is_empty():
			var pick: Vector2i = cands[misc_rng.rand_int(cands.size())]
			sprout = pick
			elog.emit(EventLog.VINE_TELEGRAPH, turn, {"cell": EventLog.cell(pick)})


## Vine goals after a spread (step 0 = the turn-end phase; R-242, R-243).
func _vine_goals() -> void:
	for i in goals.size():
		var g := goals[i]
		if g["type"] == Goals.VINE_LIMIT:
			var cur := vine_count()
			if cur != int(g["progress"]):
				g["progress"] = cur
				g["done"] = cur <= int(g["max"])
				elog.emit(EventLog.GOAL_PROGRESS, turn, {"step": 0, "goal_index": i,
						"goal_type": g["type"], "current": cur, "target": int(g["max"]),
						"completed": g["done"]})
		elif g["type"] == "clear_blocker" and g["blocker"] == "vine" and g.get("all", false):
			elog.emit(EventLog.GOAL_PROGRESS, turn, {"step": 0, "goal_index": i,
					"goal_type": g["type"], "current": Goals.current(g), "target": Goals.target(g),
					"completed": g["done"]})


# ---------------------------------------------------------------- shuffle

## R-142 permute shuffle (misc stream), then the R-143 re-roll fallback. Result: no match
## and >= 1 valid move (R-144). Crates, locked tiles, ingredients and vined tiles never move.
## The `shuffled` payload describes the on-screen board before attempt 1 -> the final board
## (T-131, D-219), also after failed attempts and for the re-roll.
func shuffle() -> void:
	var orig: Dictionary = {}       # cell -> piece
	var orig_pos: Dictionary = {}   # id -> cell
	var orig_kind: Dictionary = {}  # cell -> kind
	for c in board.cells:
		var p := board.at_c(c)
		if p != null:
			orig[c] = p
			orig_pos[p.id] = c
			orig_kind[c] = p.kind
	for attempt in range(1, rules.shuffle_max_attempts + 1):
		var cells: Array[Vector2i] = []
		var ps: Array[Piece] = []
		for c in board.cells:
			var p := board.at_c(c)
			if p != null and not p.is_crate() and not p.locked and p.ing == 0 and not p.vine:
				cells.append(c)
				ps.append(p)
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
				var was: Vector2i = orig_pos[ps[i].id]
				if was != cells[i]:
					mv.append({"id": ps[i].id, "from": EventLog.cell(was), "to": EventLog.cell(cells[i])})
			elog.emit(EventLog.SHUFFLED, turn, {"mode": "permute", "attempt": attempt, "moves": mv})
			return
	# R-143 fallback: back to the on-screen arrangement, then re-roll the kinds of plain unlocked
	# tiles, row-major, from misc
	for c in board.cells:
		board.put(c, orig.get(c, null))
	for attempt in range(1, rules.initial_board_max_attempts + 1):
		var plain: Array[Vector2i] = []
		for c in board.cells:
			var p := board.at_c(c)
			if p != null and not p.is_crate() and not p.locked and not p.is_special() \
					and p.ing == 0 and not p.vine:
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
				if int(orig_kind[c]) != p.kind:
					changes.append({"id": p.id, "cell": EventLog.cell(c), "kind": p.kind})
			elog.emit(EventLog.SHUFFLED, turn, {"mode": "reroll", "attempt": attempt, "changes": changes})
			return
	push_error("shuffle failed (implementation error, R-143)")


# ============================================================ utilities

func clone() -> Match3Game:
	var g := Match3Game.new(rules, {"specials": specials, "boosters": boosters, "blockers": blockers})
	g.level = level
	g.level_id = level_id
	g.board = board.clone()
	g.pool = pool.duplicate()
	g.weights = weights.duplicate()
	g.seed = seed
	g.base_seed = base_seed
	g.assist = assist
	g.bias_extra = bias_extra
	g.assist_moves = assist_moves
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
	g.swaps = swaps
	g.has_ing = has_ing
	g.ing_schedule = []
	for e in ing_schedule:
		g.ing_schedule.append(e.duplicate())
	g.ing_max = ing_max
	g.vine_on = vine_on
	g.vine_cap = vine_cap
	g.vine_total = vine_total
	g.sprout = sprout
	g.vine_cut_turn = vine_cut_turn
	g.elog.record = false
	return g


func piece(c: Vector2i) -> Piece:
	return board.at_c(c)


func is_playing() -> bool:
	return status == STATUS_PLAYING


## Vined cells, row-major.
func vine_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in board.cells:
		var p := board.at_c(c)
		if p != null and p.vine:
			out.append(c)
	return out


func vine_count() -> int:
	var n := 0
	for c in board.cells:
		var p := board.at_c(c)
		if p != null and p.vine:
			n += 1
	return n


## Ingredient cells, row-major.
func ingredient_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in board.cells:
		var p := board.at_c(c)
		if p != null and p.ing > 0:
			out.append(c)
	return out
