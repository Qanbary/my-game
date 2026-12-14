class_name SSNE3DRegionBase
extends Node3D
const ART_BIBLE = preload("res://scripts/world/ssne_art_bible.gd")
## Seven Seals — Master Visual Reset: Unified Hybrid 2.5D/3D Orthographic Isometric Region Engine
## Powers all 7 Book I regions under the SSNEArtBible standard:
## - True Orthographic 3/4 Isometric Camera (PROJECTION_ORTHOGONAL) with velocity look-ahead & bounds
## - Balanced Achaemenid Lighting, Shadows & Regional Atmospheric Grading (zero black-crush / zero blowout)
## - Restrained Atmospheric Dust/Ash Motes, Grounded Contact Shadows & Semantic Contextual Beacons
## - Full Compatibility with M13-M20 systems, Diablo IV Mobile HUD & 6-Layer Paper-Doll Combat.

const MAIN_MENU_SCENE: String = "res://scenes/menus/main_menu.tscn"

var player: SSNE3DPlayer = null
var camera: Camera3D = null
var hud: SSNE3DDiabloHUD = null
var _world_root: Node3D = null
var _fire_lights: Array = []
var _embers: Array = []
var _ambient_motes: Array = []
var _animated_npcs: Array = []
var _t: float = 0.0
var _shake_amount: float = 0.0
var _lookahead: Vector3 = Vector3.ZERO
var _cam_bounds_x: Vector2 = Vector2(-28.0, 28.0)
var _cam_bounds_z: Vector2 = Vector2(-22.0, 22.0)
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
	_spawn_player_and_camera(cfg.get("spawn_pos", Vector3(0.0, 0.05, 4.0)) as Vector3, cfg)
	_populate_region_entities()
	_spawn_regional_ambient_motes(cfg)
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


# --- Shared Art-Bible Atmosphere, Orthographic Camera & HUD ---
func _infer_region_key(cfg: Dictionary) -> String:
	var explicit_key: String = str(cfg.get("region_key", ""))
	if not explicit_key.is_empty():
		return explicit_key
	var sp: String = str(cfg.get("scene_path", "")).to_lower()
	if sp.contains("royal_road"):
		return "royal_road"
	if sp.contains("nameless_ruin"):
		return "nameless_ruin"
	if sp.contains("royal_court"):
		return "royal_court"
	if sp.contains("red_pass"):
		return "red_pass"
	if sp.contains("west_frontier"):
		return "west_watchpost"
	if sp.contains("crown_in_dust"):
		return "crown_in_dust"
	return "persis"


func _setup_region_atmosphere(cfg: Dictionary) -> void:
	var rkey: String = _infer_region_key(cfg)
	var preset: Dictionary = ART_BIBLE.get_region_atmosphere(rkey)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = preset.get("bg_color", Color(0.08, 0.07, 0.085, 1.0)) as Color
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = preset.get("ambient_color", Color(0.36, 0.39, 0.48, 1.0)) as Color
	env.ambient_light_energy = float(preset.get("ambient_energy", 0.78))
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = float(preset.get("exposure", 1.06))
	env.fog_enabled = true
	env.fog_light_color = preset.get("fog_color", Color(0.24, 0.20, 0.18, 1.0)) as Color
	env.fog_density = float(preset.get("fog_density", 0.0065))
	env.glow_enabled = true
	env.glow_intensity = float(preset.get("glow_intensity", 0.34))
	env.glow_bloom = 0.14

	var we := WorldEnvironment.new()
	we.name = "ArtBibleWorldEnvironment"
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "ArtBibleKeyLight"
	sun.rotation_degrees = preset.get("sun_rot", Vector3(-44.0, -34.0, 0.0)) as Vector3
	sun.light_color = preset.get("sun_color", Color(0.98, 0.84, 0.66, 1.0)) as Color
	sun.light_energy = float(preset.get("sun_energy", 1.18))
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 64.0
	sun.shadow_bias = 0.08
	sun.shadow_normal_bias = 1.4
	sun.shadow_blur = 1.25
	add_child(sun)


