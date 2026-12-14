extends Node3D
## Book I — Chapter 1: "The Stone Without a Name" (LOC-SET-START, Persis ~500 BCE)
## TRUE 3D DIABLO-ISOMETRIC PIXEL-ART ENGINE — PHASE 3 (AUDITED & HARDENED)
## - Live 3D Diablo Combat: Road Bandits, Zagros Wolf & Frontier Hostile outside East Gate / North Bridge
## - 3D Seal Shockwave AoE ability (✦ مُهر آتش), dynamic combat light flashes, floating damage & loot beams
## - Clean autoload signal lifecycle (_exit_tree disconnect), flush stone plaza & real Qanat bridge collisions

const MAIN_MENU_SCENE: String = "res://scenes/menus/main_menu.tscn"
const ROYAL_ROAD_SCENE: String = "res://scenes/world/royal_road_waystation.tscn"
const SELF_SCENE: String = "res://scenes/world/persis_starting_settlement.tscn"
const JOYSTICK_SCENE: PackedScene = preload("res://ui/controls/virtual_joystick.tscn")

const CAM_PITCH_DEG: float = -46.0
const CAM_YAW_DEG: float = 32.0
const CAM_DISTANCE: float = 25.0

var player: SSNE3DPlayer = null
var camera: Camera3D = null
var _world_root: Node3D = null
var _fire_lights: Array = []
var _embers: Array = []
var _t: float = 0.0
var _shake_amount: float = 0.0
var _rng := RandomNumberGenerator.new()

var _hud: CanvasLayer = null
var _joystick: SSNEVirtualJoystick = null
var _hp_bar: ProgressBar = null
var _stam_bar: ProgressBar = null
var _stats_lbl: Label = null
var _quest_lbl: Label = null
var _feedback_lbl: Label = null
var _btn_interact: Button = null
var _btn_seal: Button = null
var _dlg_panel: PanelContainer = null
var _dlg_speaker: Label = null
var _dlg_body: Label = null
var _dlg_reward: Label = null


func _ready() -> void:
	_rng.randomize()
	SSNEPlayerState.current_scene_path = SELF_SCENE
	if SSNEAudio != null:
		SSNEAudio.start_music("persis")
		SSNEAudio.start_ambient("settlement")

	_world_root = Node3D.new()
	_world_root.name = "World3D"
	add_child(_world_root)

	_setup_diablo_environment_and_lights()
	_build_3d_persis_settlement()
	_spawn_3d_player_and_camera()
	_spawn_3d_npcs_and_landmarks()
	_spawn_3d_phase3_enemies()
	_build_diablo_hud()

	if not SSNEPlayerState.stats_changed.is_connected(_refresh_hud_stats):
		SSNEPlayerState.stats_changed.connect(_refresh_hud_stats)
	if not SSNEQuestSystem.quest_updated.is_connected(_on_quest_updated):
		SSNEQuestSystem.quest_updated.connect(_on_quest_updated)
	_refresh_hud_stats()
	_refresh_quest_banner()
	SSNEDiagnostics.log_info("Book1Ch1_3D", "Persis True 3D Diablo Pixel-Art Engine Phase 3 (Audited) live")


func _exit_tree() -> void:
	if SSNEPlayerState != null and SSNEPlayerState.stats_changed.is_connected(_refresh_hud_stats):
		SSNEPlayerState.stats_changed.disconnect(_refresh_hud_stats)
	if SSNEQuestSystem != null and SSNEQuestSystem.quest_updated.is_connected(_on_quest_updated):
		SSNEQuestSystem.quest_updated.disconnect(_on_quest_updated)


func _on_quest_updated(_q: String, _s: String) -> void:
	_refresh_quest_banner()


func _setup_diablo_environment_and_lights() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.032, 0.028, 0.044, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.18, 0.21, 0.30, 1.0)
	env.ambient_light_energy = 0.56
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.10
	env.fog_enabled = true
	env.fog_light_color = Color(0.085, 0.072, 0.11, 1.0)
	env.fog_density = 0.013
	env.glow_enabled = true
	env.glow_intensity = 0.44
	env.glow_bloom = 0.20

	var we := WorldEnvironment.new()
	we.name = "DiabloWorldEnvironment"
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "DiabloKeyLight"
	sun.rotation_degrees = Vector3(-42.0, -36.0, 0.0)
	sun.light_color = Color(0.80, 0.69, 0.58)
	sun.light_energy = 0.92
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 56.0
	sun.shadow_blur = 1.4
	add_child(sun)


