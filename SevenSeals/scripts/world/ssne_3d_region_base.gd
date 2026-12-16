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
var _targetable_npcs: Array = []
var _selected_npc_key: String = ""
var _last_npc_tap_key: String = ""
var _last_npc_tap_time: float = 0.0
var _t: float = 0.0
var _shake_amount: float = 0.0
var _cam_look_smoothed: Vector3 = Vector3.ZERO
var _cam_look_inited: bool = false
var _lookahead: Vector3 = Vector3.ZERO
var _cam_bounds_x: Vector2 = Vector2(-28.0, 28.0)
var _cam_bounds_z: Vector2 = Vector2(-22.0, 22.0)
var _rng := RandomNumberGenerator.new()

enum CameraPerspective { ISOMETRIC_ORTHO, THIRD_PERSON_BEHIND }
const CAMERA_ZOOM_PRESETS: Array = [
	{
		"badge_fa": "۱×",
		"label_fa": "پشت سر (نزدیک)",
		"dist": 5.8,
		"height": 2.65,
		"pitch": -15.0,
		"look_y": 1.48,
		"fov": 58.0,
		"right_off": 0.34,
		"fwd_look": 1.45,
	},
	{
		"badge_fa": "۲×",
		"label_fa": "کمی دورتر",
		"dist": 9.4,
		"height": 4.60,
		"pitch": -23.0,
		"look_y": 1.40,
		"fov": 56.0,
		"right_off": 0.22,
		"fwd_look": 1.15,
	},
	{
		"badge_fa": "۳×",
		"label_fa": "نمای دور",
		"dist": 15.2,
		"height": 8.80,
		"pitch": -35.0,
		"look_y": 1.05,
		"fov": 54.0,
		"right_off": 0.10,
		"fwd_look": 0.65,
	},
	{
		"badge_fa": "پرنده",
		"label_fa": "دید پرنده (از بالا)",
		"dist": 24.5,
		"height": 20.50,
		"pitch": -56.0,
		"look_y": 0.35,
		"fov": 52.0,
		"right_off": 0.0,
		"fwd_look": 0.18,
	},
]
var camera_perspective: int = CameraPerspective.THIRD_PERSON_BEHIND
var camera_zoom_stage: int = 0
var _tps_yaw_deg: float = 0.0
var _tps_pitch_deg: float = -15.0
var _tps_pitch_user_offset: float = 0.0
var _tps_distance: float = 5.8
var _tps_height: float = 2.65
var _tps_look_y: float = 1.48
var _tps_fov: float = 58.0
var _tps_right_off: float = 0.34
var _tps_fwd_look: float = 1.45
var _cinematic_zoom_t: float = 0.0
var _tps_drag_touch_idx: int = -1
var _tps_mouse_drag: bool = false
var _last_frame_delta: float = 0.016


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


func _get_world_map_data(cfg: Dictionary) -> Dictionary:
	return {
		"region_title_fa": str(cfg.get("title_fa", "پارس باستان")),
		"world_half_x": float(cfg.get("world_half_x", 64.0)),
		"world_half_z": float(cfg.get("world_half_z", 64.0)),
		"landmarks": [],
		"quest_zones": {},
	}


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
	sun.directional_shadow_max_distance = 72.0
	sun.directional_shadow_fade_start = 0.86
	sun.shadow_bias = 0.05
	sun.shadow_normal_bias = 0.9
	sun.shadow_blur = 2.2
	sun.shadow_opacity = 0.82
	sun.light_angular_distance = 1.2
	sun.light_specular = 0.35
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
	camera.name = "ThirdPersonBehindCamera3D"
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.near = 0.25
	camera.far = 320.0
	var vp_sz: Vector2 = get_viewport().get_visible_rect().size
	camera.fov = _tps_fov if (vp_sz.x >= vp_sz.y) else (_tps_fov + 8.0)
	add_child(camera)
	camera.current = true
	camera_perspective = CameraPerspective.THIRD_PERSON_BEHIND
	camera_zoom_stage = 0
	if player != null:
		player.set_camera_view_context(true, _tps_yaw_deg)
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
	hud.main_menu_requested.connect(func() -> void: SSNESceneFlow.change_scene(MAIN_MENU_SCENE))
	hud.camera_zoom_requested.connect(cycle_camera_zoom)
	var p0: Dictionary = CAMERA_ZOOM_PRESETS[camera_zoom_stage] as Dictionary
	hud.set_camera_zoom_stage(camera_zoom_stage, str(p0["badge_fa"]))
	hud.set_world_map_data(_get_world_map_data(cfg))
	if hud.has_method("set_world_tap_handler"):
		hud.set_world_tap_handler(Callable(self, "handle_world_screen_tap"))


