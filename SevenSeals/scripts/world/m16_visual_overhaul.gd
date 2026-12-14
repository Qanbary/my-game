class_name SSNEM16VisualOverhaul
extends Node
## M16 — Cinematic & Visual Identity Overhaul Runtime (Android gl_compatibility).
## Integrates directly into existing SSNEM5WorldEnhancer & SSNEWorldSim without duplicating managers:
## - M16-C/D: High-craft Y-Sorted regional landmarks & props with grounded 2.5D contact shadows
## - M16-G: Combat visual feedback (anticipation, impact, block/parry, armor break, stagger, defeat)
## - M16-H: Seven distinct Seven Seals visual manifestations (Memory, Oath, Fire, Blood, Wisdom, Shadow, Fate)
## - M16-I: Lightweight regional CanvasModulate day/dusk/night grading + atmospheric particles + soft vignette
## - M16-K: Skippable mobile letterbox cinematic system & Persian region arrival title cards
## - M16-L: Unified Achaemenid Obsidian-Lapis-Bronze HUD bar harmonization

const CONFIG_PATH: String = "res://data/book1/m16_visual_identity.json"

static var _cached_cfg: Dictionary = {}
static var _shown_region_intros: Dictionary = {}

var _scene_root: Node = null
var _region_key: String = "persis"
var _player_node: Node2D = null
var _region_cfg: Dictionary = {}
var _canvas_mod: CanvasModulate = null
var _particles: Array[Dictionary] = []
var _time_acc: float = 0.0
var _cinematic_layer: CanvasLayer = null


static func get_config() -> Dictionary:
	if not _cached_cfg.is_empty():
		return _cached_cfg
	if not FileAccess.file_exists(CONFIG_PATH):
		return {}
	var fh: FileAccess = FileAccess.open(CONFIG_PATH, FileAccess.READ)
	if fh == null:
		return {}
	var parsed: Variant = JSON.parse_string(fh.get_as_text())
	if parsed is Dictionary:
		_cached_cfg = parsed as Dictionary
	return _cached_cfg


static func attach_to_scene(scene_root: Node, region_key: String, player_node: Node = null) -> void:
	if scene_root == null or scene_root.has_node("M16VisualOverhaul"):
		return
	var ctrl := SSNEM16VisualOverhaul.new()
	ctrl.name = "M16VisualOverhaul"
	ctrl._scene_root = scene_root
	ctrl._region_key = region_key
	if player_node is Node2D:
		ctrl._player_node = player_node as Node2D
	scene_root.add_child(ctrl)


func _ready() -> void:
	var cfg: Dictionary = SSNEM16VisualOverhaul.get_config()
	var regions_d: Dictionary = cfg.get("regions", {}) as Dictionary
	_region_cfg = regions_d.get(_region_key, {}) as Dictionary
	call_deferred("_apply_m16_overhaul")


func _apply_m16_overhaul() -> void:
	if _scene_root == null or not is_instance_valid(_scene_root):
		return
	_spawn_m16_regional_landmarks()
	_setup_lighting_and_atmosphere()
	_harmonize_hud_visual_language()
	if not _shown_region_intros.has(_region_key):
		_shown_region_intros[_region_key] = true
		_play_region_arrival_cinematic()


func _spawn_m16_regional_landmarks() -> void:
	var props_arr: Array = _region_cfg.get("props", []) as Array
	if props_arr.is_empty():
		return
	var target_parent: Node = _scene_root.get_node_or_null("YSortWorld")
	if target_parent == null:
		target_parent = _scene_root

	for p_v in props_arr:
		if not (p_v is Dictionary):
			continue
		var pd: Dictionary = p_v as Dictionary
		var tex_path: String = str(pd.get("tex", ""))
		if tex_path.is_empty() or not ResourceLoader.exists(tex_path):
			continue
		var tex: Texture2D = load(tex_path) as Texture2D
		if tex == null:
			continue
		var pos_a: Array = pd.get("pos", [960, 540]) as Array
		var scl_a: Array = pd.get("scale", [1.0, 1.0]) as Array
		var off_y: float = float(pd.get("offset_y", -48.0))
		var sh_rx: float = float(pd.get("shadow", 34.0))

		var holder := Node2D.new()
		holder.position = Vector2(float(pos_a[0]), float(pos_a[1]))

		# Soft 2.5D elliptical ground contact shadow
		var sh := Polygon2D.new()
		var pts := PackedVector2Array()
		var sh_ry: float = sh_rx * 0.42
		for i in range(16):
			var a: float = (float(i) / 16.0) * TAU
			pts.append(Vector2(cos(a) * sh_rx, sin(a) * sh_ry))
		sh.polygon = pts
		sh.color = Color(0.04, 0.03, 0.02, 0.42)
		sh.position = Vector2(0.0, 6.0)
		sh.z_index = -1
		holder.add_child(sh)

		var sp := Sprite2D.new()
		sp.texture = tex
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.scale = Vector2(float(scl_a[0]), float(scl_a[1]))
		sp.offset = Vector2(0.0, off_y)
		holder.add_child(sp)
		target_parent.add_child(holder)


