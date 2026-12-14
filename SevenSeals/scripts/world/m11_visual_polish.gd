class_name SSNEM11VisualPolish
extends Node
## M11 Commercial Polish, 2.5D Depth, Atmosphere, Combat Juice & Android UX Layer.
## Implements Seven_Seals_Android_Production_Pack_v1.0 standards across all 7 Book I scenes:
## - 2.5D Ground Contact Shadows on all NPCs, enemies, and buildings (03_CAMERA_MOVEMENT_AND_WORLD_SCALE.md)
## - Readable Obsidian-Gold Pill Nameplates on floating labels (08_ANDROID_UX_TOUCH_CONTROLS_HUD.md)
## - Persis Achaemenid Fire Braziers with flickering warm glow + Cypress groves + sunlit dust motes
## - Top-Center Dynamic Target Enemy/Boss Health Bar (08 §4)
## - Live Corner Minimap / Radar (08 §2)
## - Floating Damage Numbers & Impact Spark Bursts (05_GAMEPLAY_COMBAT_CLASSES_PROGRESSION.md)

const BRAZIER_TEX_PATH: String = "res://assets/environments/env_fire_brazier_m11.png"
const CYPRESS_TEX_PATH: String = "res://assets/environments/env_cypress_tree.png"

var _scene_root: Node
var _region_key: String = "persis"
var _player_node: Node2D
var _target_panel: PanelContainer
var _target_name_lbl: Label
var _target_hp_bar: ProgressBar
var _target_hp_lbl: Label
var _minimap_canvas: Control
var _dust_nodes: Array[Dictionary] = []
var _brazier_glows: Array[Polygon2D] = []
var _time_acc: float = 0.0


static func attach_to_scene(scene_root: Node, region_key: String, player_node: Node = null) -> void:
	if scene_root == null or scene_root.has_node("M11PolishController"):
		return
	var ctrl := SSNEM11VisualPolish.new()
	ctrl.name = "M11PolishController"
	ctrl._scene_root = scene_root
	ctrl._region_key = region_key
	if player_node is Node2D:
		ctrl._player_node = player_node as Node2D
	scene_root.add_child(ctrl)


static func spawn_damage_number(anchor_node: Node, world_pos: Vector2, text_val: String, col: Color = Color(1.0, 0.96, 0.84, 1.0), is_crit: bool = false) -> void:
	if anchor_node == null or not is_instance_valid(anchor_node):
		return
	var root_scene: Node = anchor_node.get_tree().current_scene
	if root_scene == null:
		return
	var lbl := Label.new()
	lbl.text = text_val
	lbl.z_index = 90
	lbl.add_theme_font_size_override("font_size", 24 if is_crit else 18)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.03, 1.0))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.global_position = world_pos + Vector2(randf_range(-16.0, 16.0), -62.0)
	root_scene.add_child(lbl)
	var tw := lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "global_position:y", lbl.global_position.y - (44.0 if is_crit else 32.0), 0.72).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.72).set_delay(0.18)
	tw.chain().tween_callback(lbl.queue_free)


static func spawn_hit_sparks(anchor_node: Node, world_pos: Vector2, col: Color = Color(1.0, 0.84, 0.36, 1.0)) -> void:
	if anchor_node == null or not is_instance_valid(anchor_node):
		return
	var root_scene: Node = anchor_node.get_tree().current_scene
	if root_scene == null:
		return
	for i in range(6):
		var sp := Polygon2D.new()
		sp.polygon = PackedVector2Array([Vector2(-3, 0), Vector2(0, -3), Vector2(3, 0), Vector2(0, 3)])
		sp.color = col
		sp.z_index = 85
		sp.global_position = world_pos + Vector2(0, -28)
		root_scene.add_child(sp)
		var ang: float = (float(i) / 6.0) * TAU + randf_range(-0.3, 0.3)
		var dist: float = randf_range(24.0, 48.0)
		var dest: Vector2 = sp.global_position + Vector2(cos(ang) * dist, sin(ang) * dist)
		var tw := sp.create_tween()
		tw.set_parallel(true)
		tw.tween_property(sp, "global_position", dest, 0.24).set_ease(Tween.EASE_OUT)
		tw.tween_property(sp, "modulate:a", 0.0, 0.24)
		tw.chain().tween_callback(sp.queue_free)