func _add_camera_shake(intensity: float) -> void:
	_shake_amount = maxf(_shake_amount, intensity)


func set_cinematic_zoom_factor(t: float) -> void:
	_cinematic_zoom_t = clampf(t, 0.0, 1.0)


func set_camera_perspective(_mode: int) -> void:
	# Isometric mode disabled — camera stays strictly in Third-Person Behind mode with 4-stage zoom cycle.
	camera_perspective = CameraPerspective.THIRD_PERSON_BEHIND
	if camera == null:
		return
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.near = 0.25
	camera.far = 320.0
	var vp_sz: Vector2 = get_viewport().get_visible_rect().size
	camera.fov = _tps_fov if (vp_sz.x >= vp_sz.y) else (_tps_fov + 8.0)
	if player != null:
		player.set_camera_view_context(true, _tps_yaw_deg)
	_snap_camera_to_player(1.0)


func cycle_camera_zoom() -> int:
	camera_zoom_stage = (camera_zoom_stage + 1) % CAMERA_ZOOM_PRESETS.size()
	_tps_pitch_user_offset = 0.0
	var pr: Dictionary = CAMERA_ZOOM_PRESETS[camera_zoom_stage] as Dictionary
	if hud != null:
		hud.set_camera_zoom_stage(camera_zoom_stage, str(pr["badge_fa"]))
		hud.show_feedback("دوربین: %s" % str(pr["label_fa"]))
	return camera_zoom_stage


func _unhandled_input(event: InputEvent) -> void:
	var vp_w: float = get_viewport().get_visible_rect().size.x
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			if _tps_drag_touch_idx == -1 and st.position.x >= vp_w * 0.50:
				_tps_drag_touch_idx = st.index
		else:
			if st.index == _tps_drag_touch_idx:
				_tps_drag_touch_idx = -1
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.index == _tps_drag_touch_idx:
			_tps_yaw_deg = wrapf(_tps_yaw_deg - sd.relative.x * 0.28, -180.0, 180.0)
			_tps_pitch_user_offset = clampf(_tps_pitch_user_offset - sd.relative.y * 0.14, -12.0, 10.0)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_tps_mouse_drag = mb.pressed
	elif event is InputEventMouseMotion and _tps_mouse_drag:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_tps_yaw_deg = wrapf(_tps_yaw_deg - mm.relative.x * 0.25, -180.0, 180.0)
		_tps_pitch_user_offset = clampf(_tps_pitch_user_offset - mm.relative.y * 0.12, -12.0, 10.0)