func _spawn_player_and_camera(spawn_pos: Vector3, cfg: Dictionary) -> void:
	if cfg.has("cam_bounds_x"):
		_cam_bounds_x = cfg["cam_bounds_x"] as Vector2
	if cfg.has("cam_bounds_z"):
		_cam_bounds_z = cfg["cam_bounds_z"] as Vector2

	player = SSNE3DPlayer.new()
	player.name = "Player3D"
	player.position = spawn_pos
	player.sanctuary_spawn_pos = spawn_pos
	add_child(player)
	player.hit_camera_shake.connect(_add_camera_shake)

	camera = Camera3D.new()
	camera.name = "ArtBibleOrthoIsoCamera3D"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var vp_sz: Vector2 = get_viewport().get_visible_rect().size
	var is_landscape: bool = vp_sz.x > vp_sz.y
	camera.size = ART_BIBLE.ORTHO_SIZE_LANDSCAPE if is_landscape else ART_BIBLE.ORTHO_SIZE_PORTRAIT
	camera.near = ART_BIBLE.CAM_NEAR
	camera.far = ART_BIBLE.CAM_FAR
	camera.rotation_degrees = Vector3(ART_BIBLE.CAM_PITCH_DEG, ART_BIBLE.CAM_YAW_DEG, 0.0)
	add_child(camera)
	camera.current = true
	_snap_camera_to_player(1.0)


func _spawn_regional_ambient_motes(cfg: Dictionary) -> void:
	var rkey: String = _infer_region_key(cfg)
	var preset: Dictionary = ART_BIBLE.get_region_atmosphere(rkey)
	var mcol: Color = preset.get("mote_color", Color(0.96, 0.84, 0.60, 0.50)) as Color

	var mmat := StandardMaterial3D.new()
	mmat.albedo_color = mcol
	mmat.emission_enabled = true
	mmat.emission = Color(mcol.r, mcol.g, mcol.b)
	mmat.emission_energy_multiplier = 1.2
	mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for _i in range(12):
		var mote := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.065, 0.065, 0.065)
		mote.mesh = bm
		mote.material_override = mmat
		mote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_world_root.add_child(mote)
		_ambient_motes.append({
			"mesh": mote,
			"offset": Vector3(_rng.randf_range(-11.0, 11.0), _rng.randf_range(0.6, 4.2), _rng.randf_range(-11.0, 11.0)),
			"phase": _rng.randf_range(0.0, TAU),
			"speed": _rng.randf_range(0.35, 0.72),
		})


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
		SSNE3DCombatVFX.spawn_seal_effect(_world_root, player.global_position, "wisdom", 3.6)
		hud.refresh_stats()
		hud.show_feedback("جان و انرژی کامل شد.")
	)
	hud.main_menu_requested.connect(func() -> void: SSNESceneFlow.goto_scene(MAIN_MENU_SCENE))


func _add_camera_shake(intensity: float) -> void:
	_shake_amount = maxf(_shake_amount, intensity)


