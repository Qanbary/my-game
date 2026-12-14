extends Node3D
## Book I — Chapter 1: "The Stone Without a Name" (LOC-SET-START, Persis ~500 BCE)
## TRUE 3D DIABLO-ISOMETRIC PIXEL-ART ENGINE — PHASE 1 FOUNDATION
## - 100% True 3D (Node3D, Camera3D at Diablo isometric angle, DirectionalLight3D real shadows,
##   flickering OmniLight3D braziers, WorldEnvironment ACES tonemap + depth fog + glow).
## - Crisp 3D pixel-art PBR materials (TEXTURE_FILTER_NEAREST + procedural Normal Maps + world triplanar).
## - Zero legacy 2D Node2D clutter (M11/M12/M13/M16/M18/M19 2D overlays completely decoupled).
## - Full gameplay preserved: 3D movement (touch joystick + keyboard), Azarbod, Mehrayin,
##   Black Stone Sanctuary, Qanat inspection, East Gate portal, Quests, Save/Load & Audio.

const MAIN_MENU_SCENE: String = "res://scenes/menus/main_menu.tscn"
const ROYAL_ROAD_SCENE: String = "res://scenes/world/royal_road_waystation.tscn"
const SELF_SCENE: String = "res://scenes/world/persis_starting_settlement.tscn"
const JOYSTICK_SCENE: PackedScene = preload("res://ui/controls/virtual_joystick.tscn")

const CAM_PITCH_DEG: float = -46.0
const CAM_YAW_DEG: float = 32.0
const CAM_DISTANCE: float = 22.5

var player: SSNE3DPlayer = null
var camera: Camera3D = null
var _world_root: Node3D = null
var _fire_lights: Array = [] # Array of Dicts: {light: OmniLight3D, flame: MeshInstance3D, base_e: float, phase: float}
var _embers: Array = [] # Array of Dicts: {mesh: MeshInstance3D, origin: Vector3, rise: float, speed: float, phase: float}
var _t: float = 0.0

# Minimal Diablo Dark-Iron HUD
var _hud: CanvasLayer = null
var _joystick: SSNEVirtualJoystick = null
var _hp_bar: ProgressBar = null
var _stam_bar: ProgressBar = null
var _stats_lbl: Label = null
var _quest_lbl: Label = null
var _feedback_lbl: Label = null
var _btn_interact: Button = null
var _dlg_panel: PanelContainer = null
var _dlg_speaker: Label = null
var _dlg_body: Label = null
var _dlg_reward: Label = null


func _ready() -> void:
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
	_build_diablo_hud()

	SSNEPlayerState.stats_changed.connect(_refresh_hud_stats)
	SSNEQuestSystem.quest_updated.connect(func(_q: String, _s: String) -> void: _refresh_quest_banner())
	_refresh_hud_stats()
	_refresh_quest_banner()
	SSNEDiagnostics.log_info("Book1Ch1_3D", "Persis True 3D Diablo Pixel-Art Engine live")


func _setup_diablo_environment_and_lights() -> void:
	# 1. WorldEnvironment — Diablo IV Dark Twilight ACES Tonemap + Depth Fog + Warm Ember Glow
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.035, 0.03, 0.048, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.16, 0.19, 0.28, 1.0)
	env.ambient_light_energy = 0.52
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.08
	env.fog_enabled = true
	env.fog_light_color = Color(0.08, 0.07, 0.11, 1.0)
	env.fog_density = 0.014
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_bloom = 0.18

	var we := WorldEnvironment.new()
	we.name = "DiabloWorldEnvironment"
	we.environment = env
	add_child(we)

	# 2. DirectionalLight3D — Low-angle dramatic dusk/moonlight casting REAL 3D shadows!
	var sun := DirectionalLight3D.new()
	sun.name = "DiabloKeyLight"
	sun.rotation_degrees = Vector3(-42.0, -36.0, 0.0)
	sun.light_color = Color(0.76, 0.66, 0.56)
	sun.light_energy = 0.88
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 52.0
	sun.shadow_blur = 1.4
	add_child(sun)


