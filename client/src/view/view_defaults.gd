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
	"special": {"created_ms": 200, "activate_ms": 160, "flash_ms": 280, "falcon_flight_ms": 240,
		"convert_ms": 160, "label_ms": 900, "label_rise_px": 28, "created_pop_scale": 1.3,
		"ease": "quad_out"},
	"combo": {"ms": 260},
	"blocker": {"hit_ms": 120, "clear_ms": 180, "hit_scale": 0.88},
	"booster": {"whip_ms": 180},
	"obstacle": {"vine_grow_ms": 300, "vine_cut_ms": 180, "telegraph_pulse_ms": 700,
		"telegraph_alpha_min": 0.25, "ingredient_bounce_px": 8, "ingredient_exit_ms": 200,
		"ease": "quad_out"},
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
	"boosterSlot": 64,
	"boosterBadgeMin": 22,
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
	# M3 (docs/ux/m3-screens.md §7)
	"mapTopBarHeight": 52,
	"iconButtonHit": 48,
	"khinkaliGlyph": 32,
	"khinkaliGlyphCompact": 20,
	"khinkaliGap": 8,
	"khinkaliGapCompact": 4,
	"khinkaliMinHeight": 48,
	"khinkaliFillMs": 320,
	"khinkaliLostMs": 400,
	"khinkaliTickMs": 1000,
	"adBadgeMinHeight": 24,
	"adBadgeIcon": 16,
	"adBadgeBorder": 1,
	"adButtonMinHeight": 56,
	"adLoadingTimeoutMs": 10000,
	"settingsRowMinHeight": 56,
	"toggleTrackWidth": 52,
	"toggleTrackHeight": 32,
	"toggleHit": 48,
	"confirmMaxWidth": 342,
	"resumeToastMs": 3000,
	"popupBodyGap": 16,
	"textScaleLarge": 1.25,
	"textScaleXLarge": 1.5,
	"hudNumberMaxScale": 1.3,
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

## PLACEHOLDER_ M2 markers until the painter delivers (docs/art). Each special has its own SHAPE
## overlay (bar with arrowheads, ring, wings, colour wheel), so colour is never the only cue.
## Ink = overlay fill, edge = its outline; both high-contrast on every tile colour.
const PLACEHOLDER_MARKER_INK: String = "#FFFFFF"
const PLACEHOLDER_MARKER_EDGE: String = "#1A1A1A"
## Crate (Qvevri placeholder): box fill, plank colour; hp shown as pips (count = hp).
const PLACEHOLDER_CRATE_FILL: String = "#8C6A43"
const PLACEHOLDER_CRATE_PLANK: String = "#4A3520"
## Floor layer: tint per hp, drawn as hp nested frames inside the cell.
const PLACEHOLDER_FLOOR_FILL: String = "#B08D57"
## Lock: padlock body + shackle.
const PLACEHOLDER_LOCK_FILL: String = "#3A3A3A"
## Effect flash on target cells (special_activated / combo_activated / whip).
const PLACEHOLDER_FLASH: String = "#FFFFFFB0"
## Board dim while the Chokha Whip waits for a target (UX S07 "board dims slightly").
const TARGET_MODE_DIM: float = 0.7
## Grapevine (PLACEHOLDER_): a leafy net drawn over the covered tile (ink green + light edge) and
## the telegraph: a dashed frame plus a tint on the cell that will be covered next turn.
const PLACEHOLDER_VINE_INK: String = "#2E7D32"
const PLACEHOLDER_VINE_LEAF: String = "#81C784"
const PLACEHOLDER_TELEGRAPH: String = "#2E7D3266"
const PLACEHOLDER_TELEGRAPH_EDGE: String = "#1B5E20"
## Ingredient / River Cobblestone (PLACEHOLDER_): a grey pebble with 1..3 notches = item.
const PLACEHOLDER_INGREDIENT_FILL: String = "#9E9E9E"
const PLACEHOLDER_INGREDIENT_EDGE: String = "#424242"
## Relative sizes of the marker geometry (fractions of the tile radius).
const MARKER: Dictionary = {"bar_half_w": 0.18, "arrow": 0.32, "ring_w": 0.16, "wing_w": 0.16,
	"pip_r": 0.11, "lock_w": 0.5, "edge_w": 1.5}

## Special id -> string-table key of its Georgian name (text lives in strings.csv).
const SPECIAL_NAME_KEYS: Dictionary = {
	"line_h": "special.line", "line_v": "special.line", "bomb": "special.qvevri_bomb",
	"falcon": "special.mimino", "color_burst": "special.tamada",
}
