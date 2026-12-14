extends Control
## Main Menu for Seven Seals — Book I: The First Seal (Milestone 1 Playable Build).
## Connects directly to Persis Starting Settlement (Chapter 1) for New Game & Continue (Save/Load).

const DIAGNOSTICS_PANEL_SCENE: PackedScene = preload("res://ui/diagnostics/diagnostics_panel.tscn")
const BOOK1_CH1_SCENE: String = "res://scenes/world/chenar_village.tscn"
const LEGACY_PERSIS_SCENE: String = "res://scenes/world/persis_starting_settlement.tscn"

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
	bg.color = Color(0.05, 0.05, 0.08, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	if ResourceLoader.exists("res://assets/environments/cin_opening_storyboard_ast_b1_393.png"):
		var key_art := TextureRect.new()
		key_art.texture = load("res://assets/environments/cin_opening_storyboard_ast_b1_393.png") as Texture2D
		key_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		key_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		key_art.set_anchors_preset(Control.PRESET_FULL_RECT)
		key_art.modulate = Color(0.92, 0.90, 0.88, 1.0)
		key_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(key_art)

		var scrim := ColorRect.new()
		scrim.color = Color(0.04, 0.05, 0.08, 0.56)
		scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
		scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(scrim)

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
	_title_label.add_theme_font_size_override("font_size", 42)
	_title_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.54, 1.0))
	_title_label.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.03, 0.96))
	_title_label.add_theme_constant_override("outline_size", 6)
	header_box.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.add_theme_font_size_override("font_size", 18)
	_subtitle_label.add_theme_color_override("font_color", Color(0.95, 0.94, 0.90, 1.0))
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

	var btn_chenar := _make_button(false, true)
	btn_chenar.text = "ورود مستقیم به روستای چنار (نقشه جدید زاگرس)"
	btn_chenar.pressed.connect(func() -> void:
		SSNESceneFlow.change_scene(BOOK1_CH1_SCENE)
	)
	btn_box.add_child(btn_chenar)

	_btn_new_game = _make_button(false, true)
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


func _make_style(bg: Color, border: Color, bw: int = 2, radius: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


func _make_button(is_disabled: bool, is_primary: bool = false) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 64)
	b.disabled = is_disabled
	b.add_theme_font_size_override("font_size", 20)
	var bg_col: Color = Color(0.68, 0.44, 0.10, 1.0) if is_primary else Color(0.14, 0.20, 0.30, 0.98)
	var bd_col: Color = Color(1.0, 0.88, 0.48, 1.0) if is_primary else Color(0.84, 0.67, 0.34, 0.95)
	b.add_theme_stylebox_override("normal", _make_style(bg_col, bd_col, 2, 12))
	b.add_theme_stylebox_override("hover", _make_style(bg_col.lightened(0.14), Color(1.0, 0.92, 0.60, 1.0), 2, 12))
	b.add_theme_stylebox_override("pressed", _make_style(bg_col.darkened(0.15), bd_col, 2, 12))
	b.add_theme_stylebox_override("disabled", _make_style(Color(0.16, 0.17, 0.20, 0.65), Color(0.35, 0.37, 0.42, 0.65), 1, 12))
	b.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.57, 0.62, 0.85))
	return b


func _make_menu_btn(text_label: String, bg_col: Color, bd_col: Color, font_sz: int = 16) -> Button:
	var b := Button.new()
	b.text = text_label
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_stylebox_override("normal", _make_style(bg_col, bd_col, 2, 12))
	b.add_theme_stylebox_override("hover", _make_style(bg_col.lightened(0.14), bd_col.lightened(0.14), 2, 12))
	b.add_theme_stylebox_override("pressed", _make_style(bg_col.darkened(0.15), bd_col, 2, 12))
	b.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
	return b


func _on_new_game_pressed() -> void:
	_open_origin_and_prologue_overlay()


