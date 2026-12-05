class_name CloseButton
extends Button
## Close "X" (48 pt hit area, docs/ux/m3-screens.md): a drawn cross, no glyph font needed.


func _init() -> void:
	name = "Close"
	flat = true
	var hit := UiTokens.num("iconButtonHit")
	custom_minimum_size = Vector2(hit, hit)
	size_flags_horizontal = Control.SIZE_SHRINK_END
	tooltip_text = I18n.t("ui.close")
	set("accessibility_name", I18n.t("ui.close"))
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(st, StyleBoxEmpty.new())


func _draw() -> void:
	var c := size * 0.5
	var r := 8.0
	var col := UiTokens.color("colorTextPrimary")
	draw_line(c + Vector2(-r, -r), c + Vector2(r, r), col, 2.5)
	draw_line(c + Vector2(-r, r), c + Vector2(r, -r), col, 2.5)
