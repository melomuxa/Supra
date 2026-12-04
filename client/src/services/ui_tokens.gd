class_name UiTokens
extends RefCounted
## UX design tokens (docs/ux/tokens.json, owner ux-ui-designer). Read from an in-project copy at
## res://data/ux/tokens.json when present; otherwise ViewDefaults.UX (one warning).

## Our key -> path in tokens.json.
const PATHS: Dictionary = {
	"screenMarginX": "layout.screenMarginX",
	"safeTopMin": "safeArea.fallbackInsets.top",
	"safeBottomMin": "safeArea.fallbackInsets.bottom",
	"hudTopBarHeight": "components.hud.topBarHeight",
	"hudGoalStripHeight": "components.hud.goalStripHeight",
	"hudBottomBarHeight": "components.hud.bottomBarHeight",
	"boardMarginX": "components.hud.boardMarginX",
	"lowMovesThreshold": "components.hud.lowMovesThreshold",
	"tilePitchMin": "tile.pitchMin",
	"tileOutline": "tile.outline",
	"tileInnerPadding": "tile.innerPadding",
	"tileRadius": "radius.tile",
	"buttonLargeHeight": "components.button.large.minHeight",
	"boosterSlot": "components.boosterSlot.visual",
	"boosterBadgeMin": "components.boosterSlot.badgeMin",
	"buttonMediumHeight": "components.button.medium.minHeight",
	"buttonMinWidth": "components.button.large.minWidth",
	"listRowMinHeight": "components.listRow.minHeight",
	"popupMaxWidth": "layout.popupMaxWidth",
	"popupPadding": "components.popup.padding",
	"popupGap": "components.popup.buttonGap",
	"radiusLg": "radius.lg",
	"toastDurationMs": "components.toast.durationMs",
	"fontCaption": "typography.scale.caption.size",
	"fontLabel": "typography.scale.label.size",
	"fontBody": "typography.scale.body.size",
	"fontTitle": "typography.scale.title.size",
	"fontHeadline": "typography.scale.headline.size",
	"fontHudNumber": "typography.scale.hudNumber.size",
	"fontButton": "typography.scale.button.size",
	"georgianLineHeightMultiplier": "typography.georgian.lineHeightMultiplierMin",
	"colorBackground": "colors.semantic.background",
	"colorSurface": "colors.semantic.surface",
	"colorBoard": "colors.semantic.boardBackground",
	"colorCell": "colors.semantic.surfaceRaised",
	"colorTextPrimary": "colors.semantic.textPrimary",
	"colorTextSecondary": "colors.semantic.textSecondary",
	"colorTextOnPrimary": "colors.semantic.textOnPrimary",
	"colorPrimary": "colors.semantic.primary",
	"colorPrimaryPressed": "colors.semantic.primaryPressed",
	"colorSecondary": "colors.semantic.secondary",
	"colorBorder": "colors.semantic.border",
	"colorTileOutline": "colors.semantic.tileOutline",
}

static var _data: Dictionary = {}
static var _loaded: bool = false


static func _load() -> void:
	_loaded = true
	_data = DataLoader.read_json(DataLoader.UX_TOKENS_PATH, true)
	if _data.is_empty():
		push_warning("UX tokens not found at %s; using ViewDefaults.UX" % DataLoader.UX_TOKENS_PATH)


static func value(key: String) -> Variant:
	if not _loaded:
		_load()
	if not _data.is_empty() and PATHS.has(key):
		var cur: Variant = _data
		for part in str(PATHS[key]).split("."):
			if typeof(cur) != TYPE_DICTIONARY or not (cur as Dictionary).has(part):
				cur = null
				break
			cur = cur[part]
		if cur != null:
			return cur
	return ViewDefaults.UX[key]


static func num(key: String) -> float:
	return float(value(key))


static func i(key: String) -> int:
	return int(value(key))


static func color(key: String) -> Color:
	return Color.html(str(value(key)))
