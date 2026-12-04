extends GutTest
## Data contracts: rules.json, level files, string table (ka only), motion.json.

const H := preload("res://tests/unit/m3_helper.gd")
## Every key the M1 UI asks for (keep in sync with src/ui).
const UI_KEYS: Array[String] = ["title", "ui.hud.score", "ui.hud.moves", "ui.hud.target",
	"ui.level", "ui.paused", "ui.resume", "ui.quit_level", "ui.retry", "ui.back",
	"ui.win.title", "ui.win.praise", "ui.win.score", "ui.next_level", "ui.fail.title",
	"ui.fail.encourage", "ui.fail.points_short", "ui.board.shuffling", "ui.hint.idle",
	"ui.combo.1", "ui.combo.2", "ui.combo.3", "ui.play"]


func test_rules_load_without_errors() -> void:
	var r := DataLoader.load_rules()
	assert_true(r.is_valid(), str(r.errors))
	assert_false(r.feature_specials, "M1 ships with specials off")
	assert_eq(r.rules_version, "0.2")


func test_rules_missing_key_is_reported() -> void:
	var r := RulesConfig.from_dict({"rules_version": "x"})
	assert_false(r.is_valid())


func test_all_level_files_valid() -> void:
	var levels := DataLoader.list_levels()
	assert_eq(levels.size(), 10)
	for entry in levels:
		var lv := DataLoader.load_level(entry["path"], H.rules())
		assert_true(lv.is_valid(), "%s: %s" % [entry["path"], str(lv.errors)])
		assert_eq(lv.id, "%s.%s.%02d" % [entry["region"], entry["city"], entry["round"]])


func test_level_rejects_m2_content_while_features_off() -> void:
	var d := H.level_dict(5, 5, [1, 2, 3], 1)
	d["board"]["grid"] = ["??a??", "?????", "?????", "?????", "?????"]
	assert_false(LevelData.from_dict(d, H.rules()).is_valid())
	d = H.level_dict(5, 5, [1, 2, 3], 1, {"format_version": 1})
	assert_false(LevelData.from_dict(d, H.rules()).is_valid())


func test_tutorial_hint_is_a_valid_move() -> void:
	for entry in DataLoader.list_levels():
		var lv := DataLoader.load_level(entry["path"], H.rules())
		if lv.has_tutorial_hint:
			var g := Match3Game.new(H.rules())
			g.start(lv)
			assert_eq(g.swap_reason(lv.tutorial_hint_from, lv.tutorial_hint_to), "", lv.id)


func test_csv_parser_quotes_and_commas() -> void:
	var rows := DataLoader.parse_csv("key,ka,en,notes\na,\"x, y\",b,\"say \"\"hi\"\"\"\r\nc,d,e,f\n")
	assert_eq(rows.size(), 3)
	assert_eq(rows[1][1], "x, y")
	assert_eq(rows[1][3], "say \"hi\"")
	assert_eq(rows[2][0], "c")


func test_string_table_reads_only_ka() -> void:
	var t := StringTable.from_csv_text("key,ka,en,notes\nui.x,ქულა,Score,note\n")
	assert_eq(t.text("ui.x"), "ქულა")
	t = StringTable.from_csv_text("key,ka,en,notes\nui.n,დონე {n},Level {n},\n")
	assert_eq(t.text("ui.n", {"n": 3}), "დონე 3")


func test_every_ui_key_exists_in_georgian() -> void:
	var t := StringTable.load_default()
	assert_true(t.size() > 50)
	for k in UI_KEYS:
		assert_true(t.has(k), "missing string key %s" % k)
		var s := t.text(k)
		assert_ne(s, "", k)
		assert_true(_has_georgian(s), "%s should be Georgian: %s" % [k, s])
	for entry in DataLoader.list_levels():
		assert_true(t.has("city.%s" % entry["city"]))


func _has_georgian(s: String) -> bool:
	for i in s.length():
		var c := s.unicode_at(i)
		if c >= 0x10A0 and c <= 0x10FF:
			return true
	return false


func test_fonts_cover_all_georgian_ui_text() -> void:
	var ka: FontFile = load("res://assets/fonts/NotoSansGeorgian-Regular.ttf")
	var latin: FontFile = load("res://assets/fonts/NotoSans-Regular.ttf")
	var t := StringTable.load_default()
	var missing := PackedStringArray()
	for k in UI_KEYS:
		var s := t.text(k)
		for i in s.length():
			var c := s.unicode_at(i)
			if c == 0x7B or c == 0x7D:
				continue
			if not ka.has_char(c) and not latin.has_char(c):
				missing.append("%s U+%04X" % [k, c])
	assert_eq(missing.size(), 0, str(missing))


func test_motion_json_has_every_contract_key() -> void:
	var m := MotionConfig.load_default()
	for path in ["swap.ms", "swap_reject.ms", "clear.ms", "clear.stagger_ms", "fall.ms_per_cell",
			"fall.min_ms", "fall.bounce_px", "fall.bounce_ms", "cascade_step_pause_ms", "shuffle.ms",
			"hint.pulse_ms", "hint.scale", "score_popup.ms", "score_popup.rise_px",
			"result_popup_delay_ms", "reduce_motion.time_scale"]:
		m.num(path)
	for path in ["swap.ease", "swap_reject.ease", "clear.ease", "fall.ease", "spawn.ease", "shuffle.ease"]:
		m.trans_type(path)
	assert_eq(m.warnings.size(), 0, str(m.warnings))


func test_motion_missing_keys_fall_back_with_warning() -> void:
	var m := MotionConfig.from_dict({"swap": {"ms": 200}})
	assert_almost_eq(m.sec("swap.ms"), 0.2, 0.0001)
	assert_almost_eq(m.sec("clear.ms"), float(ViewDefaults.MOTION["clear"]["ms"]) / 1000.0, 0.0001)
	assert_eq(m.warnings.size(), 1)


func test_motion_reduce_motion_scales_and_skips_bounce() -> void:
	var m := MotionConfig.from_dict({"swap": {"ms": 200},
			"reduce_motion": {"time_scale": 0.5, "bounce": false, "shake": false}})
	assert_true(m.bounce_enabled())
	m.reduce_motion = true
	assert_almost_eq(m.sec("swap.ms"), 0.1, 0.0001, "time_scale multiplies durations")
	assert_false(m.bounce_enabled())
	assert_false(m.shake_enabled())


func test_ease_mapping() -> void:
	assert_eq(MotionConfig.parse_ease("quad_out"), [Tween.TRANS_QUAD, Tween.EASE_OUT])
	assert_eq(MotionConfig.parse_ease("cubic_in_out"), [Tween.TRANS_CUBIC, Tween.EASE_IN_OUT])
	assert_eq(MotionConfig.parse_ease("back_in"), [Tween.TRANS_BACK, Tween.EASE_IN])
	assert_eq(MotionConfig.parse_ease("elastic_out"), [Tween.TRANS_ELASTIC, Tween.EASE_OUT])
	assert_eq(MotionConfig.parse_ease("linear_in"), [Tween.TRANS_LINEAR, Tween.EASE_IN])
