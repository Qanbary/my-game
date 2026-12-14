extends Node
## Lightweight scene transition service with smooth fade overlay & black-screen failsafe (Phase 01 / Hardened).

const FADE_DURATION_SEC: float = 0.22
const MAIN_MENU_FALLBACK: String = "res://scenes/menus/main_menu.tscn"

var current_scene_path: String = ""
var _is_transitioning: bool = false
var _overlay_layer: CanvasLayer
var _fade_rect: ColorRect
var _error_panel: PanelContainer
var _error_label: Label


func _ready() -> void:
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.layer = 100
	add_child(_overlay_layer)

	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0.05, 0.04, 0.03, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_layer.add_child(_fade_rect)

	_build_error_recovery_overlay()


func _build_error_recovery_overlay() -> void:
	_error_panel = PanelContainer.new()
	_error_panel.visible = false
	_error_panel.set_anchors_preset(Control.PRESET_CENTER)
	_error_panel.offset_left = -280
	_error_panel.offset_right = 280
	_error_panel.offset_top = -130
	_error_panel.offset_bottom = 130
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.07, 0.08, 0.96)
	sb.border_color = Color(0.95, 0.45, 0.35, 1.0)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	_error_panel.add_theme_stylebox_override("panel", sb)
	_overlay_layer.add_child(_error_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_error_panel.add_child(vb)

	var title := Label.new()
	title.text = "خطا در بارگذاری صحنه بازی"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(1.0, 0.80, 0.45, 1.0))
	vb.add_child(title)

	_error_label = Label.new()
	_error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_error_label.add_theme_font_size_override("font_size", 14)
	vb.add_child(_error_label)

	var btn := Button.new()
	btn.text = "بستن و بازگشت به منو"
	btn.custom_minimum_size = Vector2(0, 48)
	btn.pressed.connect(func() -> void:
		_error_panel.visible = false
		_reset_fade_overlay()
		if ResourceLoader.exists(MAIN_MENU_FALLBACK):
			get_tree().change_scene_to_file(MAIN_MENU_FALLBACK)
	)
	vb.add_child(btn)


func _reset_fade_overlay() -> void:
	if _fade_rect != null:
		_fade_rect.color.a = 0.0
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_is_transitioning = false


func _show_recovery_error(msg: String) -> void:
	_reset_fade_overlay()
	if _error_label != null:
		_error_label.text = msg
	if _error_panel != null:
		_error_panel.visible = true


func change_scene(scene_path: String) -> void:
	if _is_transitioning:
		SSNEDiagnostics.log_warning("SceneFlow", "Transition already in progress; ignoring request to %s" % scene_path)
		return
	if not ResourceLoader.exists(scene_path):
		var m_missing: String = "صحنه یافت نشد: %s" % scene_path
		SSNEDiagnostics.log_error("SceneFlow", m_missing)
		_show_recovery_error(m_missing)
		return

	_is_transitioning = true
	SSNEDiagnostics.log_info("SceneFlow", "Transition requested -> %s" % scene_path)
	if _error_panel != null:
		_error_panel.visible = false
	SSNEEventBus.scene_change_requested.emit(scene_path)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	# Black-screen watchdog: never leave fade overlay stuck opaque for more than 3.5s
	get_tree().create_timer(3.5).timeout.connect(func() -> void:
		if _is_transitioning and _fade_rect != null and _fade_rect.color.a > 0.5:
			SSNEDiagnostics.log_warning("SceneFlow", "Watchdog cleared stuck fade overlay for %s" % scene_path)
			_reset_fade_overlay()
	)

	var fade_in := create_tween()
	fade_in.tween_property(_fade_rect, "color:a", 1.0, FADE_DURATION_SEC)
	await fade_in.finished

	var loaded_res: Resource = ResourceLoader.load(scene_path)
	if not (loaded_res is PackedScene):
		var m_load: String = "بارگذاری فایل صحنه ناموفق بود:\n%s\nلطفاً تب Debugger -> Errors را بررسی کنید." % scene_path
		SSNEDiagnostics.log_error("SceneFlow", m_load)
		_show_recovery_error(m_load)
		return

	var err: Error = get_tree().change_scene_to_packed(loaded_res as PackedScene)
	if err != OK:
		var m_err: String = "خطا در تغییر صحنه (کد %d):\n%s" % [int(err), scene_path]
		SSNEDiagnostics.log_error("SceneFlow", m_err)
		_show_recovery_error(m_err)
		return

	# Wait for Godot's deferred scene swap to finish mounting (up to 6 frames)
	for _f in range(6):
		await get_tree().process_frame
		if get_tree().current_scene != null:
			break

	var mounted_scene: Node = get_tree().current_scene
	if mounted_scene == null:
		var m_null: String = "صحنه جدید روی صفحه سوار نشد:\n%s\nلطفاً تب Debugger -> Errors را بررسی کنید." % scene_path
		SSNEDiagnostics.log_error("SceneFlow", m_null)
		_show_recovery_error(m_null)
		return

	# Anti-Black-Screen Guard #1: Detect GDScript compile failure (Godot mounts bare Node with null script!)
	if mounted_scene.get_script() == null and scene_path != MAIN_MENU_FALLBACK:
		var m_scr: String = "اسکریپت صحنه به دلیل خطای کامپایل اجرا نشد:\n%s\n(برای جلوگیری از صفحه سیاه متوقف شد)" % scene_path
		SSNEDiagnostics.log_error("SceneFlow", m_scr)
		_show_recovery_error(m_scr)
		return

	# Anti-Black-Screen Guard #2: For 3D worlds, verify a live Camera3D actually activates
	if mounted_scene is Node3D:
		var cam_ok: bool = false
		for _cf in range(12):
			var vp: Viewport = get_viewport()
			if vp != null and vp.get_camera_3d() != null:
				cam_ok = true
				break
			await get_tree().process_frame
		if not cam_ok:
			var m_cam: String = "دوربین سه‌بعدی در صحنه فعال نشد (احتمال خطای اجرا در _ready):\n%s" % scene_path
			SSNEDiagnostics.log_error("SceneFlow", m_cam)
			_show_recovery_error(m_cam)
			return

	current_scene_path = scene_path
	SSNEDiagnostics.log_info("SceneFlow", "Switched scene to %s" % scene_path)
	SSNEEventBus.scene_changed.emit(scene_path)

	var fade_out := create_tween()
	fade_out.tween_property(_fade_rect, "color:a", 0.0, FADE_DURATION_SEC)
	await fade_out.finished

	_reset_fade_overlay()


func goto_scene(scene_path: String) -> void:
	change_scene(scene_path)
