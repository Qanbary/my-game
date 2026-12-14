extends Node
## Lightweight Event Bus for Seven Seals Hybrid Engine (SSNE — Phase 01).
## Keep only genuinely cross-system signals here; avoid monolithic global coupling.

signal locale_changed(new_locale: String)
signal settings_changed(settings: SSNEGameSettings)
signal scene_change_requested(scene_path: String)
signal scene_changed(scene_path: String)
signal content_data_loaded(summary: Dictionary)
signal diagnostic_logged(entry: Dictionary)
signal diagnostics_visibility_requested(visible: bool)