func _ready() -> void:
	call_deferred("_apply_full_polish")


func _apply_full_polish() -> void:
	if _scene_root == null or not is_instance_valid(_scene_root):
		return
	_polish_world_entities(_scene_root)
	_decorate_region_atmosphere()
	_build_target_bar_and_minimap()
	_fix_legacy_hud_bars()


func _polish_world_entities(node: Node) -> void:
	for child in node.get_children():
		if child is Area2D or child is CharacterBody2D or child is StaticBody2D:
			var n2d: Node2D = child as Node2D
			if not n2d.is_in_group("player") and n2d.name != "OrthoCamera2D":
				var has_sprite: bool = false
				for sub in n2d.get_children():
					if sub is Sprite2D:
						has_sprite = true
					elif sub is Label:
						_style_world_nameplate(sub as Label)
				if has_sprite and not n2d.has_node("M11ContactShadow"):
					_add_contact_shadow(n2d, 38.0 if child is StaticBody2D else 22.0)
		if child.get_child_count() > 0 and not (child is CanvasLayer):
			_polish_world_entities(child)


func _add_contact_shadow(target: Node2D, rx: float) -> void:
	var sh := Polygon2D.new()
	sh.name = "M11ContactShadow"
	var pts := PackedVector2Array()
	var ry: float = rx * 0.42
	for i in range(16):
		var a: float = (float(i) / 16.0) * TAU
		pts.append(Vector2(cos(a) * rx, sin(a) * ry))
	sh.polygon = pts
	sh.color = Color(0.05, 0.03, 0.02, 0.40)
	sh.position = Vector2(0, 38.0 if rx > 30.0 else 30.0)
	sh.z_index = -1
	target.add_child(sh)


func _style_world_nameplate(lbl: Label) -> void:
	if lbl.has_meta("m11_styled"):
		return
	lbl.set_meta("m11_styled", true)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.13, 0.84)
	sb.border_color = Color(0.84, 0.68, 0.34, 0.72)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	lbl.add_theme_stylebox_override("normal", sb)
	lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.05, 1.0))
	lbl.add_theme_constant_override("outline_size", 2)
	lbl.z_index = 25


