class_name SafeArea
extends RefCounted
## One place for the safe-area insets (notch / Dynamic Island / home indicator). Every full-screen
## UI reads it; tokens `safeTopMin` / `safeBottomMin` are the minimums. `override` lets the
## screenshot mode and tests fake a notch (null = real device values).

static var override: Variant = null   # Vector2(top, bottom) in viewport units, or null


## Returns Vector2(top, bottom) in viewport units for a viewport `vp_height` tall.
static func insets(vp_height: float) -> Vector2:
	var top := UiTokens.num("safeTopMin")
	var bottom := UiTokens.num("safeBottomMin")
	if override != null:
		var o: Vector2 = override
		return Vector2(maxf(top, o.x), maxf(bottom, o.y))
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var win := Vector2(DisplayServer.window_get_size())
		if win.y > 0.0:
			var k := vp_height / win.y
			top = maxf(top, safe.position.y * k)
			bottom = maxf(bottom, (win.y - safe.end.y) * k)
	return Vector2(top, bottom)


## Sets a MarginContainer's top/bottom margins to the insets (+ `extra_bottom`). Safe to call before
## the node is in the tree (then call again on tree_entered).
static func apply_margins(margin: MarginContainer, extra_bottom: int = 0) -> void:
	var h := margin.get_viewport_rect().size.y if margin.is_inside_tree() else 0.0
	var ins := insets(h if h > 0.0 else 844.0)
	margin.add_theme_constant_override("margin_top", ceili(ins.x))
	margin.add_theme_constant_override("margin_bottom", ceili(ins.y) + extra_bottom)