func _spawn_3d_player_and_camera() -> void:
	player = SSNE3DPlayer.new()
	player.name = "Player3D"
	player.position = Vector3(0.0, 0.25, 3.0)
	add_child(player)
	player.nearby_interactable_changed.connect(_on_nearby_interactable_changed)
	player.combat_feedback.connect(_on_combat_feedback)

	# True Diablo Isometric Camera3D
	camera = Camera3D.new()
	camera.name = "DiabloIsoCamera3D"
	camera.fov = 30.0
	camera.near = 0.5
	camera.far = 140.0
	camera.rotation_degrees = Vector3(CAM_PITCH_DEG, CAM_YAW_DEG, 0.0)
	add_child(camera)
	camera.current = true
	_snap_camera_to_player(1.0)


func _snap_camera_to_player(weight: float) -> void:
	if camera == null or player == null:
		return
	var back_dir: Vector3 = camera.global_transform.basis.z.normalized()
	var target_pos: Vector3 = player.global_position + Vector3(0.0, 1.0, 0.0) + back_dir * CAM_DISTANCE
	if weight >= 0.99:
		camera.global_position = target_pos
	else:
		camera.global_position = camera.global_position.lerp(target_pos, weight)


func _add_box(parent: Node3D, pos: Vector3, sz: Vector3, mat_key: String, with_collision: bool = true, rot_y_deg: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = SSNE3DPixelMaterials.get_material(mat_key)
	mi.position = pos
	mi.rotation_degrees.y = rot_y_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)

	if with_collision:
		var body := StaticBody3D.new()
		body.position = pos
		body.rotation_degrees.y = rot_y_deg
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = sz
		col.shape = shape
		body.add_child(col)
		parent.add_child(body)
	return mi


func _add_cylinder(parent: Node3D, pos: Vector3, rad_top: float, rad_bot: float, height: float, mat_key: String, with_collision: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rad_top
	cm.bottom_radius = rad_bot
	cm.height = height
	cm.radial_segments = 10
	mi.mesh = cm
	mi.material_override = SSNE3DPixelMaterials.get_material(mat_key)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)

	if with_collision:
		var body := StaticBody3D.new()
		body.position = pos
		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = maxf(rad_top, rad_bot)
		shape.height = height
		col.shape = shape
		body.add_child(col)
		parent.add_child(body)
	return mi


