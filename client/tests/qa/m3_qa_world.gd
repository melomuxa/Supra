extends RefCounted
## Shared QA helper for the M3 meta-layer tests (not a test itself: no `test_` prefix).
## A "world" = a Meta on a throw-away save path + a FakeClock + a StubAdsService + real levels
## from client/data/levels relabelled onto a small synthetic journey (so every level is reachable).

const H := preload("res://tests/unit/m3_helper.gd")

const T0 := 1800000000
const DAY := 86400

## Real level files (any seven or eight with different goal types), relabelled a.x.01.. / a.y.01..
const LEVEL_PATHS: Array[String] = [
	"res://data/levels/kakheti/gurjaani/round_01.json",
	"res://data/levels/kakheti/gurjaani/round_02.json",
	"res://data/levels/kakheti/sagarejo/round_02.json",
	"res://data/levels/kakheti/sagarejo/round_03.json",
	"res://data/levels/kakheti/sighnaghi/round_01.json",
	"res://data/levels/kartli/kaspi/round_07.json",
	"res://data/levels/mtskheta_mtianeti/dusheti/round_04.json",
	"res://data/levels/kakheti/sagarejo/round_07.json",
]


static func journey() -> Array[Dictionary]:
	return [{"region": "a", "city": "x", "rounds": 4}, {"region": "a", "city": "y", "rounds": 4}]


static func rules() -> RulesConfig:
	return H.rules_m2()


static func levels() -> Array[LevelData]:
	var out: Array[LevelData] = []
	for i in LEVEL_PATHS.size():
		var lv := DataLoader.load_level(LEVEL_PATHS[i], rules())
		lv.id = "a.x.%02d" % (i + 1) if i < 4 else "a.y.%02d" % (i - 3)
		out.append(lv)
	return out


## Gives a level an R-325 assist pool (rates: friendly seeds above the median) and turns assist on.
static func with_pool(lv: LevelData, seeds_base: int = 9000) -> LevelData:
	lv.assist_enabled = true
	lv.has_assist_block = true
	lv.assist_seeds = []
	var rates := [0.40, 0.42, 0.44, 0.60, 0.62, 0.64]
	for i in rates.size():
		lv.assist_seeds.append({"seed": seeds_base + i, "rate": rates[i]})
	return lv


static func make_meta(path: String, clock: Clock, ads: AdsService = null) -> Meta:
	return Meta.create(path, clock, EconomyConfig.load_default(), rules(), journey(), ads)


static func wipe(path: String) -> void:
	SaveService.new(path).delete_all()


static func abs_path(p: String) -> String:
	return ProjectSettings.globalize_path(p)