func _setup_lighting_and_atmosphere() -> void:
	# 1. Lightweight CanvasModulate synced to existing SSNEWorldSim clock
	_canvas_mod = CanvasModulate.new()
	_canvas_mod.name = "M16RegionalGrade"
	_canvas_mod.color = _arr_to_color(_region_cfg.get("grade_day", [1.0, 0.98, 0.94, 1.0]) as Array)
	_scene_root.add_child(_canvas_mod)
	_sync_time_of_day_grade()

	# 2. Subtle atmospheric edge vignette (never obscures mobile gameplay)
	var v_alpha: float = float(_region_cfg.get("vignette_alpha", 0.26))
	var vig_layer := CanvasLayer.new()
	vig_layer.name = "M16AtmosphereVignette"
	vig_layer.layer = 16
	_scene_root.add_child(vig_layer)

	var top_bar := ColorRect.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 44
	top_bar.color = Color(0.03, 0.03, 0.05, v_alpha * 0.65)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vig_layer.add_child(top_bar)

	var bot_bar := ColorRect.new()
	bot_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_bar.offset_top = -36
	bot_bar.color = Color(0.03, 0.03, 0.05, v_alpha * 0.65)
	bot_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vig_layer.add_child(bot_bar)

	# 3. Region-specific ambient atmospheric particles (strictly capped for Galaxy S20 FE 60 FPS)
	var p_count: int = clampi(int(_region_cfg.get("particle_count", 18)), 8, 28)
	var p_kind: String = str(_region_cfg.get("particle_kind", "golden_pollen"))
	var p_col: Color = _arr_to_color(_region_cfg.get("particle_color", [1.0, 0.90, 0.58, 0.42]) as Array)

	var p_root := Node2D.new()
	p_root.name = "M16AmbientParticles"
	p_root.z_index = 42
	_scene_root.add_child(p_root)

	for i in range(p_count):
		var mote := Polygon2D.new()
		if p_kind == "wind_sand" or p_kind == "crimson_grit":
			mote.polygon = PackedVector2Array([Vector2(-6, -1), Vector2(6, -1), Vector2(6, 1), Vector2(-6, 1)])
		elif p_kind == "mountain_mist":
			mote.polygon = PackedVector2Array([Vector2(-16, -4), Vector2(16, -4), Vector2(18, 4), Vector2(-18, 4)])
		else:
			mote.polygon = PackedVector2Array([Vector2(-2.5, 0), Vector2(0, -2.5), Vector2(2.5, 0), Vector2(0, 2.5)])
		mote.color = Color(p_col.r, p_col.g, p_col.b, p_col.a * randf_range(0.55, 1.0))
		var base_p: Vector2 = Vector2(randf_range(260.0, 1940.0), randf_range(280.0, 1280.0))
		mote.position = base_p
		p_root.add_child(mote)
		_particles.append({
			"node": mote,
			"base": base_p,
			"kind": p_kind,
			"spd": randf_range(0.55, 1.35),
			"ph": randf_range(0.0, TAU),
		})


func _process(delta: float) -> void:
	_time_acc += delta
	if int(_time_acc * 2.0) != int((_time_acc - delta) * 2.0):
		_sync_time_of_day_grade()

	for item in _particles:
		var mote: Polygon2D = item["node"] as Polygon2D
		if mote == null or not is_instance_valid(mote):
			continue
		var bp: Vector2 = item["base"] as Vector2
		var spd: float = float(item["spd"])
		var ph: float = float(item["ph"])
		var kind: String = str(item["kind"])
		if kind == "wind_sand" or kind == "crimson_grit":
			var dx: float = fmod(_time_acc * 75.0 * spd + ph * 80.0, 420.0) - 210.0
			var dy: float = sin(_time_acc * 2.0 + ph) * 14.0
			mote.position = bp + Vector2(dx, dy)
		elif kind == "falling_embers" or kind == "memory_ash":
			var dy2: float = fmod(_time_acc * 26.0 * spd + ph * 60.0, 240.0) - 120.0
			var dx2: float = sin(_time_acc * 1.4 * spd + ph) * 24.0
			mote.position = bp + Vector2(dx2, dy2 if kind == "falling_embers" else -dy2)
		else:
			mote.position = bp + Vector2(sin(_time_acc * spd + ph) * 22.0, cos(_time_acc * spd * 0.7 + ph) * 14.0)


