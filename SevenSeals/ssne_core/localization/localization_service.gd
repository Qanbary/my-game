extends Node
## Persian-first localization loader with English-ready day-one architecture (DEC-P1-07).

const LOCALE_PATHS: Dictionary = {
	"fa": "res://localization/fa/ui_fa.json",
	"en": "res://localization/en/ui_en.json",
}

var current_locale: String = "fa"
var _tables: Dictionary = {}
var is_loaded: bool = false


func load_all_locales(initial_locale: String = "fa") -> bool:
	_tables.clear()
	var any_loaded := false
	for loc_code in LOCALE_PATHS.keys():
		var path: String = LOCALE_PATHS[loc_code]
		if not FileAccess.file_exists(path):
			SSNEDiagnostics.log_error("Localization", "Missing locale file: %s" % path)
			continue
		var raw := FileAccess.get_file_as_string(path)
		var parsed: Variant = JSON.parse_string(raw)
		if typeof(parsed) != TYPE_DICTIONARY:
			SSNEDiagnostics.log_error("Localization", "Invalid JSON in locale file: %s" % path)
			continue
		_tables[loc_code] = parsed
		any_loaded = true
		SSNEDiagnostics.log_info("Localization", "Loaded locale '%s' (%d keys)" % [loc_code, parsed.size()])

	is_loaded = any_loaded
	set_locale(initial_locale if _tables.has(initial_locale) else "fa")
	return any_loaded


func set_locale(new_locale: String) -> void:
	if not _tables.has(new_locale):
		SSNEDiagnostics.log_warning("Localization", "Requested locale '%s' not loaded; keeping '%s'" % [new_locale, current_locale])
		return
	current_locale = new_locale
	TranslationServer.set_locale(current_locale)
	SSNEEventBus.locale_changed.emit(current_locale)


func is_rtl() -> bool:
	return current_locale == "fa"


func t(key: String, fallback: String = "") -> String:
	var table: Dictionary = _tables.get(current_locale, {})
	if table.has(key):
		return str(table[key])
	var fa_table: Dictionary = _tables.get("fa", {})
	if fa_table.has(key):
		return str(fa_table[key])
	return fallback if not fallback.is_empty() else key


func get_loaded_locales() -> PackedStringArray:
	var out := PackedStringArray()
	for k in _tables.keys():
		out.append(str(k))
	return out
