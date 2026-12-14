class_name SSNEPixelArchBuilder
extends RefCounted
## Seven Seals — Modular 2.5D Pixel-Art Architectural Modeling & Lighting System
## Builds real geometric Achaemenid / Persian buildings, terrain, Qanat bridges, foliage & braziers
## using custom pixel-grid material shaders (zero static PNG stickers, zero mismatched styles).
## Godot 4.7.2-stable gl_compatibility (Android Galaxy S20 FE) safe.

const TERRAIN_SHADER_PATH: String = "res://assets/shaders/ssne_pixel_terrain.gdshader"
const ARCH_SHADER_PATH: String = "res://assets/shaders/ssne_pixel_arch.gdshader"


class LightController extends Node:
	var terrain_mat: ShaderMaterial = null
	var arch_mats: Array = []
	var mat_cache: Dictionary = {}
	var torches: Array = [] # [{pos: Vector2, radius: float, base_intensity: float, phase: float}]
	var flame_nodes: Array = []
	var _arch_shader: Shader = null
	var _time_acc: float = 0.0
	var _night_cur: float = 0.0

	func setup(arch_shader: Shader) -> void:
		_arch_shader = arch_shader

	func register_torch(pos: Vector2, radius: float = 260.0, intensity: float = 1.0) -> void:
		if torches.size() < 4:
			torches.append({
				"pos": pos,
				"radius": radius,
				"base_intensity": intensity,
				"phase": float(torches.size()) * 1.7 + 0.4,
			})

	func get_arch_material(mat_id: int, face_id: int, tint: Color = Color.WHITE) -> ShaderMaterial:
		var key: String = "%d_%d_%s" % [mat_id, face_id, tint.to_html(true)]
		if mat_cache.has(key):
			return mat_cache[key] as ShaderMaterial
		var sm := ShaderMaterial.new()
		sm.shader = _arch_shader
		sm.set_shader_parameter("pixel_size", 3.0)
		sm.set_shader_parameter("material_id", mat_id)
		sm.set_shader_parameter("face_id", face_id)
		sm.set_shader_parameter("base_tint", tint)
		sm.set_shader_parameter("night_factor", _night_cur)
		mat_cache[key] = sm
		arch_mats.append(sm)
		return sm

	func _process(delta: float) -> void:
		_time_acc += delta
		# Sync target time-of-day smoothly with SSNEWorldSim
		var target_night: float = 0.0
		var target_sun: Vector3 = Vector3(1.04, 0.99, 0.90)
		var wsim: Node = get_tree().root.get_node_or_null("SSNEWorldSim")
		if wsim != null:
			var raw_p: Variant = wsim.get("phase_index")
			var pidx: int = int(raw_p) if raw_p != null else 1
			if pidx == 0:
				target_night = 0.12
				target_sun = Vector3(1.00, 0.96, 0.94)
			elif pidx == 1:
				target_night = 0.0
				target_sun = Vector3(1.05, 0.99, 0.89)
			elif pidx == 2:
				target_night = 0.42
				target_sun = Vector3(1.08, 0.84, 0.66)
			else:
				target_night = 0.84
				target_sun = Vector3(0.76, 0.82, 0.98)

		_night_cur = lerpf(_night_cur, target_night, clampf(delta * 1.8, 0.0, 1.0))

		# Quantized pixel-art torch flicker (6 Hz stepped)
		var step_t: float = floor(_time_acc * 7.0)
		var t_vecs: Array = [
			Vector4(882.0, 558.0, 260.0, 0.0),
			Vector4(1038.0, 558.0, 260.0, 0.0),
			Vector4(655.0, 535.0, 240.0, 0.0),
			Vector4(1475.0, 860.0, 280.0, 0.0),
		]
		for i in range(mini(4, torches.size())):
			var td: Dictionary = torches[i] as Dictionary
			var tp: Vector2 = td["pos"] as Vector2
			var flk: float = 0.88 + 0.16 * sin(step_t * 0.9 + float(td["phase"]))
			t_vecs[i] = Vector4(tp.x, tp.y, float(td["radius"]), float(td["base_intensity"]) * flk)

		if terrain_mat != null:
			terrain_mat.set_shader_parameter("time_sec", _time_acc)
			terrain_mat.set_shader_parameter("night_factor", _night_cur)
			terrain_mat.set_shader_parameter("sun_tint", target_sun)
			for i in range(4):
				terrain_mat.set_shader_parameter("torch_%d" % i, t_vecs[i])

		for m in arch_mats:
			var sm: ShaderMaterial = m as ShaderMaterial
			if sm == null:
				continue
			sm.set_shader_parameter("night_factor", _night_cur)
			sm.set_shader_parameter("sun_tint", target_sun)
			for i in range(4):
				sm.set_shader_parameter("torch_%d" % i, t_vecs[i])

		# Animate modeled pixel flames
		for f_item in flame_nodes:
			var fd: Dictionary = f_item as Dictionary
			var fn: Node2D = fd["node"] as Node2D
			if fn != null and is_instance_valid(fn):
				var ph: float = float(fd["phase"])
				var sy: float = 0.88 + 0.20 * abs(sin(step_t * 0.85 + ph))
				var sx: float = 0.92 + 0.12 * cos(step_t * 0.70 + ph)
				fn.scale = Vector2(sx, sy)