func _spawn_3d_player_and_camera() -> void:
	player = SSNE3DPlayer.new()
	player.name = "Player3D"
	player.position = Vector3(0.0, 0.05, 3.0)
	player.sanctuary_spawn_pos = Vector3(0.0, 0.05, 3.0)
	add_child(player)
	player.nearby_interactable_changed.connect(_on_nearby_interactable_changed)
	player.combat_feedback.connect(_on_combat_feedback)
	player.hit_camera_shake.connect(_add_camera_shake)
	player.seal_cooldown_changed.connect(_on_seal_cooldown_changed)

	camera = Camera3D.new()
	camera.name = "DiabloIsoCamera3D"
	camera.fov = 29.0
	camera.near = 0.5
	camera.far = 150.0
	camera.rotation_degrees = Vector3(CAM_PITCH_DEG, CAM_YAW_DEG, 0.0)
	add_child(camera)
	camera.current = true
	_snap_camera_to_player(1.0)


func _add_camera_shake(intensity: float) -> void:
	_shake_amount = maxf(_shake_amount, intensity)


func _snap_camera_to_player(weight: float) -> void:
	if camera == null or player == null:
		return
	var back_dir: Vector3 = camera.global_transform.basis.z.normalized()
	var target_pos: Vector3 = player.global_position + Vector3(0.0, 1.0, 0.0) + back_dir * CAM_DISTANCE
	if _shake_amount > 0.005:
		target_pos += Vector3(
			_rng.randf_range(-_shake_amount, _shake_amount),
			_rng.randf_range(-_shake_amount * 0.6, _shake_amount * 0.6),
			_rng.randf_range(-_shake_amount, _shake_amount)
		)
	if weight >= 0.99:
		camera.global_position = target_pos
	else:
		camera.global_position = camera.global_position.lerp(target_pos, weight)