func _build_3d_persis_settlement() -> void:
	# 1. Continuous Zagros Foothill Ground Plane (with solid floor collision)
	_add_box(_world_root, Vector3(0.0, -0.5, 0.0), Vector3(110.0, 1.0, 90.0), "zagros_earth", true)

	# 2. Central Raised Achaemenid Dressed Limestone Plaza (+0.18m terrace)
	_add_box(_world_root, Vector3(0.0, 0.09, 0.0), Vector3(17.5, 0.18, 15.5), "limestone_plaza", false)
	# Plaza perimeter stone curbs
	_add_box(_world_root, Vector3(0.0, 0.12, 7.9), Vector3(18.0, 0.24, 0.45), "carved_limestone", false)
	_add_box(_world_root, Vector3(0.0, 0.12, -7.9), Vector3(18.0, 0.24, 0.45), "carved_limestone", false)

	# 3. East Royal Road Stone-Edged Lane
	_add_box(_world_root, Vector3(17.0, 0.04, 2.5), Vector3(20.0, 0.08, 4.8), "limestone_plaza", false)

	# 4. Sunken Qanat Water Canal (North of Plaza, z = -10.5) with stone banks & 2 arched bridges
	_add_box(_world_root, Vector3(-2.0, 0.06, -10.5), Vector3(44.0, 0.12, 2.6), "qanat_water", false)
	_add_box(_world_root, Vector3(-2.0, 0.28, -9.0), Vector3(44.0, 0.56, 0.55), "carved_limestone", false)
	_add_box(_world_root, Vector3(-2.0, 0.28, -12.0), Vector3(44.0, 0.56, 0.55), "carved_limestone", false)
	# Qanat Footbridges at x = -5.5 and x = 0.0
	for bx in [-5.5, 0.0]:
		_add_box(_world_root, Vector3(bx, 0.34, -10.5), Vector3(3.2, 0.28, 3.8), "carved_limestone", false)
		_add_box(_world_root, Vector3(bx - 1.45, 0.72, -10.5), Vector3(0.32, 0.52, 3.8), "carved_limestone", true)
		_add_box(_world_root, Vector3(bx + 1.45, 0.72, -10.5), Vector3(0.32, 0.52, 3.8), "carved_limestone", true)

	# 5. HERO CENTERPIECE: 3D Black Stone Sanctuary (North edge of Central Plaza, z = -5.4)
	_build_3d_black_stone_sanctuary(Vector3(0.0, 0.18, -5.4))

	# 6. Four Fluted Achaemenid Plaza Columns
	for cp in [Vector3(-6.8, 0.18, -4.8), Vector3(6.8, 0.18, -4.8), Vector3(-6.8, 0.18, 5.4), Vector3(6.8, 0.18, 5.4)]:
		_build_3d_achaemenid_column(cp as Vector3)

	# 7. 3D Mudbrick Courtyard Houses (West & South Residential Quarter)
	_build_3d_courtyard_house(Vector3(-13.8, 0.0, 1.5), 0.0)
	_build_3d_courtyard_house(Vector3(-13.5, 0.0, 11.2), 90.0)
	_build_3d_courtyard_house(Vector3(-3.5, 0.0, 12.2), 0.0)
	_build_3d_courtyard_house(Vector3(9.5, 0.0, 11.8), 180.0)

	# 8. 3D Persis Bronze Smithy & Domed Pottery Kiln (Northwest Artisan Quarter)
	_build_3d_kiln_smithy(Vector3(-11.2, 0.0, -5.6))

	# 9. 3D Royal Scribe Archive Hall (Northeast Administrative Quarter)
	_build_3d_scribe_archive(Vector3(11.8, 0.0, -5.2))

	# 10. 3D Bazaar Pavilions with Crimson Canopies
	_build_3d_bazaar_stall(Vector3(-5.8, 0.18, 1.4))
	_build_3d_bazaar_stall(Vector3(6.2, 0.18, 1.8))

	# 11. 3D Fortified Twin-Tower East Gatehouse (Walkable archway along Royal Road!)
	_build_3d_east_gatehouse(Vector3(16.2, 0.0, 2.5))

	# 12. 3D Stepped Persian Cypress Trees around the settlement & Qanat
	for tp in [
		Vector3(-16.5, 0.0, -7.2), Vector3(-8.4, 0.0, -13.6),
		Vector3(6.2, 0.0, -13.6), Vector3(15.2, 0.0, -8.5),
		Vector3(14.5, 0.0, 9.2), Vector3(-9.2, 0.0, 9.8),
	]:
		_build_3d_cypress(tp as Vector3)

	# 13. World Perimeter Invisible Collision Boundaries
	_add_box(_world_root, Vector3(0.0, 3.0, -20.0), Vector3(64.0, 6.0, 1.0), "dark_basalt", true).visible = false
	_add_box(_world_root, Vector3(0.0, 3.0, 20.0), Vector3(64.0, 6.0, 1.0), "dark_basalt", true).visible = false
	_add_box(_world_root, Vector3(-24.0, 3.0, 0.0), Vector3(1.0, 6.0, 44.0), "dark_basalt", true).visible = false
	_add_box(_world_root, Vector3(30.0, 3.0, 0.0), Vector3(1.0, 6.0, 44.0), "dark_basalt", true).visible = false


