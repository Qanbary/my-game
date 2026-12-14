extends Node3D
## Book I — Chapter 1: "The Stone Without a Name" (LOC-SET-START, Persis ~500 BCE)
## TRUE 3D DIABLO-ISOMETRIC PIXEL-ART ENGINE — PHASE 4 UPGRADE
## - Full Diablo IV Dark-Iron & Crimson HUD (SSNE3DDiabloHUD) with sculpted Blood HP & Gold Energy Orbs,
##   Quick Heal Potion, and single Collapsible Tabbed Systems Drawer (مأموریت | شخصیت | کوله و مُهر | سیستم).
## - Live 3D Diablo Combat, 3D Seal Shockwave VFX, Dynamic Combat Light Flashes & 64x64 PBR Achaemenid World.

const MAIN_MENU_SCENE: String = "res://scenes/menus/main_menu.tscn"
const ROYAL_ROAD_SCENE: String = "res://scenes/world/royal_road_waystation.tscn"
const SELF_SCENE: String = "res://scenes/world/persis_starting_settlement.tscn"

const CAM_PITCH_DEG: float = -46.0
const CAM_YAW_DEG: float = 32.0
const CAM_DISTANCE: float = 25.0

var player: SSNE3DPlayer = null
var camera: Camera3D = null
var hud: SSNE3DDiabloHUD = null
var _world_root: Node3D = null
var _fire_lights: Array = []
var _embers: Array = []
var _t: float = 0.0
var _shake_amount: float = 0.0
var _rng := RandomNumberGenerator.new()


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
	_attach_diablo_phase4_hud()

	SSNEDiagnostics.log_info("Book1Ch1_3D", "Persis True 3D Diablo Pixel-Art Engine Phase 4 (Diablo IV HUD) live")


func _attach_diablo_phase4_hud() -> void:
	hud = SSNE3DDiabloHUD.new()
	hud.name = "Diablo4HUD"
	add_child(hud)
	hud.setup(
		player,
		"آبادی پارس — ۵۰۰ پ.م",
		"فصل ۱: سنگ بی‌نام — هفت خط کهن در دل سنگ سیاه میدان پارس بیدار شده و راهزنان جاده شاهی به دروازه شرقی نزدیک شده‌اند."
	)
	hud.interact_requested.connect(_on_interact_pressed)
	hud.save_requested.connect(func() -> void:
		SSNEPlayerState.save_game(Vector2(960, 860), SELF_SCENE)
		hud.show_feedback("بازی با موفقیت ذخیره شد.")
	)
	hud.sanctuary_heal_requested.connect(func() -> void:
		SSNEPlayerState.heal(SSNEPlayerState.max_hp)
		SSNE3DCombatVFX.spawn_seal_shockwave(_world_root, player.global_position, 3.6)
		hud.refresh_stats()
		hud.show_feedback("جان و انرژی در پناهگاه سنگ سیاه کامل شد.")
	)
	hud.main_menu_requested.connect(func() -> void: SSNESceneFlow.goto_scene(MAIN_MENU_SCENE))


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
	player.hit_camera_shake.connect(_add_camera_shake)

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

	# 2. Central Flush Achaemenid Dressed Limestone Plaza (top at y = 0.04)
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, 0.02, 0.0), Vector3(18.0, 0.04, 16.0), "limestone_plaza", false)
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, 0.05, 8.15), Vector3(18.5, 0.10, 0.45), "carved_limestone", false)
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, 0.05, -8.15), Vector3(18.5, 0.10, 0.45), "carved_limestone", false)

	# 3. East Royal Road Stone-Edged Lane
	SSNE3DArchKit.add_box(_world_root, Vector3(17.5, 0.02, 2.5), Vector3(21.0, 0.04, 4.8), "limestone_plaza", false)

	# 4. Sunken Qanat Water Canal + Stone Banks + Walkable Bridges + Water Colliders
	SSNE3DArchKit.add_box(_world_root, Vector3(-2.0, 0.03, -10.8), Vector3(46.0, 0.06, 2.8), "qanat_water", false)
	SSNE3DArchKit.add_box(_world_root, Vector3(-2.0, 0.22, -9.2), Vector3(46.0, 0.44, 0.58), "carved_limestone", false)
	SSNE3DArchKit.add_box(_world_root, Vector3(-2.0, 0.22, -12.4), Vector3(46.0, 0.44, 0.58), "carved_limestone", false)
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

	# 7. Courtyard Houses
	SSNE3DArchKit.build_courtyard_house(_world_root, Vector3(-14.2, 0.0, 1.5), 0.0)
	SSNE3DArchKit.build_courtyard_house(_world_root, Vector3(-13.8, 0.0, 11.4), 90.0)
	SSNE3DArchKit.build_courtyard_house(_world_root, Vector3(-3.5, 0.0, 12.6), 0.0)
	SSNE3DArchKit.build_courtyard_house(_world_root, Vector3(9.6, 0.0, 12.0), 180.0)
	SSNE3DArchKit.add_box(_world_root, Vector3(-10.2, 0.72, 7.6), Vector3(4.6, 1.44, 0.45), "mudbrick_wall", true)
	SSNE3DArchKit.add_box(_world_root, Vector3(2.8, 0.72, 12.2), Vector3(5.2, 1.44, 0.45), "mudbrick_wall", true)

	# 8. Persis Bronze Smithy & Domed Pottery Kiln
	SSNE3DArchKit.build_kiln_smithy(_world_root, _world_root, Vector3(-11.5, 0.0, -5.6), _fire_lights, _embers)

	# 9. Royal Scribe Archive Hall
	SSNE3DArchKit.build_scribe_archive(_world_root, Vector3(12.2, 0.0, -5.4))

	# 10. Bazaar Pavilions
	SSNE3DArchKit.build_bazaar_stall(_world_root, Vector3(-5.8, 0.04, 1.4), false)
	SSNE3DArchKit.build_bazaar_stall(_world_root, Vector3(6.2, 0.04, 1.8), true)

	# 11. Fortified Twin-Tower East Gatehouse
	SSNE3DArchKit.build_east_gatehouse(_world_root, _world_root, Vector3(16.6, 0.0, 2.5), _fire_lights, _embers)

	# 12. Stone Wells, Cypresses, Pomegranate Shrubs & Zagros Boulders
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
		if hud != null:
			hud.show_feedback("%s شکست خورد! (+%d XP | +%d سکه)" % [n, x, s])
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