func _build_3d_persis_settlement() -> void:
	# 1. Continuous Zagros Foothill Ground Plane (top surface at y = 0.0)
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, -0.5, 0.0), Vector3(115.0, 1.0, 95.0), "zagros_earth", true)

	# 2. Central Flush Achaemenid Dressed Limestone Plaza (top at y = 0.04, zero foot clipping!)
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, 0.02, 0.0), Vector3(18.0, 0.04, 16.0), "limestone_plaza", false)
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, 0.05, 8.15), Vector3(18.5, 0.10, 0.45), "carved_limestone", false)
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, 0.05, -8.15), Vector3(18.5, 0.10, 0.45), "carved_limestone", false)

	# 3. East Royal Road Stone-Edged Lane
	SSNE3DArchKit.add_box(_world_root, Vector3(17.5, 0.02, 2.5), Vector3(21.0, 0.04, 4.8), "limestone_plaza", false)

	# 4. Sunken Qanat Water Canal (Animated 3D Shader Water!) + Stone Banks + Walkable Bridges + Water Colliders
	SSNE3DArchKit.add_box(_world_root, Vector3(-2.0, 0.03, -10.8), Vector3(46.0, 0.06, 2.8), "qanat_water", false)
	SSNE3DArchKit.add_box(_world_root, Vector3(-2.0, 0.22, -9.2), Vector3(46.0, 0.44, 0.58), "carved_limestone", false)
	SSNE3DArchKit.add_box(_world_root, Vector3(-2.0, 0.22, -12.4), Vector3(46.0, 0.44, 0.58), "carved_limestone", false)
	# Invisible Qanat water barriers outside the two bridges (bridges at x = -5.8 and x = 0.0, width 3.4)
	SSNE3DArchKit.add_box(_world_root, Vector3(-16.2, 0.8, -10.8), Vector3(17.4, 1.6, 3.2), "dark_basalt", true).visible = false
	SSNE3DArchKit.add_box(_world_root, Vector3(-2.9, 0.8, -10.8), Vector3(2.4, 1.6, 3.2), "dark_basalt", true).visible = false
	SSNE3DArchKit.add_box(_world_root, Vector3(11.4, 0.8, -10.8), Vector3(19.4, 1.6, 3.2), "dark_basalt", true).visible = false
	for bx in [-5.8, 0.0]:
		SSNE3DArchKit.add_box(_world_root, Vector3(bx, 0.04, -10.8), Vector3(3.4, 0.08, 4.0), "carved_limestone", false)
		SSNE3DArchKit.add_box(_world_root, Vector3(bx - 1.55, 0.42, -10.8), Vector3(0.32, 0.64, 4.0), "carved_limestone", true)
		SSNE3DArchKit.add_box(_world_root, Vector3(bx + 1.55, 0.42, -10.8), Vector3(0.32, 0.64, 4.0), "carved_limestone", true)

	# 5. Hero Centerpiece: 3D Black Stone Sanctuary with 7 glowing lines & twin 3-layer fire braziers
	SSNE3DArchKit.build_black_stone_sanctuary(_world_root, _world_root, Vector3(0.0, 0.04, -5.5), _fire_lights, _embers)

	# 6. Four Monumental Fluted Achaemenid Plaza Columns with Horned Capitals
	for cp in [Vector3(-7.0, 0.04, -5.0), Vector3(7.0, 0.04, -5.0), Vector3(-7.0, 0.04, 5.6), Vector3(7.0, 0.04, 5.6)]:
		SSNE3DArchKit.build_achaemenid_column(_world_root, cp as Vector3, 3.8)

	# 7. Courtyard Houses (Kähgel mudbrick + Persepolis merlons + cedar rafters + amphorae)
	SSNE3DArchKit.build_courtyard_house(_world_root, Vector3(-14.2, 0.0, 1.5), 0.0)
	SSNE3DArchKit.build_courtyard_house(_world_root, Vector3(-13.8, 0.0, 11.4), 90.0)
	SSNE3DArchKit.build_courtyard_house(_world_root, Vector3(-3.5, 0.0, 12.6), 0.0)
	SSNE3DArchKit.build_courtyard_house(_world_root, Vector3(9.6, 0.0, 12.0), 180.0)

	# Low courtyard garden walls framing the residential quarter
	SSNE3DArchKit.add_box(_world_root, Vector3(-10.2, 0.72, 7.6), Vector3(4.6, 1.44, 0.45), "mudbrick_wall", true)
	SSNE3DArchKit.add_box(_world_root, Vector3(2.8, 0.72, 12.2), Vector3(5.2, 1.44, 0.45), "mudbrick_wall", true)

	# 8. Persis Bronze Smithy & Domed Pottery Kiln
	SSNE3DArchKit.build_kiln_smithy(_world_root, _world_root, Vector3(-11.5, 0.0, -5.6), _fire_lights, _embers)

	# 9. Royal Scribe Archive Hall (with Lapis-Lazuli Glazed Frieze & Fluted Portico)
	SSNE3DArchKit.build_scribe_archive(_world_root, Vector3(12.2, 0.0, -5.4))

	# 10. Bazaar Pavilions (Crimson & Lapis Canopies with Pottery & Trade Goods)
	SSNE3DArchKit.build_bazaar_stall(_world_root, Vector3(-5.8, 0.04, 1.4), false)
	SSNE3DArchKit.build_bazaar_stall(_world_root, Vector3(6.2, 0.04, 1.8), true)

	# 11. Fortified Twin-Tower East Gatehouse (with Lapis Frieze & Flaming Braziers)
	SSNE3DArchKit.build_east_gatehouse(_world_root, _world_root, Vector3(16.6, 0.0, 2.5), _fire_lights, _embers)

	# 12. Stone Courtyard Wells, Cypress Trees, Pomegranate Shrubs & Zagros Boulders
	SSNE3DArchKit.build_stone_well(_world_root, Vector3(-5.8, 0.0, -14.2))
	SSNE3DArchKit.build_stone_well(_world_root, Vector3(4.2, 0.0, -14.2))

	for tp in [
		Vector3(-16.8, 0.0, -7.2), Vector3(-8.6, 0.0, -14.0),
		Vector3(6.8, 0.0, -14.0), Vector3(15.6, 0.0, -8.8),
		Vector3(14.8, 0.0, 9.6), Vector3(-9.4, 0.0, 10.2),
	]:
		SSNE3DArchKit.build_cypress(_world_root, tp as Vector3, 1.05)

	for pp in [
		Vector3(-15.5, 0.0, -2.5), Vector3(-2.6, 0.0, -14.4),
		Vector3(8.5, 0.0, -13.8), Vector3(3.2, 0.0, 10.4),
		Vector3(19.8, 0.0, -2.2), Vector3(20.4, 0.0, 7.6),
	]:
		SSNE3DArchKit.build_pomegranate_shrub(_world_root, pp as Vector3)

	for bp in [
		Vector3(-19.5, 0.0, -12.0), Vector3(-19.0, 0.0, 7.5),
		Vector3(21.5, 0.0, -6.5), Vector3(23.5, 0.0, 9.2),
	]:
		SSNE3DArchKit.build_zagros_boulder(_world_root, bp as Vector3, 1.15)

	# 13. World Perimeter Invisible Collision Boundaries
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, 3.0, -20.5), Vector3(66.0, 6.0, 1.0), "dark_basalt", true).visible = false
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, 3.0, 20.5), Vector3(66.0, 6.0, 1.0), "dark_basalt", true).visible = false
	SSNE3DArchKit.add_box(_world_root, Vector3(-24.5, 3.0, 0.0), Vector3(1.0, 6.0, 44.0), "dark_basalt", true).visible = false
	SSNE3DArchKit.add_box(_world_root, Vector3(30.5, 3.0, 0.0), Vector3(1.0, 6.0, 44.0), "dark_basalt", true).visible = false