static func create_light_controller(scene_root: Node) -> LightController:
	var lc := LightController.new()
	lc.name = "SSNEPixelLightController"
	var arch_sh: Shader = load(ARCH_SHADER_PATH) as Shader
	lc.setup(arch_sh)
	scene_root.add_child(lc)
	return lc


static func build_terrain_canvas(ground_layer: Node2D, world_rect: Rect2, lc: LightController) -> void:
	var pad: float = 650.0
	var full_rect := Rect2(
		world_rect.position.x - pad,
		world_rect.position.y - pad,
		world_rect.size.x + pad * 2.0,
		world_rect.size.y + pad * 2.0
	)
	var bg := ColorRect.new()
	bg.name = "ModeledPixelTerrain"
	bg.position = full_rect.position
	bg.size = full_rect.size
	bg.color = Color(0.62, 0.49, 0.34, 1.0)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sh: Shader = load(TERRAIN_SHADER_PATH) as Shader
	if sh != null:
		var sm := ShaderMaterial.new()
		sm.shader = sh
		sm.set_shader_parameter("pixel_size", 3.0)
		bg.material = sm
		lc.terrain_mat = sm
	ground_layer.add_child(bg)


static func _add_poly(parent: Node2D, pts: PackedVector2Array, mat: ShaderMaterial, z_off: int = 0) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = pts
	p.material = mat
	p.z_index = z_off
	parent.add_child(p)
	return p


static func _add_rect(parent: Node2D, rect: Rect2, mat: ShaderMaterial, z_off: int = 0) -> Polygon2D:
	var pts := PackedVector2Array([
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
	])
	return _add_poly(parent, pts, mat, z_off)


static func _add_cast_shadow(parent: Node2D, rect: Rect2, alpha: float = 0.24) -> void:
	# Crisp sun-angled 2.5D architectural shadow cast toward bottom-right (SE)
	var sh := Polygon2D.new()
	var dx: float = 16.0
	var dy: float = 10.0
	sh.polygon = PackedVector2Array([
		Vector2(rect.position.x + 6.0, rect.end.y),
		Vector2(rect.end.x, rect.end.y),
		Vector2(rect.end.x, rect.position.y + 8.0),
		Vector2(rect.end.x + dx, rect.position.y + 8.0 + dy),
		Vector2(rect.end.x + dx, rect.end.y + dy),
		Vector2(rect.position.x + 6.0 + dx, rect.end.y + dy),
	])
	sh.color = Color(0.08, 0.05, 0.03, alpha)
	sh.z_index = -1
	parent.add_child(sh)


static func _make_body(pos: Vector2, col_rect: Rect2) -> Node2D:
	if col_rect.size.x <= 0.0 or col_rect.size.y <= 0.0:
		var n := Node2D.new()
		n.position = pos
		return n
	var body := StaticBody2D.new()
	body.position = pos
	var col := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = col_rect.size
	col.shape = box
	col.position = col_rect.position + col_rect.size * 0.5
	body.add_child(col)
	return body


static func _add_crenellations(parent: Node2D, x0: float, x1: float, y_base: float, mat: ShaderMaterial, step_w: float = 18.0) -> void:
	# Authentic stepped Achaemenid parapet crenellations (کنگره هخامنشی)
	var x: float = x0
	while x + 12.0 <= x1:
		_add_rect(parent, Rect2(x, y_base - 6.0, 12.0, 6.0), mat, 2)
		_add_rect(parent, Rect2(x + 3.0, y_base - 11.0, 6.0, 5.0), mat, 2)
		x += step_w