func _open_origin_and_prologue_overlay() -> void:
	var existing: Node = get_node_or_null("OriginPrologueOverlay")
	if existing != null:
		existing.queue_free()

	var overlay := PanelContainer.new()
	overlay.name = "OriginPrologueOverlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.offset_left = 18
	overlay.offset_right = -18
	overlay.offset_top = 48
	overlay.offset_bottom = -42
	overlay.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.08, 0.13, 0.98), Color(0.92, 0.74, 0.36, 1.0), 3, 14))
	add_child(overlay)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	overlay.add_child(sc)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 12)
	sc.add_child(vb)

	var hdr := Label.new()
	hdr.text = "کتاب اول: نخستین مُهر — پارس، حدود ۵۰۰ پیش از میلاد"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr.add_theme_font_size_override("font_size", 21)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.89, 0.52, 1.0))
	vb.add_child(hdr)

	var verse := Label.new()
	verse.text = "«پیش از آنکه نخستین شاه بر تخت بنشیند، زمین نام خود را می‌دانست.\nکوه‌ها آنان‌را که از دامنه‌شان گذشتند به یاد داشتند و سنگ‌ها آنچه را بر آن‌ها نگاشته شد.\nآنگاه نام‌ها ناپدید شدند — نه نام شاهان، بلکه نام کسانی که نباید هرگز فراموش می‌شدند.\nدر پارس، مردی سنگی بی‌نوشته یافت که هفت نام در دل آن پنهان بود...»\n[FICTION — آغازنامه کتاب اول]"
	verse.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	verse.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	verse.add_theme_font_size_override("font_size", 15)
	verse.add_theme_color_override("font_color", Color(0.93, 0.90, 0.82, 1.0))
	vb.add_child(verse)

	var orig_hdr := Label.new()
	orig_hdr.text = "پیشینه و خاستگاه تربیتی شخصیت خود را برگزینید (مهارت آموختنی، بدون برتری ذاتی):"
	orig_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	orig_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	orig_hdr.add_theme_font_size_override("font_size", 15)
	orig_hdr.add_theme_color_override("font_color", Color(0.68, 0.90, 1.0, 1.0))
	vb.add_child(orig_hdr)

	var origins: Array = [
		{"id": "ORG-SCRIBE", "title": "کاتب کاروان پارس", "desc": "آشنا به لوح‌های گِلی و خط دیوانی | هدیه شروع: ۲ لوح گِلی + ۱۵ سیگلوس", "item": "MAT-CLAY-TABLET", "qty": 2, "sig": 15},
		{"id": "ORG-HERDER", "title": "دامدار کوهپایه زاگرس", "desc": "آشنا به راه‌های کوهستانی و ردگیری | هدیه شروع: ۲ چرم دباغی + گیاه کوهی", "item": "MAT-LEATHER-STRAP", "qty": 2, "sig": 10},
		{"id": "ORG-SMITH", "title": "شاگرد برنزگر شوش", "desc": "آشنا به ابزار و مرمت سلاح | هدیه شروع: ۲ شمش برنز + ۱۵ سیگلوس", "item": "MAT-BRONZE-INGOT", "qty": 2, "sig": 15},
		{"id": "ORG-QANAT", "title": "نگهبان قنات و آب پارس", "desc": "آشنا به مدیریت آب و روابط محلی | هدیه شروع: ۲ گیاه دارویی + ۲۰ سیگلوس", "item": "MAT-MOUNTAIN-HERB", "qty": 2, "sig": 20},
	]

	for og in origins:
		var od: Dictionary = og as Dictionary
		var b := _make_menu_btn(str(od["title"]) + "\n" + str(od["desc"]), Color(0.11, 0.18, 0.30, 0.96), Color(0.90, 0.72, 0.34, 1.0), 15)
		b.custom_minimum_size = Vector2(0, 66)
		var itm_id: String = str(od["item"])
		var itm_qty: int = int(od["qty"])
		var bonus_sig: int = int(od["sig"])
		b.pressed.connect(func() -> void:
			SSNEPlayerState.reset_new_game()
			SSNEQuestSystem.reset_quests()
			SSNEPlayerState.add_item(itm_id, itm_qty)
			SSNEPlayerState.add_siglos(bonus_sig)
			overlay.queue_free()
			SSNESceneFlow.change_scene(BOOK1_CH1_SCENE)
		)
		vb.add_child(b)

	var back_b := _make_menu_btn("بازگشت به منو", Color(0.45, 0.12, 0.14, 0.96), Color(0.96, 0.56, 0.56, 1.0), 16)
	back_b.custom_minimum_size = Vector2(0, 50)
	back_b.pressed.connect(func() -> void: overlay.queue_free())
	vb.add_child(back_b)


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
	_settings_overlay.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.11, 0.17, 0.98), Color(0.90, 0.72, 0.34, 1.0), 3, 14))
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
	_data_overlay.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.11, 0.17, 0.98), Color(0.90, 0.72, 0.34, 1.0), 3, 14))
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