func _snap_camera_to_player(weight: float) -> void:
	if camera == null or player == null:
		return
	# Responsive orientation scaling for portrait vs landscape
	var vp_sz: Vector2 = get_viewport().get_visible_rect().size
	var target_ortho: float = ART_BIBLE.ORTHO_SIZE_LANDSCAPE if (vp_sz.x > vp_sz.y) else ART_BIBLE.ORTHO_SIZE_PORTRAIT
	camera.size = lerpf(camera.size, target_ortho, clampf(weight, 0.0, 1.0))

	# Smooth velocity look-ahead so threats & landmarks ahead stay readable
	var flat_vel := Vector3(player.velocity.x, 0.0, player.velocity.z)
	var desired_la: Vector3 = Vector3.ZERO
	if flat_vel.length() > 0.6:
		desired_la = flat_vel.normalized() * ART_BIBLE.CAM_LOOKAHEAD_DIST
	_lookahead = _lookahead.lerp(desired_la, clampf(weight * 0.55, 0.0, 1.0))

	var focus_pt: Vector3 = player.global_position + _lookahead
	focus_pt.x = clampf(focus_pt.x, _cam_bounds_x.x, _cam_bounds_x.y)
	focus_pt.z = clampf(focus_pt.z, _cam_bounds_z.x, _cam_bounds_z.y)

	var back_dir: Vector3 = camera.global_transform.basis.z.normalized()
	var target_pos: Vector3 = focus_pt + Vector3(0.0, 1.0, 0.0) + back_dir * ART_BIBLE.CAM_DISTANCE
	if _shake_amount > 0.005:
		target_pos += Vector3(
			_rng.randf_range(-_shake_amount, _shake_amount),
			_rng.randf_range(-_shake_amount * 0.5, _shake_amount * 0.5),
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
	_snap_camera_to_player(clampf(delta * ART_BIBLE.CAM_FOLLOW_SPEED, 0.0, 1.0))

	for fl in _fire_lights:
		var fd: Dictionary = fl as Dictionary
		var ph: float = float(fd["phase"])
		var flk: float = 1.0 + 0.14 * sin(_t * 9.0 + ph) + 0.09 * cos(_t * 16.5 + ph * 1.3)
		var l: OmniLight3D = fd["light"] as OmniLight3D
		if l != null:
			l.light_energy = float(fd["base_e"]) * flk
		var fg: Node3D = fd["flame"] as Node3D
		if fg != null:
			fg.scale = Vector3(0.94 + 0.08 * flk, 0.86 + 0.20 * flk, 0.94 + 0.08 * flk)
			fg.rotation.y += delta * 2.4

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
			m.position = orig + Vector3(sin(_t * 2.4 + ph) * 0.42 * r, r * 3.1, cos(_t * 2.1 + ph) * 0.42 * r)
			var sc: float = maxf(0.05, sin(r * PI))
			m.scale = Vector3(sc, sc, sc)

	if player != null:
		var ppos: Vector3 = player.global_position
		_update_animated_npcs(delta, ppos)
		for am in _ambient_motes:
			var md: Dictionary = am as Dictionary
			var mm: MeshInstance3D = md["mesh"] as MeshInstance3D
			if mm != null:
				var off: Vector3 = md["offset"] as Vector3
				var ph: float = float(md["phase"])
				var spd: float = float(md["speed"])
				mm.position = Vector3(
					ppos.x + off.x + sin(_t * spd + ph) * 1.2,
					off.y + sin(_t * spd * 1.3 + ph) * 0.45,
					ppos.z + off.z + cos(_t * spd * 0.8 + ph) * 1.2
				)


# --- Shared Entity & Landmark Builders ---
func add_perimeter_walls(half_x: float, half_z: float) -> void:
	_cam_bounds_x = Vector2(-half_x + 4.5, half_x - 4.5)
	_cam_bounds_z = Vector2(-half_z + 4.5, half_z - 4.5)
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, 3.0, -half_z), Vector3(half_x * 2.0 + 4.0, 6.0, 1.0), "dark_basalt", true).visible = false
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, 3.0, half_z), Vector3(half_x * 2.0 + 4.0, 6.0, 1.0), "dark_basalt", true).visible = false
	SSNE3DArchKit.add_box(_world_root, Vector3(-half_x, 3.0, 0.0), Vector3(1.0, 6.0, half_z * 2.0 + 4.0), "dark_basalt", true).visible = false
	SSNE3DArchKit.add_box(_world_root, Vector3(half_x, 3.0, 0.0), Vector3(1.0, 6.0, half_z * 2.0 + 4.0), "dark_basalt", true).visible = false