## 1. Achaemenid Courtyard Dwelling (خانه کاهگلی حیاط‌دار هخامنشی)
static func build_courtyard_house(ysort: Node2D, pos: Vector2, variant: int, lc: LightController) -> Node2D:
	var w: float = 156.0 if variant == 0 else 138.0
	var hw: float = w * 0.5
	var wall_h: float = 68.0 if variant == 0 else 74.0
	var roof_d: float = 34.0
	var host: Node2D = _make_body(pos, Rect2(-hw, -28.0, w, 30.0))

	var m_mud_front: ShaderMaterial = lc.get_arch_material(0, 1, Color(1.0, 0.98, 0.94))
	var m_mud_side: ShaderMaterial = lc.get_arch_material(0, 2, Color(0.95, 0.93, 0.90))
	var m_roof: ShaderMaterial = lc.get_arch_material(2, 0, Color(1.0, 0.98, 0.94))
	var m_stone_base: ShaderMaterial = lc.get_arch_material(1, 1, Color(0.92, 0.88, 0.80))
	var m_timber: ShaderMaterial = lc.get_arch_material(3, 1, Color.WHITE)
	var m_recess: ShaderMaterial = lc.get_arch_material(0, 3, Color(0.55, 0.45, 0.36))
	var m_glow: ShaderMaterial = lc.get_arch_material(7, 0, Color(1.0, 0.74, 0.34))

	# Grounded cast shadow
	_add_cast_shadow(host, Rect2(-hw, -wall_h - roof_d, w, wall_h + roof_d), 0.25)

	# Stone foundation plinth
	_add_rect(host, Rect2(-hw - 2.0, -10.0, w + 4.0, 12.0), m_stone_base, 0)
	# Main south mudbrick facade
	_add_rect(host, Rect2(-hw, -wall_h, w, wall_h - 8.0), m_mud_front, 0)
	# East shaded side depth face (gives genuine 2.5D architectural volume)
	var side_pts := PackedVector2Array([
		Vector2(hw, -wall_h),
		Vector2(hw + 14.0, -wall_h - 10.0),
		Vector2(hw + 14.0, -8.0),
		Vector2(hw, 2.0),
	])
	_add_poly(host, side_pts, m_mud_side, 0)

	# Flat mud-plaster roof terrace (orthographic 3/4 top face)
	var roof_pts := PackedVector2Array([
		Vector2(-hw, -wall_h),
		Vector2(-hw + 14.0, -wall_h - roof_d),
		Vector2(hw + 14.0, -wall_h - roof_d),
		Vector2(hw, -wall_h),
	])
	_add_poly(host, roof_pts, m_roof, 1)
	# Inner roof parapet rim
	_add_rect(host, Rect2(-hw, -wall_h - 6.0, w, 6.0), m_mud_front, 2)
	_add_crenellations(host, -hw + 6.0, hw - 6.0, -wall_h - 6.0, m_mud_front, 22.0)

	# Exposed protruding cedar roof beams under eaves (تیرچوبی هخامنشی)
	var bx: float = -hw + 14.0
	while bx < hw - 10.0:
		_add_rect(host, Rect2(bx, -wall_h + 4.0, 7.0, 6.0), m_timber, 2)
		bx += 20.0

	# Recessed arched cedar doorway
	var door_x: float = -16.0 if variant == 0 else -42.0
	_add_rect(host, Rect2(door_x - 3.0, -40.0, 34.0, 42.0), m_recess, 1)
	_add_rect(host, Rect2(door_x, -36.0, 28.0, 38.0), m_timber, 2)
	_add_rect(host, Rect2(door_x - 5.0, -44.0, 38.0, 6.0), m_timber, 2)

	# Slatted upper windows with warm hearth light visible inside
	var win_xs: Array = [-54.0, 32.0] if variant == 0 else [12.0, 40.0]
	for wx_v in win_xs:
		var wx: float = float(wx_v)
		_add_rect(host, Rect2(wx, -54.0, 20.0, 16.0), m_recess, 1)
		_add_rect(host, Rect2(wx + 3.0, -51.0, 14.0, 10.0), m_glow, 2)
		_add_rect(host, Rect2(wx - 2.0, -38.0, 24.0, 4.0), m_timber, 2)

	# Wooden rooftop ladder on left side (variant 0)
	if variant == 0:
		_add_rect(host, Rect2(-hw + 10.0, -wall_h - 4.0, 3.0, wall_h + 4.0), m_timber, 2)
		_add_rect(host, Rect2(-hw + 22.0, -wall_h - 4.0, 3.0, wall_h + 4.0), m_timber, 2)
		for ry in range(5):
			_add_rect(host, Rect2(-hw + 10.0, -14.0 - float(ry) * 12.0, 15.0, 3.0), m_timber, 2)

	ysort.add_child(host)
	return host


