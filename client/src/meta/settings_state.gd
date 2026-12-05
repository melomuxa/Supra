class_name SettingsState
extends RefCounted
## Player settings stored in the save (docs/ux/m3-screens.md S13; strings ui.settings.*).
## `assist_enabled` is the R-329 / owner Q41 switch (default on). `text_size` is optional in UX;
## the multipliers live in the UX tokens, this only stores the choice.

const TEXT_SIZES: Array[String] = ["normal", "large", "xlarge"]

var sound: bool = true
var music: bool = true
var haptics: bool = true
var reduce_motion: bool = false
var assist_enabled: bool = true
var text_size: String = "normal"


func to_dict() -> Dictionary:
	return {"sound": sound, "music": music, "haptics": haptics, "reduce_motion": reduce_motion,
			"assist_enabled": assist_enabled, "text_size": text_size}


## Unknown or mistyped values keep the defaults.
func load_dict(d: Dictionary) -> void:
	sound = _b(d, "sound", sound)
	music = _b(d, "music", music)
	haptics = _b(d, "haptics", haptics)
	reduce_motion = _b(d, "reduce_motion", reduce_motion)
	assist_enabled = _b(d, "assist_enabled", assist_enabled)
	var ts := str(d.get("text_size", text_size))
	text_size = ts if TEXT_SIZES.has(ts) else "normal"


static func _b(d: Dictionary, key: String, fallback: bool) -> bool:
	var v: Variant = d.get(key, fallback)
	return v if typeof(v) == TYPE_BOOL else fallback
