class_name SafeRead
extends RefCounted
## Typed readers for untrusted JSON leaves (save file, data files). A missing, null or wrong-typed
## value gives the fallback instead of a script error (bug 012). Numbers arrive as floats from JSON.

const INT_LIMIT := 9.0e15


static func to_int(v: Variant, fallback: int = 0) -> int:
	match typeof(v):
		TYPE_INT:
			return v
		TYPE_FLOAT:
			var f: float = v
			if is_nan(f) or is_inf(f) or absf(f) > INT_LIMIT:
				return fallback
			return int(f)
		TYPE_STRING:
			var s: String = v
			return int(s) if s.is_valid_int() else fallback
	return fallback


static func to_str(v: Variant, fallback: String = "") -> String:
	match typeof(v):
		TYPE_STRING, TYPE_STRING_NAME:
			return str(v)
		TYPE_INT, TYPE_FLOAT:
			return str(v)
	return fallback


static func to_bool(v: Variant, fallback: bool = false) -> bool:
	return v if typeof(v) == TYPE_BOOL else fallback


static func to_dict(v: Variant) -> Dictionary:
	return v if typeof(v) == TYPE_DICTIONARY else {}


static func to_array(v: Variant) -> Array:
	return v if typeof(v) == TYPE_ARRAY else []


static func get_int(d: Dictionary, key: String, fallback: int = 0) -> int:
	return to_int(d.get(key), fallback)


static func get_str(d: Dictionary, key: String, fallback: String = "") -> String:
	return to_str(d.get(key), fallback)


static func get_bool(d: Dictionary, key: String, fallback: bool = false) -> bool:
	return to_bool(d.get(key), fallback)