func _decorate_region_atmosphere() -> void:
	var decor := Node2D.new()
	decor.name = "M11AtmosphereDecor"
	_scene_root.add_child(decor)

	# Spawn ceremonial Achaemenid Fire Braziers with flickering warm glow in Persis & Court
	var brazier_positions: Array = []
	if _region_key == "persis":
		brazier_positions = [Vector2(760, 740), Vector2(1160, 740), Vector2(820, 520), Vector2(1100, 520)]
	elif _region_key == "royal_court":
		brazier_positions = [Vector2(760, 620), Vector2(1160, 620)]
	elif _region_key == "royal_road":
		brazier_positions = [Vector2(860, 640), Vector2(1140, 640)]

	if ResourceLoader.exists(BRAZIER_TEX_PATH):
		var btex: Texture2D = load(BRAZIER_TEX_PATH)
		for bp in brazier_positions:
			var bpos: Vector2 = bp as Vector2
			var holder := Node2D.new()
			holder.position = bpos
			var glow := Polygon2D.new()
			var gpts := PackedVector2Array()
			for i in range(18):
				var a: float = (float(i) / 18.0) * TAU
				gpts.append(Vector2(cos(a) * 64.0, sin(a) * 44.0))
			glow.polygon = gpts
			glow.color = Color(1.0, 0.68, 0.22, 0.16)
			glow.z_index = -2
			holder.add_child(glow)
			_brazier_glows.append(glow)

			_add_contact_shadow(holder, 24.0)

			var sp := Sprite2D.new()
			sp.texture = btex
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sp.scale = Vector2(0.68, 0.68)
			sp.offset = Vector2(0, -18)
			holder.add_child(sp)
			decor.add_child(holder)

	# Lush Cypress & Pomegranate groves framing Persis courtyard perimeter
	if _region_key == "persis" and ResourceLoader.exists(CYPRESS_TEX_PATH):
		var ctex: Texture2D = load(CYPRESS_TEX_PATH)
		var tree_spots: Array = [
			Vector2(340, 510), Vector2(650, 390), Vector2(1280, 390),
			Vector2(1660, 520), Vector2(360, 1040), Vector2(1680, 1080)
		]
		for tp in tree_spots:
			var tpos: Vector2 = tp as Vector2
			var th := Node2D.new()
			th.position = tpos
			_add_contact_shadow(th, 36.0)
			var tsp := Sprite2D.new()
			tsp.texture = ctex
			tsp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tsp.scale = Vector2(0.84, 0.84)
			tsp.offset = Vector2(0, -52)
			th.add_child(tsp)
			decor.add_child(th)

	# Sunlit golden dust motes drifting across the region
	var dust_layer := Node2D.new()
	dust_layer.name = "M11SunlitDust"
	dust_layer.z_index = 40
	decor.add_child(dust_layer)
	for k in range(22):
		var mote := Polygon2D.new()
		mote.polygon = PackedVector2Array([Vector2(-2, -2), Vector2(2, -2), Vector2(2, 2), Vector2(-2, 2)])
		mote.color = Color(1.0, 0.93, 0.68, randf_range(0.18, 0.42))
		var base_p: Vector2 = Vector2(randf_range(350.0, 1750.0), randf_range(380.0, 1250.0))
		mote.position = base_p
		dust_layer.add_child(mote)
		_dust_nodes.append({"node": mote, "base": base_p, "spd": randf_range(0.6, 1.4), "ph": randf_range(0.0, TAU)})