func _spawn_3d_npcs_and_landmarks() -> void:
	_spawn_3d_npc(Vector3(-2.0, 0.04, -1.6), "res://assets/characters/chr_azarbod_ast_b1_001.png", "آذربد (سنگ‌خوان)", "azarbod")
	_spawn_3d_npc(Vector3(7.2, 0.04, -2.4), "res://assets/characters/chr_mehrayin_ast_b1_002.png", "مهرآیین (پیشگو)", "mehrayin")

	player.interactables.append({"key": "black_stone", "label": "بررسی سنگ سیاه (هفت خط)", "pos": Vector3(0.0, 0.05, -5.5), "radius": 4.0})
	player.interactables.append({"key": "qanat", "label": "بازرسی آب قنات", "pos": Vector3(-5.8, 0.05, -10.8), "radius": 3.5})
	player.interactables.append({"key": "portal_royal_road", "label": "سفر به راه شاهی (شرق)", "pos": Vector3(26.2, 0.05, 2.5), "radius": 3.8})


func _spawn_3d_phase3_enemies() -> void:
	_spawn_enemy(Vector3(20.6, 0.05, 0.4), "راهزن جاده شاهی", "res://assets/enemies/eny_road_bandit_ast_b1_042.png", 68, 11, 4.1, 30, 14)
	_spawn_enemy(Vector3(23.8, 0.05, 4.6), "راهزن جاده شاهی", "res://assets/enemies/eny_road_bandit_ast_b1_042.png", 72, 12, 4.2, 32, 16)
	_spawn_enemy(Vector3(26.0, 0.05, -1.2), "پیش‌آهنگ مهاجم", "res://assets/enemies/eny_frontier_hostile_ast_b1_047.png", 95, 15, 4.5, 48, 24)
	_spawn_enemy(Vector3(1.8, 0.05, -16.0), "گرگ زاگرس", "res://assets/enemies/eny_zagros_wolf_m9.png", 54, 10, 5.2, 26, 10)


func _spawn_enemy(pos: Vector3, ename: String, tex: String, mhp: int, dmg: int, spd: float, xp_r: int, sig_r: int) -> void:
	var en := SSNE3DEnemy.new()
	en.position = pos
	en.enemy_name_fa = ename
	en.tex_path = tex
	en.max_hp = mhp
	en.attack_damage = dmg
	en.move_speed = spd
	en.xp_reward = xp_r
	en.siglos_reward = sig_r
	_world_root.add_child(en)
	en.hit_camera_shake.connect(_add_camera_shake)
	en.enemy_defeated.connect(func(n: String, x: int, s: int) -> void:
		_on_combat_feedback("%s شکست خورد! (+%d XP | +%d سکه)" % [n, x, s])
	)