static func read_bytes(p: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(p)


static func write_bytes(p: String, b: PackedByteArray) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_buffer(b)
	f.close()


static func write_text(p: String, s: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(s)
	f.close()


# --------------------------------------------------------------- core replay

## Board + counters of a core game, as one comparable string.
static func sig(g: Match3Game) -> String:
	return "%s|score=%d|moves=%d|turn=%d|status=%s|stars=%d|swaps=%d|ids=%d" % [
			"/".join(g.board.ascii()), g.score, g.moves_left, g.turn, g.status, g.stars, g.swaps, g.next_id]


## A fresh core game for an attempt plan (Meta.start_attempt / plan_attempt) or a stored attempt
## (resume_attempt): the real plan API, Match3Game.start(lv, -1, plan) — run seed, assist level,
## spawn-bias extra and assist moves are applied by the core, identically on start and on replay.
static func new_game(lv: LevelData, plan: Dictionary) -> Match3Game:
	var g := Match3Game.new(rules())
	g.start(lv, -1, plan)
	return g


## A copy of a real level with fewer moves (tests that need to lose quickly). The plan computed
## from it carries the short move count, so the live game and the replay agree.
static func short_level(path_index: int, moves: int, id: String) -> LevelData:
	var lv := DataLoader.load_level(LEVEL_PATHS[path_index], rules())
	lv.id = id
	lv.moves = moves
	return lv


static func apply(g: Match3Game, cmd: Dictionary) -> Array[Dictionary]:
	match str(cmd["cmd"]):
		"swap":
			return g.swap(Vector2i(int(cmd["from"][0]), int(cmd["from"][1])),
					Vector2i(int(cmd["to"][0]), int(cmd["to"][1])))
		"whip":
			return g.whip(Vector2i(int(cmd["cell"][0]), int(cmd["cell"][1])))
		"wind":
			return g.wind()
		"continue":
			return g.continue_level()
	return []


static func rejected(events: Array[Dictionary]) -> bool:
	for e in events:
		if e["type"] == "swap_rejected" or e["type"] == "booster_rejected":
			return true
	return false


## The stored attempt dictionary replayed through the deterministic core (what wave B does).
static func replay(lv: LevelData, att: Dictionary) -> Match3Game:
	var g := new_game(lv, att)
	for c in att["commands"]:
		apply(g, c)
	return g


## A deterministic policy that depends only on (game state, salt): mostly the best hint, some
## random legal swaps, boosters only while the inventory has one. Returns {} when nothing to do.
static func pick(g: Match3Game, salt: int, whip_left: int, wind_left: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = salt * 7919 + g.turn * 104729 + g.moves_left
	var r := rng.randi_range(0, 99)
	if r < 5 and wind_left > 0:
		return {"cmd": "wind"}
	if r < 12 and whip_left > 0 and not g.board.cells.is_empty():
		var c: Vector2i = g.board.cells[rng.randi_range(0, g.board.cells.size() - 1)]
		return {"cmd": "whip", "cell": [c.x, c.y]}
	var mv: Array = []
	if r < 80:
		mv = g.hint()
	if mv.is_empty():
		var legal := g.legal_swaps()
		if legal.is_empty():
			return {}
		mv = legal[rng.randi_range(0, legal.size() - 1)]
	return {"cmd": "swap", "from": [mv[0].x, mv[0].y], "to": [mv[1].x, mv[1].y]}


## A swap that is legal on the current board (first one), for scripted tests.
static func first_swap(g: Match3Game) -> Dictionary:
	var legal := g.legal_swaps()
	if legal.is_empty():
		return {}
	return {"cmd": "swap", "from": [legal[0][0].x, legal[0][0].y], "to": [legal[0][1].x, legal[0][1].y]}


## Canonical comparable form of everything persisted + the computed lives. Used for "a reload
## gives exactly the state before the kill". An open attempt without a command is not persisted
## (a free quit by design): it and its attempt counter bump are removed from the picture.
static func norm(m: Meta, with_lives: bool = true) -> String:
	var d := m.to_doc()
	d.erase("saved_at")
	d.erase("save_version")
	d.erase("lives")
	# `attempts` counts starts, and a start that was never persisted (free quit / kill before the
	# first command) may or may not have been written by a later save: not compared.
	for id in d["progress"]["levels"].keys():
		var rec: Dictionary = d["progress"]["levels"][id]
		rec.erase("attempts")
		if int(rec["stars"]) == 0 and int(rec["best_score"]) == 0 and int(rec["wins"]) == 0 \
				and int(rec["fail_streak"]) == 0:
			d["progress"]["levels"].erase(id)   # a bare record from an unpersisted start
	if with_lives:
		d["lives_now"] = m.lives_now()
		d["wait"] = m.seconds_to_next_life()
	m.lives.utc_offset_s = m.clock.utc_offset_s()   # Meta sets it only on ad calls (see report, risk R-offset)
	d["ads_today"] = m.lives.ads_used_today(m.now())
	d["ad_day"] = m.lives.ad_day
	d["ad_count"] = m.lives.ad_count
	# round-trip through JSON so ints loaded from a file (floats) and in-memory ints compare equal
	return JSON.stringify(JSON.parse_string(JSON.stringify(d)), "", true)


## Fail the current open attempt through the fail screen (one swap, level_lost, leave).
static func fail_round(m: Meta, lv: LevelData) -> Dictionary:
	if m.start_attempt(lv).is_empty():
		return {}
	m.record_command({"cmd": "swap", "from": [0, 0], "to": [1, 0]})
	m.level_lost()
	return m.leave_fail_screen()


## A stub ad network that keeps the callback until the test fires it (async ads).
class DeferredAds extends AdsService:
	var pending: Array[Dictionary] = []

	func is_available(_kind: String) -> bool:
		return true

	func request_rewarded(kind: String, on_done: Callable) -> void:
		pending.append({"kind": kind, "cb": on_done})

	func fire(outcome: String, idx: int = 0) -> void:
		var p: Dictionary = pending[idx]
		_finish(p["kind"], outcome, p["cb"])
		pending.remove_at(idx)


## A short window around the first difference of two strings (for failure messages).
static func diff(a: String, b: String) -> String:
	var n := mini(a.length(), b.length())
	for i in n:
		if a[i] != b[i]:
			return "@%d  a: ...%s  b: ...%s" % [i, a.substr(maxi(0, i - 60), 140), b.substr(maxi(0, i - 60), 140)]
	return "length %d vs %d" % [a.length(), b.length()]
