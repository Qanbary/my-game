class_name SSNE3DRegionBase
extends Node3D
## Seven Seals — Phase 5: Shared True 3D Diablo-Isometric Pixel-Art Region Engine
## Powers all Book I 3D regions with distinct regional lighting, fog, architecture,
## live 3D combat enemies, glowing 3D portal arches, camera micro-shake & Phase 4 Diablo IV HUD.

const MAIN_MENU_SCENE: String = "res://scenes/menus/main_menu.tscn"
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
	var cfg: Dictionary = _get_region_config()
	var self_path: String = str(cfg.get("scene_path", ""))
	if not self_path.is_empty():
		SSNEPlayerState.current_scene_path = self_path
	if SSNEAudio != null:
		var mus: String = str(cfg.get("music", "persis"))
		var amb: String = str(cfg.get("ambient", "desert"))
		if not mus.is_empty():
			SSNEAudio.start_music(mus)
		if not amb.is_empty():
			SSNEAudio.start_ambient(amb)

	_world_root = Node3D.new()
	_world_root.name = "World3D"
	add_child(_world_root)

	_setup_region_atmosphere(cfg)
	_build_region_geometry()
	_spawn_player_and_camera(cfg.get("spawn_pos", Vector3(0.0, 0.05, 4.0)) as Vector3)
	_populate_region_entities()
	_attach_region_hud(cfg)
	_on_region_ready()


# --- Virtual hooks overridden by each Book I 3D Region ---
func _get_region_config() -> Dictionary:
	return {}


func _build_region_geometry() -> void:
	pass


func _populate_region_entities() -> void:
	pass


func _handle_region_interact(_key: String) -> void:
	pass


func _on_region_ready() -> void:
	pass


func _on_region_enemy_defeated(_enemy_name: String, _xp_r: int, _sig_r: int) -> void:
	pass


# --- Shared Atmosphere, Camera & HUD ---
func _setup_region_atmosphere(cfg: Dictionary) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = cfg.get("bg_color", Color(0.032, 0.028, 0.044, 1.0)) as Color
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = cfg.get("ambient_color", Color(0.18, 0.21, 0.30, 1.0)) as Color
	env.ambient_light_energy = float(cfg.get("ambient_energy", 0.56))
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = float(cfg.get("exposure", 1.10))
	env.fog_enabled = true
	env.fog_light_color = cfg.get("fog_color", Color(0.085, 0.072, 0.11, 1.0)) as Color
	env.fog_density = float(cfg.get("fog_density", 0.014))
	env.glow_enabled = true
	env.glow_intensity = float(cfg.get("glow_intensity", 0.48))
	env.glow_bloom = 0.22

	var we := WorldEnvironment.new()
	we.name = "DiabloWorldEnvironment"
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "DiabloKeyLight"
	sun.rotation_degrees = cfg.get("sun_rot", Vector3(-42.0, -36.0, 0.0)) as Vector3
	sun.light_color = cfg.get("sun_color", Color(0.80, 0.69, 0.58)) as Color
	sun.light_energy = float(cfg.get("sun_energy", 0.90))
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 58.0
	sun.shadow_blur = 1.4
	add_child(sun)


func _spawn_player_and_camera(spawn_pos: Vector3) -> void:
	player = SSNE3DPlayer.new()
	player.name = "Player3D"
	player.position = spawn_pos
	player.sanctuary_spawn_pos = spawn_pos
	add_child(player)
	player.hit_camera_shake.connect(_add_camera_shake)

	camera = Camera3D.new()
	camera.name = "DiabloIsoCamera3D"
	camera.fov = 29.0
	camera.near = 0.5
	camera.far = 160.0
	camera.rotation_degrees = Vector3(CAM_PITCH_DEG, CAM_YAW_DEG, 0.0)
	add_child(camera)
	camera.current = true
	_snap_camera_to_player(1.0)


func _attach_region_hud(cfg: Dictionary) -> void:
	hud = SSNE3DDiabloHUD.new()
	hud.name = "Diablo4HUD"
	add_child(hud)
	hud.setup(
		player,
		str(cfg.get("title_fa", "پارس باستان")),
		str(cfg.get("lore_fa", ""))
	)
	var self_path: String = str(cfg.get("scene_path", ""))
	hud.interact_requested.connect(_on_interact_pressed)
	hud.save_requested.connect(func() -> void:
		SSNEPlayerState.save_game(Vector2(960, 860), self_path)
		hud.show_feedback("بازی با موفقیت ذخیره شد.")
	)
	hud.sanctuary_heal_requested.connect(func() -> void:
		SSNEPlayerState.heal(SSNEPlayerState.max_hp)
		SSNE3DCombatVFX.spawn_seal_shockwave(_world_root, player.global_position, 3.6)
		hud.refresh_stats()
		hud.show_feedback("جان و انرژی کامل شد.")
	)
	hud.main_menu_requested.connect(func() -> void: SSNESceneFlow.goto_scene(MAIN_MENU_SCENE))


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