func _spawn_3d_npc(pos: Vector3, tex_path: String, label_text: String, action_key: String) -> void:
	var holder := Node3D.new()
	holder.position = pos
	_world_root.add_child(holder)

	var sh := MeshInstance3D.new()
	var sc := CylinderMesh.new()
	sc.top_radius = 0.54
	sc.bottom_radius = 0.54
	sc.height = 0.02
	sc.radial_segments = 14
	sh.mesh = sc
	sh.position = Vector3(0.0, 0.03, 0.0)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.01, 0.01, 0.02, 0.48)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh.material_override = smat
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(sh)

	var sp := Sprite3D.new()
	if ResourceLoader.exists(tex_path):
		sp.texture = load(tex_path) as Texture2D
	sp.pixel_size = 0.0195
	sp.position = Vector3(0.0, 1.15, 0.0)
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sp.shaded = true
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(sp)

	var lbl := Label3D.new()
	lbl.text = label_text
	lbl.position = Vector3(0.0, 2.60, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 26
	lbl.outline_size = 6
	lbl.modulate = Color(0.95, 0.84, 0.56, 1.0)
	lbl.outline_modulate = Color(0.04, 0.03, 0.04, 1.0)
	lbl.pixel_size = 0.0082
	holder.add_child(lbl)

	player.interactables.append({"key": action_key, "label": "گفتگو با " + label_text, "pos": pos, "radius": 3.3})


func _process(delta: float) -> void:
	_t += delta
	if _shake_amount > 0.0:
		_shake_amount = maxf(0.0, _shake_amount - delta * 2.2)
	_snap_camera_to_player(clampf(delta * 6.5, 0.0, 1.0))

	for fl in _fire_lights:
		var fd: Dictionary = fl as Dictionary
		var ph: float = float(fd["phase"])
		var flk: float = 1.0 + 0.16 * sin(_t * 9.5 + ph) + 0.10 * cos(_t * 17.8 + ph * 1.3)
		var l: OmniLight3D = fd["light"] as OmniLight3D
		if l != null:
			l.light_energy = float(fd["base_e"]) * flk
		var fg: Node3D = fd["flame"] as Node3D
		if fg != null:
			fg.scale = Vector3(0.92 + 0.10 * flk, 0.84 + 0.24 * flk, 0.92 + 0.10 * flk)
			fg.rotation.y += delta * 2.6

	for em in _embers:
		var ed: Dictionary = em as Dictionary
		var r: float = float(ed["rise"]) + delta * float(ed["speed"])
		if r > 1.0:
			r -= 1.0
		ed["rise"] = r
		var m: MeshInstance3D = ed["mesh"] as MeshInstance3D
		if m != null:
			var orig: Vector3 = ed["origin"] as Vector3
			var ph: float = float(ed["phase"])
			m.position = orig + Vector3(sin(_t * 2.5 + ph) * 0.46 * r, r * 3.3, cos(_t * 2.2 + ph) * 0.46 * r)
			var sc: float = maxf(0.05, sin(r * PI))
			m.scale = Vector3(sc, sc, sc)


# ==============================================================================
# CLEAN DIABLO DARK-IRON HUD (LOCKED LTR SO JOYSTICK IS ALWAYS BOTTOM-LEFT)
# ==============================================================================

func _make_iron_box(bg: Color, border: Color, bw: int = 2, radius: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


func _style_iron_btn(btn: Button, bg: Color, border: Color, fsz: int = 14) -> void:
	btn.add_theme_stylebox_override("normal", _make_iron_box(bg, border, 2, 8))
	btn.add_theme_stylebox_override("hover", _make_iron_box(bg.lightened(0.14), border.lightened(0.14), 2, 8))
	btn.add_theme_stylebox_override("pressed", _make_iron_box(bg.darkened(0.16), border, 2, 8))
	btn.add_theme_stylebox_override("disabled", _make_iron_box(Color(0.08, 0.08, 0.10, 0.65), Color(0.26, 0.24, 0.22, 0.55), 1, 8))
	btn.add_theme_color_override("font_color", Color(0.95, 0.89, 0.76, 1.0))
	btn.add_theme_font_size_override("font_size", fsz)


func _build_diablo_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.name = "Diablo3DHUD"
	_hud.layer = 30
	add_child(_hud)

	var hud_root := Control.new()
	hud_root.name = "HUDRootLTR"
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.layout_direction = Control.LAYOUT_DIRECTION_LTR
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(hud_root)

	var top_bar := PanelContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 10
	top_bar.offset_top = 10
	top_bar.offset_right = -10
	top_bar.offset_bottom = 108
	top_bar.add_theme_stylebox_override("panel", _make_iron_box(Color(0.06, 0.055, 0.075, 0.88), Color(0.52, 0.38, 0.22, 0.90), 2, 10))
	hud_root.add_child(top_bar)

	var top_vb := VBoxContainer.new()
	top_vb.add_theme_constant_override("separation", 4)
	top_bar.add_child(top_vb)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	top_vb.add_child(row1)

	var btn_menu := Button.new()
	btn_menu.text = "منو"
	btn_menu.custom_minimum_size = Vector2(62, 32)
	_style_iron_btn(btn_menu, Color(0.12, 0.11, 0.15, 0.95), Color(0.55, 0.42, 0.24, 0.90), 13)
	btn_menu.pressed.connect(func() -> void: SSNESceneFlow.goto_scene(MAIN_MENU_SCENE))
	row1.add_child(btn_menu)

	var btn_save := Button.new()
	btn_save.text = "ذخیره"
	btn_save.custom_minimum_size = Vector2(66, 32)
	_style_iron_btn(btn_save, Color(0.12, 0.11, 0.15, 0.95), Color(0.55, 0.42, 0.24, 0.90), 13)
	btn_save.pressed.connect(func() -> void:
		SSNEPlayerState.save_game(Vector2(960, 860), SELF_SCENE)
		_on_combat_feedback("بازی ذخیره شد.")
	)
	row1.add_child(btn_save)

	var bars_vb := VBoxContainer.new()
	bars_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars_vb.add_theme_constant_override("separation", 3)
	row1.add_child(bars_vb)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(0, 14)
	_hp_bar.show_percentage = false
	_hp_bar.add_theme_stylebox_override("background", _make_iron_box(Color(0.08, 0.04, 0.05, 1.0), Color(0.35, 0.14, 0.14, 0.9), 1, 4))
	_hp_bar.add_theme_stylebox_override("fill", _make_iron_box(Color(0.68, 0.11, 0.12, 1.0), Color(0.92, 0.28, 0.22, 1.0), 1, 4))
	bars_vb.add_child(_hp_bar)

	_stam_bar = ProgressBar.new()
	_stam_bar.custom_minimum_size = Vector2(0, 10)
	_stam_bar.show_percentage = false
	_stam_bar.add_theme_stylebox_override("background", _make_iron_box(Color(0.08, 0.07, 0.04, 1.0), Color(0.35, 0.26, 0.12, 0.9), 1, 4))
	_stam_bar.add_theme_stylebox_override("fill", _make_iron_box(Color(0.76, 0.50, 0.14, 1.0), Color(0.96, 0.74, 0.30, 1.0), 1, 4))
	bars_vb.add_child(_stam_bar)

	_stats_lbl = Label.new()
	_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stats_lbl.add_theme_font_size_override("font_size", 11)
	_stats_lbl.add_theme_color_override("font_color", Color(0.86, 0.78, 0.64, 0.95))
	bars_vb.add_child(_stats_lbl)

	_quest_lbl = Label.new()
	_quest_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quest_lbl.add_theme_font_size_override("font_size", 12)
	_quest_lbl.add_theme_color_override("font_color", Color(0.96, 0.76, 0.38, 1.0))
	top_vb.add_child(_quest_lbl)

	_feedback_lbl = Label.new()
	_feedback_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_feedback_lbl.offset_top = 114
	_feedback_lbl.offset_bottom = 140
	_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_lbl.add_theme_font_size_override("font_size", 13)
	_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.48, 1.0))
	hud_root.add_child(_feedback_lbl)

	# Bottom-Left: Touch Virtual Joystick (locked LTR)
	_joystick = JOYSTICK_SCENE.instantiate() as SSNEVirtualJoystick
	_joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joystick.offset_left = 22
	_joystick.offset_top = -200
	_joystick.offset_right = 198
	_joystick.offset_bottom = -24
	_joystick.direction_changed.connect(player.set_joystick_input)
	hud_root.add_child(_joystick)

	# Bottom-Right: Symmetric 2x2 Diablo Combat, Seal & Interact Cluster
	var act_grid := GridContainer.new()
	act_grid.columns = 2
	act_grid.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	act_grid.offset_left = -224
	act_grid.offset_top = -164
	act_grid.offset_right = -16
	act_grid.offset_bottom = -20
	act_grid.add_theme_constant_override("h_separation", 10)
	act_grid.add_theme_constant_override("v_separation", 10)
	hud_root.add_child(act_grid)

	var btn_atk := Button.new()
	btn_atk.text = "⚔ ضربه"
	btn_atk.custom_minimum_size = Vector2(96, 60)
	_style_iron_btn(btn_atk, Color(0.32, 0.09, 0.09, 0.94), Color(0.84, 0.36, 0.22, 0.95), 15)
	btn_atk.pressed.connect(player.trigger_attack)
	act_grid.add_child(btn_atk)

	var btn_dodge := Button.new()
	btn_dodge.text = "⚡ جاخالی"
	btn_dodge.custom_minimum_size = Vector2(96, 60)
	_style_iron_btn(btn_dodge, Color(0.14, 0.13, 0.18, 0.94), Color(0.56, 0.46, 0.28, 0.95), 14)
	btn_dodge.pressed.connect(player.trigger_dodge)
	act_grid.add_child(btn_dodge)

	_btn_seal = Button.new()
	_btn_seal.text = "✦ مُهر آتش"
	_btn_seal.custom_minimum_size = Vector2(96, 60)
	_style_iron_btn(_btn_seal, Color(0.10, 0.18, 0.34, 0.94), Color(0.88, 0.68, 0.28, 0.95), 13)
	_btn_seal.pressed.connect(player.trigger_seal_burst)
	act_grid.add_child(_btn_seal)

	_btn_interact = Button.new()
	_btn_interact.text = "تعامل"
	_btn_interact.custom_minimum_size = Vector2(96, 60)
	_btn_interact.disabled = true
	_style_iron_btn(_btn_interact, Color(0.28, 0.20, 0.08, 0.94), Color(0.92, 0.72, 0.32, 0.95), 14)
	_btn_interact.pressed.connect(_on_interact_pressed)
	act_grid.add_child(_btn_interact)

	# Dialogue Modal Panel
	_dlg_panel = PanelContainer.new()
	_dlg_panel.visible = false
	_dlg_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_dlg_panel.offset_left = 18
	_dlg_panel.offset_top = -340
	_dlg_panel.offset_right = -18
	_dlg_panel.offset_bottom = -178
	_dlg_panel.add_theme_stylebox_override("panel", _make_iron_box(Color(0.06, 0.05, 0.07, 0.96), Color(0.76, 0.56, 0.26, 0.95), 2, 12))
	hud_root.add_child(_dlg_panel)

	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 6)
	_dlg_panel.add_child(dvb)

	_dlg_speaker = Label.new()
	_dlg_speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dlg_speaker.add_theme_font_size_override("font_size", 15)
	_dlg_speaker.add_theme_color_override("font_color", Color(0.96, 0.78, 0.38, 1.0))
	dvb.add_child(_dlg_speaker)

	_dlg_body = Label.new()
	_dlg_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dlg_body.add_theme_font_size_override("font_size", 13)
	_dlg_body.add_theme_color_override("font_color", Color(0.92, 0.89, 0.84, 1.0))
	dvb.add_child(_dlg_body)

	_dlg_reward = Label.new()
	_dlg_reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dlg_reward.add_theme_font_size_override("font_size", 12)
	_dlg_reward.add_theme_color_override("font_color", Color(0.55, 0.90, 0.58, 1.0))
	dvb.add_child(_dlg_reward)

	var btn_close := Button.new()
	btn_close.text = "بستن"
	btn_close.custom_minimum_size = Vector2(88, 34)
	_style_iron_btn(btn_close, Color(0.24, 0.10, 0.10, 0.95), Color(0.78, 0.36, 0.26, 0.95), 13)
	btn_close.pressed.connect(func() -> void: _dlg_panel.visible = false)
	dvb.add_child(btn_close)


