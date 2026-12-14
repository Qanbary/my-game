extends Node2D
## Playable Phase 02 Test Courtyard (Ortho 3/4 2D + Y-Sort + Touch Joystick + Camera Bounds).
## All visual geometry is runtime-generated TEMP art (0 production PNGs on disk).

const MAIN_MENU_SCENE: String = "res://scenes/menus/main_menu.tscn"
const JOYSTICK_SCENE: PackedScene = preload("res://ui/controls/virtual_joystick.tscn")
const DIAGNOSTICS_SCENE: PackedScene = preload("res://ui/diagnostics/diagnostics_panel.tscn")

const WORLD_RECT := Rect2(0.0, 0.0, 1600.0, 1200.0)
const WALL_THICKNESS: float = 48.0

@onready var ground_layer: Node2D = $GroundLayer
@onready var ysort_world: Node2D = $YSortWorld
@onready var player: SSNEPlayerController = $YSortWorld/Player
@onready var ortho_camera: SSNEOrthoCamera2D = $OrthoCamera2D

var _hud_layer: CanvasLayer
var _joystick: SSNEVirtualJoystick
var _diagnostics_panel: CanvasLayer
var _status_label: Label
var _btn_back: Button
var _btn_diag: Button
var _btn_interact: Button
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_timer: float = 0.0
var _guide_overlay: PanelContainer


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ortho_camera.set_world_bounds(WORLD_RECT)
	ortho_camera.set_target(player)

	_build_ground_and_bounds()
	_spawn_ysort_pillars_and_walls()
	_spawn_interactables()
	_build_mobile_hud()

	player.nearby_interactable_changed.connect(_on_nearby_interactable_changed)
	SSNEEventBus.locale_changed.connect(_on_locale_changed)
	_apply_translations()
	SSNEDiagnostics.log_info("Phase02Map", "Playable Phase 02 Test Courtyard initialized (1600x1200, Y-Sort ON)")


func _process(delta: float) -> void:
	if _status_label != null and player != null:
		_status_label.text = "TEMP | 8-Dir | (%d, %d) | FPS: %d" % [
			int(player.global_position.x),
			int(player.global_position.y),
			Engine.get_frames_per_second(),
		]
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_panel != null:
			_toast_panel.visible = false


func _build_ground_and_bounds() -> void:
	# Nearest-neighbor TEMP sandstone courtyard grid
	var tile_img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var base_a := Color(0.24, 0.20, 0.16, 1.0)
	var base_b := Color(0.22, 0.18, 0.14, 1.0)
	var grout := Color(0.17, 0.14, 0.11, 1.0)
	for y in range(64):
		for x in range(64):
			var col := base_a if ((x / 32 + y / 32) % 2 == 0) else base_b
			if x == 0 or y == 0 or x == 32 or y == 32:
				col = grout
			tile_img.set_pixel(x, y, col)
	var tile_tex := ImageTexture.create_from_image(tile_img)

	var ground := TextureRect.new()
	ground.texture = tile_tex
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ground.stretch_mode = TextureRect.STRETCH_TILE
	ground.position = WORLD_RECT.position
	ground.size = WORLD_RECT.size
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(ground)

	# Central courtyard stone path cross (visual reference for movement speed & camera follow)
	var path_h := ColorRect.new()
	path_h.color = Color(0.32, 0.27, 0.20, 0.90)
	path_h.position = Vector2(120, 560)
	path_h.size = Vector2(1360, 120)
	path_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(path_h)

	var path_v := ColorRect.new()
	path_v.color = Color(0.32, 0.27, 0.20, 0.90)
	path_v.position = Vector2(740, 120)
	path_v.size = Vector2(120, 960)
	path_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(path_v)

	# Perimeter boundary walls (StaticBody2D)
	_add_boundary_wall(Rect2(0, 0, WORLD_RECT.size.x, WALL_THICKNESS))
	_add_boundary_wall(Rect2(0, WORLD_RECT.size.y - WALL_THICKNESS, WORLD_RECT.size.x, WALL_THICKNESS))
	_add_boundary_wall(Rect2(0, 0, WALL_THICKNESS, WORLD_RECT.size.y))
	_add_boundary_wall(Rect2(WORLD_RECT.size.x - WALL_THICKNESS, 0, WALL_THICKNESS, WORLD_RECT.size.y))


func _add_boundary_wall(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = rect.position + rect.size * 0.5
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)
	add_child(body)

	var vis := ColorRect.new()
	vis.color = Color(0.14, 0.11, 0.09, 1.0)
	vis.position = rect.position
	vis.size = rect.size
	vis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(vis)


