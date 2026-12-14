extends Control
## Main Menu for Seven Seals — Book I: The First Seal (Milestone 1 Playable Build).
## Connects directly to Persis Starting Settlement (Chapter 1) for New Game & Continue (Save/Load).

const DIAGNOSTICS_PANEL_SCENE: PackedScene = preload("res://ui/diagnostics/diagnostics_panel.tscn")
const BOOK1_CH1_SCENE: String = "res://scenes/world/persis_starting_settlement.tscn"

var _title_label: Label
var _subtitle_label: Label
var _badge_label: Label
var _status_label: Label
var _btn_continue: Button
var _btn_new_game: Button
var _btn_settings: Button
var _btn_data: Button
var _btn_diagnostics: Button
var _btn_quit: Button

var _diagnostics_panel: CanvasLayer
var _settings_overlay: PanelContainer
var _settings_title: Label
var _lang_label: Label
var _btn_lang_fa: Button
var _btn_lang_en: Button
var _master_label: Label
var _master_slider: HSlider
var _music_label: Label
var _music_slider: HSlider
var _sfx_label: Label
var _sfx_slider: HSlider
var _scale_label: Label
var _scale_slider: HSlider
var _btn_settings_save: Button

var _data_overlay: PanelContainer
var _data_title: Label
var _data_text: RichTextLabel
var _btn_data_close: Button


func _ready() -> void:
	_build_ui()
	_diagnostics_panel = DIAGNOSTICS_PANEL_SCENE.instantiate()
	add_child(_diagnostics_panel)

	SSNEEventBus.locale_changed.connect(_on_locale_changed)
	_apply_translations()
	_refresh_status()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.09, 0.07, 0.06, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 56)
	margin.add_theme_constant_override("margin_bottom", 38)
	add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 14)
	margin.add_child(root_vbox)

	var header_box := VBoxContainer.new()
	header_box.add_theme_constant_override("separation", 6)
	root_vbox.add_child(header_box)

	var emblem_center := CenterContainer.new()
	header_box.add_child(emblem_center)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/items/itm_black_stone_ast_b1_080.png")
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.custom_minimum_size = Vector2(76, 76)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem_center.add_child(icon)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 40)
	header_box.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.add_theme_font_size_override("font_size", 17)
	header_box.add_child(_subtitle_label)

	_badge_label = Label.new()
	_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_badge_label.add_theme_font_size_override("font_size", 14)
	_badge_label.add_theme_color_override("font_color", Color(0.90, 0.77, 0.46, 1.0))
	header_box.add_child(_badge_label)

	var btn_box := VBoxContainer.new()
	btn_box.add_theme_constant_override("separation", 12)
	root_vbox.add_child(btn_box)

	_btn_new_game = _make_button(false)
	_btn_new_game.pressed.connect(_on_new_game_pressed)
	btn_box.add_child(_btn_new_game)

	_btn_continue = _make_button(not SSNEPlayerState.has_save_file())
	_btn_continue.pressed.connect(_on_continue_pressed)
	btn_box.add_child(_btn_continue)

	_btn_settings = _make_button(false)
	_btn_settings.pressed.connect(_open_settings)
	btn_box.add_child(_btn_settings)

	_btn_data = _make_button(false)
	_btn_data.pressed.connect(_open_data_inspector)
	btn_box.add_child(_btn_data)

	_btn_diagnostics = _make_button(false)
	_btn_diagnostics.pressed.connect(func() -> void: SSNEEventBus.diagnostics_visibility_requested.emit(true))
	btn_box.add_child(_btn_diagnostics)

	_btn_quit = _make_button(false)
	_btn_quit.pressed.connect(func() -> void: get_tree().quit())
	btn_box.add_child(_btn_quit)

	var spacer_bottom := Control.new()
	spacer_bottom.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(spacer_bottom)

	_status_label = Label.new()
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", 14)
	_status_label.add_theme_color_override("font_color", Color(0.70, 0.86, 0.72, 1.0))
	root_vbox.add_child(_status_label)

	_build_settings_overlay()
	_build_data_overlay()


