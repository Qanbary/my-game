class_name SSNEDiabloLightingEngine
extends Node
## Seven Seals — Phase 2: Diablo IV-Inspired Real-Time Lighting, Tonemapping & Atmosphere Engine
## - Drives up to 8 GPU shader point lights (Player Lantern + 6 World Fire Sources + Dynamic Combat/Seal Flash)
## - Zero slow PointLight2D nodes -> rock-solid 60 FPS on Samsung Galaxy S20 FE (gl_compatibility / GLES3)
## - Syncs smoothly with SSNEWorldSim time-of-day phases (Dawn, Dusty Noon, Blood Dusk, Deep Night)
## - Renders world-space rising embers, floating ash motes, and animated fire cores in a single batched draw pass
## - Provides unified API for Phase 3 (Dark Architecture), Phase 4 (Characters), Phase 6 (VFX), and Phase 7 (All 7 Regions)

const GROUND_SHADER_PATH: String = "res://assets/shaders/ssne_diablo_ground_lit.gdshader"
const ATMOSPHERE_SHADER_PATH: String = "res://assets/shaders/ssne_diablo_atmosphere.gdshader"

# Regional Diablo IV-inspired atmospheric mood presets
const REGION_MOODS := {
	"persis": {
		"ambient_day": Vector3(0.16, 0.145, 0.135),
		"ambient_dusk": Vector3(0.11, 0.09, 0.115),
		"ambient_night": Vector3(0.065, 0.078, 0.125),
		"sun_day": Vector3(0.74, 0.56, 0.38),
		"sun_dusk": Vector3(0.58, 0.30, 0.18),
		"sun_night": Vector3(0.18, 0.24, 0.38),
		"fog_col": Vector3(0.10, 0.085, 0.115),
		"fog_density": 0.25,
		"vignette": 0.62,
	},
	"nameless_ruin": {
		"ambient_day": Vector3(0.08, 0.095, 0.13),
		"ambient_dusk": Vector3(0.06, 0.075, 0.11),
		"ambient_night": Vector3(0.045, 0.06, 0.10),
		"sun_day": Vector3(0.26, 0.32, 0.44),
		"sun_dusk": Vector3(0.22, 0.26, 0.38),
		"sun_night": Vector3(0.14, 0.18, 0.30),
		"fog_col": Vector3(0.06, 0.08, 0.11),
		"fog_density": 0.34,
		"vignette": 0.72,
	},
}

var _scene_root: Node = null
var _region_key: String = "persis"
var _player_node: Node2D = null
var _lit_materials: Array = []
var _atmo_mat: ShaderMaterial = null
var _ember_field: _DiabloEmberField = null

# Slot 0 = Player Lantern, Slots 1..6 = World Fire Lights, Slot 7 = Dynamic Combat/Seal Flash
var _world_lights: Array = [] # Array of Dicts: {pos: Vector2, radius: float, color: Color, intensity: float, flicker: float, phase: float}
var _flash_pos: Vector2 = Vector2.ZERO
var _flash_rad: float = 220.0
var _flash_col: Color = Color(1.0, 0.72, 0.32, 1.0)
var _flash_intensity: float = 0.0
var _flash_decay: float = 4.0

var _time_acc: float = 0.0
var _night_cur: float = 0.68 # Start moody dusk/night so Diablo atmosphere is immediately visible