func _spawn_ysort_pillars_and_walls() -> void:
	var pillar_tex := _make_temp_pillar_texture()
	var pillar_positions := [
		Vector2(480, 420), Vector2(640, 420), Vector2(960, 420), Vector2(1120, 420),
		Vector2(480, 780), Vector2(640, 780), Vector2(960, 780), Vector2(1120, 780),
		Vector2(300, 620), Vector2(1300, 620),
	]
	for pos in pillar_positions:
		var pillar := StaticBody2D.new()
		pillar.position = pos

		# Foot-anchored collision strictly at base (y = -6) so player can walk BEHIND upper column
		var col := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = Vector2(40, 22)
		col.shape = box
		col.position = Vector2(0, -6)
		pillar.add_child(col)

		var spr := Sprite2D.new()
		spr.texture = pillar_tex
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.scale = Vector2(2.0, 2.0)
		spr.offset = Vector2(0, -24)
		pillar.add_child(spr)

		ysort_world.add_child(pillar)

	# Two low courtyard stone blocks to verify wall sliding
	for block_pos in [Vector2(800, 320), Vector2(800, 900)]:
		var wall := StaticBody2D.new()
		wall.position = block_pos
		var col := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = Vector2(140, 28)
		col.shape = box
		col.position = Vector2(0, -8)
		wall.add_child(col)

		var rect_vis := ColorRect.new()
		rect_vis.color = Color(0.46, 0.39, 0.30, 1.0)
		rect_vis.position = Vector2(-70, -42)
		rect_vis.size = Vector2(140, 42)
		rect_vis.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wall.add_child(rect_vis)
		ysort_world.add_child(wall)


func _spawn_interactables() -> void:
	# 1. TEMP Black Stone Marker linked read-only to canonical ITM-FIC-001
	_create_interactable(
		Vector2(800, 470),
		"سنگ سیاه آزمایشی (TEMP)",
		"Black Stone Marker (TEMP)",
		"هفت خط فرسوده روی سنگ سیاه دیده می‌شود. (داده مرجع از SSNEContentData خوانده شد)",
		"Seven worn lines mark the dark stone. (Read from canonical SSNEContentData)",
		"ITM-FIC-001",
		Color(0.16, 0.16, 0.22, 1.0)
	)

	# 2. TEMP Waystone Marker linked read-only to CHR-FIC-001
	_create_interactable(
		Vector2(560, 620),
		"سنگ‌نوشته حیاط (TEMP)",
		"Courtyard Waystone (TEMP)",
		"یادداشت آزمایشی آذربد: مسیر حرکت، برخورد و ترتیب عمق (Y-Sort) فعال است.",
		"Azarbod test note: Movement, collision, and Y-Sort depth ordering are active.",
		"CHR-FIC-001",
		Color(0.56, 0.44, 0.24, 1.0)
	)


func _create_interactable(
	pos: Vector2,
	name_fa: String,
	name_en: String,
	msg_fa: String,
	msg_en: String,
	canon_id: String,
	tint: Color
) -> void:
	var holder := StaticBody2D.new()
	holder.position = pos

	var col := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(36, 22)
	col.shape = box
	col.position = Vector2(0, -6)
	holder.add_child(col)

	var body_vis := ColorRect.new()
	body_vis.color = tint
	body_vis.position = Vector2(-18, -44)
	body_vis.size = Vector2(36, 44)
	body_vis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(body_vis)

	var glow := ColorRect.new()
	glow.color = Color(0.95, 0.78, 0.32, 0.85)
	glow.position = Vector2(-6, -34)
	glow.size = Vector2(12, 12)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(glow)

	var tag := Label.new()
	tag.text = "TEMP"
	tag.position = Vector2(-20, -62)
	tag.add_theme_font_size_override("font_size", 11)
	tag.add_theme_color_override("font_color", Color(0.96, 0.84, 0.45, 0.9))
	holder.add_child(tag)

	var area := SSNEWorldInteractable.new()
	area.display_name_fa = name_fa
	area.display_name_en = name_en
	area.message_fa = msg_fa
	area.message_en = msg_en
	area.canonical_id = canon_id
	var sensor := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 44.0
	sensor.shape = circle
	area.add_child(sensor)
	holder.add_child(area)

	ysort_world.add_child(holder)


func _build_mobile_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 20
	add_child(_hud_layer)

	# Top Safe-Area bar (separate from movement controls)
	var top_margin := MarginContainer.new()
	top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_margin.add_theme_constant_override("margin_left", 16)
	top_margin.add_theme_constant_override("margin_right", 16)
	top_margin.add_theme_constant_override("margin_top", 44)
	_hud_layer.add_child(top_margin)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	top_margin.add_child(top_bar)

	_btn_back = Button.new()
	_btn_back.custom_minimum_size = Vector2(130, 52)
	_btn_back.pressed.connect(_on_back_pressed)
	top_bar.add_child(_btn_back)

	_status_label = Label.new()
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 14)
	top_bar.add_child(_status_label)

	_btn_diag = Button.new()
	_btn_diag.custom_minimum_size = Vector2(115, 52)
	_btn_diag.pressed.connect(func() -> void: SSNEEventBus.diagnostics_visibility_requested.emit(true))
	top_bar.add_child(_btn_diag)

	# Bottom-Left Virtual Joystick (Safe Area padded for S20 FE)
	_joystick = JOYSTICK_SCENE.instantiate() as SSNEVirtualJoystick
	_joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joystick.offset_left = 26
	_joystick.offset_bottom = -36
	_joystick.offset_right = 216
	_joystick.offset_top = -226
	_joystick.direction_changed.connect(_on_joystick_changed)
	_hud_layer.add_child(_joystick)

	# Bottom-Right Interact Touch Button (never overlaps joystick)
	_btn_interact = Button.new()
	_btn_interact.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_btn_interact.offset_left = -186
	_btn_interact.offset_right = -26
	_btn_interact.offset_top = -146
	_btn_interact.offset_bottom = -58
	_btn_interact.disabled = true
	_btn_interact.add_theme_font_size_override("font_size", 20)
	_btn_interact.pressed.connect(_on_interact_pressed)
	_hud_layer.add_child(_btn_interact)

	# Interaction feedback toast
	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.offset_left = -310
	_toast_panel.offset_right = 310
	_toast_panel.offset_top = 112
	_toast_panel.offset_bottom = 224
	_hud_layer.add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 17)
	_toast_panel.add_child(_toast_label)

	# Dismissible Persian instruction overlay
	_build_instruction_overlay()

	# Diagnostics overlay
	_diagnostics_panel = DIAGNOSTICS_SCENE.instantiate()
	add_child(_diagnostics_panel)