func _sync_time_of_day_grade() -> void:
	if _canvas_mod == null or not is_instance_valid(_canvas_mod):
		return
	var target_col: Color = _arr_to_color(_region_cfg.get("grade_day", [1.0, 0.98, 0.94, 1.0]) as Array)
	var wsim: Node = get_tree().root.get_node_or_null("SSNEWorldSim")
	if wsim != null:
		var raw_phase: Variant = wsim.get("phase_index")
		var phase_idx: int = int(raw_phase) if raw_phase != null else 1
		if phase_idx == 2:
			target_col = _arr_to_color(_region_cfg.get("grade_dusk", [0.95, 0.82, 0.70, 1.0]) as Array)
		elif phase_idx == 3:
			target_col = _arr_to_color(_region_cfg.get("grade_night", [0.68, 0.72, 0.86, 1.0]) as Array)
	_canvas_mod.color = _canvas_mod.color.lerp(target_col, 0.18)


func _harmonize_hud_visual_language() -> void:
	# Unify legacy HP/Stamina ProgressBars into Obsidian-Bronze-Lapis palette without breaking layout
	for child in _scene_root.get_children():
		if child is CanvasLayer and (child as CanvasLayer).layer == 20:
			var bars: Array[Node] = child.find_children("*", "ProgressBar", true, false)
			for idx in range(bars.size()):
				var pb: ProgressBar = bars[idx] as ProgressBar
				if pb == null:
					continue
				var bg := StyleBoxFlat.new()
				bg.bg_color = Color(0.08, 0.08, 0.12, 0.92)
				bg.border_color = Color(0.76, 0.60, 0.30, 0.85)
				bg.set_border_width_all(1)
				bg.set_corner_radius_all(5)
				var fill := StyleBoxFlat.new()
				fill.bg_color = Color(0.76, 0.19, 0.18, 0.98) if idx == 0 else Color(0.24, 0.68, 0.48, 0.96)
				fill.set_corner_radius_all(4)
				pb.add_theme_stylebox_override("background", bg)
				pb.add_theme_stylebox_override("fill", fill)