class _DiabloEmberField extends Node2D:
	var engine: SSNEDiabloLightingEngine = null
	var embers: Array = []
	var ashes: Array = []
	var fire_cores: Array = []
	var _t: float = 0.0

	func init_particles(player_pos: Vector2) -> void:
		embers.clear()
		ashes.clear()
		for i in range(44):
			embers.append({
				"light_idx": i % 6,
				"offset": Vector2(randf_range(-24.0, 24.0), randf_range(-8.0, 8.0)),
				"rise": randf_range(0.0, 1.0),
				"speed": randf_range(0.28, 0.62),
				"sway": randf_range(6.0, 18.0),
				"phase": randf_range(0.0, TAU),
				"size": randf_range(1.6, 3.2),
			})
		for j in range(36):
			ashes.append({
				"pos": player_pos + Vector2(randf_range(-460.0, 460.0), randf_range(-560.0, 560.0)),
				"vel": Vector2(randf_range(-18.0, -6.0), randf_range(-12.0, 6.0)),
				"alpha": randf_range(0.14, 0.34),
				"size": randf_range(1.4, 2.8),
			})

	func _process(delta: float) -> void:
		_t += delta
		var center: Vector2 = Vector2(960.0, 860.0)
		if engine != null and engine._player_node != null and is_instance_valid(engine._player_node):
			center = engine._player_node.global_position

		for e in embers:
			var ed: Dictionary = e as Dictionary
			var r: float = float(ed["rise"]) + delta * float(ed["speed"])
			if r > 1.0:
				r -= 1.0
				ed["offset"] = Vector2(randf_range(-22.0, 22.0), randf_range(-6.0, 6.0))
			ed["rise"] = r

		for a in ashes:
			var ad: Dictionary = a as Dictionary
			var p: Vector2 = ad["pos"] as Vector2
			p += (ad["vel"] as Vector2) * delta
			if absf(p.x - center.x) > 520.0 or absf(p.y - center.y) > 640.0:
				p = center + Vector2(randf_range(-460.0, 460.0), randf_range(-560.0, 560.0))
			ad["pos"] = p
		queue_redraw()

	func _draw() -> void:
		if engine == null:
			return
		# 1. Animated Diablo Firelight Cores (soft layered glow + crisp inner flame)
		for fc in fire_cores:
			var fcd: Dictionary = fc as Dictionary
			var fp: Vector2 = fcd["pos"] as Vector2
			var ph: float = float(fcd["phase"])
			var sc: float = float(fcd["scale"])
			var flk: float = 0.88 + 0.14 * sin(_t * 9.5 + ph) + 0.08 * cos(_t * 17.3 + ph * 1.7)
			draw_circle(fp, 44.0 * sc * flk, Color(0.95, 0.36, 0.08, 0.11))
			draw_circle(fp, 24.0 * sc * flk, Color(1.00, 0.52, 0.14, 0.22))
			draw_circle(fp + Vector2(0.0, -4.0 * flk), 11.0 * sc * flk, Color(1.00, 0.78, 0.32, 0.58))
			draw_circle(fp + Vector2(0.0, -5.0 * flk), 5.0 * sc * flk, Color(1.00, 0.96, 0.76, 0.88))

		# 2. Rising Glowing Embers from Registered Fire Sources
		var lcount: int = engine._world_lights.size()
		if lcount > 0:
			for e in embers:
				var ed: Dictionary = e as Dictionary
				var lidx: int = int(ed["light_idx"]) % lcount
				var ld: Dictionary = engine._world_lights[lidx] as Dictionary
				var base_p: Vector2 = ld["pos"] as Vector2
				var r: float = float(ed["rise"])
				var ph: float = float(ed["phase"])
				var pos: Vector2 = base_p + (ed["offset"] as Vector2) + Vector2(sin(_t * 2.6 + ph) * float(ed["sway"]) * r, -r * 86.0)
				var alpha: float = sin(r * PI) * 0.88
				var col := Color(1.0, lerpf(0.84, 0.28, r), lerpf(0.36, 0.05, r), alpha)
				draw_circle(pos, float(ed["size"]) * (1.0 - r * 0.45), col)

		# 3. Drifting Desert Ash & Dust Motes
		for a in ashes:
			var ad: Dictionary = a as Dictionary
			draw_circle(ad["pos"] as Vector2, float(ad["size"]), Color(0.86, 0.74, 0.58, float(ad["alpha"])))


static func attach_to_scene(scene_root: Node, region_key: String, player_node: Node2D = null) -> SSNEDiabloLightingEngine:
	if scene_root == null:
		return null
	var existing: Node = scene_root.get_node_or_null("SSNEDiabloLightingEngine")
	if existing != null and existing is SSNEDiabloLightingEngine:
		return existing as SSNEDiabloLightingEngine

	var eng := SSNEDiabloLightingEngine.new()
	eng.name = "SSNEDiabloLightingEngine"
	eng._scene_root = scene_root
	eng._region_key = region_key
	eng._player_node = player_node
	scene_root.add_child(eng)
	eng._setup_atmosphere_and_embers()
	return eng


