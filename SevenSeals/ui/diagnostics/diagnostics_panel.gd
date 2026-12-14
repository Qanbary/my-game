extends CanvasLayer
## In-game diagnostics and error reporting overlay for SSNE (Phase 01).

var _panel: PanelContainer
var _title_label: Label
var _metrics_label: Label
var _log_view: RichTextLabel
var _btn_test_warn: Button
var _btn_clear: Button
var _btn_close: Button
var _refresh_accum: float = 0.0


func _ready() -> void:
	_build_ui()
	visible = false
	SSNEEventBus.diagnostic_logged.connect(_on_diagnostic_logged)
	SSNEEventBus.locale_changed.connect(_on_locale_changed)
	SSNEEventBus.diagnostics_visibility_requested.connect(set_panel_visible)
	_apply_translations()
	_refresh_snapshot()


func _process(delta: float) -> void:
	if not visible:
		return
	_refresh_accum += delta
	if _refresh_accum >= 0.5:
		_refresh_accum = 0.0
		_refresh_snapshot()


func set_panel_visible(show_panel: bool) -> void:
	visible = show_panel
	if visible:
		_apply_translations()
		_refresh_snapshot()
		_rebuild_log_text()


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.03, 0.03, 0.04, 0.82)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 48)
	margin.add_theme_constant_override("margin_bottom", 36)
	add_child(margin)

	_panel = PanelContainer.new()
	margin.add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	_panel.add_child(vbox)

	_title_label = Label.new()
	_title_label.add_theme_font_size_override("font_size", 24)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_title_label)

	_metrics_label = Label.new()
	_metrics_label.add_theme_font_size_override("font_size", 16)
	_metrics_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_metrics_label)

	_log_view = RichTextLabel.new()
	_log_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_view.bbcode_enabled = false
	_log_view.scroll_following = true
	_log_view.add_theme_font_size_override("normal_font_size", 15)
	vbox.add_child(_log_view)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(actions)

	_btn_test_warn = Button.new()
	_btn_test_warn.custom_minimum_size = Vector2(0, 52)
	_btn_test_warn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_test_warn.pressed.connect(_on_test_warn_pressed)
	actions.add_child(_btn_test_warn)

	_btn_clear = Button.new()
	_btn_clear.custom_minimum_size = Vector2(0, 52)
	_btn_clear.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_clear.pressed.connect(_on_clear_pressed)
	actions.add_child(_btn_clear)

	_btn_close = Button.new()
	_btn_close.custom_minimum_size = Vector2(0, 52)
	_btn_close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_close.pressed.connect(func() -> void: set_panel_visible(false))
	actions.add_child(_btn_close)


func _apply_translations() -> void:
	_title_label.text = SSNELocalization.t("diag.title", "SSNE Diagnostics")
	_btn_test_warn.text = SSNELocalization.t("diag.test_warn", "Test Warning")
	_btn_clear.text = SSNELocalization.t("diag.clear", "Clear")
	_btn_close.text = SSNELocalization.t("diag.close", "Close")


func _refresh_snapshot() -> void:
	var snap := SSNEDiagnostics.get_runtime_snapshot()
	var data_sum := SSNEContentData.get_summary()
	_metrics_label.text = (
		"Godot: %s | Renderer: %s\n"
		+ "OS: %s | FPS: %s | Mem: %s MB (Peak %s MB)\n"
		+ "Book I Records: %d (%d domains) | Assets Registered: %d\n"
		+ "Errors: %d | Warnings: %d"
	) % [
		snap["godot_version"],
		snap["renderer"],
		snap["os"],
		str(snap["fps"]),
		str(snap["static_mem_mb"]),
		str(snap["peak_mem_mb"]),
		int(data_sum["book1_record_count"]),
		int(data_sum["book1_domain_count"]),
		int(data_sum["asset_register_count"]),
		int(snap["errors"]),
		int(snap["warnings"]),
	]


func _rebuild_log_text() -> void:
	var lines := PackedStringArray()
	for e in SSNEDiagnostics.get_entries():
		lines.append("[%s][%s][%s] %s" % [e["time"], e["level"], e["source"], e["message"]])
	_log_view.text = "\n".join(lines)


func _on_diagnostic_logged(_entry: Dictionary) -> void:
	if visible:
		_refresh_snapshot()
		_rebuild_log_text()


func _on_locale_changed(_new_locale: String) -> void:
	_apply_translations()


func _on_test_warn_pressed() -> void:
	SSNEDiagnostics.log_warning("DiagnosticsUI", "Manual diagnostic warning check triggered by owner.")


func _on_clear_pressed() -> void:
	SSNEDiagnostics.clear_logs()
	_refresh_snapshot()
	_rebuild_log_text()