func _play_region_arrival_cinematic() -> void:
	var title_fa: String = str(_region_cfg.get("title_fa", ""))
	if title_fa.is_empty():
		return
	var era_fa: String = str(_region_cfg.get("era_fa", ""))
	var sub_fa: String = str(_region_cfg.get("subtitle_fa", ""))
	var backdrop_path: String = str(_region_cfg.get("cinematic_backdrop", ""))
	var show_storyboard: bool = (_region_key == "persis" and not backdrop_path.is_empty() and ResourceLoader.exists(backdrop_path))

	_cinematic_layer = CanvasLayer.new()
	_cinematic_layer.name = "M16CinematicLayer"
	_cinematic_layer.layer = 75
	_scene_root.add_child(_cinematic_layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.layout_direction = Control.LAYOUT_DIRECTION_RTL
	_cinematic_layer.add_child(root)

	if show_storyboard:
		var bg_tex := TextureRect.new()
		bg_tex.texture = load(backdrop_path) as Texture2D
		bg_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg_tex.modulate = Color(0.86, 0.84, 0.80, 0.92)
		bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(bg_tex)

	# Cinematic letterbox bars
	var top_lb := ColorRect.new()
	top_lb.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_lb.offset_bottom = 54
	top_lb.color = Color(0.03, 0.03, 0.04, 0.92)
	top_lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top_lb)

	var bot_lb := ColorRect.new()
	bot_lb.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_lb.offset_top = -64
	bot_lb.color = Color(0.03, 0.03, 0.04, 0.92)
	bot_lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bot_lb)

	# Centered Title Card
	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -280
	card.offset_right = 280
	card.offset_top = -74
	card.offset_bottom = 74
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.06, 0.07, 0.11, 0.88)
	csb.border_color = Color(0.90, 0.72, 0.34, 0.95)
	csb.set_border_width_all(2)
	csb.set_corner_radius_all(12)
	csb.content_margin_left = 18
	csb.content_margin_right = 18
	csb.content_margin_top = 14
	csb.content_margin_bottom = 14
	card.add_theme_stylebox_override("panel", csb)
	root.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var lbl_era := Label.new()
	lbl_era.text = era_fa
	lbl_era.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_era.add_theme_font_size_override("font_size", 13)
	lbl_era.add_theme_color_override("font_color", Color(0.70, 0.88, 0.98, 0.95))
	vb.add_child(lbl_era)

	var lbl_t := Label.new()
	lbl_t.text = title_fa
	lbl_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_t.add_theme_font_size_override("font_size", 24)
	lbl_t.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48, 1.0))
	vb.add_child(lbl_t)

	var lbl_sub := Label.new()
	lbl_sub.text = sub_fa
	lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_sub.add_theme_font_size_override("font_size", 14)
	lbl_sub.add_theme_color_override("font_color", Color(0.94, 0.92, 0.86, 0.96))
	vb.add_child(lbl_sub)

	# Always-reachable Skip button so player is NEVER trapped
	var skip_btn := Button.new()
	skip_btn.text = "رد کردن ◄"
	skip_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skip_btn.offset_left = -140
	skip_btn.offset_right = -18
	skip_btn.offset_top = -54
	skip_btn.offset_bottom = -12
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color(0.14, 0.22, 0.34, 0.94)
	ssb.border_color = Color(0.90, 0.72, 0.34, 0.95)
	ssb.set_border_width_all(2)
	ssb.set_corner_radius_all(8)
	skip_btn.add_theme_stylebox_override("normal", ssb)
	skip_btn.add_theme_font_size_override("font_size", 14)
	skip_btn.pressed.connect(func() -> void:
		if is_instance_valid(_cinematic_layer):
			_cinematic_layer.queue_free()
	)
	root.add_child(skip_btn)

	# Subtle camera zoom-in settle
	var cam: Camera2D = _scene_root.get_node_or_null("OrthoCamera2D") as Camera2D
	if cam != null:
		var base_zoom: Vector2 = cam.zoom
		cam.zoom = base_zoom * 1.10
		var ctw := cam.create_tween()
		ctw.tween_property(cam, "zoom", base_zoom, 2.2).set_ease(Tween.EASE_OUT)

	# Auto-fade out cleanly
	root.modulate.a = 0.0
	var tw := root.create_tween()
	tw.tween_property(root, "modulate:a", 1.0, 0.35)
	tw.tween_interval(3.0 if show_storyboard else 2.1)
	tw.tween_property(root, "modulate:a", 0.0, 0.55)
	tw.tween_callback(func() -> void:
		if is_instance_valid(_cinematic_layer):
			_cinematic_layer.queue_free()
	)


# =============================================================================
# M16-G: COMBAT VISUAL FEEDBACK (HOOKED DIRECTLY INTO M14 PLAYER CONTROLLER)
# =============================================================================
static func play_attack_anticipation(anchor: Node, world_pos: Vector2, dir: Vector2, is_heavy: bool = false) -> void:
	if anchor == null or not is_instance_valid(anchor):
		return
	var root_scene: Node = anchor.get_tree().current_scene
	if root_scene == null:
		return
	var arc := Polygon2D.new()
	var radius: float = 52.0 if is_heavy else 34.0
	var pts := PackedVector2Array([Vector2.ZERO])
	var base_ang: float = dir.angle()
	for i in range(9):
		var a: float = base_ang - 0.65 + (float(i) / 8.0) * 1.30
		pts.append(Vector2(cos(a) * radius, sin(a) * radius * 0.68))
	arc.polygon = pts
	arc.color = Color(1.0, 0.58, 0.18, 0.42) if is_heavy else Color(1.0, 0.90, 0.56, 0.30)
	arc.global_position = world_pos + Vector2(0.0, -8.0)
	arc.z_index = 18
	root_scene.add_child(arc)
	var tw := arc.create_tween()
	tw.set_parallel(true)
	tw.tween_property(arc, "scale", Vector2(1.22, 1.22), 0.16).set_ease(Tween.EASE_OUT)
	tw.tween_property(arc, "modulate:a", 0.0, 0.18)
	tw.chain().tween_callback(arc.queue_free)