func _setup_atmosphere_and_embers() -> void:
	# 1. World-space Ember & Fire Core field (above ground, below UI)
	_ember_field = _DiabloEmberField.new()
	_ember_field.name = "DiabloEmberField"
	_ember_field.z_index = 25
	_ember_field.engine = self
	var start_pos: Vector2 = _player_node.global_position if _player_node != null else Vector2(960.0, 860.0)
	_ember_field.init_particles(start_pos)
	_scene_root.add_child(_ember_field)

	# 2. Screen-space Diablo IV Drifting Mist & Dark Vignette (CanvasLayer 18 — strictly under HUD 30+)
	if ResourceLoader.exists(ATMOSPHERE_SHADER_PATH):
		var atmo_layer := CanvasLayer.new()
		atmo_layer.name = "DiabloAtmosphereLayer"
		atmo_layer.layer = 18
		_scene_root.add_child(atmo_layer)

		var rect := ColorRect.new()
		rect.name = "DiabloAtmosphereRect"
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_atmo_mat = ShaderMaterial.new()
		_atmo_mat.shader = load(ATMOSPHERE_SHADER_PATH) as Shader
		var mood: Dictionary = _get_mood()
		_atmo_mat.set_shader_parameter("fog_color", mood["fog_col"])
		_atmo_mat.set_shader_parameter("fog_density", float(mood["fog_density"]))
		_atmo_mat.set_shader_parameter("vignette_strength", float(mood["vignette"]))
		rect.material = _atmo_mat
		atmo_layer.add_child(rect)


func create_ground_canvas(ground_layer: Node2D, world_rect: Rect2) -> ColorRect:
	var pad: float = 720.0
	var canvas := ColorRect.new()
	canvas.name = "DiabloLitGroundCanvas"
	canvas.position = world_rect.position - Vector2(pad, pad)
	canvas.size = world_rect.size + Vector2(pad * 2.0, pad * 2.0)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(GROUND_SHADER_PATH):
		var sm := ShaderMaterial.new()
		sm.shader = load(GROUND_SHADER_PATH) as Shader
		canvas.material = sm
		register_lit_material(sm)
	else:
		canvas.color = Color(0.06, 0.055, 0.065, 1.0)
	ground_layer.add_child(canvas)
	return canvas


func register_lit_material(mat: ShaderMaterial) -> void:
	if mat != null and not _lit_materials.has(mat):
		_lit_materials.append(mat)


func register_light(world_pos: Vector2, radius: float = 300.0, color: Color = Color(1.0, 0.48, 0.16, 1.0), intensity: float = 1.30, flicker: float = 0.14, show_flame_core: bool = true, flame_scale: float = 1.0) -> int:
	if _world_lights.size() >= 6:
		return -1
	var idx: int = _world_lights.size()
	var ph: float = float(idx) * 2.13 + 0.65
	_world_lights.append({
		"pos": world_pos,
		"radius": radius,
		"color": color,
		"intensity": intensity,
		"flicker": flicker,
		"phase": ph,
	})
	if show_flame_core and _ember_field != null:
		_ember_field.fire_cores.append({
			"pos": world_pos,
			"phase": ph,
			"scale": flame_scale,
		})
	return idx


func trigger_flash(world_pos: Vector2, radius: float = 260.0, color: Color = Color(1.0, 0.72, 0.30, 1.0), intensity: float = 1.85, duration: float = 0.28) -> void:
	_flash_pos = world_pos
	_flash_rad = radius
	_flash_col = color
	_flash_intensity = intensity
	_flash_decay = intensity / maxf(duration, 0.05)


func _get_mood() -> Dictionary:
	if REGION_MOODS.has(_region_key):
		return REGION_MOODS[_region_key] as Dictionary
	return REGION_MOODS["persis"] as Dictionary