func _snap_camera_to_player(weight: float) -> void:
	if camera == null or player == null:
		return
	var vp_sz: Vector2 = get_viewport().get_visible_rect().size
	# Smoothly interpolate toward the active 4-stage camera zoom preset
	var pr: Dictionary = CAMERA_ZOOM_PRESETS[clampi(camera_zoom_stage, 0, CAMERA_ZOOM_PRESETS.size() - 1)] as Dictionary
	var p_dist: float = float(pr["dist"])
	var p_height: float = float(pr["height"])
	var p_pitch: float = clampf(float(pr["pitch"]) + _tps_pitch_user_offset, -64.0, -8.0)
	var p_look_y: float = float(pr["look_y"])
	var p_fov: float = float(pr["fov"])
	var p_right: float = float(pr["right_off"])
	var p_fwd: float = float(pr["fwd_look"])

	# Subtle zoom-in when talking to NPCs
	if _cinematic_zoom_t > 0.005:
		p_dist = lerpf(p_dist, maxf(3.8, p_dist * 0.72), _cinematic_zoom_t)
		p_height = lerpf(p_height, maxf(2.0, p_height * 0.80), _cinematic_zoom_t)

	# Dynamic Thunder-Charge / High-Speed Dash FOV & Pullback Kick
	var is_dashing: bool = player.has_method("is_charge_dashing") and bool(player.call("is_charge_dashing"))
	if is_dashing:
		p_dist += 0.55
		p_fov += 4.5

	# Frame-rate-independent exponential decay damping (identical feel on 30Hz, 60Hz & 120Hz)
	var dt: float = maxf(0.0001, _last_frame_delta)
	var zw: float = 1.0 if weight >= 0.99 else (1.0 - exp(-7.5 * dt))
	var pos_w: float = 1.0 if weight >= 0.99 else (1.0 - exp(-11.5 * dt))
	var look_w: float = 1.0 if weight >= 0.99 else (1.0 - exp(-14.0 * dt))

	_tps_distance = lerpf(_tps_distance, p_dist, zw)
	_tps_height = lerpf(_tps_height, p_height, zw)
	_tps_pitch_deg = lerpf(_tps_pitch_deg, p_pitch, zw)
	_tps_look_y = lerpf(_tps_look_y, p_look_y, zw)
	_tps_fov = lerpf(_tps_fov, p_fov, zw)
	_tps_right_off = lerpf(_tps_right_off, p_right, zw)
	_tps_fwd_look = lerpf(_tps_fwd_look, p_fwd, zw)

	# Gentle auto-steering behind character when turning (unless manually orbiting)
	if _tps_drag_touch_idx == -1 and not _tps_mouse_drag:
		var inp_t: Vector2 = player._get_combined_input()
		if absf(inp_t.x) > 0.22 and inp_t.y <= 0.24:
			_tps_yaw_deg = wrapf(_tps_yaw_deg - inp_t.x * dt * 56.0, -180.0, 180.0)
	player.active_camera_yaw_deg = _tps_yaw_deg

	var target_fov: float = _tps_fov if (vp_sz.x >= vp_sz.y) else (_tps_fov + 8.0)
	camera.fov = lerpf(camera.fov, target_fov, zw)

	var yaw_rad: float = deg_to_rad(_tps_yaw_deg)
	var pitch_rad: float = deg_to_rad(_tps_pitch_deg)
	var back_h := Vector3(sin(yaw_rad), 0.0, cos(yaw_rad))
	var right_h := Vector3(cos(yaw_rad), 0.0, -sin(yaw_rad))
	var fwd_h := -back_h

	var horiz_d: float = _tps_distance * cos(pitch_rad)
	var vert_y: float = maxf(1.30, _tps_height + _tps_distance * sin(-pitch_rad) * 0.42)
	var tps_pos: Vector3 = player.global_position + back_h * horiz_d + right_h * _tps_right_off + Vector3(0.0, vert_y, 0.0)

	# GDC Squared-Trauma Harmonic Camera Shake (cinematic, non-jittery)
	if _shake_amount > 0.005:
		var tr2: float = clampf(_shake_amount, 0.0, 1.0)
		tr2 = tr2 * tr2
		var sx: float = (sin(_t * 47.0) * 0.65 + cos(_t * 83.0) * 0.35) * tr2 * 0.38
		var sy: float = (cos(_t * 53.0) * 0.70 + sin(_t * 91.0) * 0.30) * tr2 * 0.28
		var sz: float = (sin(_t * 61.0 + 1.1) * 0.60 + cos(_t * 77.0) * 0.40) * tr2 * 0.32
		tps_pos += right_h * sx + Vector3(0.0, sy, 0.0) + back_h * sz

	if weight >= 0.99:
		camera.global_position = tps_pos
	else:
		camera.global_position = camera.global_position.lerp(tps_pos, pos_w)

	var desired_look: Vector3 = player.global_position + Vector3(0.0, _tps_look_y, 0.0) + fwd_h * _tps_fwd_look
	if not _cam_look_inited or weight >= 0.99:
		_cam_look_smoothed = desired_look
		_cam_look_inited = true
	else:
		_cam_look_smoothed = _cam_look_smoothed.lerp(desired_look, look_w)
	camera.look_at(_cam_look_smoothed, Vector3.UP)