func _build_target_bar_and_minimap() -> void:
	var layer := CanvasLayer.new()
	layer.name = "M11CombatAndMapHUD"
	layer.layer = 28
	_scene_root.add_child(layer)

	var root_ctrl := Control.new()
	root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.layout_direction = Control.LAYOUT_DIRECTION_LTR
	layer.add_child(root_ctrl)

	# Top-Center Target Enemy/Boss Health Bar (08_ANDROID_UX_TOUCH_CONTROLS_HUD.md §4)
	_target_panel = PanelContainer.new()
	_target_panel.visible = false
	_target_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_panel.anchor_left = 0.5
	_target_panel.anchor_right = 0.5
	_target_panel.anchor_top = 0.0
	_target_panel.anchor_bottom = 0.0
	_target_panel.offset_left = -170
	_target_panel.offset_right = 170
	_target_panel.offset_top = 258
	_target_panel.offset_bottom = 316
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.10, 0.06, 0.07, 0.92)
	tsb.border_color = Color(0.92, 0.42, 0.32, 0.95)
	tsb.set_border_width_all(2)
	tsb.set_corner_radius_all(10)
	tsb.content_margin_left = 10
	tsb.content_margin_right = 10
	tsb.content_margin_top = 6
	tsb.content_margin_bottom = 6
	_target_panel.add_theme_stylebox_override("panel", tsb)
	root_ctrl.add_child(_target_panel)

	var tvb := VBoxContainer.new()
	tvb.add_theme_constant_override("separation", 4)
	_target_panel.add_child(tvb)

	var thb := HBoxContainer.new()
	_target_name_lbl = Label.new()
	_target_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_target_name_lbl.add_theme_font_size_override("font_size", 14)
	_target_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.56, 1.0))
	thb.add_child(_target_name_lbl)

	_target_hp_lbl = Label.new()
	_target_hp_lbl.add_theme_font_size_override("font_size", 13)
	_target_hp_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.74, 1.0))
	thb.add_child(_target_hp_lbl)
	tvb.add_child(thb)

	_target_hp_bar = ProgressBar.new()
	_target_hp_bar.custom_minimum_size = Vector2(0, 12)
	_target_hp_bar.show_percentage = false
	_style_progress_bar(_target_hp_bar, Color(0.84, 0.18, 0.18, 1.0), Color(0.20, 0.09, 0.10, 1.0))
	tvb.add_child(_target_hp_bar)

	# Compact Live Radar Minimap (Top-Left below top HUD, LTR locked)
	var map_frame := PanelContainer.new()
	map_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_frame.anchor_left = 0.0
	map_frame.anchor_right = 0.0
	map_frame.anchor_top = 0.0
	map_frame.anchor_bottom = 0.0
	map_frame.offset_left = 14
	map_frame.offset_right = 122
	map_frame.offset_top = 196
	map_frame.offset_bottom = 304
	var msb := StyleBoxFlat.new()
	msb.bg_color = Color(0.06, 0.09, 0.14, 0.86)
	msb.border_color = Color(0.90, 0.72, 0.34, 0.92)
	msb.set_border_width_all(2)
	msb.set_corner_radius_all(12)
	map_frame.add_theme_stylebox_override("panel", msb)
	root_ctrl.add_child(map_frame)

	_minimap_canvas = Control.new()
	_minimap_canvas.custom_minimum_size = Vector2(100, 100)
	_minimap_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_canvas.draw.connect(_draw_minimap)
	map_frame.add_child(_minimap_canvas)


func _fix_legacy_hud_bars() -> void:
	# Style any flat default grey ProgressBars in the scene's HUD (HP crimson, Stamina emerald-gold)
	# and prevent M5 top icons from overlapping quest banner text!
	for child in _scene_root.get_children():
		if child is CanvasLayer and child.name != "M11CombatAndMapHUD" and child.name != "M6HubTopLayer":
			var bars_found: Array[ProgressBar] = []
			_collect_progress_bars(child, bars_found)
			if bars_found.size() >= 1:
				_style_progress_bar(bars_found[0], Color(0.82, 0.18, 0.20, 1.0), Color(0.18, 0.08, 0.10, 0.95))
			if bars_found.size() >= 2:
				_style_progress_bar(bars_found[1], Color(0.20, 0.68, 0.42, 1.0), Color(0.08, 0.16, 0.12, 0.95))
			# Hide legacy overlapping M5TopStatusRow if present (its info is already cleanly in M6 Hub & Status Card)
			var legacy_m5: Node = child.find_child("M5TopStatusRow", true, false)
			if legacy_m5 is Control:
				(legacy_m5 as Control).visible = false


func _collect_progress_bars(node: Node, out_list: Array[ProgressBar]) -> void:
	for c in node.get_children():
		if c is ProgressBar:
			out_list.append(c as ProgressBar)
		if c.get_child_count() > 0:
			_collect_progress_bars(c, out_list)


func _style_progress_bar(bar: ProgressBar, fill_col: Color, bg_col: Color) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = bg_col
	bg.border_color = Color(0.82, 0.68, 0.36, 0.72)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(5)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_col
	fg.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)