func _on_seal_cooldown_changed(remaining: float, _total: float) -> void:
	if _btn_seal == null:
		return
	if remaining > 0.05:
		_btn_seal.disabled = true
		_btn_seal.text = "✦ %.1fث" % remaining
	else:
		_btn_seal.disabled = false
		_btn_seal.text = "✦ مُهر آتش"


func _refresh_hud_stats() -> void:
	if _hp_bar == null:
		return
	_hp_bar.max_value = SSNEPlayerState.max_hp
	_hp_bar.value = SSNEPlayerState.hp
	_stam_bar.max_value = SSNEPlayerState.max_stamina
	_stam_bar.value = SSNEPlayerState.stamina
	_stats_lbl.text = "سطح %d | XP %d/%d | HP %d/%d | سکه %d" % [
		SSNEPlayerState.level, SSNEPlayerState.xp, SSNEPlayerState.xp_to_next,
		SSNEPlayerState.hp, SSNEPlayerState.max_hp, SSNEPlayerState.siglos
	]


func _refresh_quest_banner() -> void:
	if _quest_lbl == null:
		return
	var q_txt: String = SSNEQuestSystem.get_active_objective_text_fa() if SSNEQuestSystem.has_method("get_active_objective_text_fa") else "سنگ سیاه شمال میدان پارس را بررسی کنید."
	_quest_lbl.text = "مأموریت: " + q_txt


