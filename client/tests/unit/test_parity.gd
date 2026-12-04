extends GutTest
## Cross-language parity with the Python reference (docs/design/tools/sim.py).
## covers: R-013, R-020..R-023, R-021b and every M1 event of §14 (golden replays).

const H := preload("res://tests/unit/m3_helper.gd")
## The reference boards live in the designer's doc, read in place (repo checkout).
const LEVEL_FORMAT_DOC := "res://../docs/design/level-format.md"
const GOLDEN := "res://tests/fixtures/golden_replays.json"


## {level_id: {"seed": int, "rows": Array[String]}} parsed from "Reference initial boards".
func _reference_boards() -> Dictionary:
	var path := ProjectSettings.globalize_path(LEVEL_FORMAT_DOC).simplify_path()
	var text := FileAccess.get_file_as_string(path)
	var out: Dictionary = {}
	var start := text.find("## Reference initial boards")
	if start < 0:
		return out
	var lines := text.substr(start).split("\n")
	var cur := ""
	var in_block := false
	var re := RegEx.create_from_string("^`([a-z_]+\\.[a-z_]+\\.\\d\\d)` \\(seed (\\d+)\\)")
	for line in lines:
		if line.begins_with("## Versioning"):
			break
		var m := re.search(line)
		if m != null:
			cur = m.get_string(1)
			out[cur] = {"seed": int(m.get_string(2)), "rows": []}
		elif line.begins_with("```"):
			in_block = not in_block
		elif in_block and cur != "":
			(out[cur]["rows"] as Array).append(line.strip_edges())
	return out


func test_reference_initial_boards_of_all_levels() -> void:
	var refs := _reference_boards()
	var levels := DataLoader.list_levels()
	assert_eq(levels.size(), 10, "the 10 M1 levels")
	assert_eq(refs.size(), 10, "10 reference boards in level-format.md")
	for entry in levels:
		var lv := DataLoader.load_level(entry["path"], H.rules())
		assert_true(lv.is_valid(), "%s valid" % lv.id)
		assert_true(refs.has(lv.id), "reference board for %s" % lv.id)
		if not refs.has(lv.id):
			continue
		assert_eq(lv.seed, refs[lv.id]["seed"], "%s seed" % lv.id)
		var g := Match3Game.new(H.rules())
		g.start(lv)
		var got: Array = []
		for row in g.board.ascii():
			got.append(row)
		assert_eq(got, refs[lv.id]["rows"], "initial board of %s" % lv.id)


func test_golden_replays_match_python_reference() -> void:
	var golden: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN))
	assert_eq(golden.get("rules_version"), H.rules().rules_version, "regenerate fixtures after a rules change")
	var replays: Array = golden["replays"]
	assert_eq(replays.size(), 10)
	var n_events := 0
	for rp in replays:
		var lv := DataLoader.load_level("res://" + str(rp["level"]), H.rules())
		var g := Match3Game.new(H.rules())
		var start: Variant = H.normalise(g.start(lv))
		var diff: String = H.subset_diff(rp["level_started"], start)
		assert_eq(diff, "", "%s level_started" % lv.id)
		var t := 0
		for turn in rp["turns"]:
			var ev: Array[Dictionary]
			if turn["cmd"] == "continue":
				ev = g.continue_level()
			else:
				ev = g.swap(Vector2i(turn["from"][0], turn["from"][1]), Vector2i(turn["to"][0], turn["to"][1]))
			n_events += ev.size()
			diff = H.subset_diff(turn["events"], H.normalise(ev))
			assert_eq(diff, "", "%s command %d" % [lv.id, t])
			if diff != "":
				break
			t += 1
		var board: Array = []
		for row in g.board.ascii():
			board.append(row)
		assert_eq(board, rp["final_board"], "%s final board" % lv.id)
		assert_eq(g.score, int(rp["final_score"]), "%s final score" % lv.id)
		assert_eq(g.status, rp["final_status"], "%s final status" % lv.id)
		assert_eq(g.fill_rng.state, int(rp["fill_state"]), "%s fill stream" % lv.id)
		assert_eq(g.misc_rng.state, int(rp["misc_state"]), "%s misc stream" % lv.id)
	gut.p("golden replays: %d events compared" % n_events)


func test_comparator_detects_differences() -> void:
	assert_eq(H.subset_diff({"a": [1, 2]}, {"a": [1.0, 2.0], "extra": 1}), "")
	assert_ne(H.subset_diff({"a": [1, 2]}, {"a": [1, 3]}), "")
	assert_ne(H.subset_diff({"a": null}, {"a": 0}), "")
	assert_ne(H.subset_diff({"a": 1}, {}), "")
	assert_ne(H.subset_diff([{"t": "x"}], [{"t": "x"}, {"t": "y"}]), "")