# --- Shared Entity & Landmark Builders ---
func add_perimeter_walls(half_x: float, half_z: float) -> void:
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, 3.0, -half_z), Vector3(half_x * 2.0 + 4.0, 6.0, 1.0), "dark_basalt", true).visible = false
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, 3.0, half_z), Vector3(half_x * 2.0 + 4.0, 6.0, 1.0), "dark_basalt", true).visible = false
	SSNE3DArchKit.add_box(_world_root, Vector3(-half_x, 3.0, 0.0), Vector3(1.0, 6.0, half_z * 2.0 + 4.0), "dark_basalt", true).visible = false
	SSNE3DArchKit.add_box(_world_root, Vector3(half_x, 3.0, 0.0), Vector3(1.0, 6.0, half_z * 2.0 + 4.0), "dark_basalt", true).visible = false


func spawn_npc(pos: Vector3, tex_path: String, label_text: String, action_key: String) -> void:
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

	player.interactables.append({"key": action_key, "label": "گفتگو با " + label_text, "pos": pos, "radius": 3.4})


func spawn_enemy(pos: Vector3, ename: String, tex: String, mhp: int, dmg: int, spd: float, xp_r: int, sig_r: int, px_size: float = 0.0195) -> SSNE3DEnemy:
	var en := SSNE3DEnemy.new()
	en.position = pos
	en.enemy_name_fa = ename
	en.tex_path = tex
	en.max_hp = mhp
	en.attack_damage = dmg
	en.move_speed = spd
	en.xp_reward = xp_r
	en.siglos_reward = sig_r
	en.sprite_pixel_size = px_size
	_world_root.add_child(en)
	en.hit_camera_shake.connect(_add_camera_shake)
	en.enemy_defeated.connect(func(n: String, x: int, s: int) -> void:
		if hud != null:
			hud.show_feedback("%s شکست خورد! (+%d XP | +%d سکه)" % [n, x, s])
		_on_region_enemy_defeated(n, x, s)
	)
	return en


func spawn_portal_arch(pos: Vector3, portal_key: String, label_text: String, glow_col: Color = Color(0.32, 0.68, 0.96)) -> void:
	var root := Node3D.new()
	root.position = pos
	_world_root.add_child(root)

	SSNE3DArchKit.add_box(root, Vector3(-1.3, 1.5, 0.0), Vector3(0.55, 3.0, 0.55), "carved_limestone", false)
	SSNE3DArchKit.add_box(root, Vector3(1.3, 1.5, 0.0), Vector3(0.55, 3.0, 0.55), "carved_limestone", false)
	SSNE3DArchKit.add_box(root, Vector3(0.0, 3.15, 0.0), Vector3(3.4, 0.42, 0.68), "lapis_frieze", false)

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.95
	tm.outer_radius = 1.16
	ring.mesh = tm
	ring.scale = Vector3(1.0, 0.14, 1.0)
	ring.position = Vector3(0.0, 0.10, 0.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(glow_col.r, glow_col.g, glow_col.b, 0.72)
	rmat.emission_enabled = true
	rmat.emission = glow_col
	rmat.emission_energy_multiplier = 2.6
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = rmat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)

	var lbl := Label3D.new()
	lbl.text = label_text
	lbl.position = Vector3(0.0, 3.85, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 26
	lbl.outline_size = 6
	lbl.modulate = Color(0.75, 0.92, 1.0, 1.0)
	lbl.outline_modulate = Color(0.03, 0.03, 0.05, 1.0)
	lbl.pixel_size = 0.0085
	root.add_child(lbl)

	player.interactables.append({"key": portal_key, "label": label_text, "pos": pos, "radius": 3.8})


func show_quest_dlg(dlg: Dictionary, fallback_speaker: String, fallback_body: String) -> void:
	var spk: String = str(dlg.get("speaker", fallback_speaker)) if dlg is Dictionary else fallback_speaker
	var txt: String = str(dlg.get("text", fallback_body)) if dlg is Dictionary else fallback_body
	var rew: String = str(dlg.get("reward", "")) if dlg is Dictionary else ""
	if spk.is_empty():
		spk = fallback_speaker
	if txt.is_empty():
		txt = fallback_body
	if hud != null:
		hud.show_dialogue(spk, txt, rew)


func _on_interact_pressed() -> void:
	if player == null or player.active_interact_key.is_empty():
		return
	_handle_region_interact(player.active_interact_key)
