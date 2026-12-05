class_name SaveService
extends RefCounted
## The local save: one JSON document (schema: docs/tech/meta-layer.md). The device copy is the
## source of truth (offline-first). Atomic write: temp file -> keep the old file as `.bak` ->
## rename the temp file over the main one. Load never crashes: main -> temp (only when the main
## file is missing, i.e. a kill between the two renames) -> `.bak` -> fresh document.

const DEFAULT_PATH := "user://save.json"
## The schema version this build writes. Bump it and add a step to `_migrate_step`.
const SAVE_VERSION := 1
## Top-level blocks a valid v1 document must have (each a Dictionary, `attempt_log` an Array).
const REQUIRED_DICTS: Array[String] = ["lives", "progress", "settings", "boosters"]

const STATUS_OK := "ok"
const STATUS_RECOVERED_TMP := "recovered_tmp"
const STATUS_FROM_BACKUP := "from_backup"
const STATUS_FRESH := "fresh"
const STATUS_FRESH_CORRUPT := "fresh_corrupt"
## A newer build wrote the save (downgrade, INT-E08): played from `.bak` or fresh, and never
## overwritten (read_only) so the newer progress survives an upgrade back.
const STATUS_NEWER_VERSION := "newer_version"

## Fault injection for tests / QA (INT-E02): "after_tmp" or "after_bak" makes write() stop there,
## as if the process were killed at that point.
var crash_at: String = ""
var path: String
var read_only: bool = false
var last_status: String = ""
var last_error: String = ""
var _main_valid: bool = false


func _init(p_path: String = DEFAULT_PATH) -> void:
	path = p_path


func tmp_path() -> String:
	return path + ".tmp"


func bak_path() -> String:
	return path + ".bak"


## The stored document (migrated to SAVE_VERSION), or {} for a fresh start. Sets last_status.
func load_doc() -> Dictionary:
	read_only = false
	_main_valid = false
	var main := _read(path)
	if main["state"] == "ok":
		_main_valid = true
		last_status = STATUS_OK
		return main["doc"]
	if main["state"] == "newer":
		read_only = true
		var bak := _read(bak_path())
		last_status = STATUS_NEWER_VERSION
		return bak["doc"] if bak["state"] == "ok" else {}
	if main["state"] == "missing":
		var tmp := _read(tmp_path())
		if tmp["state"] == "ok":
			last_status = STATUS_RECOVERED_TMP
			return tmp["doc"]
	var bak := _read(bak_path())
	if bak["state"] == "ok":
		last_status = STATUS_FROM_BACKUP
		return bak["doc"]
	var nothing_there: bool = main["state"] == "missing" and bak["state"] == "missing"
	last_status = STATUS_FRESH if nothing_there else STATUS_FRESH_CORRUPT
	return {}


## Atomic write of `doc` (save_version is stamped here). Returns false and keeps the old files
## when anything fails (disk full, unwritable dir, read_only).
func write(doc: Dictionary) -> bool:
	last_error = ""
	if read_only:
		last_error = "read_only (save written by a newer build)"
		return false
	var dir := path.get_base_dir()
	if not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var out := doc.duplicate()
	out["save_version"] = SAVE_VERSION
	var text := JSON.stringify(out, "", false)
	var f := FileAccess.open(tmp_path(), FileAccess.WRITE)
	if f == null:
		last_error = "open tmp failed: %d" % FileAccess.get_open_error()
		return false
	var stored := f.store_string(text)
	f.flush()
	f.close()
	if not stored or FileAccess.get_file_as_string(tmp_path()) != text:
		last_error = "tmp write incomplete"
		return false
	if crash_at == "after_tmp":
		return false
	if FileAccess.file_exists(path):
		if _main_valid:
			if _rename(path, bak_path()) != OK:
				last_error = "rotate to .bak failed"
				return false
		else:
			DirAccess.remove_absolute(_abs(path))   # never rotate a corrupt main over a good .bak
	if crash_at == "after_bak":
		return false
	if _rename(tmp_path(), path) != OK:
		last_error = "rename tmp failed"
		return false
	_main_valid = true
	return true


## Removes main, temp and backup (tests, QA "reset save").
func delete_all() -> void:
	for p in [path, tmp_path(), bak_path()]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(_abs(p))


## {"state": "ok"|"missing"|"corrupt"|"newer", "doc": Dictionary}
func _read(p: String) -> Dictionary:
	if not FileAccess.file_exists(p):
		return {"state": "missing", "doc": {}}
	var text := FileAccess.get_file_as_string(p)
	if text.strip_edges() == "":
		return {"state": "corrupt", "doc": {}}
	var json := JSON.new()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return {"state": "corrupt", "doc": {}}
	var doc: Dictionary = json.data
	var v: Variant = doc.get("save_version")
	if typeof(v) != TYPE_FLOAT and typeof(v) != TYPE_INT:
		return {"state": "corrupt", "doc": {}}
	var version := int(v)
	if version > SAVE_VERSION:
		return {"state": "newer", "doc": {}}
	if version < 1:
		return {"state": "corrupt", "doc": {}}
	doc = _migrate(doc, version)
	if not _well_formed(doc):
		return {"state": "corrupt", "doc": {}}
	return {"state": "ok", "doc": doc}


## Migration hook: runs every step from `from_version` up to SAVE_VERSION.
func _migrate(doc: Dictionary, from_version: int) -> Dictionary:
	var v := from_version
	while v < SAVE_VERSION:
		doc = _migrate_step(doc, v)
		v += 1
	doc["save_version"] = SAVE_VERSION
	return doc


## One step v -> v+1. v1 is the first schema, so there is nothing to do yet.
func _migrate_step(doc: Dictionary, _v: int) -> Dictionary:
	return doc


static func _well_formed(doc: Dictionary) -> bool:
	for key in REQUIRED_DICTS:
		if typeof(doc.get(key)) != TYPE_DICTIONARY:
			return false
	return typeof(doc.get("attempt_log", [])) == TYPE_ARRAY


static func _abs(p: String) -> String:
	return ProjectSettings.globalize_path(p)


static func _rename(from: String, to: String) -> Error:
	return DirAccess.rename_absolute(_abs(from), _abs(to))