func _build_instruction_overlay() -> void:
	_guide_overlay = PanelContainer.new()
	_guide_overlay.set_anchors_preset(Control.PRESET_CENTER)
	_guide_overlay.offset_left = -310
	_guide_overlay.offset_right = 310
	_guide_overlay.offset_top = -180
	_guide_overlay.offset_bottom = 180
	_hud_layer.add_child(_guide_overlay)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	_guide_overlay.add_child(vbox)

	var title := Label.new()
	title.name = "GuideTitle"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	vbox.add_child(title)

	var body := Label.new()
	body.name = "GuideBody"
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_theme_font_size_override("font_size", 18)
	vbox.add_child(body)

	var dismiss_btn := Button.new()
	dismiss_btn.name = "GuideDismiss"
	dismiss_btn.custom_minimum_size = Vector2(0, 58)
	dismiss_btn.add_theme_font_size_override("font_size", 20)
	dismiss_btn.pressed.connect(func() -> void: _guide_overlay.visible = false)
	vbox.add_child(dismiss_btn)


func _apply_translations() -> void:
	_btn_back.text = SSNELocalization.t("p2.back_menu", "بازگشت به منو")
	_btn_diag.text = SSNELocalization.t("menu.diagnostics", "عیب‌یابی")
	_btn_interact.text = SSNELocalization.t("p2.interact", "تعامل")
	if _guide_overlay != null:
		var title := _guide_overlay.find_child("GuideTitle", true, false) as Label
		var body := _guide_overlay.find_child("GuideBody", true, false) as Label
		var btn := _guide_overlay.find_child("GuideDismiss", true, false) as Button
		if title:
			title.text = SSNELocalization.t("p2.guide_title")
		if body:
			body.text = SSNELocalization.t("p2.guide_body")
		if btn:
			btn.text = SSNELocalization.t("p2.guide_dismiss")


func _on_joystick_changed(_raw: Vector2, snapped_8dir: Vector2, strength: float) -> void:
	if player != null:
		player.set_touch_input(snapped_8dir, strength)


func _on_nearby_interactable_changed(interactable: Node) -> void:
	if _btn_interact == null:
		return
	if interactable != null and is_instance_valid(interactable):
		_btn_interact.disabled = false
		_btn_interact.text = SSNELocalization.t("p2.interact", "تعامل")
	else:
		_btn_interact.disabled = true


func _on_interact_pressed() -> void:
	var res := player.trigger_interact()
	if not res.is_empty():
		_toast_label.text = "%s\n%s" % [str(res.get("title", "")), str(res.get("body", ""))]
		_toast_panel.visible = true
		_toast_timer = 4.0


func _on_back_pressed() -> void:
	if _joystick != null:
		_joystick.reset()
	SSNESceneFlow.change_scene(MAIN_MENU_SCENE)


func _on_locale_changed(_new_locale: String) -> void:
	_apply_translations()


static func _make_temp_pillar_texture() -> ImageTexture:
	# 24x48 crisp nearest-neighbor TEMP stone pillar (foot anchored at bottom)
	var img := Image.create(24, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var stone_dark := Color(0.32, 0.27, 0.22, 1.0)
	var stone_mid := Color(0.54, 0.47, 0.38, 1.0)
	var stone_light := Color(0.70, 0.62, 0.50, 1.0)
	var cap_gold := Color(0.74, 0.58, 0.30, 1.0)

	# Capital (top)
	for y in range(2, 10):
		for x in range(2, 22):
			img.set_pixel(x, y, cap_gold if y < 5 else stone_light)
	# Fluted shaft
	for y in range(10, 40):
		for x in range(5, 19):
			var c := stone_mid
			if x == 5 or x == 18:
				c = stone_dark
			elif x == 8 or x == 12 or x == 15:
				c = stone_light
			img.set_pixel(x, y, c)
	# Pedestal base
	for y in range(40, 47):
		for x in range(3, 21):
			img.set_pixel(x, y, stone_dark if y >= 45 else stone_mid)
	return ImageTexture.create_from_image(img)