## 2. Mehrayin's Royal Scribe Archive Hall (دبیرخانه و بایگانی شاهی مهرآیین)
static func build_scribe_archive(ysort: Node2D, pos: Vector2, lc: LightController) -> Node2D:
	var w: float = 176.0
	var hw: float = w * 0.5
	var wall_h: float = 84.0
	var roof_d: float = 38.0
	var host: Node2D = _make_body(pos, Rect2(-hw, -34.0, w, 36.0))

	var m_lime_f: ShaderMaterial = lc.get_arch_material(1, 1, Color.WHITE)
	var m_lime_s: ShaderMaterial = lc.get_arch_material(1, 2, Color(0.92, 0.90, 0.88))
	var m_lime_t: ShaderMaterial = lc.get_arch_material(1, 0, Color(1.0, 0.99, 0.95))
	var m_lapis: ShaderMaterial = lc.get_arch_material(4, 1, Color.WHITE)
	var m_timber: ShaderMaterial = lc.get_arch_material(3, 1, Color.WHITE)
	var m_recess: ShaderMaterial = lc.get_arch_material(1, 3, Color(0.42, 0.38, 0.34))
	var m_glow: ShaderMaterial = lc.get_arch_material(7, 0, Color(1.0, 0.80, 0.42))

	_add_cast_shadow(host, Rect2(-hw, -wall_h - roof_d, w, wall_h + roof_d), 0.27)

	# Stepped limestone terrace base (2 steps)
	_add_rect(host, Rect2(-hw - 8.0, -8.0, w + 16.0, 12.0), m_lime_t, 0)
	_add_rect(host, Rect2(-hw - 4.0, -14.0, w + 8.0, 8.0), m_lime_f, 0)

	# Dressed limestone main facade + shaded east return wall
	_add_rect(host, Rect2(-hw, -wall_h, w, wall_h - 12.0), m_lime_f, 0)
	_add_poly(host, PackedVector2Array([
		Vector2(hw, -wall_h),
		Vector2(hw + 16.0, -wall_h - 12.0),
		Vector2(hw + 16.0, -10.0),
		Vector2(hw, 2.0),
	]), m_lime_s, 0)

	# Roof terrace + Royal Lapis-Lazuli & Gold glazed frieze band
	_add_poly(host, PackedVector2Array([
		Vector2(-hw, -wall_h),
		Vector2(-hw + 16.0, -wall_h - roof_d),
		Vector2(hw + 16.0, -wall_h - roof_d),
		Vector2(hw, -wall_h),
	]), m_lime_t, 1)
	_add_rect(host, Rect2(-hw, -wall_h + 2.0, w, 14.0), m_lapis, 2)
	_add_crenellations(host, -hw + 4.0, hw - 4.0, -wall_h, m_lime_t, 20.0)

	# Recessed central archive portico with twin fluted limestone columns
	_add_rect(host, Rect2(-38.0, -64.0, 76.0, 52.0), m_recess, 1)
	_add_rect(host, Rect2(-18.0, -54.0, 36.0, 42.0), m_timber, 2)
	_add_rect(host, Rect2(-12.0, -48.0, 24.0, 10.0), m_glow, 2)
	for cx in [-46.0, 36.0]:
		_add_rect(host, Rect2(cx, -64.0, 10.0, 54.0), m_lime_t, 2)
		_add_rect(host, Rect2(cx - 3.0, -68.0, 16.0, 6.0), m_lapis, 2)

	# Flanking tablet-niche windows
	for wx in [-72.0, 54.0]:
		_add_rect(host, Rect2(wx, -56.0, 18.0, 22.0), m_recess, 1)
		_add_rect(host, Rect2(wx + 3.0, -52.0, 12.0, 14.0), m_glow, 2)

	ysort.add_child(host)
	return host


## 3. Persis Bronze Smithy & Domed Pottery Kiln (کارگاه برنزگری و کوره سفال پارس)
static func build_kiln_smithy(ysort: Node2D, pos: Vector2, lc: LightController) -> Node2D:
	var w: float = 160.0
	var hw: float = w * 0.5
	var wall_h: float = 64.0
	var host: Node2D = _make_body(pos, Rect2(-hw, -28.0, w, 30.0))

	var m_mud_f: ShaderMaterial = lc.get_arch_material(0, 1, Color(0.95, 0.88, 0.78))
	var m_mud_s: ShaderMaterial = lc.get_arch_material(0, 2, Color(0.88, 0.82, 0.74))
	var m_roof: ShaderMaterial = lc.get_arch_material(2, 0, Color(0.94, 0.86, 0.76))
	var m_timber: ShaderMaterial = lc.get_arch_material(3, 1, Color.WHITE)
	var m_recess: ShaderMaterial = lc.get_arch_material(0, 3, Color(0.36, 0.26, 0.20))
	var m_ember: ShaderMaterial = lc.get_arch_material(7, 0, Color(1.0, 0.48, 0.14))
	var m_canopy: ShaderMaterial = lc.get_arch_material(5, 0, Color(0.68, 0.26, 0.18))

	_add_cast_shadow(host, Rect2(-hw, -wall_h - 28.0, w, wall_h + 28.0), 0.26)

	# Main workshop body (right two-thirds)
	_add_rect(host, Rect2(-26.0, -wall_h, 106.0, wall_h), m_mud_f, 0)
	_add_poly(host, PackedVector2Array([
		Vector2(80.0, -wall_h),
		Vector2(92.0, -wall_h - 10.0),
		Vector2(92.0, -8.0),
		Vector2(80.0, 0.0),
	]), m_mud_s, 0)
	_add_poly(host, PackedVector2Array([
		Vector2(-26.0, -wall_h),
		Vector2(-14.0, -wall_h - 26.0),
		Vector2(92.0, -wall_h - 26.0),
		Vector2(80.0, -wall_h),
	]), m_roof, 1)

	# Domed clay kiln tower (left third)
	var kiln_pts := PackedVector2Array([
		Vector2(-80.0, 0.0),
		Vector2(-80.0, -58.0),
		Vector2(-68.0, -86.0),
		Vector2(-42.0, -86.0),
		Vector2(-30.0, -58.0),
		Vector2(-30.0, 0.0),
	])
	_add_poly(host, kiln_pts, m_mud_f, 1)
	# Glowing kiln furnace mouth
	_add_rect(host, Rect2(-68.0, -32.0, 26.0, 28.0), m_recess, 2)
	_add_rect(host, Rect2(-64.0, -26.0, 18.0, 20.0), m_ember, 2)

	# Timber work awning & glowing smithy forge
	_add_rect(host, Rect2(-14.0, -48.0, 82.0, 20.0), m_canopy, 2)
	_add_rect(host, Rect2(-10.0, -28.0, 6.0, 28.0), m_timber, 2)
	_add_rect(host, Rect2(58.0, -28.0, 6.0, 28.0), m_timber, 2)
	_add_rect(host, Rect2(14.0, -26.0, 26.0, 16.0), m_ember, 2)

	lc.register_torch(pos + Vector2(-48.0, -8.0), 250.0, 1.0)
	ysort.add_child(host)
	return host


