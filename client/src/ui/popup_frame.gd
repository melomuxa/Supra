class_name PopupFrame
extends RefCounted
## The shared popup frame (scrim + centred white panel + VBox body), used by the M3 popups
## (S12, quit confirm). GameScreen's own `_popup` builds the same frame for win / fail / pause.


## Popup width: the token maximum, or the area width minus the screen margins.
static func width_for(area_width: float, max_key: String = "popupMaxWidth") -> float:
	return minf(UiTokens.num(max_key), area_width - 2.0 * UiTokens.num("screenMarginX"))


## Fills `root` (a full-rect Control) with scrim + panel; returns the body VBox.
static func build(root: Control, width: float) -> VBoxContainer:
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	var scrim := ColorRect.new()
	scrim.name = "Scrim"
	scrim.color = Color(UiTokens.color("colorTextPrimary"), 0.6)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(scrim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	var fit := func() -> void:   # the panel never sits in the notch or home-indicator band
		var ins := SafeArea.insets(root.get_viewport_rect().size.y)
		center.offset_top = ins.x
		center.offset_bottom = -ins.y
	root.tree_entered.connect(fit)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size = Vector2(width, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiTokens.color("colorSurface")
	sb.set_corner_radius_all(UiTokens.i("radiusLg"))
	sb.set_content_margin_all(UiTokens.num("popupPadding"))
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	# Panel = [Scroll > Body] + Footer. The panel is at most `popupMaxHeightRatio` of the safe-area
	# height: the body scrolls when taller, the footer (the primary / secondary buttons) stays pinned.
	var frame := VBoxContainer.new()
	frame.name = "Frame"
	frame.add_theme_constant_override("separation", UiTokens.i("popupGap"))
	panel.add_child(frame)
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	frame.add_child(scroll)
	var box := VBoxContainer.new()
	box.name = "Body"
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", UiTokens.i("popupGap"))
	scroll.add_child(box)
	var footer := VBoxContainer.new()
	footer.name = "Footer"
	footer.add_theme_constant_override("separation", UiTokens.i("popupGap"))
	footer.visible = false
	frame.add_child(footer)
	box.set_meta("footer", footer)
	var fit_node := Fit.new()
	fit_node.name = "Fit"
	fit_node.setup(root, scroll, box, footer)
	root.add_child(fit_node)
	footer.child_entered_tree.connect(func(_c: Node) -> void:
		footer.visible = true
		fit_node.refit.call_deferred())
	return box


## The pinned button row under the scrolling body (`body` = what `build` returned). Primary and
## secondary actions go here so they never end up below the visible area.
static func footer(body: Control) -> VBoxContainer:
	return body.get_meta("footer") as VBoxContainer


## Removes everything the popup shows (body and footer), keeping the frame.
static func clear(body: Control) -> void:
	for c in body.get_children() + footer(body).get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	footer(body).visible = false


## Body width inside the padding (for wrapping labels and the ad button).
static func inner_width(width: float) -> float:
	return width - 2.0 * UiTokens.num("popupPadding")


## Keeps the scroll area at most `popupMaxHeightRatio` of the safe-area height (minus the pinned
## footer); a node, so deferred calls after a free are dropped by the engine.
class Fit extends Node:
	var _root: Control
	var _scroll: ScrollContainer
	var _body: Control
	var _footer: Control

	func setup(root: Control, scroll: ScrollContainer, body: Control, footer: Control) -> void:
		_root = root
		_scroll = scroll
		_body = body
		_footer = footer
		body.minimum_size_changed.connect(refit)
		footer.minimum_size_changed.connect(refit)
		root.resized.connect(refit)

	func _enter_tree() -> void:
		refit.call_deferred()

	func refit() -> void:
		if not is_inside_tree():
			return
		var vp_h := _root.get_viewport_rect().size.y
		var ins := SafeArea.insets(vp_h)
		var max_h := (vp_h - ins.x - ins.y) * UiTokens.num("popupMaxHeightRatio")
		var chrome := 2.0 * UiTokens.num("popupPadding")
		var gap := 0.0
		if _footer.visible:
			chrome += _footer.get_combined_minimum_size().y
			gap = float(UiTokens.i("popupGap"))
		var want := _body.get_combined_minimum_size().y
		var h := clampf(max_h - chrome - gap, 0.0, want)
		if absf(_scroll.custom_minimum_size.y - h) > 0.5:
			_scroll.custom_minimum_size.y = h