func _process(delta: float) -> void:
	_time_acc += delta

	# Flicker bronze fire braziers
	for idx in range(_brazier_glows.size()):
		var g: Polygon2D = _brazier_glows[idx]
		if is_instance_valid(g):
			var fl: float = 0.14 + sin(_time_acc * 7.5 + float(idx) * 1.9) * 0.04
			g.color.a = fl
			var sc: float = 0.96 + sin(_time_acc * 5.2 + float(idx)) * 0.05
			g.scale = Vector2(sc, sc)

	# Drift golden dust motes
	for item in _dust_nodes:
		var m: Polygon2D = item["node"] as Polygon2D
		if is_instance_valid(m):
			var bp: Vector2 = item["base"] as Vector2
			var spd: float = float(item["spd"])
			var ph: float = float(item["ph"])
			m.position = bp + Vector2(sin(_time_acc * spd + ph) * 24.0, cos(_time_acc * spd * 0.7 + ph) * 14.0)

	_update_target_bar()
	if _minimap_canvas != null and is_instance_valid(_minimap_canvas):
		_minimap_canvas.queue_redraw()


func _update_target_bar() -> void:
	if _target_panel == null or _player_node == null or not is_instance_valid(_player_node):
		return
	var best_enemy: Node2D = null
	var best_dist: float = 380.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Node2D and is_instance_valid(e):
			var e2d: Node2D = e as Node2D
			var d: float = _player_node.global_position.distance_to(e2d.global_position)
			if d < best_dist:
				best_dist = d
				best_enemy = e2d
	if best_enemy == null:
		_target_panel.visible = false
		return
	_target_panel.visible = true
	var ename: String = str(best_enemy.get("display_name_fa")) if best_enemy.get("display_name_fa") != null else best_enemy.name
	var cur_hp: int = int(best_enemy.get("hp")) if best_enemy.get("hp") != null else 50
	var max_h: int = int(best_enemy.get("max_hp")) if best_enemy.get("max_hp") != null else 50
	_target_name_lbl.text = ename
	_target_hp_lbl.text = "%d / %d" % [cur_hp, max_h]
	_target_hp_bar.max_value = maxf(1.0, float(max_h))
	_target_hp_bar.value = float(cur_hp)


func _draw_minimap() -> void:
	if _minimap_canvas == null or _player_node == null or not is_instance_valid(_player_node):
		return
	var sz: Vector2 = _minimap_canvas.size
	var center: Vector2 = sz * 0.5
	var radar_scale: float = 0.055  # 900px world radius fits in 50px radar

	# Subtle compass crosshairs
	_minimap_canvas.draw_line(Vector2(center.x, 4), Vector2(center.x, sz.y - 4), Color(0.85, 0.72, 0.36, 0.18), 1.0)
	_minimap_canvas.draw_line(Vector2(4, center.y), Vector2(sz.x - 4, center.y), Color(0.85, 0.72, 0.36, 0.18), 1.0)
	_minimap_canvas.draw_arc(center, sz.x * 0.42, 0.0, TAU, 24, Color(0.85, 0.72, 0.36, 0.22), 1.0)

	# Enemies (crimson dots)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Node2D and is_instance_valid(e):
			var rel: Vector2 = ((e as Node2D).global_position - _player_node.global_position) * radar_scale
			if rel.length() <= sz.x * 0.44:
				_minimap_canvas.draw_circle(center + rel, 3.6, Color(0.98, 0.28, 0.24, 0.95))

	# Nearby NPCs & Interactables (cyan / amber dots)
	var m9_root: Node = _scene_root.get_node_or_null("M9ContentRoot")
	if m9_root != null:
		for ch in m9_root.get_children():
			if ch is Area2D and is_instance_valid(ch):
				var rel_n: Vector2 = ((ch as Node2D).global_position - _player_node.global_position) * radar_scale
				if rel_n.length() <= sz.x * 0.44:
					_minimap_canvas.draw_circle(center + rel_n, 3.0, Color(0.42, 0.90, 1.0, 0.92))

	# Player center golden dot
	_minimap_canvas.draw_circle(center, 4.4, Color(1.0, 0.88, 0.34, 1.0))
	_minimap_canvas.draw_arc(center, 6.2, 0.0, TAU, 16, Color(1.0, 0.96, 0.76, 0.75), 1.2)
