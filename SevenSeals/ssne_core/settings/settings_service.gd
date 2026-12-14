extends Node
## Central settings loader/saver persisting to user://ssne_settings.cfg (Phase 01).

const SETTINGS_PATH: String = "user://ssne_settings.cfg"
const SECTION_GENERAL: String = "general"
const SECTION_AUDIO: String = "audio"

var current: SSNEGameSettings = SSNEGameSettings.new()
var is_loaded: bool = false


func load_settings() -> bool:
	current = SSNEGameSettings.new()
	var cfg := ConfigFile.new()
	var err := cfg.load(SETTINGS_PATH)
	if err == OK:
		current.locale = str(cfg.get_value(SECTION_GENERAL, "locale", SSNEGameSettings.DEFAULT_LOCALE))
		current.ui_scale = float(cfg.get_value(SECTION_GENERAL, "ui_scale", 1.0))
		current.show_diagnostics_on_start = bool(cfg.get_value(SECTION_GENERAL, "show_diagnostics_on_start", false))
		current.master_volume = float(cfg.get_value(SECTION_AUDIO, "master_volume", 0.85))
		current.music_volume = float(cfg.get_value(SECTION_AUDIO, "music_volume", 0.70))
		current.sfx_volume = float(cfg.get_value(SECTION_AUDIO, "sfx_volume", 0.85))
		current.sanitize()
		is_loaded = true
		SSNEDiagnostics.log_info("Settings", "Loaded settings from %s (locale=%s)" % [SETTINGS_PATH, current.locale])
	elif err == ERR_FILE_NOT_FOUND:
		current.sanitize()
		is_loaded = true
		SSNEDiagnostics.log_info("Settings", "No saved settings file yet; using defaults (locale=%s)" % current.locale)
	else:
		current.sanitize()
		is_loaded = true
		SSNEDiagnostics.log_warning("Settings", "Could not read %s (err=%d); fell back to defaults" % [SETTINGS_PATH, err])

	apply_audio_settings()
	apply_ui_scale()
	SSNEEventBus.settings_changed.emit(current)
	return true


func save_settings() -> bool:
	current.sanitize()
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION_GENERAL, "locale", current.locale)
	cfg.set_value(SECTION_GENERAL, "ui_scale", current.ui_scale)
	cfg.set_value(SECTION_GENERAL, "show_diagnostics_on_start", current.show_diagnostics_on_start)
	cfg.set_value(SECTION_AUDIO, "master_volume", current.master_volume)
	cfg.set_value(SECTION_AUDIO, "music_volume", current.music_volume)
	cfg.set_value(SECTION_AUDIO, "sfx_volume", current.sfx_volume)

	var err := cfg.save(SETTINGS_PATH)
	if err != OK:
		SSNEDiagnostics.log_error("Settings", "Failed to save settings to %s (err=%d)" % [SETTINGS_PATH, err])
		return false

	apply_audio_settings()
	apply_ui_scale()
	SSNEDiagnostics.log_info("Settings", "Saved settings (locale=%s, ui_scale=%.2f)" % [current.locale, current.ui_scale])
	SSNEEventBus.settings_changed.emit(current)
	return true


func set_locale(new_locale: String) -> void:
	if not SSNEGameSettings.SUPPORTED_LOCALES.has(new_locale):
		SSNEDiagnostics.log_warning("Settings", "Unsupported locale requested: %s" % new_locale)
		return
	current.locale = new_locale
	save_settings()


func apply_ui_scale() -> void:
	# The UI scale slider was saved but never applied; drive the window content scale.
	var win: Window = get_window()
	if win != null:
		win.content_scale_factor = clampf(current.ui_scale, 0.85, 1.35)


func apply_audio_settings() -> void:
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_volume_db(master_idx, linear_to_db(maxf(current.master_volume, 0.0001)))
		AudioServer.set_bus_mute(master_idx, current.master_volume <= 0.001)