static func play_impact_feedback(anchor: Node, world_pos: Vector2, kind: String = "hit") -> void:
	if anchor == null or not is_instance_valid(anchor):
		return
	var root_scene: Node = anchor.get_tree().current_scene
	if root_scene == null:
		return

	var col: Color = Color(1.0, 0.88, 0.45, 0.92)
	var ring_r: float = 26.0
	var shards: int = 5
	if kind == "crit" or kind == "heavy":
		col = Color(1.0, 0.54, 0.18, 0.96)
		ring_r = 44.0
		shards = 8
	elif kind == "block":
		col = Color(0.38, 0.80, 1.0, 0.95)
		ring_r = 38.0
		shards = 6
	elif kind == "armor_break":
		col = Color(0.95, 0.72, 0.24, 0.96)
		ring_r = 42.0
		shards = 7
	elif kind == "stagger":
		col = Color(1.0, 0.92, 0.38, 0.96)
		ring_r = 36.0
		shards = 6
	elif kind == "defeat":
		col = Color(0.75, 0.68, 0.60, 0.85)
		ring_r = 48.0
		shards = 10

	# Expanding crisp impact ring
	var ring := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(16):
		var a: float = (float(i) / 16.0) * TAU
		pts.append(Vector2(cos(a) * ring_r, sin(a) * ring_r * 0.65))
	ring.polygon = pts
	ring.color = Color(col.r, col.g, col.b, 0.36)
	ring.global_position = world_pos + Vector2(0.0, -24.0)
	ring.scale = Vector2(0.35, 0.35)
	ring.z_index = 84
	root_scene.add_child(ring)
	var rtw := ring.create_tween()
	rtw.set_parallel(true)
	rtw.tween_property(ring, "scale", Vector2(1.25, 1.25), 0.22).set_ease(Tween.EASE_OUT)
	rtw.tween_property(ring, "modulate:a", 0.0, 0.24)
	rtw.chain().tween_callback(ring.queue_free)

	# Directional crisp shards
	for j in range(shards):
		var sp := Polygon2D.new()
		sp.polygon = PackedVector2Array([Vector2(-4, 0), Vector2(0, -2.5), Vector2(4, 0), Vector2(0, 2.5)])
		sp.color = col
		sp.global_position = world_pos + Vector2(0.0, -26.0)
		sp.z_index = 86
		root_scene.add_child(sp)
		var ang: float = (float(j) / float(shards)) * TAU + randf_range(-0.25, 0.25)
		var dist: float = randf_range(22.0, ring_r + 18.0)
		var stw := sp.create_tween()
		stw.set_parallel(true)
		stw.tween_property(sp, "global_position", sp.global_position + Vector2(cos(ang) * dist, sin(ang) * dist), 0.24).set_ease(Tween.EASE_OUT)
		stw.tween_property(sp, "modulate:a", 0.0, 0.24)
		stw.chain().tween_callback(sp.queue_free)

	# Restrained camera nudge on heavy/crit/armor_break (mobile-safe, max 4px)
	if kind in ["crit", "heavy", "armor_break"]:
		var cam: Camera2D = root_scene.get_node_or_null("OrthoCamera2D") as Camera2D
		if cam != null:
			var orig_off: Vector2 = cam.offset
			var ctw := cam.create_tween()
			ctw.tween_property(cam, "offset", orig_off + Vector2(randf_range(-4.0, 4.0), randf_range(-3.0, 3.0)), 0.04)
			ctw.tween_property(cam, "offset", orig_off, 0.08)