func _process(delta: float) -> void:
	_time_acc += delta

	# Decay dynamic combat/seal flash light
	if _flash_intensity > 0.0:
		_flash_intensity = maxf(0.0, _flash_intensity - _flash_decay * delta)

	# Sync Diablo dark mood with SSNEWorldSim time-of-day (even midday stays grounded & atmospheric!)
	var target_night: float = 0.62
	var wsim: Node = get_tree().root.get_node_or_null("SSNEWorldSim")
	if wsim != null:
		var raw_p: Variant = wsim.get("phase_index")
		var pidx: int = int(raw_p) if raw_p != null else 2
		if pidx == 0: # Dawn (misty cool morning)
			target_night = 0.56
		elif pidx == 1: # Dusty Overcast Noon (Diablo IV Kehjistan parched dusk-day)
			target_night = 0.42
		elif pidx == 2: # Blood Dusk
			target_night = 0.72
		else: # Deep Night
			target_night = 0.92
	_night_cur = lerpf(_night_cur, target_night, clampf(delta * 1.4, 0.0, 1.0))

	var mood: Dictionary = _get_mood()
	var amb_day: Vector3 = mood["ambient_day"] as Vector3
	var amb_dusk: Vector3 = mood["ambient_dusk"] as Vector3
	var amb_night: Vector3 = mood["ambient_night"] as Vector3
	var sun_day: Vector3 = mood["sun_day"] as Vector3
	var sun_dusk: Vector3 = mood["sun_dusk"] as Vector3
	var sun_night: Vector3 = mood["sun_night"] as Vector3

	var cur_amb: Vector3 = amb_day.lerp(amb_dusk, clampf(_night_cur * 1.5, 0.0, 1.0)).lerp(amb_night, clampf((_night_cur - 0.55) * 2.2, 0.0, 1.0))
	var cur_sun: Vector3 = sun_day.lerp(sun_dusk, clampf(_night_cur * 1.5, 0.0, 1.0)).lerp(sun_night, clampf((_night_cur - 0.55) * 2.2, 0.0, 1.0))

	# Slot 0: Player Lantern Aura (carves clear readable Diablo visibility ring around hero)
	var ppos: Vector2 = Vector2(960.0, 860.0)
	if _player_node != null and is_instance_valid(_player_node):
		ppos = _player_node.global_position
	var p_flk: float = 0.95 + 0.05 * sin(_time_acc * 6.4) + 0.03 * cos(_time_acc * 11.2)
	var l_pos_arr: Array = [
		Vector4(ppos.x, ppos.y - 18.0, 310.0, 1.18 * p_flk),
		Vector4(0.0, 0.0, 100.0, 0.0),
		Vector4(0.0, 0.0, 100.0, 0.0),
		Vector4(0.0, 0.0, 100.0, 0.0),
		Vector4(0.0, 0.0, 100.0, 0.0),
		Vector4(0.0, 0.0, 100.0, 0.0),
		Vector4(0.0, 0.0, 100.0, 0.0),
		Vector4(_flash_pos.x, _flash_pos.y, _flash_rad, _flash_intensity),
	]
	var l_col_arr: Array = [
		Vector4(1.00, 0.72, 0.38, 1.0),
		Vector4(1.0, 0.45, 0.14, 1.0),
		Vector4(1.0, 0.45, 0.14, 1.0),
		Vector4(1.0, 0.45, 0.14, 1.0),
		Vector4(1.0, 0.45, 0.14, 1.0),
		Vector4(1.0, 0.45, 0.14, 1.0),
		Vector4(1.0, 0.45, 0.14, 1.0),
		Vector4(_flash_col.r, _flash_col.g, _flash_col.b, 1.0),
	]

	for i in range(mini(6, _world_lights.size())):
		var ld: Dictionary = _world_lights[i] as Dictionary
		var lp: Vector2 = ld["pos"] as Vector2
		var ph: float = float(ld["phase"])
		var flk_amp: float = float(ld["flicker"])
		var flk: float = 1.0 + flk_amp * (0.65 * sin(_time_acc * 8.7 + ph) + 0.35 * cos(_time_acc * 16.3 + ph * 1.4))
		var lc: Color = ld["color"] as Color
		l_pos_arr[i + 1] = Vector4(lp.x, lp.y, float(ld["radius"]), float(ld["intensity"]) * flk)
		l_col_arr[i + 1] = Vector4(lc.r, lc.g, lc.b, 1.0)

	for m in _lit_materials:
		var sm: ShaderMaterial = m as ShaderMaterial
		if sm == null:
			continue
		sm.set_shader_parameter("time_sec", _time_acc)
		sm.set_shader_parameter("night_factor", _night_cur)
		sm.set_shader_parameter("ambient_color", cur_amb)
		sm.set_shader_parameter("sun_color", cur_sun)
		for idx in range(8):
			sm.set_shader_parameter("light_%d" % idx, l_pos_arr[idx])
			sm.set_shader_parameter("light_col_%d" % idx, l_col_arr[idx])

	if _atmo_mat != null:
		_atmo_mat.set_shader_parameter("time_sec", _time_acc)
		_atmo_mat.set_shader_parameter("camera_world_pos", ppos)