func _build_3d_black_stone_sanctuary(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	_world_root.add_child(root)

	# Stepped stone dais
	_add_box(root, Vector3(0.0, 0.16, 0.0), Vector3(5.6, 0.32, 4.0), "carved_limestone", false)
	_add_box(root, Vector3(0.0, 0.42, 0.0), Vector3(4.2, 0.22, 2.8), "dark_basalt", false)

	# The Black Stone Monolith ("سنگ سیاه — هفت خط")
	_add_box(root, Vector3(0.0, 1.75, 0.0), Vector3(1.25, 2.55, 0.85), "dark_basalt", true)
	_add_box(root, Vector3(0.0, 3.15, 0.0), Vector3(0.85, 0.35, 0.62), "dark_basalt", false)

	# Glowing engraved Seven Lines slit on south face of the Black Stone
	for i in range(3):
		var slit := _add_box(root, Vector3(-0.26 + float(i) * 0.26, 1.95, 0.44), Vector3(0.06, 1.05, 0.04), "ember_glow", false)
		slit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Twin Sanctuary Fire Braziers with live flickering OmniLight3D + rising embers
	_build_3d_fire_brazier(pos + Vector3(-2.3, 0.32, 1.25), 2.4, 12.0)
	_build_3d_fire_brazier(pos + Vector3(2.3, 0.32, 1.25), 2.4, 12.0)


func _build_3d_achaemenid_column(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	_world_root.add_child(root)
	_add_box(root, Vector3(0.0, 0.22, 0.0), Vector3(1.15, 0.44, 1.15), "carved_limestone", true)
	_add_cylinder(root, Vector3(0.0, 2.15, 0.0), 0.32, 0.38, 3.45, "carved_limestone", false)
	_add_box(root, Vector3(0.0, 4.0, 0.0), Vector3(1.12, 0.32, 0.85), "carved_limestone", false)


func _build_3d_fire_brazier(pos: Vector3, energy: float = 2.2, light_range: float = 11.5) -> void:
	var root := Node3D.new()
	root.position = pos
	_world_root.add_child(root)

	# Carved stone pedestal + bronze fire bowl
	_add_box(root, Vector3(0.0, 0.42, 0.0), Vector3(0.82, 0.84, 0.82), "carved_limestone", true)
	_add_cylinder(root, Vector3(0.0, 0.98, 0.0), 0.56, 0.34, 0.32, "bronze_metal", false)

	# Glowing 3D Flame Core Mesh
	var flame := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.42, 0.58, 0.42)
	flame.mesh = fm
	flame.material_override = SSNE3DPixelMaterials.get_material("ember_glow")
	flame.position = Vector3(0.0, 1.32, 0.0)
	flame.rotation_degrees = Vector3(12.0, 45.0, 10.0)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(flame)

	# Real 3D Flickering OmniLight3D
	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 1.85, 0.0)
	light.light_color = Color(1.0, 0.48, 0.14)
	light.light_energy = energy
	light.omni_range = light_range
	light.omni_attenuation = 1.4
	light.shadow_enabled = false
	root.add_child(light)

	var ph: float = float(_fire_lights.size()) * 1.9 + 0.5
	_fire_lights.append({
		"light": light,
		"flame": flame,
		"base_e": energy,
		"phase": ph,
	})

	# Spawn 5 rising 3D glowing ember cubes per brazier
	for i in range(5):
		var em := MeshInstance3D.new()
		var eb := BoxMesh.new()
		eb.size = Vector3(0.09, 0.09, 0.09)
		em.mesh = eb
		em.material_override = SSNE3DPixelMaterials.get_material("ember_glow")
		em.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_world_root.add_child(em)
		_embers.append({
			"mesh": em,
			"origin": pos + Vector3(0.0, 1.35, 0.0),
			"rise": randf_range(0.0, 1.0),
			"speed": randf_range(0.28, 0.52),
			"phase": randf_range(0.0, TAU),
		})


