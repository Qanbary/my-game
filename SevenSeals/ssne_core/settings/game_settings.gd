class_name SSNEGameSettings
extends Resource
## Central configuration resource for Seven Seals (SSNE — Phase 01).

const DEFAULT_LOCALE: String = "fa"
const SUPPORTED_LOCALES: PackedStringArray = ["fa", "en"]

@export var locale: String = DEFAULT_LOCALE
@export_range(0.0, 1.0, 0.05) var master_volume: float = 0.85
@export_range(0.0, 1.0, 0.05) var music_volume: float = 0.70
@export_range(0.0, 1.0, 0.05) var sfx_volume: float = 0.85
@export_range(0.85, 1.35, 0.05) var ui_scale: float = 1.0
@export var show_diagnostics_on_start: bool = false


func sanitize() -> void:
	if not SUPPORTED_LOCALES.has(locale):
		locale = DEFAULT_LOCALE
	master_volume = clampf(master_volume, 0.0, 1.0)
	music_volume = clampf(music_volume, 0.0, 1.0)
	sfx_volume = clampf(sfx_volume, 0.0, 1.0)
	ui_scale = clampf(ui_scale, 0.85, 1.35)