func _make_button(is_disabled: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 62)
	b.disabled = is_disabled
	b.add_theme_font_size_override("font_size", 19)
	return b


func _on_new_game_pressed() -> void:
	SSNEPlayerState.reset_new_game()
	SSNEQuestSystem.reset_quests()
	SSNESceneFlow.change_scene(BOOK1_CH1_SCENE)


func _on_continue_pressed() -> void:
	if SSNEPlayerState.load_game():
		var target := SSNEPlayerState.current_scene_path if ResourceLoader.exists(SSNEPlayerState.current_scene_path) else BOOK1_CH1_SCENE
		SSNESceneFlow.change_scene(target)


func _build_settings_overlay() -> void:
	_settings_overlay = PanelContainer.new()
	_settings_overlay.visible = false
	_settings_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.offset_left = 24
	_settings_overlay.offset_right = -24
	_settings_overlay.offset_top = 80
	_settings_overlay.offset_bottom = -80
	add_child(_settings_overlay)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	_settings_overlay.add_child(vbox)

	_settings_title = Label.new()
	_settings_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_settings_title.add_theme_font_size_override("font_size", 26)
	vbox.add_child(_settings_title)

	_lang_label = Label.new()
	_lang_label.add_theme_font_size_override("font_size", 18)
	vbox.add_child(_lang_label)

	var lang_row := HBoxContainer.new()
	lang_row.add_theme_constant_override("separation", 12)
	vbox.add_child(lang_row)

	_btn_lang_fa = Button.new()
	_btn_lang_fa.custom_minimum_size = Vector2(0, 54)
	_btn_lang_fa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_lang_fa.pressed.connect(func() -> void: _select_locale("fa"))
	lang_row.add_child(_btn_lang_fa)

	_btn_lang_en = Button.new()
	_btn_lang_en.custom_minimum_size = Vector2(0, 54)
	_btn_lang_en.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_lang_en.pressed.connect(func() -> void: _select_locale("en"))
	lang_row.add_child(_btn_lang_en)

	_master_label = Label.new()
	vbox.add_child(_master_label)
	_master_slider = _make_slider(0.0, 1.0, 0.05)
	vbox.add_child(_master_slider)

	_music_label = Label.new()
	vbox.add_child(_music_label)
	_music_slider = _make_slider(0.0, 1.0, 0.05)
	vbox.add_child(_music_slider)

	_sfx_label = Label.new()
	vbox.add_child(_sfx_label)
	_sfx_slider = _make_slider(0.0, 1.0, 0.05)
	vbox.add_child(_sfx_slider)

	_scale_label = Label.new()
	vbox.add_child(_scale_label)
	_scale_slider = _make_slider(0.85, 1.35, 0.05)
	vbox.add_child(_scale_slider)

	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(fill)

	_btn_settings_save = Button.new()
	_btn_settings_save.custom_minimum_size = Vector2(0, 60)
	_btn_settings_save.add_theme_font_size_override("font_size", 20)
	_btn_settings_save.pressed.connect(_save_and_close_settings)
	vbox.add_child(_btn_settings_save)


