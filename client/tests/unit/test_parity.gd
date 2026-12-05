extends GutTest
## Cross-language parity with the Python reference (docs/design/tools/sim.py).
## covers: R-013, R-020..R-023, R-021b and every M1 event of §14 (golden replays);
## M2: specials, combos, Falcon targeting, boosters, blocker primitives and obstacles.md
## (Qvevri, ingredients, Grapevine) in golden_replays_m2.
## M3: spawn bias + the assist plan (m2-specs §2/§3) in golden_replays_m3: real levels at a fail
## streak started with AssistPolicy.plan (checked against the reference's plan), crafted bias boards.

const H := preload("res://tests/unit/m3_helper.gd")
## The reference boards live in the designer's doc, read in place (repo checkout).
const LEVEL_FORMAT_DOC := "res://../docs/design/level-format.md"
const GOLDEN := "res://tests/fixtures/golden_replays.json"
const GOLDEN_M2 := "res://tests/fixtures/golden_replays_m2.json"
const GOLDEN_M3 := "res://tests/fixtures/golden_replays_m3.json"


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


## Every reference board of level-format.md (the M1 levels) is a level file whose initial board
## the client generates identically (M1 rules; the initial fill ignores the gates anyway).
func test_reference_initial_boards_of_all_levels() -> void:
	var refs := _reference_boards()
	var by_id: Dictionary = {}
	for entry in DataLoader.list_levels():
		by_id["%s.%s.%02d" % [entry["region"], entry["city"], entry["round"]]] = entry["path"]
	assert_true(refs.size() >= 10, "the M1 reference boards in level-format.md")
	assert_true(by_id.size() >= refs.size())
	var r1 := H.rules().with_features(false, false, false)
	for id: String in refs:
		assert_true(by_id.has(id), "level file for reference board %s" % id)
		if not by_id.has(id):
			continue
		var lv := DataLoader.load_level(by_id[id], r1)
		assert_true(lv.is_valid(), "%s valid under M1 rules" % lv.id)
		assert_eq(lv.seed, refs[lv.id]["seed"], "%s seed" % lv.id)
		var g := Match3Game.new(r1)
		g.start(lv)
		var got: Array = []
		for row in g.board.ascii():
			got.append(row)
		assert_eq(got, refs[lv.id]["rows"], "initial board of %s" % lv.id)


func test_golden_replays_match_python_reference() -> void:
	var golden: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN))
	assert_eq(golden.get("rules_version"), H.rules().rules_version, "regenerate fixtures after a rules change")
	var replays: Array = golden["replays"]
	assert_true(replays.size() >= 10, "every M1 level")
	# the fixture is generated with M1 rules: explicit gates, whatever rules.json ships with
	var r1 := H.rules().with_features(false, false, false)
	var n_events := 0
	for rp in replays:
		var lv := DataLoader.load_level("res://" + str(rp["level"]), r1)
		var g := Match3Game.new(r1)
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


