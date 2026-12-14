extends RefCounted
class_name SSNEZagrosImmersionKit
## Book I — کیت تعامل زنده پا با محیط و حیات‌وحش فصلی دره چنار (OpenGL ES 3.0 Mobile Safe)
## قابلیت‌های پیاده‌سازی‌شده:
## 1. Interactive Surface-Aware Footprints (ردپای زنده چپ/راست در برف، خاک خیس بارانی و مسیرهای خاکی با محوشدگی نرم — Pooled Zero-GC)
## 2. Dynamic Puddle & Riverbank Water Ripples (موج‌های دایره‌ای زنده زیر پا هنگام عبور از گودال‌های باران، نهر و حاشیه رودخانه)
## 3. Seasonal 3D Ambient Wildlife:
##    - ۱۴ پروانه سه‌بعدی با بال‌زدن واقعی در باغ انار و گلزارها (بهار و تابستان، روز)
##    - ۶ سنجاقک فیروزه‌ای بر فراز رودخانه و حوض قنات چنار (بهار تا پاییز، روز)
##    - ۱۰ شب‌پره کوچک در حال پرواز پیرامون فانوس‌های روستا (عصرگاه و شب)

const PLAN_CENTER_X: float = 92.0
const PLAN_CENTER_Y: float = 78.0
const SCALE_XY: float = 0.92

const FOOTPRINT_POOL_SIZE: int = 32
const RIPPLE_POOL_SIZE: int = 12

static var _root: Node3D = null
static var _fp_pool: Array = []
static var _fp_cursor: int = 0
static var _fp_step_accum: float = 0.0
static var _fp_left_foot: bool = true
static var _last_ppos: Vector3 = Vector3.ZERO
static var _has_last_ppos: bool = false

static var _ripple_pool: Array = []
static var _ripple_cursor: int = 0

static var _butterflies: Array = []
static var _dragonflies: Array = []
static var _moths: Array = []

static var _current_day: int = 196
static var _current_weather: String = "clear"
static var _current_night_factor: float = 0.0
static var _sim_time: float = 0.0


static func _plan_to_world(px: float, py: float, y_out: float = 0.0) -> Vector3:
	return Vector3((px - PLAN_CENTER_X) * SCALE_XY, y_out, -(py - PLAN_CENTER_Y) * SCALE_XY)


static func _make_footprint_mesh() -> PlaneMesh:
	var pm := PlaneMesh.new()
	pm.size = Vector2(0.22, 0.36)
	return pm


static func _make_footprint_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;

uniform vec3 print_color : source_color = vec3(0.18, 0.14, 0.10);
uniform float print_alpha = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	// Organic sole/boot silhouette (wider forefoot, tapered heel)
	float w_mod = mix(0.68, 1.0, smoothstep(-0.8, 0.5, -p.y));
	vec2 q = vec2(p.x / max(w_mod, 0.2), p.y);
	float d = length(q);
	float mask = smoothstep(0.95, 0.42, d);
	// Slight arch indentation in middle of sole
	float arch = 1.0 - smoothstep(0.18, 0.0, abs(p.y + 0.08)) * smoothstep(0.25, 0.65, abs(p.x)) * 0.45;
	float a = mask * arch * print_alpha;
	if (a < 0.01) {
		discard;
	}
	ALBEDO = print_color;
	ALPHA = a;
}
"""
	return sh


static func _make_ripple_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;

uniform vec3 ring_color : source_color = vec3(0.84, 0.94, 1.0);
uniform float ring_alpha = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ring1 = smoothstep(0.08, 0.0, abs(r - 0.82));
	float ring2 = smoothstep(0.07, 0.0, abs(r - 0.54)) * 0.55;
	float a = clamp(ring1 + ring2, 0.0, 1.0) * ring_alpha;
	if (a < 0.01) {
		discard;
	}
	ALBEDO = ring_color;
	ALPHA = a;
}
"""
	return sh


