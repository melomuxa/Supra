class_name UiTheme
extends RefCounted
## Builds the app Theme from UX tokens: Noto Sans Georgian (primary) + Noto Sans fallback (OFL).
## No uppercase anywhere: Georgian must never be auto-uppercased.

const FONT_KA := "res://assets/fonts/NotoSansGeorgian-Regular.ttf"
const FONT_KA_BOLD := "res://assets/fonts/NotoSansGeorgian-Bold.ttf"
const FONT_LATIN := "res://assets/fonts/NotoSans-Regular.ttf"
const FONT_LATIN_BOLD := "res://assets/fonts/NotoSans-Bold.ttf"

static var _regular: Font = null
static var _bold: Font = null


static func regular() -> Font:
	if _regular == null:
		_regular = _font(FONT_KA, FONT_LATIN)
	return _regular


static func bold() -> Font:
	if _bold == null:
		_bold = _font(FONT_KA_BOLD, FONT_LATIN_BOLD)
	return _bold


static func _font(primary: String, fallback: String) -> Font:
	var f: FontFile = load(primary)
	var fb: FontFile = load(fallback)
	var v := FontVariation.new()
	v.base_font = f
	v.fallbacks = [fb]
	return v


static func build() -> Theme:
	var t := Theme.new()
	t.default_font = regular()
	t.default_font_size = UiTokens.i("fontBody")
	var body := UiTokens.num("fontBody")
	# Georgian needs taller lines (tokens: lineHeightMultiplierMin); the font's own line gap
	# covers ~1.25, the rest goes into line_spacing.
	var extra := int(round(body * (UiTokens.num("georgianLineHeightMultiplier") - 1.25)))
	t.set_constant("line_spacing", "Label", extra)
	t.set_color("font_color", "Label", UiTokens.color("colorTextPrimary"))
	t.set_font("font", "Button", bold())
	t.set_font_size("font_size", "Button", UiTokens.i("fontButton"))
	var radius := UiTokens.i("radiusLg")
	t.set_stylebox("normal", "Button", _box(UiTokens.color("colorPrimary"), radius))
	t.set_stylebox("hover", "Button", _box(UiTokens.color("colorPrimary"), radius))
	t.set_stylebox("pressed", "Button", _box(UiTokens.color("colorPrimaryPressed"), radius))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("disabled", "Button", _box(UiTokens.color("colorSecondary"), radius))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(state, "Button", UiTokens.color("colorTextOnPrimary"))
	t.set_stylebox("panel", "PanelContainer", _box(UiTokens.color("colorSurface"), radius))
	return t


static func _box(c: Color, radius: int) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = c
	b.set_corner_radius_all(radius)
	var pad := UiTokens.num("popupGap")
	b.content_margin_left = pad * 2.0
	b.content_margin_right = pad * 2.0
	b.content_margin_top = pad
	b.content_margin_bottom = pad
	return b


static func label(text: String, size_key: String = "fontBody", is_bold: bool = false,
		color_key: String = "colorTextPrimary") -> Label:
	var l := Label.new()
	l.text = text
	l.uppercase = false
	l.add_theme_font_size_override("font_size", UiTokens.i(size_key))
	l.add_theme_color_override("font_color", UiTokens.color(color_key))
	if is_bold:
		l.add_theme_font_override("font", bold())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func button(text: String, height_key: String = "buttonLargeHeight") -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(UiTokens.num("buttonMinWidth"), UiTokens.num(height_key))
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


## Secondary look (docs/ux/m3-screens.md: "No thanks", Settings, Back to map): light fill, dark
## text, 1 pt border. Shape and words differ from primary, never colour alone.
static func make_secondary(b: Button, border_w: int = 1) -> Button:
	for st in ["normal", "hover", "pressed"]:
		var box := _box(UiTokens.color("colorSecondary"), UiTokens.i("radiusLg"))
		box.set_border_width_all(border_w)
		box.border_color = UiTokens.color("colorBorder")
		b.add_theme_stylebox_override(st, box)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, UiTokens.color("colorTextPrimary"))
	return b


## Destructive look: secondary with a double (3 pt) border; the label names the action.
static func make_destructive(b: Button) -> Button:
	return make_secondary(b, 3)
