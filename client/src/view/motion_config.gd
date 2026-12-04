class_name MotionConfig
extends RefCounted
## Typed view of data/motion.json (animator). Missing file/keys fall back to ViewDefaults.MOTION
## with a warning. Durations are returned in seconds, already scaled for reduce-motion.
## Semantics (animator): reduce_motion.time_scale MULTIPLIES every duration (0.5 = twice as
## fast); reduce_motion.bounce / shake = false skip those effects.

const TRANSITIONS: Dictionary = {
	"linear": Tween.TRANS_LINEAR, "sine": Tween.TRANS_SINE, "quad": Tween.TRANS_QUAD,
	"cubic": Tween.TRANS_CUBIC, "quart": Tween.TRANS_QUART, "expo": Tween.TRANS_EXPO,
	"back": Tween.TRANS_BACK, "bounce": Tween.TRANS_BOUNCE, "elastic": Tween.TRANS_ELASTIC,
}
const EASES: Dictionary = {"in": Tween.EASE_IN, "out": Tween.EASE_OUT, "in_out": Tween.EASE_IN_OUT}

var data: Dictionary = {}
var warnings: PackedStringArray = PackedStringArray()
## Accessibility setting (M1: off; the settings screen comes later).
var reduce_motion: bool = false


static func load_default() -> MotionConfig:
	var d := DataLoader.read_json(DataLoader.MOTION_PATH, true)
	if d.is_empty():
		push_warning("motion.json missing or empty; using ViewDefaults.MOTION")
	return from_dict(d)


static func from_dict(d: Dictionary) -> MotionConfig:
	var m := MotionConfig.new()
	m.data = d
	return m


func _value(path: String) -> Variant:
	var cur: Variant = data
	var ok := true
	for part in path.split("."):
		if typeof(cur) == TYPE_DICTIONARY and (cur as Dictionary).has(part):
			cur = cur[part]
		else:
			ok = false
			break
	if ok:
		return cur
	cur = ViewDefaults.MOTION
	for part in path.split("."):
		cur = cur[part]
	var msg := "motion.json: missing '%s', using default %s" % [path, str(cur)]
	if not warnings.has(msg):
		warnings.append(msg)
		push_warning(msg)
	return cur


func num(path: String) -> float:
	return float(_value(path))


func flag(path: String) -> bool:
	return bool(_value(path))


## Time scale applied to every duration (1.0, or reduce_motion.time_scale when enabled).
func time_scale() -> float:
	return num("reduce_motion.time_scale") if reduce_motion else 1.0


## Seconds for a millisecond key, scaled.
func sec(path: String) -> float:
	return num(path) / 1000.0 * time_scale()


func bounce_enabled() -> bool:
	return not reduce_motion or flag("reduce_motion.bounce")


func shake_enabled() -> bool:
	return not reduce_motion or flag("reduce_motion.shake")


## Fall duration in seconds for a drop of `cells` cells.
func fall_sec(cells: float) -> float:
	var ms := maxf(num("fall.min_ms"), num("fall.ms_per_cell") * cells)
	return ms / 1000.0 * time_scale()


func trans_type(path: String) -> Tween.TransitionType:
	return parse_ease(str(_value(path)))[0]


func ease_type(path: String) -> Tween.EaseType:
	return parse_ease(str(_value(path)))[1]


## "<transition>_<ease>" -> [TransitionType, EaseType]; unknown parts -> linear / in_out + warning.
static func parse_ease(s: String) -> Array:
	var cut := s.find("_")
	var t_name := s if cut < 0 else s.substr(0, cut)
	var e_name := "in_out" if cut < 0 else s.substr(cut + 1)
	var t: Tween.TransitionType = Tween.TRANS_LINEAR
	var e: Tween.EaseType = Tween.EASE_IN_OUT
	if TRANSITIONS.has(t_name):
		t = TRANSITIONS[t_name]
	else:
		push_warning("motion ease '%s': unknown transition, using linear" % s)
	if EASES.has(e_name):
		e = EASES[e_name]
	else:
		push_warning("motion ease '%s': unknown ease, using in_out" % s)
	return [t, e]