## Replays one fixture entry; returns the number of events compared. `plan` = the M3 attempt plan
## (golden m3); null = the fixture's level_dict / level file decides (m2: no plan).
func _replay(rp: Dictionary, r: RulesConfig, plan: Variant = null) -> int:
	var lv: LevelData
	if rp.has("level_dict"):
		lv = LevelData.from_dict(rp["level_dict"], r)
	else:
		lv = DataLoader.load_level("res://" + str(rp["level"]), r)
	assert_true(lv.is_valid(), "%s: %s" % [lv.id, str(lv.errors)])
	if rp.has("streak"):
		# the meta layer's plan for this fail streak must be the reference's plan
		var p := AssistPolicy.plan(lv, int(rp["streak"]), true, r)
		var want: Dictionary = rp["plan"]
		for key in ["assist", "run_seed", "bias_extra", "assist_moves", "moves"]:
			assert_eq(p[key], int(want[key]), "%s streak %d: plan.%s" % [lv.id, int(rp["streak"]), key])
		plan = p
	elif plan == null and rp.has("plan"):
		plan = rp["plan"]
	var g := Match3Game.new(r)
	var started: Array[Dictionary] = g.start(lv, -1, plan if plan != null else {})
	var diff: String = H.subset_diff(rp["level_started"], H.normalise(started))
	assert_eq(diff, "", "%s level_started" % lv.id)
	var n := 0
	var t := 0
	for turn in rp["turns"]:
		var ev: Array[Dictionary]
		match str(turn["cmd"]):
			"continue":
				ev = g.continue_level()
			"whip":
				ev = g.whip(Vector2i(turn["cell"][0], turn["cell"][1]))
			"wind":
				ev = g.wind()
			_:
				ev = g.swap(Vector2i(turn["from"][0], turn["from"][1]), Vector2i(turn["to"][0], turn["to"][1]))
		n += ev.size()
		diff = H.subset_diff(turn["events"], H.normalise(ev))
		assert_eq(diff, "", "%s command %d (%s)" % [lv.id, t, turn["cmd"]])
		if diff != "":
			return n
		t += 1
	var board: Array = []
	for row in g.board.ascii():
		board.append(row)
	assert_eq(board, rp["final_board"], "%s final board" % lv.id)
	assert_eq(g.score, int(rp["final_score"]), "%s final score" % lv.id)
	assert_eq(g.status, rp["final_status"], "%s final status" % lv.id)
	assert_eq(g.fill_rng.state, int(rp["fill_state"]), "%s fill stream" % lv.id)
	assert_eq(g.misc_rng.state, int(rp["misc_state"]), "%s misc stream" % lv.id)
	return n


func test_golden_replays_m2_specials_boosters_blockers() -> void:
	var golden: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN_M2))
	assert_eq(golden.get("rules_version"), H.rules().rules_version, "regenerate fixtures after a rules change")
	var f: Dictionary = golden["features"]
	var r := H.rules().with_features(f["specials"], f["boosters"], f["blockers"])
	var replays: Array = golden["replays"]
	assert_true(replays.size() >= 14, "every level file + demo boards")
	var ids: Dictionary = {}
	for rp in replays:
		ids[str(rp.get("level", ""))] = true
	for entry in DataLoader.list_levels():
		assert_true(ids.has(str(entry["path"]).trim_prefix("res://")), "golden M2 replay for %s" % entry["path"])
	var n_events := 0
	for rp in replays:
		n_events += _replay(rp, r)
	gut.p("golden M2 replays: %d events compared" % n_events)


func test_golden_replays_m3_spawn_bias_and_assist() -> void:
	var golden: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN_M3))
	assert_eq(golden.get("rules_version"), H.rules().rules_version, "regenerate fixtures after a rules change")
	var f: Dictionary = golden["features"]
	var r := H.rules().with_features(f["specials"], f["boosters"], f["blockers"])
	var replays: Array = golden["replays"]
	assert_true(replays.size() >= 12, "real levels at fail streaks + crafted bias boards")
	var n_events := 0
	var assisted := 0
	for rp in replays:
		var ls: Dictionary = rp["level_started"][0]
		if int(ls["bias_extra"]) > 0 or int(ls["assist"]) > 0:
			assisted += 1
		n_events += _replay(rp, r)
	assert_true(assisted >= 10, "the fixture exercises bias and assist")
	gut.p("golden M3 replays: %d events compared" % n_events)


func test_comparator_detects_differences() -> void:
	assert_eq(H.subset_diff({"a": [1, 2]}, {"a": [1.0, 2.0], "extra": 1}), "")
	assert_ne(H.subset_diff({"a": [1, 2]}, {"a": [1, 3]}), "")
	assert_ne(H.subset_diff({"a": null}, {"a": 0}), "")
	assert_ne(H.subset_diff({"a": 1}, {}), "")
	assert_ne(H.subset_diff([{"t": "x"}], [{"t": "x"}, {"t": "y"}]), "")