func _on_nearby_interactable_changed(action_key: String, display_label: String) -> void:
	if _btn_interact == null:
		return
	_btn_interact.disabled = action_key.is_empty()
	_btn_interact.text = "✦ تعامل" if not action_key.is_empty() else "تعامل"
	if not display_label.is_empty():
		_feedback_lbl.text = display_label


func _on_combat_feedback(msg: String) -> void:
	if _feedback_lbl != null:
		_feedback_lbl.text = msg


func _on_interact_pressed() -> void:
	var key: String = player.active_interact_key
	if key.is_empty():
		return
	if key == "azarbod":
		SSNEQuestSystem.on_talk_azarbod()
		_show_dialogue("آذربد (سنگ‌خوان)", "سنگ سیاه در شمال میدان دوباره داغ شده است... هفت خط آن زیر نور آتشدان‌ها می‌درخشد. مراقب راهزنان بیرون دروازه شرقی باش.", "")
	elif key == "mehrayin":
		SSNEQuestSystem.on_talk_mehrayin()
		_show_dialogue("مهرآیین (پیشگو)", "بوی خاکستر و فراموشی از شرق می‌آید. قدرت مُهر آتش در دستانت بیدار شده؛ بیرون دروازه شرقی راهزنان کمین کرده‌اند.", "")
	elif key == "black_stone":
		SSNEQuestSystem.on_inspect_black_stone()
		SSNE3DCombatVFX.spawn_seal_shockwave(_world_root, Vector3(0.0, 0.08, -5.5), 4.8)
		_add_camera_shake(0.30)
		if SSNEAudio != null:
			SSNEAudio.play_sfx("seal_stamp", -2.0)
		_show_dialogue("سنگ سیاه (هفت خط)", "بازالت کهن زیر انگشتانت می‌تپد. هفت خط سوزان در دل سنگ حک شده؛ نخستین مُهر بیدار شده است.", "+25 XP")
		SSNEPlayerState.add_xp(25)
	elif key == "qanat":
		SSNEQuestSystem.on_inspect_qanat()
		_show_dialogue("قنات پارس", "آب سرد قنات در تاریکی می‌درخشد، اما در عمق آن رگه‌هایی از خاکستر تیره جریان دارد.", "+15 XP")
		SSNEPlayerState.add_xp(15)
	elif key == "portal_royal_road":
		SSNESceneFlow.goto_scene(ROYAL_ROAD_SCENE)


func _show_dialogue(speaker: String, body: String, reward: String) -> void:
	_dlg_speaker.text = speaker
	_dlg_body.text = body
	_dlg_reward.text = reward
	_dlg_panel.visible = true
