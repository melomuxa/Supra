class_name ViewDefaults
extends RefCounted
## THE one constants file for view/UI fallbacks. Real values live in data files:
##   motion   -> data/motion.json (animator)        — MOTION mirrors its contract keys
##   UI sizes -> docs/ux/tokens.json (ux-ui-designer) — UX mirrors the values we use
## Anything read from here because a file/key is missing logs a warning.

## motion.json contract (version 1). Used only when the file or a key is missing.
const MOTION: Dictionary = {
	"version": 1,
	"swap": {"ms": 140, "ease": "quad_out"},
	"swap_reject": {"ms": 220, "ease": "sine_in_out"},
	"clear": {"ms": 150, "ease": "back_in", "stagger_ms": 12},
	"fall": {"ms_per_cell": 55, "min_ms": 110, "ease": "quad_in", "bounce_px": 5, "bounce_ms": 90},
	"spawn": {"ease": "quad_in"},
	"cascade_step_pause_ms": 50,
	"shuffle": {"ms": 380, "ease": "cubic_in_out"},
	"hint": {"pulse_ms": 700, "scale": 1.08},
	"score_popup": {"ms": 520, "rise_px": 36},
	"result_popup_delay_ms": 350,
	"reduce_motion": {"time_scale": 0.5, "bounce": false, "shake": false},
}

## Subset of docs/ux/tokens.json the M1 UI uses (pt = px of the 390x844 base viewport).
const UX: Dictionary = {
	"screenMarginX": 16,
	"safeTopMin": 24,
	"safeBottomMin": 16,
	"hudTopBarHeight": 64,
	"hudGoalStripHeight": 72,
	"hudBottomBarHeight": 96,
	"boardMarginX": 12,
	"lowMovesThreshold": 5,
	"tilePitchMin": 44,
	"tileOutline": 2,
	"tileInnerPadding": 4,
	"tileRadius": 10,
	"selectedOutline": 4,
	"selectedScale": 1.08,
	"buttonLargeHeight": 56,
	"buttonMediumHeight": 48,
	"buttonMinWidth": 160,
	"listRowMinHeight": 56,
	"popupMaxWidth": 342,
	"popupPadding": 24,
	"popupGap": 12,
	"radiusLg": 16,
	"toastDurationMs": 3000,
	"fontCaption": 12,
	"fontLabel": 14,
	"fontBody": 16,
	"fontTitle": 24,
	"fontHeadline": 28,
	"fontHudNumber": 32,
	"fontButton": 18,
	"georgianLineHeightMultiplier": 1.5,
	"colorBackground": "#EBEBEB",
	"colorSurface": "#FFFFFF",
	"colorBoard": "#DADADA",
	"colorCell": "#C4C4C4",
	"colorScrim": "#00000099",
	"colorTextPrimary": "#1A1A1A",
	"colorTextSecondary": "#4D4D4D",
	"colorTextOnPrimary": "#FFFFFF",
	"colorPrimary": "#333333",
	"colorPrimaryPressed": "#1A1A1A",
	"colorSecondary": "#DADADA",
	"colorBorder": "#666666",
	"colorTileOutline": "#1A1A1A",
}

## Input tuning (view-only; not a rule): a drag longer than this fraction of the tile pitch
## is a swipe; shorter is a tap.
const SWIPE_THRESHOLD_PITCH: float = 0.3

## PLACEHOLDER_ tile art until the painter delivers: slot -> shape + Okabe-Ito colour
## (colour-blind safe; the shape alone also tells the kinds apart).
const PLACEHOLDER_TILE_SHAPES: Dictionary = {
	1: "circle", 2: "square", 3: "triangle", 4: "diamond", 5: "hexagon", 6: "star",
}
const PLACEHOLDER_TILE_COLORS: Dictionary = {
	1: "#D55E00", 2: "#56B4E9", 3: "#009E73", 4: "#F0E442", 5: "#CC79A7", 6: "#0072B2",
}