## 4. Modeled Bazaar Pavilion Stall (حجره و سایبان بازارچه پارس)
static func build_bazaar_pavilion(ysort: Node2D, pos: Vector2, is_lapis: bool, lc: LightController) -> Node2D:
	var w: float = 112.0
	var hw: float = w * 0.5
	var host: Node2D = _make_body(pos, Rect2(-hw + 4.0, -22.0, w - 8.0, 24.0))

	var m_timber: ShaderMaterial = lc.get_arch_material(3, 1, Color.WHITE)
	var m_counter: ShaderMaterial = lc.get_arch_material(3, 0, Color(0.95, 0.88, 0.76))
	var canopy_tint: Color = Color(0.18, 0.38, 0.68) if is_lapis else Color(0.76, 0.24, 0.16)
	var m_canopy: ShaderMaterial = lc.get_arch_material(5, 0, canopy_tint)
	var m_canopy_edge: ShaderMaterial = lc.get_arch_material(5, 2, canopy_tint)
	var m_pot: ShaderMaterial = lc.get_arch_material(0, 1, Color(0.84, 0.48, 0.28))

	_add_cast_shadow(host, Rect2(-hw, -58.0, w, 58.0), 0.22)

	# Wooden counter + goods jars
	_add_rect(host, Rect2(-hw + 8.0, -22.0, w - 16.0, 22.0), m_timber, 0)
	_add_rect(host, Rect2(-hw + 6.0, -26.0, w - 12.0, 6.0), m_counter, 1)
	for jx in [-32.0, -10.0, 14.0, 32.0]:
		_add_rect(host, Rect2(jx, -36.0, 10.0, 12.0), m_pot, 1)

	# Four corner cedar posts
	_add_rect(host, Rect2(-hw + 4.0, -56.0, 6.0, 56.0), m_timber, 1)
	_add_rect(host, Rect2(hw - 10.0, -56.0, 6.0, 56.0), m_timber, 1)

	# Sloped striped woven canopy
	_add_poly(host, PackedVector2Array([
		Vector2(-hw - 4.0, -50.0),
		Vector2(-hw + 6.0, -76.0),
		Vector2(hw + 4.0, -76.0),
		Vector2(hw + 4.0, -50.0),
	]), m_canopy, 2)
	_add_rect(host, Rect2(-hw - 4.0, -50.0, w + 8.0, 8.0), m_canopy_edge, 2)

	ysort.add_child(host)
	return host


## 5. Walkable East Royal Road Gatehouse (دروازه شرقی راه شاهی — قابل عبور)
static func build_east_gatehouse(ysort: Node2D, pos: Vector2, lc: LightController) -> Node2D:
	var holder := Node2D.new()
	holder.position = pos

	var m_mud_f: ShaderMaterial = lc.get_arch_material(0, 1, Color(1.0, 0.96, 0.90))
	var m_mud_s: ShaderMaterial = lc.get_arch_material(0, 2, Color(0.92, 0.88, 0.84))
	var m_roof: ShaderMaterial = lc.get_arch_material(2, 0, Color(1.0, 0.96, 0.88))
	var m_lime: ShaderMaterial = lc.get_arch_material(1, 1, Color.WHITE)
	var m_lapis: ShaderMaterial = lc.get_arch_material(4, 1, Color.WHITE)
	var m_recess: ShaderMaterial = lc.get_arch_material(0, 3, Color(0.38, 0.30, 0.24))

	# North & South fortified towers (leaving wide walkable center road y = -52..+52)
	for tower_y in [-96.0, 96.0]:
		var ty: float = float(tower_y)
		var tb := StaticBody2D.new()
		tb.position = Vector2(0.0, ty)
		var col := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = Vector2(74.0, 44.0)
		col.shape = box
		tb.add_child(col)
		holder.add_child(tb)

		_add_cast_shadow(tb, Rect2(-36.0, -82.0, 72.0, 98.0), 0.25)
		_add_rect(tb, Rect2(-38.0, -10.0, 76.0, 26.0), m_lime, 0)
		_add_rect(tb, Rect2(-36.0, -82.0, 72.0, 74.0), m_mud_f, 0)
		_add_poly(tb, PackedVector2Array([
			Vector2(36.0, -82.0),
			Vector2(48.0, -92.0),
			Vector2(48.0, 4.0),
			Vector2(36.0, 16.0),
		]), m_mud_s, 0)
		_add_poly(tb, PackedVector2Array([
			Vector2(-36.0, -82.0),
			Vector2(-24.0, -104.0),
			Vector2(48.0, -104.0),
			Vector2(36.0, -82.0),
		]), m_roof, 1)
		_add_rect(tb, Rect2(-36.0, -78.0, 72.0, 10.0), m_lapis, 2)
		_add_crenellations(tb, -34.0, 34.0, -82.0, m_mud_f, 18.0)
		_add_rect(tb, Rect2(-6.0, -52.0, 12.0, 22.0), m_recess, 1)

	# Overhead Royal Arch Lintel connecting the twin towers (high z_index so player walks cleanly beneath!)
	var lintel := Node2D.new()
	lintel.z_index = 4
	_add_rect(lintel, Rect2(-26.0, -142.0, 52.0, 198.0), m_mud_f, 0)
	_add_rect(lintel, Rect2(-26.0, -142.0, 52.0, 14.0), m_lapis, 1)
	_add_rect(lintel, Rect2(-18.0, -110.0, 36.0, 134.0), m_recess, 0)
	holder.add_child(lintel)

	ysort.add_child(holder)
	return holder


