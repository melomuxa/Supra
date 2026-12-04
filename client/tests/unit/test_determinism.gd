extends GutTest
## Seeded replay: same level + seed + commands => identical event list (TECHNICAL_PLAN §2a).
## covers: R-013

const H := preload("res://tests/unit/m3_helper.gd")


## Plays `n` moves with a fixed choice rule; returns the md5 of the whole event list.
func _play(path: String, seed_override: int, n: int) -> String:
	var lv := DataLoader.load_level(path, H.rules())
	var g := Match3Game.new(H.rules())
	var all: Array = g.start(lv, seed_override)
	for i in n:
		if g.status == "lost" and not g.extra_moves_used:
			all.append_array(g.continue_level())
			continue
		if g.status != "playing":
			break
		var mv := g.legal_swaps()
		var pick: Array = mv[(i * 11 + 5) % mv.size()]
		all.append_array(g.swap(pick[0], pick[1]))
	return JSON.stringify(all, "", true).md5_text()


func test_seeded_replay_is_reproducible() -> void:
	for entry in DataLoader.list_levels():
		var a := _play(entry["path"], -1, 40)
		var b := _play(entry["path"], -1, 40)
		assert_eq(a, b, "replay hash of %s" % entry["path"])


func test_different_seed_gives_different_game() -> void:
	var path: String = DataLoader.list_levels()[0]["path"]
	assert_ne(_play(path, 101, 10), _play(path, 102, 10))


func test_hint_does_not_change_the_replay() -> void:
	var path: String = DataLoader.list_levels()[0]["path"]
	var lv := DataLoader.load_level(path, H.rules())
	var a := Match3Game.new(H.rules())
	var b := Match3Game.new(H.rules())
	a.start(lv)
	b.start(lv)
	for i in 10:
		a.hint()
		var mv := a.legal_swaps()
		var pick: Array = mv[i % mv.size()]
		var ea := a.swap(pick[0], pick[1])
		var eb := b.swap(pick[0], pick[1])
		assert_eq(JSON.stringify(ea, "", true), JSON.stringify(eb, "", true))