# =============================================================================
# M16-H: SEVEN DISTINCT SEVEN SEALS VISUAL MANIFESTATIONS
# =============================================================================
static func play_seal_vfx(anchor: Node, origin: Vector2, seal_id: String, target_pos: Vector2 = Vector2.ZERO) -> void:
	if anchor == null or not is_instance_valid(anchor):
		return
	var root_scene: Node = anchor.get_tree().current_scene
	if root_scene == null:
		return

	var cfg: Dictionary = SSNEM16VisualOverhaul.get_config()
	var seals_d: Dictionary = cfg.get("seals_visual_language", {}) as Dictionary
	var scfg: Dictionary = seals_d.get(seal_id, seals_d.get("SEAL-MEMORY", {})) as Dictionary
	var c1: Color = _arr_to_color(scfg.get("primary", [0.46, 0.82, 1.0, 0.92]) as Array)
	var c2: Color = _arr_to_color(scfg.get("secondary", [0.85, 0.96, 1.0, 0.68]) as Array)
	var pattern: String = str(scfg.get("pattern", "concentric_echo_rings"))
	var center: Vector2 = origin + Vector2(0.0, -24.0)

	if SSNEAudio != null:
		var sfx_name: String = str(scfg.get("sfx", "seal_pulse"))
		SSNEAudio.play_sfx(sfx_name, -4.0)

	# Distinct geometric signature per Seal (never identical glowing orbs)
	var rings_cnt: int = 3 if pattern == "concentric_echo_rings" else (2 if pattern in ["octagonal_bind_chains", "astronomical_fracture_arcs"] else 1)
	var sides: int = 8 if pattern == "octagonal_bind_chains" else (6 if pattern == "star_compass_rays" else (5 if pattern == "crimson_pulse_sigil" else 20))

	for r_i in range(rings_cnt):
		var poly := Polygon2D.new()
		var pts := PackedVector2Array()
		var rad: float = 54.0 + float(r_i) * 26.0
		for k in range(sides):
			var a: float = (float(k) / float(sides)) * TAU
			var rr: float = rad * (0.62 if (pattern == "star_compass_rays" and k % 2 == 1) else 1.0)
			pts.append(Vector2(cos(a) * rr, sin(a) * rr * 0.68))
		poly.polygon = pts
		poly.color = Color(c1.r, c1.g, c1.b, 0.34) if r_i % 2 == 0 else Color(c2.r, c2.g, c2.b, 0.28)
		poly.global_position = center
		poly.scale = Vector2(1.45, 1.45) if pattern == "contracting_ink_veil" else Vector2(0.25, 0.25)
		poly.z_index = 88
		root_scene.add_child(poly)
		var tw := poly.create_tween()
		tw.set_parallel(true)
		var end_scl: Vector2 = Vector2(0.25, 0.25) if pattern == "contracting_ink_veil" else Vector2(1.35 + float(r_i) * 0.2, 1.35 + float(r_i) * 0.2)
		tw.tween_property(poly, "scale", end_scl, 0.42 + float(r_i) * 0.12).set_ease(Tween.EASE_OUT)
		tw.tween_property(poly, "rotation", (PI * 0.35) if (r_i % 2 == 0) else (-PI * 0.35), 0.46)
		tw.tween_property(poly, "modulate:a", 0.0, 0.48 + float(r_i) * 0.10)
		tw.chain().tween_callback(poly.queue_free)

	# Secondary motif burst (embers for Fire, rays for Wisdom/Fate, shadow wisps for Shadow, pulse drops for Blood)
	var motes: int = 10 if pattern == "hearth_flame_burst" else 8
	for m_i in range(motes):
		var m := Polygon2D.new()
		if pattern in ["star_compass_rays", "astronomical_fracture_arcs"]:
			m.polygon = PackedVector2Array([Vector2(-10, -1.5), Vector2(10, -1.5), Vector2(10, 1.5), Vector2(-10, 1.5)])
		else:
			m.polygon = PackedVector2Array([Vector2(-4, 0), Vector2(0, -5), Vector2(4, 0), Vector2(0, 5)])
		m.color = c1 if m_i % 2 == 0 else c2
		m.global_position = center
		m.z_index = 89
		root_scene.add_child(m)
		var ang: float = (float(m_i) / float(motes)) * TAU
		var dist: float = 86.0 if pattern == "hearth_flame_burst" else 68.0
		var dest: Vector2 = center + Vector2(cos(ang) * dist, sin(ang) * dist * 0.72 + (-28.0 if pattern == "hearth_flame_burst" else 0.0))
		m.rotation = ang
		var mtw := m.create_tween()
		mtw.set_parallel(true)
		mtw.tween_property(m, "global_position", dest, 0.42).set_ease(Tween.EASE_OUT)
		mtw.tween_property(m, "modulate:a", 0.0, 0.44)
		mtw.chain().tween_callback(m.queue_free)

	# Optional target echo ring if cast toward an enemy
	if target_pos != Vector2.ZERO and target_pos.distance_to(origin) > 20.0:
		SSNEM16VisualOverhaul.play_impact_feedback(anchor, target_pos, "heavy")


static func _arr_to_color(arr: Array) -> Color:
	if arr.size() < 3:
		return Color.WHITE
	var a: float = float(arr[3]) if arr.size() >= 4 else 1.0
	return Color(float(arr[0]), float(arr[1]), float(arr[2]), a)