## 6. Black Stone Sanctuary Platform & Carved Basalt Stele (محراب سنگ سیاه هفت‌خط)
static func build_black_stone_sanctuary(ysort: Node2D, pos: Vector2, lc: LightController) -> Node2D:
	var holder := Node2D.new()
	holder.position = pos

	var m_lime_t: ShaderMaterial = lc.get_arch_material(1, 0, Color(1.02, 0.99, 0.93))
	var m_lime_f: ShaderMaterial = lc.get_arch_material(1, 1, Color.WHITE)
	var m_basalt: ShaderMaterial = lc.get_arch_material(6, 1, Color.WHITE)
	var m_basalt_t: ShaderMaterial = lc.get_arch_material(6, 0, Color(1.12, 1.12, 1.16))
	var m_lapis: ShaderMaterial = lc.get_arch_material(4, 1, Color.WHITE)

	# Two-step dressed limestone sacred podium
	_add_cast_shadow(holder, Rect2(-68.0, -24.0, 136.0, 44.0), 0.22)
	_add_rect(holder, Rect2(-68.0, -22.0, 136.0, 38.0), m_lime_t, 0)
	_add_rect(holder, Rect2(-68.0, 12.0, 136.0, 8.0), m_lime_f, 0)
	_add_rect(holder, Rect2(-48.0, -28.0, 96.0, 30.0), m_lime_t, 1)
	_add_rect(holder, Rect2(-48.0, -2.0, 96.0, 6.0), m_lapis, 1)

	# Carved Dark Basalt Black Stone Stele (centerpiece of Book I Ch 1!)
	_add_poly(holder, PackedVector2Array([
		Vector2(-16.0, -10.0),
		Vector2(-14.0, -56.0),
		Vector2(-6.0, -64.0),
		Vector2(6.0, -64.0),
		Vector2(14.0, -56.0),
		Vector2(16.0, -10.0),
	]), m_basalt, 2)
	_add_rect(holder, Rect2(-10.0, -62.0, 20.0, 8.0), m_basalt_t, 2)

	ysort.add_child(holder)
	return holder


## 7. Modeled Achaemenid Limestone Column (ستون سنگی هخامنشی)
static func build_modeled_column(ysort: Node2D, pos: Vector2, lc: LightController) -> Node2D:
	var host: Node2D = _make_body(pos, Rect2(-14.0, -10.0, 28.0, 16.0))
	var m_lime_t: ShaderMaterial = lc.get_arch_material(1, 0, Color.WHITE)
	var m_lime_f: ShaderMaterial = lc.get_arch_material(1, 1, Color.WHITE)
	var m_lime_s: ShaderMaterial = lc.get_arch_material(1, 2, Color(0.90, 0.88, 0.85))
	var m_lapis: ShaderMaterial = lc.get_arch_material(4, 1, Color.WHITE)

	_add_cast_shadow(host, Rect2(-14.0, -76.0, 28.0, 82.0), 0.22)
	_add_rect(host, Rect2(-16.0, -8.0, 32.0, 12.0), m_lime_t, 0)
	_add_rect(host, Rect2(-10.0, -68.0, 14.0, 62.0), m_lime_f, 1)
	_add_rect(host, Rect2(4.0, -68.0, 6.0, 62.0), m_lime_s, 1)
	_add_rect(host, Rect2(-14.0, -74.0, 28.0, 8.0), m_lapis, 2)
	_add_rect(host, Rect2(-18.0, -82.0, 36.0, 8.0), m_lime_t, 2)

	ysort.add_child(host)
	return host


