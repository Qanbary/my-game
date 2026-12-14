extends Control
## Deterministic SSNE Boot Scene (Milestone 1 — Book I Production).
## Initializes settings, localization, canonical Book I JSON data, and Book I narrative/quest engine.

const MAIN_MENU_SCENE: String = "res://scenes/menus/main_menu.tscn"
const MIN_BOOT_DISPLAY_SEC: float = 0.55

var _title_label: Label
var _status_label: Label
var _detail_label: Label
var _progress_bar: ProgressBar
var _continue_btn: Button


func _ready() -> void:
	_build_ui()
	call_deferred("_run_boot_sequence")


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.06, 0.05, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(620, 0)
	vbox.add_theme_constant_override("separation", 18)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(vbox)

	var emblem_holder := CenterContainer.new()
	vbox.add_child(emblem_holder)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/items/itm_black_stone_ast_b1_080.png")
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.custom_minimum_size = Vector2(96, 96)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem_holder.add_child(icon)

	_title_label = Label.new()
	_title_label.text = "هفت مُهر — کتاب اول"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 34)
	vbox.add_child(_title_label)

	_status_label = Label.new()
	_status_label.text = "در حال راه‌اندازی هسته SSNE..."
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", 20)
	vbox.add_child(_status_label)

	_progress_bar = ProgressBar.new()
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	_progress_bar.value = 10.0
	_progress_bar.custom_minimum_size = Vector2(0, 24)
	vbox.add_child(_progress_bar)

	_detail_label = Label.new()
	_detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_label.add_theme_font_size_override("font_size", 15)
	vbox.add_child(_detail_label)

	_continue_btn = Button.new()
	_continue_btn.visible = false
	_continue_btn.custom_minimum_size = Vector2(0, 56)
	_continue_btn.pressed.connect(func() -> void: SSNESceneFlow.change_scene(MAIN_MENU_SCENE))
	vbox.add_child(_continue_btn)


func _run_boot_sequence() -> void:
	var renderer := RenderingServer.get_current_rendering_method()
	SSNEDiagnostics.log_info("Boot", "SSNE Milestone 1 startup begin (renderer=%s)" % renderer)

	_status_label.text = "بارگذاری تنظیمات..."
	_progress_bar.value = 25.0
	SSNESettings.load_settings()

	_status_label.text = "بارگذاری زبان فارسی و ساختار انگلیسی..."
	_progress_bar.value = 50.0
	var loc_ok := SSNELocalization.load_all_locales(SSNESettings.current.locale)
	_title_label.text = SSNELocalization.t("game.title", "هفت مُهر")

	_status_label.text = SSNELocalization.t("boot.loading_book1", "بارگذاری داده‌های مرجع کتاب اول...")
	_progress_bar.value = 75.0
	var data_ok := SSNEContentData.load_book1_data()
	SSNEQuestSystem.initialize_narrative()
	var summary := SSNEContentData.get_summary()

	_progress_bar.value = 100.0
	_detail_label.text = "Renderer: %s | Book I: %d | Assets: %d (6 Produced)" % [
		renderer,
		int(summary["book1_record_count"]),
		int(summary["asset_register_count"]),
	]

	if loc_ok and data_ok:
		_status_label.text = SSNELocalization.t("boot.ready", "آماده ورود به منوی اصلی...")
		await get_tree().create_timer(MIN_BOOT_DISPLAY_SEC).timeout
		SSNESceneFlow.change_scene(MAIN_MENU_SCENE)
	else:
		_status_label.text = SSNELocalization.t("boot.error_title", "خطا در راه‌اندازی هسته")
		_continue_btn.text = SSNELocalization.t("boot.continue_anyway", "ورود به منوی اصلی")
		_continue_btn.visible = true
