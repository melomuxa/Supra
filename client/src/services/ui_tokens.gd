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
	"popupMaxHeightRatio": "layout.popupMaxHeightRatio",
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
	"mapTopBarHeight": "components.mapTopBarHeight",
	"iconButtonHit": "components.iconButton.hit",
	"khinkaliGlyph": "components.khinkaliBar.glyphSize",
	"khinkaliGlyphCompact": "components.khinkaliBar.glyphSizeCompact",
	"khinkaliGap": "components.khinkaliBar.glyphGap",
	"khinkaliGapCompact": "components.khinkaliBar.glyphGapCompact",
	"khinkaliMinHeight": "components.khinkaliBar.minHeight",
	"khinkaliFillMs": "components.khinkaliBar.fillMs",
	"khinkaliLostMs": "components.khinkaliBar.lostMs",
	"khinkaliTickMs": "components.khinkaliBar.tickMs",
	"adBadgeMinHeight": "components.adBadge.minHeight",
	"adBadgeIcon": "components.adBadge.iconSize",
	"adBadgeBorder": "components.adBadge.borderWidth",
	"adButtonMinHeight": "components.adButton.minHeight",
	"adLoadingTimeoutMs": "components.adButton.loadingTimeoutMs",
	"settingsRowMinHeight": "components.settingsRow.minHeight",
	"toggleTrackWidth": "components.toggle.trackWidth",
	"toggleTrackHeight": "components.toggle.trackHeight",
	"toggleHit": "components.toggle.hit",
	"confirmMaxWidth": "components.confirmDialog.maxWidth",
	"resumeToastMs": "components.resumeToast.durationMs",
	"popupBodyGap": "components.popup.bodyGap",
	"textScaleLarge": "typography.textScaleSteps.large",
	"textScaleXLarge": "typography.textScaleSteps.extraLarge",
	"hudNumberMaxScale": "typography.textScaleSteps.hudNumberMaxScale",
}

## Text size setting (SettingsState.text_size) as a multiplier of every `font*` token. HUD numerals
## are capped (tokens: hudNumberMaxScale), their slots are fixed.
static var text_scale: float = 1.0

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
	var v := float(value(key))
	if key.begins_with("font") and text_scale != 1.0:
		v *= minf(text_scale, float(value("hudNumberMaxScale"))) if key == "fontHudNumber" else text_scale
	return v


static func i(key: String) -> int:
	if key.begins_with("font"):
		return int(roundf(num(key)))
	return int(value(key))


## "normal" | "large" | "xlarge" (SettingsState.TEXT_SIZES).
static func set_text_size(size_name: String) -> void:
	match size_name:
		"large":
			text_scale = float(value("textScaleLarge"))
		"xlarge":
			text_scale = float(value("textScaleXLarge"))
		_:
			text_scale = 1.0


static func color(key: String) -> Color:
	return Color.html(str(value(key)))
