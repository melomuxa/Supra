class_name StringTable
extends RefCounted
## Player-facing text by key from data/i18n/strings.csv. Only the `ka` column is ever read:
## the game is Georgian only (locale fixed to ka, no switch). `en` and `notes` are internal.
## Never change the case of Georgian text.

const LOCALE := "ka"

var _texts: Dictionary = {}
var _warned: Dictionary = {}


static func from_csv_text(text: String) -> StringTable:
	var t := StringTable.new()
	var rows := DataLoader.parse_csv(text)
	if rows.is_empty():
		push_error("string table is empty")
		return t
	var header := rows[0]
	var key_col := header.find("key")
	var ka_col := header.find(LOCALE)
	if key_col < 0 or ka_col < 0:
		push_error("string table needs 'key' and '%s' columns" % LOCALE)
		return t
	for r in range(1, rows.size()):
		var row := rows[r]
		if row.size() <= maxi(key_col, ka_col):
			continue
		var key := row[key_col].strip_edges()
		if key != "":
			t._texts[key] = row[ka_col]
	return t


static func load_default() -> StringTable:
	if not FileAccess.file_exists(DataLoader.STRINGS_PATH):
		push_error("string table missing: %s" % DataLoader.STRINGS_PATH)
		return StringTable.new()
	return from_csv_text(FileAccess.get_file_as_string(DataLoader.STRINGS_PATH))


func has(key: String) -> bool:
	return _texts.has(key)


## Text for `key` with {name} placeholders filled from `params`.
## A missing key logs a warning once and returns the key (visible to QA, never English copy).
func text(key: String, params: Dictionary = {}) -> String:
	if not _texts.has(key):
		if not _warned.has(key):
			_warned[key] = true
			push_warning("string key missing: %s" % key)
		return key
	var s: String = _texts[key]
	for p in params:
		s = s.replace("{%s}" % p, str(params[p]))
	return s


func size() -> int:
	return _texts.size()