func _make_slider(min_v: float, max_v: float, step_v: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = step_v
	s.custom_minimum_size = Vector2(0, 36)
	return s


func _build_data_overlay() -> void:
	_data_overlay = PanelContainer.new()
	_data_overlay.visible = false
	_data_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_data_overlay.offset_left = 24
	_data_overlay.offset_right = -24
	_data_overlay.offset_top = 80
	_data_overlay.offset_bottom = -80
	add_child(_data_overlay)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	_data_overlay.add_child(vbox)

	_data_title = Label.new()
	_data_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_data_title.add_theme_font_size_override("font_size", 24)
	vbox.add_child(_data_title)

	_data_text = RichTextLabel.new()
	_data_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_data_text.bbcode_enabled = false
	_data_text.add_theme_font_size_override("normal_font_size", 16)
	vbox.add_child(_data_text)

	_btn_data_close = Button.new()
	_btn_data_close.custom_minimum_size = Vector2(0, 58)
	_btn_data_close.pressed.connect(func() -> void: _data_overlay.visible = false)
	vbox.add_child(_btn_data_close)


func _apply_translations() -> void:
	var rtl_dir := Control.LAYOUT_DIRECTION_RTL if SSNELocalization.is_rtl() else Control.LAYOUT_DIRECTION_LTR
	layout_direction = rtl_dir

	_title_label.text = SSNELocalization.t("game.title", "هفت مُهر")
	_subtitle_label.text = SSNELocalization.t("game.subtitle")
	_badge_label.text = SSNELocalization.t("game.foundation_badge")
	_btn_new_game.text = SSNELocalization.t("menu.new_game")
	_btn_continue.text = SSNELocalization.t("menu.continue")
	_btn_settings.text = SSNELocalization.t("menu.settings")
	_btn_data.text = SSNELocalization.t("menu.book1_data")
	_btn_diagnostics.text = SSNELocalization.t("menu.diagnostics")
	_btn_quit.text = SSNELocalization.t("menu.quit")

	_settings_title.text = SSNELocalization.t("settings.title")
	_lang_label.text = SSNELocalization.t("settings.language")
	_btn_lang_fa.text = SSNELocalization.t("settings.lang_fa")
	_btn_lang_en.text = SSNELocalization.t("settings.lang_en")
	_master_label.text = SSNELocalization.t("settings.master_volume")
	_music_label.text = SSNELocalization.t("settings.music_volume")
	_sfx_label.text = SSNELocalization.t("settings.sfx_volume")
	_scale_label.text = SSNELocalization.t("settings.ui_scale")
	_btn_settings_save.text = SSNELocalization.t("settings.save_close")

	_data_title.text = SSNELocalization.t("data.title")
	_btn_data_close.text = SSNELocalization.t("data.close")
	_refresh_status()


func _refresh_status() -> void:
	var sum := SSNEContentData.get_summary()
	var tmpl := SSNELocalization.t("menu.status_line", "Book I: {book1} | Assets: {assets}")
	_status_label.text = tmpl.replace("{book1}", str(sum["book1_record_count"])).replace("{assets}", str(sum["asset_register_count"]))


func _open_settings() -> void:
	_master_slider.value = SSNESettings.current.master_volume
	_music_slider.value = SSNESettings.current.music_volume
	_sfx_slider.value = SSNESettings.current.sfx_volume
	_scale_slider.value = SSNESettings.current.ui_scale
	_settings_overlay.visible = true


func _select_locale(loc: String) -> void:
	SSNESettings.set_locale(loc)
	SSNELocalization.set_locale(loc)


func _save_and_close_settings() -> void:
	SSNESettings.current.master_volume = _master_slider.value
	SSNESettings.current.music_volume = _music_slider.value
	SSNESettings.current.sfx_volume = _sfx_slider.value
	SSNESettings.current.ui_scale = _scale_slider.value
	SSNESettings.save_settings()
	if SSNEAudio != null:
		SSNEAudio.refresh_volumes()
	_settings_overlay.visible = false


func _open_data_inspector() -> void:
	var sum := SSNEContentData.get_summary()
	var lines := PackedStringArray()
	lines.append("Book I Total Records: %d | Chapters: %d" % [int(sum["book1_record_count"]), SSNEQuestSystem.get_chapters().size()])
	lines.append("Asset Register Total: %d (37 PRODUCED & INTEGRATED | 359 NOT_PRODUCED)" % int(sum["asset_register_count"]))
	lines.append("")
	var domain_counts: Dictionary = sum.get("domain_counts", {})
	for k in domain_counts.keys():
		lines.append("- %s: %d" % [str(k), int(domain_counts[k])])
	_data_text.text = "\n".join(lines)
	_data_overlay.visible = true


func _on_locale_changed(_new_locale: String) -> void:
	_apply_translations()