static func _build_wing_mesh(w: float, h: float, is_right: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sgn: float = 1.0 if is_right else -1.0
	var v0 := Vector3(0.0, 0.0, -h * 0.35)
	var v1 := Vector3(0.0, 0.0, h * 0.45)
	var v2 := Vector3(sgn * w, 0.02, -h * 0.55)
	var v3 := Vector3(sgn * w * 0.82, 0.0, h * 0.35)
	var n := Vector3(0.0, 1.0, 0.0)
	st.set_normal(n); st.add_vertex(v0)
	st.set_normal(n); st.add_vertex(v2)
	st.set_normal(n); st.add_vertex(v1)
	st.set_normal(n); st.add_vertex(v1)
	st.set_normal(n); st.add_vertex(v2)
	st.set_normal(n); st.add_vertex(v3)
	return st.commit()


static func build_immersion_systems(world_root: Node3D, rng: RandomNumberGenerator, day_of_year: int) -> void:
	_fp_pool.clear()
	_ripple_pool.clear()
	_butterflies.clear()
	_dragonflies.clear()
	_moths.clear()
	_fp_cursor = 0
	_ripple_cursor = 0
	_fp_step_accum = 0.0
	_has_last_ppos = false
	_current_day = clampi(day_of_year, 1, 365)

	_root = Node3D.new()
	_root.name = "ZagrosImmersionKit3D"
	world_root.add_child(_root)

	# 1. Pre-allocate Footprint Decal Pool (Zero runtime allocation)
	var fp_mesh := _make_footprint_mesh()
	var fp_shader := _make_footprint_shader()
	for i in range(FOOTPRINT_POOL_SIZE):
		var mi := MeshInstance3D.new()
		mi.name = "Footprint_%d" % i
		mi.mesh = fp_mesh
		var smat := ShaderMaterial.new()
		smat.shader = fp_shader
		smat.set_shader_parameter("print_alpha", 0.0)
		mi.material_override = smat
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(mi)
		_fp_pool.append({"node": mi, "mat": smat, "life": 0.0, "max_life": 8.0, "base_alpha": 0.45})

	# 2. Pre-allocate Footstep Water Ripple Pool
	var rp_mesh := PlaneMesh.new()
	rp_mesh.size = Vector2(1.0, 1.0)
	var rp_shader := _make_ripple_shader()
	for j in range(RIPPLE_POOL_SIZE):
		var rmi := MeshInstance3D.new()
		rmi.name = "StepRipple_%d" % j
		rmi.mesh = rp_mesh
		var rmat := ShaderMaterial.new()
		rmat.shader = rp_shader
		rmat.set_shader_parameter("ring_alpha", 0.0)
		rmi.material_override = rmat
		rmi.visible = false
		rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(rmi)
		_ripple_pool.append({"node": rmi, "mat": rmat, "t": 1.0, "dur": 0.85, "max_scale": 1.6})

	# 3. Seasonal 3D Butterflies (14 fluttering around orchard, wildflowers & plaza edges)
	var bf_wing_l := _build_wing_mesh(0.11, 0.14, false)
	var bf_wing_r := _build_wing_mesh(0.11, 0.14, true)
	var bf_palette: Array = [
		Color(0.98, 0.74, 0.22), # زعفرانی طلایی
		Color(0.32, 0.78, 0.88), # فیروزه‌ای زاگرس
		Color(0.98, 0.92, 0.76), # عاجی
		Color(0.96, 0.46, 0.24), # نارنجی اناری
	]
	var bf_anchors: Array = [
		Vector2(92.0, 48.0), Vector2(84.0, 44.0), Vector2(102.0, 46.0),
		Vector2(88.0, 72.0), Vector2(98.0, 74.0), Vector2(76.0, 62.0),
		Vector2(114.0, 56.0), Vector2(62.0, 82.0), Vector2(126.0, 68.0),
		Vector2(54.0, 52.0), Vector2(142.0, 64.0), Vector2(82.0, 96.0),
		Vector2(106.0, 94.0), Vector2(94.0, 34.0),
	]
	for bi in range(bf_anchors.size()):
		var ap: Vector2 = bf_anchors[bi] as Vector2
		var b_node := Node3D.new()
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = bf_palette[bi % bf_palette.size()] as Color
		bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var wl := MeshInstance3D.new()
		wl.mesh = bf_wing_l
		wl.material_override = bmat
		var wr := MeshInstance3D.new()
		wr.mesh = bf_wing_r
		wr.material_override = bmat
		b_node.add_child(wl)
		b_node.add_child(wr)
		_root.add_child(b_node)
		var base_pos := _plan_to_world(ap.x, ap.y, rng.randf_range(0.7, 1.8))
		b_node.position = base_pos
		_butterflies.append({
			"node": b_node, "wl": wl, "wr": wr,
			"anchor": base_pos,
			"rad": rng.randf_range(2.2, 5.2),
			"spd": rng.randf_range(0.65, 1.25),
			"flap_spd": rng.randf_range(12.0, 17.5),
			"phase": rng.randf_range(0.0, TAU),
		})

	# 4. River & Qanat Turquoise Dragonflies (6 hovering & darting over water)
	var df_wing_l := _build_wing_mesh(0.14, 0.05, false)
	var df_wing_r := _build_wing_mesh(0.14, 0.05, true)
	var df_body_m := BoxMesh.new()
	df_body_m.size = Vector3(0.025, 0.025, 0.22)
	var df_mat := StandardMaterial3D.new()
	df_mat.albedo_color = Color(0.24, 0.88, 0.86)
	df_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	df_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var df_anchors: Array = [
		Vector2(92.0, 78.0), Vector2(36.0, 96.0), Vector2(34.0, 78.0),
		Vector2(42.0, 62.0), Vector2(52.0, 44.0), Vector2(64.0, 28.0),
	]
	for di in range(df_anchors.size()):
		var dp: Vector2 = df_anchors[di] as Vector2
		var d_node := Node3D.new()
		var body := MeshInstance3D.new()
		body.mesh = df_body_m
		body.material_override = df_mat
		var wl := MeshInstance3D.new()
		wl.mesh = df_wing_l
		wl.material_override = df_mat
		var wr := MeshInstance3D.new()
		wr.mesh = df_wing_r
		wr.material_override = df_mat
		d_node.add_child(body)
		d_node.add_child(wl)
		d_node.add_child(wr)
		_root.add_child(d_node)
		var dpos := _plan_to_world(dp.x, dp.y, 1.35 if di == 0 else rng.randf_range(0.45, 1.05))
		d_node.position = dpos
		_dragonflies.append({
			"node": d_node, "wl": wl, "wr": wr,
			"anchor": dpos,
			"rad": 2.4 if di == 0 else rng.randf_range(2.8, 4.8),
			"spd": rng.randf_range(1.4, 2.2),
			"phase": rng.randf_range(0.0, TAU),
		})

	# 5. Night Lantern Moths (10 tiny moths orbiting village street lanterns at dusk/night)
	var moth_mat := StandardMaterial3D.new()
	moth_mat.albedo_color = Color(0.98, 0.90, 0.68)
	moth_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	moth_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var lantern_pts: Array = [
		Vector2(82, 82), Vector2(102, 82), Vector2(82, 72), Vector2(102, 72),
		Vector2(124, 76), Vector2(144, 76), Vector2(46, 86), Vector2(36, 86),
		Vector2(106, 68), Vector2(96, 118),
	]
	for mi_idx in range(lantern_pts.size()):
		var lp: Vector2 = lantern_pts[mi_idx] as Vector2
		var m_node := Node3D.new()
		var wl := MeshInstance3D.new()
		wl.mesh = bf_wing_l
		wl.scale = Vector3.ONE * 0.52
		wl.material_override = moth_mat
		var wr := MeshInstance3D.new()
		wr.mesh = bf_wing_r
		wr.scale = Vector3.ONE * 0.52
		wr.material_override = moth_mat
		m_node.add_child(wl)
		m_node.add_child(wr)
		m_node.visible = false
		_root.add_child(m_node)
		var mpos := _plan_to_world(lp.x, lp.y, 2.75)
		_moths.append({
			"node": m_node, "wl": wl, "wr": wr,
			"anchor": mpos,
			"rad": rng.randf_range(0.35, 0.72),
			"spd": rng.randf_range(2.2, 3.6),
			"phase": rng.randf_range(0.0, TAU),
		})


static func apply_day_of_year(day_of_year: int) -> void:
	_current_day = clampi(day_of_year, 1, 365)


static func set_weather_mode(mode: String) -> void:
	_current_weather = mode


static func _spawn_footprint(pos: Vector3, heading_yaw: float, col: Color, alpha: float, max_life: float) -> void:
	if _fp_pool.is_empty():
		return
	var slot: Dictionary = _fp_pool[_fp_cursor] as Dictionary
	_fp_cursor = (_fp_cursor + 1) % _fp_pool.size()
	var mi: MeshInstance3D = slot["node"] as MeshInstance3D
	var mat: ShaderMaterial = slot["mat"] as ShaderMaterial
	if mi == null or not is_instance_valid(mi):
		return
	mi.position = Vector3(pos.x, pos.y + 0.025, pos.z)
	mi.rotation = Vector3(0.0, heading_yaw, 0.0)
	mi.visible = true
	mat.set_shader_parameter("print_color", col)
	mat.set_shader_parameter("print_alpha", alpha)
	slot["life"] = max_life
	slot["max_life"] = max_life
	slot["base_alpha"] = alpha


static func _spawn_water_ripple(pos: Vector3, max_scale: float = 1.65) -> void:
	if _ripple_pool.is_empty():
		return
	var slot: Dictionary = _ripple_pool[_ripple_cursor] as Dictionary
	_ripple_cursor = (_ripple_cursor + 1) % _ripple_pool.size()
	var rmi: MeshInstance3D = slot["node"] as MeshInstance3D
	var rmat: ShaderMaterial = slot["mat"] as ShaderMaterial
	if rmi == null or not is_instance_valid(rmi):
		return
	rmi.position = Vector3(pos.x, pos.y + 0.032, pos.z)
	rmi.scale = Vector3(0.25, 1.0, 0.25)
	rmi.visible = true
	rmat.set_shader_parameter("ring_alpha", 0.62)
	slot["t"] = 0.0
	slot["dur"] = 0.85
	slot["max_scale"] = max_scale


static func _is_near_river_or_water(wpos: Vector3) -> bool:
	var px: float = (wpos.x / SCALE_XY) + PLAN_CENTER_X
	var py: float = (-wpos.z / SCALE_XY) + PLAN_CENTER_Y
	var river_x: float = 34.0 + clampf((88.0 - py) * 0.42, 0.0, 34.0)
	if absf(px - river_x) < 6.2 and py > 16.0 and py < 124.0:
		return true
	# Near central qanat pool rim
	if Vector2(px - 92.0, py - 78.0).length() < 6.5:
		return true
	return false


static func _is_puddle_spot(wpos: Vector3) -> bool:
	var n: float = sin(wpos.x * 0.31 + wpos.z * 0.27) * cos(wpos.z * 0.23 - wpos.x * 0.19)
	return n > 0.22


static func update(delta: float, player_pos: Vector3, night_factor: float) -> void:
	_sim_time += delta
	_current_night_factor = night_factor

	# 1. Player Footsteps -> Surface-Aware Footprints & Water/Puddle Ripples
	if not _has_last_ppos:
		_last_ppos = player_pos
		_has_last_ppos = true
	else:
		var dp := Vector3(player_pos.x - _last_ppos.x, 0.0, player_pos.z - _last_ppos.z)
		var step_d: float = dp.length()
		if step_d > 0.002 and step_d < 4.0:
			_fp_step_accum += step_d
			if _fp_step_accum >= 0.78:
				_fp_step_accum = 0.0
				var dir_n := dp.normalized()
				var heading: float = atan2(dir_n.x, dir_n.z)
				var side_vec := Vector3(-dir_n.z, 0.0, dir_n.x) * (0.14 if _fp_left_foot else -0.14)
				_fp_left_foot = not _fp_left_foot
				var foot_pos := player_pos + side_vec

				var is_snowy: bool = (_current_weather == "snow") or (_current_day > 270 and _current_weather != "rain")
				var is_wet_season: bool = (_current_weather == "rain") or (_current_day <= 90) or (_current_day >= 210 and _current_day <= 270)
				var near_water: bool = _is_near_river_or_water(foot_pos)

				if near_water:
					_spawn_water_ripple(foot_pos, 1.85)
				elif is_snowy:
					_spawn_footprint(foot_pos, heading, Color(0.54, 0.62, 0.74), 0.56, 14.0)
				elif is_wet_season:
					_spawn_footprint(foot_pos, heading, Color(0.14, 0.10, 0.07), 0.46 if _current_weather == "rain" else 0.34, 9.5)
					if _current_weather == "rain" or _is_puddle_spot(foot_pos):
						_spawn_water_ripple(foot_pos, 1.45)
				else:
					# Dry earth subtle dust footprint
					_spawn_footprint(foot_pos, heading, Color(0.32, 0.25, 0.18), 0.22, 5.5)
		_last_ppos = player_pos

	# Fade active footprints
	for slot_var in _fp_pool:
		var slot: Dictionary = slot_var as Dictionary
		var lf: float = float(slot["life"])
		if lf > 0.0:
			lf = maxf(0.0, lf - delta)
			slot["life"] = lf
			var mi: MeshInstance3D = slot["node"] as MeshInstance3D
			var mat: ShaderMaterial = slot["mat"] as ShaderMaterial
			if lf <= 0.0:
				if mi != null and is_instance_valid(mi):
					mi.visible = false
			else:
				var frac: float = lf / maxf(0.1, float(slot["max_life"]))
				var fade: float = clampf(frac * 2.2, 0.0, 1.0)
				if mat != null:
					mat.set_shader_parameter("print_alpha", float(slot["base_alpha"]) * fade)

	# Expand & fade active water ripples
	for r_var in _ripple_pool:
		var rslot: Dictionary = r_var as Dictionary
		var rt: float = float(rslot["t"])
		var rdur: float = float(rslot["dur"])
		if rt < rdur:
			rt += delta
			rslot["t"] = rt
			var rmi: MeshInstance3D = rslot["node"] as MeshInstance3D
			var rmat: ShaderMaterial = rslot["mat"] as ShaderMaterial
			if rt >= rdur:
				if rmi != null and is_instance_valid(rmi):
					rmi.visible = false
			else:
				var p: float = rt / rdur
				var sc: float = lerpf(0.24, float(rslot["max_scale"]), p)
				if rmi != null and is_instance_valid(rmi):
					rmi.scale = Vector3(sc, 1.0, sc)
				if rmat != null:
					rmat.set_shader_parameter("ring_alpha", (1.0 - p) * (1.0 - p) * 0.65)

	# 2. Seasonal Butterflies (Daytime Spring & Summer, Clear Weather)
	var show_bf: bool = (_current_day <= 185) and (_current_weather == "clear") and (_current_night_factor < 0.45)
	for bf_var in _butterflies:
		var bf: Dictionary = bf_var as Dictionary
		var bn: Node3D = bf["node"] as Node3D
		if bn == null or not is_instance_valid(bn):
			continue
		bn.visible = show_bf
		if not show_bf:
			continue
		var ph: float = float(bf["phase"])
		var t_ang: float = _sim_time * float(bf["spd"]) + ph
		var anc: Vector3 = bf["anchor"] as Vector3
		var rad: float = float(bf["rad"])
		var nx: float = anc.x + cos(t_ang) * rad + sin(t_ang * 2.3) * 0.8
		var nz: float = anc.z + sin(t_ang * 1.1) * rad
		var ny: float = anc.y + sin(_sim_time * 3.2 + ph) * 0.38
		var prev_p := bn.position
		bn.position = Vector3(nx, ny, nz)
		var mv := bn.position - prev_p
		if Vector2(mv.x, mv.z).length() > 0.001:
			bn.rotation.y = atan2(mv.x, mv.z)
		var flap: float = sin(_sim_time * float(bf["flap_spd"]) + ph) * 0.85
		(bf["wl"] as Node3D).rotation.z = flap
		(bf["wr"] as Node3D).rotation.z = -flap

	# 3. River & Qanat Dragonflies (Daytime Spring through Autumn, Clear Weather)
	var show_df: bool = (_current_day <= 255) and (_current_weather == "clear") and (_current_night_factor < 0.50)
	for df_var in _dragonflies:
		var df: Dictionary = df_var as Dictionary
		var dn: Node3D = df["node"] as Node3D
		if dn == null or not is_instance_valid(dn):
			continue
		dn.visible = show_df
		if not show_df:
			continue
		var ph: float = float(df["phase"])
		var t_ang: float = _sim_time * float(df["spd"]) + ph
		var anc: Vector3 = df["anchor"] as Vector3
		var rad: float = float(df["rad"])
		# Figure-8 darting pattern over water
		var nx: float = anc.x + sin(t_ang) * rad
		var nz: float = anc.z + sin(t_ang * 2.0) * (rad * 0.55)
		var ny: float = anc.y + sin(_sim_time * 4.5 + ph) * 0.16
		var prev_p := dn.position
		dn.position = Vector3(nx, ny, nz)
		var mv := dn.position - prev_p
		if Vector2(mv.x, mv.z).length() > 0.001:
			dn.rotation.y = atan2(mv.x, mv.z)
		var flap: float = sin(_sim_time * 34.0 + ph) * 0.35
		(df["wl"] as Node3D).rotation.z = flap
		(df["wr"] as Node3D).rotation.z = -flap

	# 4. Night Lantern Moths (Dusk & Night, non-snow)
	var show_moth: bool = (_current_night_factor > 0.38) and (_current_weather != "snow")
	for m_var in _moths:
		var mf: Dictionary = m_var as Dictionary
		var mn: Node3D = mf["node"] as Node3D
		if mn == null or not is_instance_valid(mn):
			continue
		mn.visible = show_moth
		if not show_moth:
			continue
		var ph: float = float(mf["phase"])
		var t_ang: float = _sim_time * float(mf["spd"]) + ph
		var anc: Vector3 = mf["anchor"] as Vector3
		var rad: float = float(mf["rad"])
		mn.position = anc + Vector3(cos(t_ang) * rad, sin(t_ang * 1.9) * 0.24, sin(t_ang) * rad)
		mn.rotation.y = -t_ang
		var flap: float = sin(_sim_time * 22.0 + ph) * 0.75
		(mf["wl"] as Node3D).rotation.z = flap
		(mf["wr"] as Node3D).rotation.z = -flap