func _process(delta: float) -> void:
	_t += delta
	_last_frame_delta = delta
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

	# Real directional light shadow is cast by the NPC sprite (round blob disc removed)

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
	lbl.no_depth_test = false
	lbl.render_priority = 1
	lbl.visibility_range_end = 15.0
	lbl.visibility_range_end_margin = 3.0
	lbl.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	lbl.font_size = 24
	lbl.outline_size = 6
	lbl.modulate = Color(0.95, 0.88, 0.68, 1.0)
	lbl.outline_modulate = Color(0.04, 0.03, 0.04, 1.0)
	lbl.pixel_size = 0.0080
	holder.add_child(lbl)

	if not action_key.is_empty():
		player.interactables.append({"key": action_key, "label": "گفتگو با " + label_text, "pos": pos, "radius": 3.4})
		var npc_ring := MeshInstance3D.new()
		var nrm := TorusMesh.new()
		nrm.inner_radius = 0.64
		nrm.outer_radius = 0.80
		nrm.rings = 18
		nrm.ring_segments = 8
		npc_ring.mesh = nrm
		npc_ring.scale = Vector3(1.0, 0.10, 1.0)
		npc_ring.position = Vector3(0.0, 0.08, 0.0)
		var nrmat := StandardMaterial3D.new()
		nrmat.albedo_color = Color(0.24, 0.94, 0.66, 0.92)
		nrmat.emission_enabled = true
		nrmat.emission = Color(0.22, 0.92, 0.64)
		nrmat.emission_energy_multiplier = 2.4
		nrmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		nrmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		npc_ring.material_override = nrmat
		npc_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		npc_ring.visible = false
		holder.add_child(npc_ring)
		var name_parts: PackedStringArray = label_text.split("\n")
		var clean_name: String = name_parts[0].strip_edges() if name_parts.size() > 0 else label_text
		var role_part: String = name_parts[1].replace("(", "").replace(")", "").strip_edges() if name_parts.size() > 1 else ""
		_targetable_npcs.append({
			"holder": holder,
			"action_key": action_key,
			"name_fa": clean_name,
			"role_fa": role_part,
			"npc_kind": "npc",
			"shop_items": [],
			"target_ring": npc_ring,
		})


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
	lbl.no_depth_test = false
	lbl.render_priority = 1
	lbl.visibility_range_end = 15.0
	lbl.visibility_range_end_margin = 3.0
	lbl.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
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


func register_npc_metadata(action_key: String, npc_kind: String, role_fa: String = "", shop_items: Array = []) -> void:
	for entry_var in _targetable_npcs:
		var entry: Dictionary = entry_var as Dictionary
		if str(entry.get("action_key", "")) == action_key:
			entry["npc_kind"] = npc_kind
			if not role_fa.is_empty():
				entry["role_fa"] = role_fa
			entry["shop_items"] = shop_items.duplicate()
			var ring: MeshInstance3D = entry.get("target_ring", null) as MeshInstance3D
			if ring != null and is_instance_valid(ring) and ring.material_override is StandardMaterial3D:
				var rmat: StandardMaterial3D = ring.material_override as StandardMaterial3D
				if npc_kind == "vendor":
					rmat.albedo_color = Color(0.98, 0.80, 0.24, 0.94)
					rmat.emission = Color(1.0, 0.78, 0.22)
				elif npc_kind == "quest":
					rmat.albedo_color = Color(0.32, 0.86, 1.0, 0.94)
					rmat.emission = Color(0.28, 0.84, 1.0)
			return


func _clear_friendly_npc_rings() -> void:
	_selected_npc_key = ""
	for entry_var in _targetable_npcs:
		var entry: Dictionary = entry_var as Dictionary
		var ring: MeshInstance3D = entry.get("target_ring", null) as MeshInstance3D
		if ring != null and is_instance_valid(ring):
			ring.visible = false


func _screen_hit_score(world_pos: Vector3, screen_pos: Vector2, height_m: float, pad_x: float = 42.0, pad_y: float = 34.0) -> float:
	if camera == null or not is_instance_valid(camera):
		return -1.0
	var center_3d: Vector3 = world_pos + Vector3(0.0, height_m * 0.5, 0.0)
	if camera.is_position_behind(center_3d):
		return -1.0
	var p_bot: Vector2 = camera.unproject_position(world_pos)
	var p_top: Vector2 = camera.unproject_position(world_pos + Vector3(0.0, height_m, 0.0))
	var min_x: float = minf(p_bot.x, p_top.x) - pad_x
	var max_x: float = maxf(p_bot.x, p_top.x) + pad_x
	var min_y: float = minf(p_bot.y, p_top.y) - pad_y
	var max_y: float = maxf(p_bot.y, p_top.y) + pad_y
	if screen_pos.x < min_x or screen_pos.x > max_x or screen_pos.y < min_y or screen_pos.y > max_y:
		return -1.0
	var mid_2d: Vector2 = (p_bot + p_top) * 0.5
	return screen_pos.distance_to(mid_2d)