## 8. Modeled Bronze & Limestone Fire Brazier (آتشدان هخامنشی با شعله زنده)
static func build_stone_brazier(ysort: Node2D, pos: Vector2, lc: LightController, register_light: bool = true) -> Node2D:
	var host: Node2D = _make_body(pos, Rect2(-14.0, -10.0, 28.0, 16.0))
	var m_lime: ShaderMaterial = lc.get_arch_material(1, 1, Color.WHITE)
	var m_bronze: ShaderMaterial = lc.get_arch_material(3, 1, Color(0.82, 0.62, 0.34))
	var m_flame_o: ShaderMaterial = lc.get_arch_material(7, 0, Color(1.0, 0.45, 0.10))
	var m_flame_y: ShaderMaterial = lc.get_arch_material(7, 0, Color(1.0, 0.88, 0.36))

	_add_cast_shadow(host, Rect2(-14.0, -34.0, 28.0, 38.0), 0.22)
	_add_rect(host, Rect2(-14.0, -16.0, 28.0, 20.0), m_lime, 0)
	_add_rect(host, Rect2(-18.0, -28.0, 36.0, 12.0), m_bronze, 1)

	var flame_root := Node2D.new()
	flame_root.position = Vector2(0.0, -28.0)
	_add_poly(flame_root, PackedVector2Array([
		Vector2(-10.0, 0.0), Vector2(-6.0, -16.0), Vector2(0.0, -22.0), Vector2(6.0, -14.0), Vector2(10.0, 0.0),
	]), m_flame_o, 2)
	_add_poly(flame_root, PackedVector2Array([
		Vector2(-5.0, 0.0), Vector2(-2.0, -11.0), Vector2(2.0, -13.0), Vector2(5.0, 0.0),
	]), m_flame_y, 3)
	host.add_child(flame_root)
	lc.flame_nodes.append({"node": flame_root, "phase": pos.x * 0.013 + pos.y * 0.017})

	if register_light:
		lc.register_torch(pos, 260.0, 1.0)
	ysort.add_child(host)
	return host


## 9. Modeled Limestone Qanat Footbridge (پل سنگی قنات)
static func build_qanat_bridge(ground_layer: Node2D, pos: Vector2, lc: LightController) -> Node2D:
	var holder := Node2D.new()
	holder.position = pos
	var m_lime_t: ShaderMaterial = lc.get_arch_material(1, 0, Color(1.02, 0.99, 0.93))
	var m_lime_f: ShaderMaterial = lc.get_arch_material(1, 1, Color(0.92, 0.88, 0.80))

	_add_rect(holder, Rect2(-38.0, -44.0, 76.0, 88.0), m_lime_t, 1)
	_add_rect(holder, Rect2(-44.0, -44.0, 8.0, 88.0), m_lime_f, 2)
	_add_rect(holder, Rect2(36.0, -44.0, 8.0, 88.0), m_lime_f, 2)
	ground_layer.add_child(holder)
	return holder


## 10. Modeled Stone Qanat Wellhead (چاه و آبگیر سنگی قنات)
static func build_modeled_well(ysort: Node2D, pos: Vector2, lc: LightController) -> Node2D:
	var host: Node2D = _make_body(pos, Rect2(-22.0, -12.0, 44.0, 22.0))
	var m_lime_t: ShaderMaterial = lc.get_arch_material(1, 0, Color.WHITE)
	var m_lime_f: ShaderMaterial = lc.get_arch_material(1, 1, Color.WHITE)
	var m_water: ShaderMaterial = lc.get_arch_material(4, 0, Color(0.32, 0.72, 0.74))
	var m_timber: ShaderMaterial = lc.get_arch_material(3, 1, Color.WHITE)

	_add_cast_shadow(host, Rect2(-24.0, -28.0, 48.0, 36.0), 0.22)
	_add_rect(host, Rect2(-24.0, -18.0, 48.0, 22.0), m_lime_f, 0)
	_add_rect(host, Rect2(-24.0, -24.0, 48.0, 8.0), m_lime_t, 1)
	_add_rect(host, Rect2(-16.0, -20.0, 32.0, 10.0), m_water, 1)
	_add_rect(host, Rect2(-20.0, -46.0, 5.0, 26.0), m_timber, 2)
	_add_rect(host, Rect2(15.0, -46.0, 5.0, 26.0), m_timber, 2)
	_add_rect(host, Rect2(-22.0, -48.0, 44.0, 6.0), m_timber, 2)
	ysort.add_child(host)
	return host