func spawn_npc(pos: Vector3, tex_path: String, label_text: String, action_key: String, beacon_col: Color = Color(0.32, 0.72, 0.68, 1.0), height_scale: float = 1.0, foot_y_offset: float = 0.0) -> void:
	var holder := Node3D.new()
	holder.position = pos
	_world_root.add_child(holder)

	# Grounded contact shadow disc (elevated cleanly above all ground patches)
	var sh := MeshInstance3D.new()
	var sc := CylinderMesh.new()
	sc.top_radius = 0.56
	sc.bottom_radius = 0.56
	sc.height = 0.014
	sc.radial_segments = 14
	sh.mesh = sc
	sh.position = Vector3(0.0, maxf(0.018, ART_BIBLE.CONTACT_SHADOW_Y - pos.y), 0.0)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.01, 0.01, 0.02, 0.52)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh.material_override = smat
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(sh)

	# Restrained Art Bible friendly NPC ring
	if not action_key.is_empty():
		SSNE3DArchKit.build_contextual_beacon(holder, Vector3.ZERO, beacon_col, 0.78)

	var sp := Sprite3D.new()
	var base_name: String = tex_path.get_file().get_basename()
	var sheet_path: String = "res://assets/animations/npcs/%s_sheet.png" % base_name
	var has_sheet: bool = ResourceLoader.exists(sheet_path)
	if has_sheet:
		sp.texture = load(sheet_path) as Texture2D
		sp.hframes = 4
		sp.vframes = 3
		sp.frame_coords = Vector2i(0, 0)
	elif ResourceLoader.exists(tex_path):
		sp.texture = load(tex_path) as Texture2D
	sp.pixel_size = ART_BIBLE.NPC_PIXEL_SIZE * height_scale
	sp.position = Vector3(0.0, 1.12 * height_scale + foot_y_offset, 0.0)
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sp.shaded = true
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(sp)
	if has_sheet:
		_animated_npcs.append({
			"holder": holder,
			"sprite": sp,
			"action_key": action_key,
			"timer": _rng.randf_range(0.0, 2.0),
			"phase": _rng.randf_range(0.0, 6.0),
			"frame": 0,
			"talk_timer": 0.0,
		})

	var lbl := Label3D.new()
	lbl.text = label_text
	lbl.position = Vector3(0.0, 2.52, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.render_priority = 4
	lbl.font_size = 24
	lbl.outline_size = 6
	lbl.modulate = Color(0.95, 0.88, 0.68, 1.0)
	lbl.outline_modulate = Color(0.04, 0.03, 0.04, 1.0)
	lbl.pixel_size = 0.0080
	holder.add_child(lbl)

	if not action_key.is_empty():
		player.interactables.append({"key": action_key, "label": "گفتگو با " + label_text, "pos": pos, "radius": 3.4})


func spawn_enemy(pos: Vector3, ename: String, tex: String, mhp: int, dmg: int, spd: float, xp_r: int, sig_r: int, px_size: float = 0.0190) -> SSNE3DEnemy:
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


func spawn_portal_arch(pos: Vector3, portal_key: String, label_text: String, glow_col: Color = Color(0.86, 0.72, 0.36, 1.0)) -> void:
	var root := Node3D.new()
	root.position = pos
	_world_root.add_child(root)

	SSNE3DArchKit.add_box(root, Vector3(-1.3, 1.5, 0.0), Vector3(0.55, 3.0, 0.55), "carved_limestone", false)
	SSNE3DArchKit.add_box(root, Vector3(1.3, 1.5, 0.0), Vector3(0.55, 3.0, 0.55), "carved_limestone", false)
	SSNE3DArchKit.add_box(root, Vector3(0.0, 3.15, 0.0), Vector3(3.4, 0.42, 0.68), "lapis_frieze", false)
	SSNE3DArchKit.build_contextual_beacon(root, Vector3.ZERO, glow_col, 1.18)

	var lbl := Label3D.new()
	lbl.text = label_text
	lbl.position = Vector3(0.0, 3.80, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.render_priority = 4
	lbl.font_size = 24
	lbl.outline_size = 6
	lbl.modulate = Color(0.94, 0.86, 0.66, 1.0)
	lbl.outline_modulate = Color(0.03, 0.03, 0.05, 1.0)
	lbl.pixel_size = 0.0082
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


func _update_animated_npcs(delta: float, ppos: Vector3) -> void:
	var yaw_rad: float = deg_to_rad(ART_BIBLE.CAM_YAW_DEG)
	var cam_right := Vector3(cos(yaw_rad), 0.0, -sin(yaw_rad))
	for item in _animated_npcs:
		var d: Dictionary = item as Dictionary
		var holder: Node3D = d["holder"] as Node3D
		var sp: Sprite3D = d["sprite"] as Sprite3D
		if holder == null or sp == null or not is_instance_valid(sp):
			continue
		var diff: Vector3 = ppos - holder.global_position
		diff.y = 0.0
		var dist: float = diff.length()
		var talk_t: float = maxf(0.0, float(d["talk_timer"]) - delta)
		d["talk_timer"] = talk_t

		# Turn smoothly toward the player when within conversational proximity
		if dist <= 4.2 and dist > 0.15:
			sp.flip_h = diff.dot(cam_right) < 0.0

		var row: int = 0
		var frame_dur: float = 0.34
		if talk_t > 0.0 or dist <= 3.0:
			row = 2
			frame_dur = 0.28
		elif fmod(_t + float(d["phase"]), 7.5) > 3.8:
			row = 1
			frame_dur = 0.24

		var tmr: float = float(d["timer"]) + delta
		if tmr >= frame_dur:
			tmr -= frame_dur
			var max_cols: int = 2 if row == 2 else 4
			d["frame"] = (int(d["frame"]) + 1) % max_cols
		d["timer"] = tmr
		var col: int = int(d["frame"]) % (2 if row == 2 else 4)
		sp.frame_coords = Vector2i(col, row)


func _on_interact_pressed() -> void:
	if player == null or player.active_interact_key.is_empty():
		return
	if player.has_method("trigger_interact_anim"):
		player.trigger_interact_anim()
	for item in _animated_npcs:
		var d: Dictionary = item as Dictionary
		if str(d.get("action_key", "")) == player.active_interact_key:
			d["talk_timer"] = 2.4
	_handle_region_interact(player.active_interact_key)