func handle_world_screen_tap(screen_pos: Vector2) -> bool:
	if camera == null or player == null:
		return false

	# 1. Check Lootable Dead Enemies FIRST (so clicking a fallen enemy opens its Loot Bag!)
	var best_loot_en: SSNE3DEnemy = null
	var best_loot_score: float = 99999.0
	for node in get_tree().get_nodes_in_group("enemies_3d"):
		var en := node as SSNE3DEnemy
		if en == null or not is_instance_valid(en):
			continue
		if en.has_method("has_unlooted_items") and en.has_unlooted_items():
			var sc: float = _screen_hit_score(en.global_position, screen_pos, 1.35, 52.0, 44.0)
			if sc >= 0.0 and sc < best_loot_score:
				best_loot_score = sc
				best_loot_en = en

	# 2. Check Alive Enemies (Target + Auto-Attack Activation)
	var best_enemy: SSNE3DEnemy = null
	var best_enemy_score: float = 99999.0
	for node in get_tree().get_nodes_in_group("enemies_3d"):
		var en := node as SSNE3DEnemy
		if en == null or not is_instance_valid(en) or not en.is_alive():
			continue
		var sc: float = _screen_hit_score(en.global_position, screen_pos, 2.05, 46.0, 34.0)
		if sc >= 0.0 and sc < best_enemy_score:
			best_enemy_score = sc
			best_enemy = en

	# 3. Check Friendly / Vendor / Quest NPCs (1st tap = Target, Double-Tap = Interact / Open Shop or Quest)
	var best_npc: Dictionary = {}
	var best_npc_score: float = 99999.0
	for entry_var in _targetable_npcs:
		var entry: Dictionary = entry_var as Dictionary
		var holder: Node3D = entry.get("holder", null) as Node3D
		if holder == null or not is_instance_valid(holder) or not holder.visible:
			continue
		var sc: float = _screen_hit_score(holder.global_position, screen_pos, 2.05, 44.0, 34.0)
		if sc >= 0.0 and sc < best_npc_score:
			best_npc_score = sc
			best_npc = entry

	# Resolve closest screen hit among Loot Corpse, Alive Enemy, and Friendly NPC
	if best_loot_en != null and best_loot_score <= best_enemy_score + 12.0 and best_loot_score <= best_npc_score:
		if hud != null and hud.has_method("open_loot_bag"):
			hud.open_loot_bag(best_loot_en)
		if SSNEAudio != null:
			SSNEAudio.play_sfx("ui_click", -5.0)
		return true

	if best_enemy != null and best_enemy_score <= best_npc_score:
		_clear_friendly_npc_rings()
		_last_npc_tap_key = ""
		if player.has_method("set_locked_enemy_target"):
			player.set_locked_enemy_target(best_enemy, true)
		if SSNEAudio != null:
			SSNEAudio.play_sfx("ui_click", -5.5)
		if hud != null:
			var dist_e: float = Vector2(best_enemy.global_position.x - player.global_position.x, best_enemy.global_position.z - player.global_position.z).length()
			if dist_e <= 3.6:
				hud.show_feedback("⚔ هدف: %s — حمله خودکار فعال!" % best_enemy.enemy_name_fa)
			else:
				hud.show_feedback("⚔ هدف: %s — نزدیک شوید تا حمله خودکار شروع شود" % best_enemy.enemy_name_fa)
		return true

	if not best_npc.is_empty():
		var akey: String = str(best_npc.get("action_key", ""))
		var nname: String = str(best_npc.get("name_fa", ""))
		var nrole: String = str(best_npc.get("role_fa", ""))
		var nkind: String = str(best_npc.get("npc_kind", "npc"))
		var now_s: float = Time.get_ticks_msec() * 0.001
		var is_double: bool = (_selected_npc_key == akey and _last_npc_tap_key == akey and (now_s - _last_npc_tap_time) <= 0.55)

		_clear_friendly_npc_rings()
		_selected_npc_key = akey
		var ring: MeshInstance3D = best_npc.get("target_ring", null) as MeshInstance3D
		if ring != null and is_instance_valid(ring):
			ring.visible = true
		if player.has_method("set_friendly_npc_target"):
			player.set_friendly_npc_target(best_npc)

		if is_double:
			_last_npc_tap_key = ""
			_last_npc_tap_time = 0.0
			if player.has_method("trigger_interact_anim"):
				player.trigger_interact_anim()
			if nkind == "vendor" and hud != null and hud.has_method("open_vendor_shop"):
				hud.open_vendor_shop(nname, nrole, best_npc.get("shop_items", []) as Array)
			else:
				_handle_region_interact(akey)
			if SSNEAudio != null:
				SSNEAudio.play_sfx("ui_click", -4.0)
		else:
			_last_npc_tap_key = akey
			_last_npc_tap_time = now_s
			if SSNEAudio != null:
				SSNEAudio.play_sfx("ui_click", -7.0)
			if hud != null:
				var action_hint: String = "فروشگاه" if nkind == "vendor" else ("مأموریت و گفتگو" if nkind == "quest" else "تعامل")
				hud.show_feedback("انتخاب شد: %s (دوبار لمس برای %s)" % [nname, action_hint])
		return true

	return false
