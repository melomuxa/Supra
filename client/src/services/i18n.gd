extends Node
## Autoload "I18n": the string table, locale fixed to ka.

var table: StringTable


func _ready() -> void:
	TranslationServer.set_locale(StringTable.LOCALE)
	table = StringTable.load_default()


func t(key: String, params: Dictionary = {}) -> String:
	if table == null:
		table = StringTable.load_default()
	return table.text(key, params)
