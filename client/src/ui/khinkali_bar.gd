class_name KhinkaliBar
extends HFlowContainer
## Golden Khinkali bar (docs/ux/m3-screens.md §1): 3 glyphs, solid = have, dashed outline = missing,
## plus the `mm:ss` countdown. Display only. The numbers are always computed from the Meta
## timestamps once per tick (never a decremented counter), so they are right after backgrounding.
## Placeholder art: the glyphs are drawn shapes, named PLACEHOLDER_khinkali_* until the painter delivers.

## The count went up while the bar was visible (the countdown reached 0): show a toast.
signal gained
## Tappable variant only (level list): the bar was tapped.
signal tapped

var meta: Meta
var compact: bool = false
var show_countdown: bool = true
## Count currently drawn (-1 = not drawn yet).
var display_lives: int = -1
var tappable: bool = false

var _glyphs: Array[Glyph] = []
var _label: Label
var _timer: Timer


## `p_countdown` false = glyphs only (the caller shows the countdown itself).
func setup(p_meta: Meta, p_compact: bool = false, p_countdown: bool = true) -> KhinkaliBar:
	meta = p_meta
	compact = p_compact
	show_countdown = p_countdown and not p_compact
	name = "KhinkaliBar"
	var gap := UiTokens.i("khinkaliGapCompact" if compact else "khinkaliGap")
	add_theme_constant_override("h_separation", gap * 2)
	add_theme_constant_override("v_separation", 0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", gap)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	var s := UiTokens.num("khinkaliGlyphCompact" if compact else "khinkaliGlyph")
	for i in meta.lives.max_lives:
		var g := Glyph.new()
		g.name = "PLACEHOLDER_khinkali_%d" % i
		g.custom_minimum_size = Vector2(s, s)
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(g)
		_glyphs.append(g)
	_label = UiTheme.label("", "fontLabel", false, "colorTextPrimary")
	_label.name = "Countdown"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Wraps below the glyphs when the line is wider than the free width (UX m3-screens 1): the
	# label's minimum width is fitted in `_fit_label`, so the bar never forces its parent wider.
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.visible = show_countdown
	add_child(_label)
	if not compact:
		custom_minimum_size.y = UiTokens.num("khinkaliMinHeight")
	_timer = Timer.new()
	_timer.wait_time = UiTokens.num("khinkaliTickMs") / 1000.0
	_timer.one_shot = false
	_timer.autostart = true
	_timer.timeout.connect(tick)
	add_child(_timer)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_fit_label)
	refresh(false)
	return self


## Label minimum width: the full text width when it fits beside the glyphs, else the free width
## (so the flow container puts it on its own line and the text wraps). Never wider than the bar.
func _fit_label() -> void:
	if _label == null or not show_countdown or _glyphs.is_empty():
		return
	var font := _label.get_theme_font("font")
	var fs := _label.get_theme_font_size("font_size")
	var text_w := ceilf(font.get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) + 1.0
	var avail := maxf(0.0, size.x)
	var row_w: float = (_glyphs[0].get_parent() as Control).get_combined_minimum_size().x
	var gap := float(get_theme_constant("h_separation"))
	var want := text_w if row_w + gap + text_w <= avail else minf(text_w, avail)
	if absf(_label.custom_minimum_size.x - want) > 0.5:
		_label.custom_minimum_size.x = want


func make_tappable() -> void:
	tappable = true
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if tappable and event is InputEventMouseButton and not event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		tapped.emit()


## One display step: re-reads Meta (timestamps) and redraws. Public for tests and screenshots.
func tick() -> void:
	var before := display_lives
	refresh(true)
	if before >= 0 and display_lives > before:
		gained.emit()


## Redraws from `Meta`. `animate` lets a regained glyph scale in (never with reduce motion).
func refresh(animate: bool = false) -> void:
	_apply(meta.lives_now(), animate)


## Draws `n` solid glyphs and the countdown for the current time.
func _apply(n: int, animate: bool) -> void:
	var max_n := _glyphs.size()
	n = clampi(n, 0, max_n)
	for i in max_n:
		_glyphs[i].set_full(i < n, animate and display_lives >= 0)
	display_lives = n
	_update_label(n)
	var lbl := I18n.t("ui.khinkali.count_label", {"n": n, "max": max_n})
	tooltip_text = lbl
	set("accessibility_name", lbl)


func _update_label(n: int) -> void:
	if not show_countdown:
		return
	if n >= _glyphs.size():
		_label.text = I18n.t("ui.khinkali.full")
	else:
		_label.text = I18n.t("ui.khinkali.next_in", {"time": format_mmss(meta.seconds_to_next_life())})
	_fit_label()


## The countdown text for a number of seconds, `mm:ss`.
static func format_mmss(seconds: int) -> String:
	var s := maxi(0, seconds)
	return "%02d:%02d" % [s / 60, s % 60]


## The countdown only (`mm:ss`) for popups that lay it out themselves.
func countdown_text() -> String:
	return format_mmss(meta.seconds_to_next_life())


## Fail popup state B: draws `from_lives` solid, then turns the lost glyph dashed (400 ms,
## instant with reduce motion).
func show_lost(from_lives: int) -> void:
	_apply(from_lives, false)
	var now_n := meta.lives_now()
	for i in _glyphs.size():
		_glyphs[i].set_full(i < now_n, true)
	display_lives = now_n
	_update_label(now_n)


func glyph_states() -> Array[bool]:
	var out: Array[bool] = []
	for g in _glyphs:
		out.append(g.full)
	return out


## One placeholder glyph. `fill` 1 = solid pleated dumpling, 0 = dashed outline; in between it
## cross-fades (the 320 ms gain / 400 ms loss animation).
class Glyph extends Control:
	var full: bool = false
	var fill: float = 0.0:
		set(v):
			fill = v
			queue_redraw()
	var _tween: Tween = null

	func set_full(v: bool, animate: bool) -> void:
		if v == full:
			return
		full = v
		var target := 1.0 if v else 0.0
		if _tween != null:
			_tween.kill()
		if not animate or GameData.motion.reduce_motion or not is_inside_tree():
			fill = target
			scale = Vector2.ONE
			return
		pivot_offset = size * 0.5
		_tween = create_tween().set_parallel(true)
		var ms := UiTokens.num("khinkaliFillMs" if v else "khinkaliLostMs") / 1000.0
		_tween.tween_property(self, "fill", target, ms)
		if v:
			scale = Vector2(0.9, 0.9)
			_tween.tween_property(self, "scale", Vector2.ONE, ms)

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 2.0
		var ink := UiTokens.color("colorTextPrimary")
		var dash := UiTokens.color("colorTextSecondary")
		if fill > 0.0:
			var body := Color(ink, fill)
			draw_circle(c, r, body)
			# pleats: short strokes from the top knot, a cue besides the fill
			var knot := c + Vector2(0.0, -r * 0.55)
			var pale := Color(UiTokens.color("colorSurface"), fill)
			for k in 5:
				var a := deg_to_rad(-60.0 + 30.0 * k) + PI * 0.5
				draw_line(knot, knot + Vector2(cos(a), sin(a)) * r * 0.9, pale, 1.5)
			draw_circle(knot, r * 0.14, pale)
		if fill < 1.0:
			var seg := 10
			for k in seg:
				var a0 := TAU * k / seg
				draw_arc(c, r, a0, a0 + TAU / seg * 0.55, 6, Color(dash, 1.0 - fill), 2.0)