## 11. Modeled Persian Cypress Tree (سرو ایرانی)
static func build_modeled_cypress(ysort: Node2D, pos: Vector2, scl: float, lc: LightController) -> Node2D:
	var host: Node2D = _make_body(pos, Rect2(-12.0 * scl, -8.0 * scl, 24.0 * scl, 14.0 * scl))
	var m_trunk: ShaderMaterial = lc.get_arch_material(3, 1, Color(0.75, 0.60, 0.48))
	var m_leaf_l: ShaderMaterial = lc.get_arch_material(8, 0, Color(0.24, 0.48, 0.26))
	var m_leaf_d: ShaderMaterial = lc.get_arch_material(8, 2, Color(0.18, 0.38, 0.22))

	_add_cast_shadow(host, Rect2(-16.0 * scl, -26.0 * scl, 32.0 * scl, 30.0 * scl), 0.20)
	_add_rect(host, Rect2(-5.0 * scl, -22.0 * scl, 10.0 * scl, 24.0 * scl), m_trunk, 0)
	_add_poly(host, PackedVector2Array([
		Vector2(-20.0 * scl, -18.0 * scl),
		Vector2(-15.0 * scl, -62.0 * scl),
		Vector2(0.0, -106.0 * scl),
		Vector2(15.0 * scl, -62.0 * scl),
		Vector2(20.0 * scl, -18.0 * scl),
	]), m_leaf_d, 1)
	_add_poly(host, PackedVector2Array([
		Vector2(-18.0 * scl, -22.0 * scl),
		Vector2(-13.0 * scl, -62.0 * scl),
		Vector2(-2.0 * scl, -102.0 * scl),
		Vector2(6.0 * scl, -56.0 * scl),
		Vector2(4.0 * scl, -20.0 * scl),
	]), m_leaf_l, 2)
	ysort.add_child(host)
	return host


## 12. Modeled Persian Pomegranate Shrub (بوته انار پارس)
static func build_modeled_pomegranate(ysort: Node2D, pos: Vector2, scl: float, lc: LightController) -> Node2D:
	var host: Node2D = _make_body(pos, Rect2(-16.0 * scl, -10.0 * scl, 32.0 * scl, 16.0 * scl))
	var m_leaf_l: ShaderMaterial = lc.get_arch_material(8, 0, Color(0.30, 0.54, 0.26))
	var m_leaf_d: ShaderMaterial = lc.get_arch_material(8, 2, Color(0.22, 0.42, 0.22))
	var m_fruit: ShaderMaterial = lc.get_arch_material(5, 0, Color(0.84, 0.22, 0.16))

	_add_cast_shadow(host, Rect2(-18.0 * scl, -16.0 * scl, 36.0 * scl, 20.0 * scl), 0.18)
	_add_poly(host, PackedVector2Array([
		Vector2(-22.0 * scl, -2.0),
		Vector2(-24.0 * scl, -22.0 * scl),
		Vector2(-8.0 * scl, -36.0 * scl),
		Vector2(12.0 * scl, -34.0 * scl),
		Vector2(24.0 * scl, -18.0 * scl),
		Vector2(20.0 * scl, -2.0),
	]), m_leaf_d, 0)
	_add_poly(host, PackedVector2Array([
		Vector2(-18.0 * scl, -10.0 * scl),
		Vector2(-14.0 * scl, -30.0 * scl),
		Vector2(4.0 * scl, -32.0 * scl),
		Vector2(10.0 * scl, -14.0 * scl),
	]), m_leaf_l, 1)
	for fp in [Vector2(-10.0, -22.0), Vector2(4.0, -26.0), Vector2(12.0, -14.0)]:
		var v: Vector2 = fp as Vector2
		_add_rect(host, Rect2(v.x * scl, v.y * scl, 5.0 * scl, 5.0 * scl), m_fruit, 2)
	ysort.add_child(host)
	return host


## 13. Modeled Zagros Limestone Boulder (صخره زاگرس)
static func build_modeled_boulder(ysort: Node2D, pos: Vector2, scl: float, lc: LightController) -> Node2D:
	var host: Node2D = _make_body(pos, Rect2(-20.0 * scl, -10.0 * scl, 40.0 * scl, 18.0 * scl))
	var m_rock_t: ShaderMaterial = lc.get_arch_material(9, 0, Color(0.76, 0.64, 0.48))
	var m_rock_s: ShaderMaterial = lc.get_arch_material(9, 2, Color(0.62, 0.50, 0.36))

	_add_cast_shadow(host, Rect2(-22.0 * scl, -18.0 * scl, 44.0 * scl, 24.0 * scl), 0.20)
	_add_poly(host, PackedVector2Array([
		Vector2(-24.0 * scl, 2.0),
		Vector2(-20.0 * scl, -20.0 * scl),
		Vector2(-4.0 * scl, -30.0 * scl),
		Vector2(18.0 * scl, -22.0 * scl),
		Vector2(24.0 * scl, 2.0),
	]), m_rock_s, 0)
	_add_poly(host, PackedVector2Array([
		Vector2(-18.0 * scl, -4.0 * scl),
		Vector2(-16.0 * scl, -20.0 * scl),
		Vector2(-2.0 * scl, -28.0 * scl),
		Vector2(8.0 * scl, -12.0 * scl),
	]), m_rock_t, 1)
	ysort.add_child(host)
	return host