func _on_interact_pressed() -> void:
	var key: String = player.active_interact_key
	if key.is_empty():
		return
	if key == "azarbod":
		SSNEQuestSystem.on_talk_azarbod()
		hud.show_dialogue("آذربد (سنگ‌خوان)", "سنگ سیاه در شمال میدان دوباره داغ شده است... هفت خط آن زیر نور آتشدان‌ها می‌درخشد. مراقب راهزنان بیرون دروازه شرقی باش.", "")
	elif key == "mehrayin":
		SSNEQuestSystem.on_talk_mehrayin()
		hud.show_dialogue("مهرآیین (پیشگو)", "بوی خاکستر و فراموشی از شرق می‌آید. قدرت مُهر آتش در دستانت بیدار شده؛ بیرون دروازه شرقی راهزنان کمین کرده‌اند.", "")
	elif key == "black_stone":
		SSNEQuestSystem.on_inspect_black_stone()
		SSNE3DCombatVFX.spawn_seal_shockwave(_world_root, Vector3(0.0, 0.08, -5.5), 4.8)
		_add_camera_shake(0.30)
		if SSNEAudio != null:
			SSNEAudio.play_sfx("seal_stamp", -2.0)
		hud.show_dialogue("سنگ سیاه (هفت خط)", "بازالت کهن زیر انگشتانت می‌تپد. هفت خط سوزان در دل سنگ حک شده؛ نخستین مُهر بیدار شده است.", "+25 XP")
		SSNEPlayerState.add_xp(25)
	elif key == "qanat":
		SSNEQuestSystem.on_inspect_qanat()
		hud.show_dialogue("قنات پارس", "آب سرد قنات در تاریکی می‌درخشد، اما در عمق آن رگه‌هایی از خاکستر تیره جریان دارد.", "+15 XP")
		SSNEPlayerState.add_xp(15)
	elif key == "portal_royal_road":
		SSNESceneFlow.goto_scene(ROYAL_ROAD_SCENE)
