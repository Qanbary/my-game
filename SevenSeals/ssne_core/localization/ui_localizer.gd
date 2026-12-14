extends Node
## Applies the selected interface language to UI that is built in code.
## Persian is the source language: every literal is Persian, so English needs a lookup table.
## 1) res://localization/en/fa_to_en.json maps an exact Persian string to its English text.
## 2) PREFIX_RULES translate dynamic messages that are assembled at runtime.
## The same pass sets text direction, so Persian screens are RTL and English screens are LTR.

const MAP_PATH: String = "res://localization/en/fa_to_en.json"
const RTL_LOCALES: PackedStringArray = ["fa", "ar", "he", "ur"]
const REFRESH_INTERVAL_SEC: float = 1.0

## Runtime messages end with a variable part, so only their start can be matched.
const PREFIX_RULES: Array = [
	{"fa": "صحنه یافت نشد: ", "en": "Scene not found: "},
	{"fa": "بارگذاری فایل صحنه ناموفق بود:", "en": "Scene file failed to load:"},
	{"fa": "خطا در تغییر صحنه (کد ", "en": "Scene change failed (code "},
	{"fa": "صحنه جدید روی صفحه سوار نشد:", "en": "The new scene did not mount:"},
	{"fa": "اسکریپت صحنه به دلیل خطای کامپایل اجرا نشد:", "en": "The scene script failed to compile:"},
	{"fa": "دوربین سه‌بعدی در صحنه فعال نشد (احتمال خطای اجرا در _ready):", "en": "No live 3D camera in the scene (possible _ready error):"},
	{"fa": "خطا در بارگذاری صحنه بازی", "en": "Game scene failed to load"},
	{"fa": "بستن و بازگشت به منو", "en": "Close and return to menu"},
]

var _map: Dictionary = {}
var _refresh_accum: float = 0.0
## Node count of the last pass, so an idle scene is not walked again.
var _last_node_count: int = -1


func _ready() -> void:
	_load_map()
	SSNEEventBus.locale_changed.connect(_on_locale_changed)
	SSNEEventBus.scene_changed.connect(_on_scene_changed)
	set_process(SSNELocalization.current_locale == "en")
	call_deferred("_apply_all")


func _load_map() -> void:
	_map.clear()
	if not FileAccess.file_exists(MAP_PATH):
		SSNEDiagnostics.log_warning("UiLocalizer", "Missing translation map: %s" % MAP_PATH)
		return
	var raw := FileAccess.get_file_as_string(MAP_PATH)
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		SSNEDiagnostics.log_error("UiLocalizer", "Invalid translation map: %s" % MAP_PATH)
		return
	_map = parsed
	SSNEDiagnostics.log_info("UiLocalizer", "Loaded %d English UI strings" % _map.size())


func _process(delta: float) -> void:
	_refresh_accum += delta
	if _refresh_accum < REFRESH_INTERVAL_SEC:
		return
	_refresh_accum = 0.0
	var count: int = get_tree().get_node_count()
	if count == _last_node_count:
		return
	_apply_all()


func _on_locale_changed(_new_locale: String) -> void:
	set_process(SSNELocalization.current_locale == "en")
	_apply_all()


func _on_scene_changed(_scene_path: String) -> void:
	_apply_all()


## Public entry point: translate and re-orient every Control of the running scene.
func _apply_all() -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var is_rtl: bool = RTL_LOCALES.has(SSNELocalization.current_locale)
	var translate: bool = SSNELocalization.current_locale == "en"
	_apply_node(root, is_rtl, translate)
	_last_node_count = get_tree().get_node_count()


func _apply_node(node: Node, is_rtl: bool, translate: bool) -> void:
	if node is Control:
		node.layout_direction = Control.LAYOUT_DIRECTION_RTL if is_rtl else Control.LAYOUT_DIRECTION_LTR
		if translate:
			_translate_control(node as Control)
	for child in node.get_children():
		_apply_node(child, is_rtl, translate)


func _translate_control(control: Control) -> void:
	if control is Label or control is Button or control is RichTextLabel or control is LinkButton:
		var current: String = str(control.get("text"))
		var translated := translate_text(current)
		if translated != current:
			control.set("text", translated)
	if control is LineEdit or control is TextEdit:
		var ph: String = str(control.get("placeholder_text"))
		var ph_tr := translate_text(ph)
		if ph_tr != ph:
			control.set("placeholder_text", ph_tr)
	var tip: String = control.tooltip_text
	if tip != "":
		control.tooltip_text = translate_text(tip)


## Converts one Persian string to English. Unknown strings come back unchanged.
func translate_text(source: String) -> String:
	if source.is_empty() or _map.is_empty():
		return source
	if _map.has(source):
		return str(_map[source])
	for rule in PREFIX_RULES:
		var fa: String = str(rule["fa"])
		if source.begins_with(fa):
			return str(rule["en"]) + source.substr(fa.length())
	return source


func get_mapped_string_count() -> int:
	return _map.size()