func _build_3d_courtyard_house(pos: Vector3, rot_y_deg: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	_world_root.add_child(root)

	# Main mudbrick house volume + upper tower wing
	_add_box(root, Vector3(0.0, 1.85, 0.0), Vector3(6.2, 3.7, 5.2), "mudbrick_wall", true)
	_add_box(root, Vector3(-1.4, 4.15, -0.7), Vector3(2.8, 1.2, 3.0), "mudbrick_wall", false)
	# Roof parapet rim
	_add_box(root, Vector3(0.0, 3.85, 2.45), Vector3(6.3, 0.42, 0.35), "mudbrick_wall", false)
	_add_box(root, Vector3(0.0, 3.85, -2.45), Vector3(6.3, 0.42, 0.35), "mudbrick_wall", false)
	# Recessed dark cedar door & timber lintel
	_add_box(root, Vector3(0.6, 1.05, 2.62), Vector3(1.25, 2.1, 0.16), "cedar_timber", false)
	_add_box(root, Vector3(0.6, 2.22, 2.66), Vector3(1.65, 0.24, 0.26), "cedar_timber", false)
	# Protruding Persian cedar roof rafters
	for rx in [-2.2, -1.1, 0.0, 1.1, 2.2]:
		_add_box(root, Vector3(rx, 3.35, 2.68), Vector3(0.18, 0.18, 0.48), "cedar_timber", false)
	# Warm glowing slit window
	var win := _add_box(root, Vector3(-1.45, 2.1, 2.62), Vector3(0.62, 0.72, 0.12), "ember_glow", false)
	win.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_3d_kiln_smithy(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	_world_root.add_child(root)

	# Workshop stone base + mudbrick shed
	_add_box(root, Vector3(-1.2, 1.6, 0.0), Vector3(4.8, 3.2, 4.4), "mudbrick_wall", true)
	# Domed pottery kiln chimney
	_add_cylinder(root, Vector3(2.1, 1.6, 0.2), 1.05, 1.55, 3.2, "mudbrick_wall", true)
	_add_cylinder(root, Vector3(2.1, 3.55, 0.2), 0.55, 0.92, 0.95, "carved_limestone", false)
	# Glowing forge mouth
	_add_box(root, Vector3(2.1, 0.72, 1.55), Vector3(0.85, 0.95, 0.25), "ember_glow", false)
	_build_3d_fire_brazier(pos + Vector3(2.1, 0.0, 2.35), 2.5, 12.5)


func _build_3d_scribe_archive(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	_world_root.add_child(root)

	# Stepped monumental limestone platform
	_add_box(root, Vector3(0.0, 0.22, 0.0), Vector3(7.6, 0.44, 6.2), "carved_limestone", false)
	# Main archive hall
	_add_box(root, Vector3(0.0, 2.55, -0.6), Vector3(6.8, 4.3, 4.4), "carved_limestone", true)
	# Portico twin columns + heavy cedar portal
	_add_cylinder(root, Vector3(-2.1, 2.35, 2.2), 0.34, 0.40, 4.0, "carved_limestone", true)
	_add_cylinder(root, Vector3(2.1, 2.35, 2.2), 0.34, 0.40, 4.0, "carved_limestone", true)
	_add_box(root, Vector3(0.0, 4.55, 0.8), Vector3(7.2, 0.55, 3.6), "carved_limestone", false)
	_add_box(root, Vector3(0.0, 1.55, 1.62), Vector3(1.65, 2.55, 0.2), "cedar_timber", false)


func _build_3d_bazaar_stall(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	_world_root.add_child(root)

	# Four timber posts + sloped crimson woven canopy + wooden counter
	for cx in [-1.5, 1.5]:
		for cz in [-1.0, 1.0]:
			_add_box(root, Vector3(cx, 1.35, cz), Vector3(0.18, 2.7, 0.18), "cedar_timber", false)
	var canopy := _add_box(root, Vector3(0.0, 2.78, 0.0), Vector3(3.6, 0.18, 2.55), "crimson_cloth", false)
	canopy.rotation_degrees.x = 12.0
	_add_box(root, Vector3(0.0, 0.52, 0.0), Vector3(2.8, 1.04, 1.25), "cedar_timber", true)


func _build_3d_east_gatehouse(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	_world_root.add_child(root)

	# North & South fortified guard towers (walkable central road gap between z = -2.2 and z = +2.2!)
	_add_box(root, Vector3(0.0, 2.85, -4.4), Vector3(3.6, 5.7, 3.6), "carved_limestone", true)
	_add_box(root, Vector3(0.0, 2.85, 4.4), Vector3(3.6, 5.7, 3.6), "carved_limestone", true)
	# Overhead bridge lintel connecting the two towers above the road
	_add_box(root, Vector3(0.0, 4.65, 0.0), Vector3(3.2, 1.5, 5.4), "mudbrick_wall", false)
	# Twin flaming gate braziers
	_build_3d_fire_brazier(pos + Vector3(-2.3, 0.0, -2.5), 2.3, 12.0)
	_build_3d_fire_brazier(pos + Vector3(-2.3, 0.0, 2.5), 2.3, 12.0)


func _build_3d_cypress(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	_world_root.add_child(root)
	_add_cylinder(root, Vector3(0.0, 0.85, 0.0), 0.18, 0.26, 1.7, "cedar_timber", true)
	_add_cylinder(root, Vector3(0.0, 2.4, 0.0), 0.72, 1.05, 1.8, "cypress_foliage", false)
	_add_cylinder(root, Vector3(0.0, 3.9, 0.0), 0.42, 0.78, 1.7, "cypress_foliage", false)
	_add_cylinder(root, Vector3(0.0, 5.2, 0.0), 0.08, 0.44, 1.3, "cypress_foliage", false)


func _spawn_3d_npcs_and_landmarks() -> void:
	_spawn_3d_npc(Vector3(-1.8, 0.18, -1.6), "res://assets/characters/chr_azarbod_ast_b1_001.png", "آذربد (سنگ‌خوان)", "azarbod")
	_spawn_3d_npc(Vector3(6.8, 0.18, -2.6), "res://assets/characters/chr_mehrayin_ast_b1_002.png", "مهرآیین (پیشگو)", "mehrayin")

	# Register 3D interaction points on player
	player.interactables.append({"key": "black_stone", "label": "بررسی سنگ سیاه (هفت خط)", "pos": Vector3(0.0, 0.2, -5.4), "radius": 3.8})
	player.interactables.append({"key": "qanat", "label": "بازرسی آب قنات", "pos": Vector3(-5.5, 0.2, -10.5), "radius": 3.4})
	player.interactables.append({"key": "portal_royal_road", "label": "سفر به راه شاهی (شرق)", "pos": Vector3(22.5, 0.2, 2.5), "radius": 3.6})


func _spawn_3d_npc(pos: Vector3, tex_path: String, label_text: String, action_key: String) -> void:
	var holder := Node3D.new()
	holder.position = pos
	_world_root.add_child(holder)

	var sp := Sprite3D.new()
	if ResourceLoader.exists(tex_path):
		sp.texture = load(tex_path) as Texture2D
	sp.pixel_size = 0.0185
	sp.position = Vector3(0.0, 1.10, 0.0)
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sp.shaded = true
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(sp)

	var lbl := Label3D.new()
	lbl.text = label_text
	lbl.position = Vector3(0.0, 2.55, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 28
	lbl.outline_size = 6
	lbl.modulate = Color(0.95, 0.84, 0.56, 1.0)
	lbl.outline_modulate = Color(0.04, 0.03, 0.04, 1.0)
	lbl.pixel_size = 0.0085
	holder.add_child(lbl)

	player.interactables.append({"key": action_key, "label": "گفتگو با " + label_text, "pos": pos, "radius": 3.2})


func _process(delta: float) -> void:
	_t += delta
	_snap_camera_to_player(clampf(delta * 6.5, 0.0, 1.0))

	# Animate flickering 3D fire braziers
	for fl in _fire_lights:
		var fd: Dictionary = fl as Dictionary
		var ph: float = float(fd["phase"])
		var flk: float = 1.0 + 0.18 * sin(_t * 9.2 + ph) + 0.10 * cos(_t * 17.5 + ph * 1.3)
		var l: OmniLight3D = fd["light"] as OmniLight3D
		if l != null:
			l.light_energy = float(fd["base_e"]) * flk
		var fm: MeshInstance3D = fd["flame"] as MeshInstance3D
		if fm != null:
			fm.scale = Vector3(0.92 + 0.12 * flk, 0.85 + 0.25 * flk, 0.92 + 0.12 * flk)
			fm.rotation.y += delta * 2.2

	# Animate rising 3D glowing embers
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
			m.position = orig + Vector3(sin(_t * 2.4 + ph) * 0.45 * r, r * 3.1, cos(_t * 2.1 + ph) * 0.45 * r)
			var sc: float = maxf(0.05, sin(r * PI))
			m.scale = Vector3(sc, sc, sc)


# ==============================================================================
# CLEAN DIABLO DARK-IRON MINIMAL HUD (ZERO LEGACY 2D CLUTTER)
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

	# Top Bar: Dark Forged Iron Header
	var top_bar := PanelContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 10
	top_bar.offset_top = 10
	top_bar.offset_right = -10
	top_bar.offset_bottom = 112
	top_bar.add_theme_stylebox_override("panel", _make_iron_box(Color(0.06, 0.055, 0.075, 0.88), Color(0.52, 0.38, 0.22, 0.90), 2, 10))
	_hud.add_child(top_bar)

	var top_vb := VBoxContainer.new()
	top_vb.add_theme_constant_override("separation", 4)
	top_bar.add_child(top_vb)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	top_vb.add_child(row1)

	var btn_menu := Button.new()
	btn_menu.text = "منو"
	btn_menu.custom_minimum_size = Vector2(64, 34)
	_style_iron_btn(btn_menu, Color(0.12, 0.11, 0.15, 0.95), Color(0.55, 0.42, 0.24, 0.90), 13)
	btn_menu.pressed.connect(func() -> void: SSNESceneFlow.goto_scene(MAIN_MENU_SCENE))
	row1.add_child(btn_menu)

	var btn_save := Button.new()
	btn_save.text = "ذخیره"
	btn_save.custom_minimum_size = Vector2(68, 34)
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
	_feedback_lbl.offset_top = 118
	_feedback_lbl.offset_bottom = 144
	_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_lbl.add_theme_font_size_override("font_size", 13)
	_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.48, 1.0))
	_hud.add_child(_feedback_lbl)

	# Bottom-Left: Touch Virtual Joystick
	_joystick = JOYSTICK_SCENE.instantiate() as SSNEVirtualJoystick
	_joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joystick.offset_left = 22
	_joystick.offset_top = -200
	_joystick.offset_right = 198
	_joystick.offset_bottom = -24
	_joystick.direction_changed.connect(player.set_joystick_input)
	_hud.add_child(_joystick)

	# Bottom-Right: Clean Diablo Combat & Interact Buttons
	var act_grid := GridContainer.new()
	act_grid.columns = 2
	act_grid.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	act_grid.offset_left = -224
	act_grid.offset_top = -164
	act_grid.offset_right = -16
	act_grid.offset_bottom = -20
	act_grid.add_theme_constant_override("h_separation", 10)
	act_grid.add_theme_constant_override("v_separation", 10)
	_hud.add_child(act_grid)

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
	_hud.add_child(_dlg_panel)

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
		_show_dialogue("آذربد (سنگ‌خوان)", "سنگ سیاه در شمال میدان دوباره داغ شده است... هفت خط آن زیر نور آتشدان‌ها می‌درخشد. نزدیک شو و خودت ببین.", "")
	elif key == "mehrayin":
		SSNEQuestSystem.on_talk_mehrayin()
		_show_dialogue("مهرآیین (پیشگو)", "بوی خاکستر و فراموشی از شرق می‌آید. اگر آماده سفری، از دروازه شرقی راه شاهی گذر کن.", "")
	elif key == "black_stone":
		SSNEQuestSystem.on_inspect_black_stone()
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
