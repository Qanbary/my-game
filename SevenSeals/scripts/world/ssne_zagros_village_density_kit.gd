extends RefCounted
class_name SSNEZagrosVillageDensityKit
## Book I — بسته اصلاحی دوم: رودخانه پیوسته هماهنگ با دره + فشرده‌سازی بافت پلکانی خانه‌ها و ساباط‌ها (الهام از تصویر مصوب)
## OpenGL ES 3.0 Mobile Safe

const TERRACE_TERRAIN = preload("res://scripts/world/ssne_zagros_terrace_terrain.gd")
const ARCH_PRES = preload("res://scripts/world/ssne_zagros_arch_presentation_kit.gd")
const PLAN_CENTER_X: float = 110.0
const PLAN_CENTER_Y: float = 90.0


static func _plan_to_world(px: float, py: float, y_out: float = 0.0) -> Vector3:
	var wx: float = px - PLAN_CENTER_X
	var wz: float = -(py - PLAN_CENTER_Y)
	return Vector3(wx, TERRACE_TERRAIN.get_height(wx, wz) + y_out, wz)


static func _mat(col: Color, rough: float = 0.90) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m


static func _add_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, yaw_deg: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees.y = yaw_deg
	parent.add_child(mi)
	return mi


static func _add_cyl(parent: Node3D, pos: Vector3, r_top: float, r_bot: float, h: float, mat: Material, segs: int = 6) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


## 1. Seamless Continuous Terrain-Conforming Mountain River Mesh (replaces broken flat PlaneMesh tiles!)
static func _make_continuous_river_shader() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 deep_col : source_color = vec3(0.14, 0.44, 0.50);
uniform vec3 shallow_col : source_color = vec3(0.28, 0.66, 0.70);
uniform vec3 foam_col : source_color = vec3(0.92, 0.97, 0.98);

void fragment() {
	float edge = abs(UV.x - 0.5) * 2.0;
	float flow = UV.y * 18.0 - TIME * 1.65;
	float wave1 = sin(flow + sin(UV.x * 12.0) * 1.3) * 0.5 + 0.5;
	float wave2 = cos(flow * 1.7 - UV.x * 16.0) * 0.5 + 0.5;
	float ripple = wave1 * 0.6 + wave2 * 0.4;

	vec3 col = mix(deep_col, shallow_col, smoothstep(0.25, 0.92, edge) * 0.65 + ripple * 0.25);

	// Soft animated shoreline foam along both banks
	float bank_foam = smoothstep(0.76, 0.96, edge) * (0.55 + 0.45 * wave1);
	float mid_streak = smoothstep(0.78, 0.96, ripple) * (1.0 - edge) * 0.26;
	col = mix(col, foam_col, clamp(bank_foam + mid_streak, 0.0, 0.92));

	ALBEDO = col;
	ALPHA = mix(0.88, 0.42, smoothstep(0.84, 1.0, edge));
	ROUGHNESS = mix(0.08, 0.35, bank_foam);
	SPECULAR = 0.85;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


static func _build_continuous_river(parent: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var steps: int = 56
	var half_w: float = 5.4
	var py_start: float = 178.0
	var py_end: float = 2.0
	var water_y: float = 0.28 # Cleanly fills carved EL-0 (0.0m) valley bed without ever clipping banks!

	var rows: Array = []
	for i in range(steps + 1):
		var t: float = float(i) / float(steps)
		var py: float = lerpf(py_start, py_end, t)
		var px: float = TERRACE_TERRAIN.get_river_plan_x(py)
		var px_next: float = TERRACE_TERRAIN.get_river_plan_x(maxf(0.0, py - 2.0))
		var wx: float = px - PLAN_CENTER_X
		var wz: float = -(py - PLAN_CENTER_Y)
		var wx_next: float = px_next - PLAN_CENTER_X
		var wz_next: float = -(maxf(0.0, py - 2.0) - PLAN_CENTER_Y)

		var tangent := Vector2(wx_next - wx, wz_next - wz).normalized()
		var right := Vector2(-tangent.y, tangent.x)
		# Gently widen river toward southern valley
		var local_hw: float = half_w * lerpf(0.86, 1.18, t)

		var p_left := Vector3(wx - right.x * local_hw, water_y, wz - right.y * local_hw)
		var p_mid := Vector3(wx, water_y + 0.03, wz)
		var p_right := Vector3(wx + right.x * local_hw, water_y, wz + right.y * local_hw)
		rows.append([p_left, p_mid, p_right, t])

	for i in range(steps):
		var r0: Array = rows[i] as Array
		var r1: Array = rows[i + 1] as Array
		var v0: float = float(r0[3])
		var v1: float = float(r1[3])

		# Left half strip (u: 0.0 -> 0.5)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(0.0, v0)); st.add_vertex(r0[0] as Vector3)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(0.5, v0)); st.add_vertex(r0[1] as Vector3)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(0.5, v1)); st.add_vertex(r1[1] as Vector3)

		st.set_normal(Vector3.UP); st.set_uv(Vector2(0.0, v0)); st.add_vertex(r0[0] as Vector3)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(0.5, v1)); st.add_vertex(r1[1] as Vector3)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(0.0, v1)); st.add_vertex(r1[0] as Vector3)

		# Right half strip (u: 0.5 -> 1.0)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(0.5, v0)); st.add_vertex(r0[1] as Vector3)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(1.0, v0)); st.add_vertex(r0[2] as Vector3)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(1.0, v1)); st.add_vertex(r1[2] as Vector3)

		st.set_normal(Vector3.UP); st.set_uv(Vector2(0.5, v0)); st.add_vertex(r0[1] as Vector3)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(1.0, v1)); st.add_vertex(r1[2] as Vector3)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(0.5, v1)); st.add_vertex(r1[1] as Vector3)

	var mi := MeshInstance3D.new()
	mi.name = "ContinuousZagrosRiver3D"
	mi.mesh = st.commit()
	mi.material_override = _make_continuous_river_shader()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## 2. Compact Persian Terraced Infill House (Mudbrick + Deep 4.0m Stone Plinth + Timber Veranda + Roof Beams + Collider)
static func _build_infill_house(parent: Node3D, pos: Vector3, w: float, d: float, h: float, yaw_deg: float, has_veranda: bool, mud_mat: Material, stone_mat: Material, wood_mat: Material, win_mat: Material, rug_mat: Material) -> void:
	var hroot := Node3D.new()
	hroot.position = pos
	hroot.rotation_degrees.y = yaw_deg
	parent.add_child(hroot)

	# Deep 4.2m stone plinth anchored into hillside (zero floating corners!)
	_add_box(hroot, Vector3(0.0, -2.0, 0.0), Vector3(w + 0.45, 4.2, d + 0.45), stone_mat)
	# Main warm mudbrick volume
	_add_box(hroot, Vector3(0.0, h * 0.5, 0.0), Vector3(w, h, d), mud_mat)
	# Low rooftop mudbrick parapet (4 sides)
	var ph: float = 0.52
	_add_box(hroot, Vector3(0.0, h + ph * 0.5, -d * 0.5 + 0.16), Vector3(w, ph, 0.32), mud_mat)
	_add_box(hroot, Vector3(0.0, h + ph * 0.5, d * 0.5 - 0.16), Vector3(w, ph, 0.32), mud_mat)
	_add_box(hroot, Vector3(-w * 0.5 + 0.16, h + ph * 0.5, 0.0), Vector3(0.32, ph, d), mud_mat)
	_add_box(hroot, Vector3(w * 0.5 - 0.16, h + ph * 0.5, 0.0), Vector3(0.32, ph, d), mud_mat)

	# Projecting oak roof beam ends (authentic Iranian mudbrick architecture detail!)
	var beam_count: int = clampi(int(w / 1.15), 4, 8)
	for bi in range(beam_count):
		var bx: float = lerpf(-w * 0.42, w * 0.42, float(bi) / float(maxi(1, beam_count - 1)))
		_add_box(hroot, Vector3(bx, h - 0.16, d * 0.5 + 0.22), Vector3(0.14, 0.14, 0.48), wood_mat)
	# Continuous oak eave plate ties the projecting rafters to the wall, so they never read as floating blocks.
	_add_box(hroot, Vector3(0.0, h - 0.16, d * 0.5 + 0.05), Vector3(w + 0.16, 0.15, 0.14), wood_mat)
	# Iconic Iranian wooden rain-spouts (ناودان) & mudbrick chimney
	for nx in [-w * 0.30, w * 0.30]:
		_add_box(hroot, Vector3(nx, h + 0.18, d * 0.5 + 0.36), Vector3(0.16, 0.12, 0.85), wood_mat)
	_add_box(hroot, Vector3(w * 0.26, h + 0.68, -d * 0.22), Vector3(0.62, 0.96, 0.62), mud_mat)

	# Recessed southern wooden door + 2 warm wooden windows
	_add_box(hroot, Vector3(0.0, 1.05, d * 0.5 + 0.04), Vector3(1.15, 2.05, 0.12), wood_mat)
	for wx in [-w * 0.28, w * 0.28]:
		_add_box(hroot, Vector3(wx, h * 0.62, d * 0.5 + 0.04), Vector3(0.95, 1.10, 0.10), wood_mat)
		_add_box(hroot, Vector3(wx, h * 0.62, d * 0.5 + 0.08), Vector3(0.74, 0.88, 0.06), win_mat)

	# Optional Timber Veranda (ایوان چوبی) with hanging Persian kilim
	if has_veranda:
		var vd: float = 1.65
		var vz: float = d * 0.5 + vd * 0.5
		_add_box(hroot, Vector3(0.0, -1.6, vz), Vector3(w, 3.4, vd), stone_mat)
		_add_box(hroot, Vector3(0.0, h - 0.12, vz), Vector3(w + 0.2, 0.18, vd + 0.2), wood_mat)
		for cx in [-w * 0.44, 0.0, w * 0.44]:
			_add_cyl(hroot, Vector3(cx, h * 0.5, d * 0.5 + vd - 0.16), 0.10, 0.12, h, wood_mat, 6)
		# Wooden railing + draped kilim
		_add_box(hroot, Vector3(0.0, 0.88, d * 0.5 + vd - 0.14), Vector3(w, 0.10, 0.10), wood_mat)
		_add_box(hroot, Vector3(w * 0.18, 0.48, d * 0.5 + vd - 0.08), Vector3(1.15, 0.92, 0.07), rug_mat)

	# Simple box collider so player & NPCs walk cleanly around infill houses
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(w, h + 1.0, d)
	cs.shape = bx
	sb.position = Vector3(0.0, h * 0.5, 0.0)
	sb.add_child(cs)
	hroot.add_child(sb)


## 2b. Roof-yard house (بامِ خانه پایین = حیاطِ خانه بالا)
## The lower house is tall enough that its flat roof reaches the upper terrace level, so the roof itself
## is the yard of the upper house. Both face one stone-paved yard with a clay oven, jars and a hung kilim.
static func _add_box_collider(parent: Node3D, pos: Vector3, sz: Vector3) -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = sz
	cs.shape = bx
	sb.position = pos
	sb.add_child(cs)
	parent.add_child(sb)


static func _add_roof_parapet(parent: Node3D, base: Vector3, size_xz: Vector2, mat: Material) -> void:
	var ph: float = 0.42
	var pt: float = 0.26
	_add_box(parent, Vector3(base.x, base.y + ph * 0.5, base.z - size_xz.y * 0.5 + pt * 0.5), Vector3(size_xz.x, ph, pt), mat)
	_add_box(parent, Vector3(base.x, base.y + ph * 0.5, base.z + size_xz.y * 0.5 - pt * 0.5), Vector3(size_xz.x, ph, pt), mat)
	_add_box(parent, Vector3(base.x - size_xz.x * 0.5 + pt * 0.5, base.y + ph * 0.5, base.z), Vector3(pt, ph, size_xz.y), mat)
	_add_box(parent, Vector3(base.x + size_xz.x * 0.5 - pt * 0.5, base.y + ph * 0.5, base.z), Vector3(pt, ph, size_xz.y), mat)


static func _build_roof_yard_house(parent: Node3D, px: float, low_s: float, low_e: float, up_s: float, up_e: float, w: float, mud_low: Material, mud_up: Material, stone_mat: Material, wood_mat: Material, win_mat: Material, rug_mat: Material, pot_mat: Material) -> Node3D:
	var xw: float = px - PLAN_CENTER_X
	var g: float = TERRACE_TERRAIN.get_height(xw, -(low_s + 0.9 - PLAN_CENTER_Y))
	var y_roof: float = 0.0
	for sx: float in [-0.5, 0.0, 0.5]:
		for dy: float in [0.2, 1.1]:
			y_roof = maxf(y_roof, TERRACE_TERRAIN.get_height(xw + sx * w, -(up_s + dy - PLAN_CENTER_Y)))
	y_roof += 0.04
	var h_low: float = y_roof - g
	if h_low < 2.4 or h_low > 4.6:
		return null
	var d_low: float = low_e - low_s
	var d_yard: float = up_s - low_e
	var d_up: float = up_e - up_s
	var root := Node3D.new()
	root.name = "RoofYardHouse"
	parent.add_child(root)

	# Lower house: stone plinth + mudbrick body that reaches the upper terrace level.
	var z_low: float = PLAN_CENTER_Y - (low_s + low_e) * 0.5
	_add_box(root, Vector3(xw, g + 0.40, z_low), Vector3(w + 0.36, 0.9, d_low + 0.36), stone_mat)
	_add_box(root, Vector3(xw, g + h_low * 0.5, z_low), Vector3(w, h_low, d_low), mud_low)
	var hc_low: float = h_low + 1.0
	_add_box_collider(root, Vector3(xw, y_roof - hc_low * 0.5, z_low), Vector3(w, hc_low, d_low))
	# Corner stones dress the tall lower facade.
	for qx: float in [-1.0, 1.0]:
		for qz: float in [-1.0, 1.0]:
			_add_box(root, Vector3(xw + qx * (w * 0.5 - 0.16), g + h_low * 0.5, z_low + qz * (d_low * 0.5 - 0.16)), Vector3(0.36, h_low + 0.04, 0.36), stone_mat)

	# One paved slab carries the lower roof and the open yard in front of the upper house.
	var z_roof: float = PLAN_CENTER_Y - (low_s + up_s) * 0.5
	_add_box(root, Vector3(xw, y_roof - 0.08, z_roof), Vector3(w, 0.20, d_low + d_yard), stone_mat)
	var z_yard: float = PLAN_CENTER_Y - (low_e + up_s) * 0.5
	_add_box_collider(root, Vector3(xw, y_roof - 0.8, z_yard), Vector3(w, 1.6, d_yard))
	# Oak beam ends under the roof edge.
	var z_south: float = PLAN_CENTER_Y - low_s
	for bi in range(6):
		var bx: float = lerpf(-w * 0.42, w * 0.42, float(bi) / 5.0)
		_add_box(root, Vector3(xw + bx, y_roof - 0.32, z_south + 0.20), Vector3(0.14, 0.16, 0.48), wood_mat)
	_add_box(root, Vector3(xw, y_roof - 0.32, z_south + 0.07), Vector3(w + 0.1, 0.16, 0.12), wood_mat)

	# Yard parapet: full on the south edge, and on both sides up to 1.8 m before the upper house,
	# so the yard can be entered from the upper terrace lane beside the house.
	var par_h: float = 0.95
	var par_top: float = y_roof + 0.02 + par_h
	_add_box(root, Vector3(xw, par_top - par_h * 0.5, z_south - 0.17), Vector3(w, par_h, 0.34), mud_low)
	_add_box_collider(root, Vector3(xw, par_top - par_h * 0.5, z_south - 0.17), Vector3(w, par_h, 0.34))
	_add_box(root, Vector3(xw, par_top + 0.05, z_south - 0.17), Vector3(w + 0.08, 0.10, 0.46), stone_mat)
	var side_end: float = up_s - 1.8
	var side_len: float = side_end - low_s
	var z_side: float = PLAN_CENTER_Y - (low_s + side_end) * 0.5
	for side: float in [-1.0, 1.0]:
		var sx: float = xw + side * (w * 0.5 - 0.17)
		_add_box(root, Vector3(sx, par_top - par_h * 0.5, z_side), Vector3(0.34, par_h, side_len), mud_low)
		_add_box_collider(root, Vector3(sx, par_top - par_h * 0.5, z_side), Vector3(0.34, par_h, side_len))
		_add_box(root, Vector3(sx, par_top + 0.05, z_side), Vector3(0.46, 0.10, side_len + 0.08), stone_mat)

	# Upper house on the next terrace: its front door and window open straight onto the roof-yard.
	var up_h: float = 3.05
	var z_up: float = PLAN_CENTER_Y - (up_s + up_e) * 0.5
	_add_box(root, Vector3(xw, y_roof + 0.15, z_up), Vector3(w + 0.34, 1.40, d_up + 0.34), stone_mat)
	_add_box(root, Vector3(xw, y_roof + up_h * 0.5, z_up), Vector3(w, up_h, d_up), mud_up)
	var hc_up: float = up_h + 1.6
	_add_box_collider(root, Vector3(xw, y_roof + up_h - hc_up * 0.5, z_up), Vector3(w, hc_up, d_up))
	_add_box(root, Vector3(xw, y_roof + up_h + 0.09, z_up), Vector3(w + 0.28, 0.18, d_up + 0.28), stone_mat)
	_add_roof_parapet(root, Vector3(xw, y_roof + up_h + 0.18, z_up), Vector2(w + 0.28, d_up + 0.28), mud_up)
	var z_front: float = PLAN_CENTER_Y - up_s
	for bi in range(6):
		var bx2: float = lerpf(-w * 0.42, w * 0.42, float(bi) / 5.0)
		_add_box(root, Vector3(xw + bx2, y_roof + up_h - 0.17, z_front + 0.21), Vector3(0.15, 0.15, 0.44), wood_mat)
	for fx: float in [-w * 0.30, w * 0.30]:
		_add_box(root, Vector3(xw + fx, y_roof + up_h + 0.14, z_front + 0.48), Vector3(0.15, 0.12, 0.86), wood_mat)
	var door_x: float = xw - w * 0.16
	_add_box(root, Vector3(door_x, y_roof + 1.06, z_front + 0.055), Vector3(1.12, 2.06, 0.13), wood_mat)
	_add_box(root, Vector3(door_x, y_roof + 2.22, z_front + 0.09), Vector3(1.62, 0.20, 0.34), wood_mat)
	_add_box(root, Vector3(door_x, y_roof + 0.10, z_front + 0.44), Vector3(1.74, 0.16, 0.78), stone_mat)
	var win_x: float = xw + w * 0.27
	_add_box(root, Vector3(win_x, y_roof + 1.86, z_front + 0.05), Vector3(0.98, 1.06, 0.10), wood_mat)
	_add_box(root, Vector3(win_x, y_roof + 1.86, z_front + 0.085), Vector3(0.76, 0.86, 0.07), win_mat)
	_add_box(root, Vector3(win_x, y_roof + 2.45, z_front + 0.08), Vector3(1.24, 0.14, 0.28), wood_mat)

	# Yard life: clay oven (tanoor), storage jars and a kilim hung over the roof edge.
	var z_oven: float = PLAN_CENTER_Y - (up_s + 1.1)
	_add_cyl(root, Vector3(xw + w * 0.30, y_roof + 0.47, z_oven), 0.42, 0.56, 0.90, pot_mat, 8)
	_add_cyl(root, Vector3(xw + w * 0.30, y_roof + 0.94, z_oven), 0.30, 0.42, 0.14, pot_mat, 8)
	var z_jars: float = PLAN_CENTER_Y - (low_e + 0.55)
	_add_cyl(root, Vector3(xw - w * 0.36, y_roof + 0.30, z_jars), 0.24, 0.32, 0.62, pot_mat, 7)
	_add_cyl(root, Vector3(xw - w * 0.24, y_roof + 0.24, z_jars + 0.35), 0.19, 0.26, 0.50, pot_mat, 7)
	_add_box(root, Vector3(xw + w * 0.18, par_top - 0.56, z_south + 0.035), Vector3(1.55, 1.02, 0.06), rug_mat)
	_add_box(root, Vector3(xw - w * 0.5 - 0.035, y_roof + 0.42, z_low + 0.4), Vector3(0.06, 0.92, 1.25), rug_mat)
	return root


## 3. Arched Persian Sabat (ساباط / Shaded Vaulted Alley Bridge between Terraced Houses)
static func _build_sabat_arch(parent: Node3D, pos: Vector3, span_w: float, depth_d: float, yaw_deg: float, mud_mat: Material, stone_mat: Material, wood_mat: Material) -> void:
	var sroot := Node3D.new()
	sroot.position = pos
	sroot.rotation_degrees.y = yaw_deg
	parent.add_child(sroot)

	var clear_h: float = 3.2
	# Flanking stone piers anchored deep into slope
	for side in [-1.0, 1.0]:
		_add_box(sroot, Vector3(side * (span_w * 0.5 + 0.45), 0.4, 0.0), Vector3(0.95, 5.8, depth_d), stone_mat)
	# Overhead vaulted mudbrick room bridging across the alley
	_add_box(sroot, Vector3(0.0, clear_h + 1.15, 0.0), Vector3(span_w + 1.9, 2.3, depth_d), mud_mat)
	# Timber lintel beams under the bridge ceiling
	for bz in [-depth_d * 0.35, 0.0, depth_d * 0.35]:
		_add_box(sroot, Vector3(0.0, clear_h - 0.08, bz), Vector3(span_w + 0.4, 0.18, 0.18), wood_mat)


static func build_village_density(world_root: Node3D, rng: RandomNumberGenerator) -> Node3D:
	var container := Node3D.new()
	container.name = "ZagrosVillageDensity3D"
	world_root.add_child(container)

	# 1. Build Seamless Continuous Winding River
	_build_continuous_river(container)

	# Pure-Style Procedural Shaders (Kahgel, Dry-Stone Plinth, Oak Timber & Night-Glow Orosi Windows)
	var mud_mats: Array = [
		ARCH_PRES.make_kahgel_shader(Color(0.83, 0.70, 0.50), 0.16),
		ARCH_PRES.make_kahgel_shader(Color(0.78, 0.65, 0.47), 0.14),
		ARCH_PRES.make_kahgel_shader(Color(0.86, 0.74, 0.55), 0.18),
	]
	var stone_mat := ARCH_PRES.make_stone_plinth_shader()
	var wood_mat := ARCH_PRES.make_timber_shader(Color(0.37, 0.25, 0.15))
	var win_mat := ARCH_PRES.make_orosi_window_shader()
	var rug_mats: Array = [
		_mat(Color(0.68, 0.20, 0.16), 0.92),
		_mat(Color(0.20, 0.35, 0.56), 0.92),
		_mat(Color(0.84, 0.60, 0.20), 0.90),
	]

	# 2. 14 Dense Terraced Infill Houses (EL-3, EL-4, EL-5 & West Bank — carefully clear of roads, stairs & main buildings!)
	# Format: [px, py, w, d, h, yaw_deg, has_veranda]
	# Spots that held an infill house in the north block now belong to the north stair axis and the roof-yard houses.
	var infill_specs: Array = [
		# EL-3 East/North fill between main workshops & houses
		[78.0, 114.0, 7.2, 6.0, 3.6, 4.0, true],
		[158.0, 112.0, 7.6, 6.2, 3.8, -5.0, true],
		[182.0, 108.0, 7.4, 6.0, 3.5, -8.0, false],
		# EL-4 Dense Rooftop-Courtyard Residential Row
		[72.0, 132.0, 7.4, 6.2, 4.2, 6.0, true],
		[158.0, 129.0, 7.8, 6.4, 3.9, -6.0, true],
		# EL-5 Upper Terraced Hillside Row overlooking the valley
		[80.0, 147.0, 7.6, 6.2, 4.4, 5.0, true],
		[104.0, 148.0, 7.2, 6.0, 4.0, 2.0, true],
		[152.0, 145.0, 7.6, 6.2, 3.9, -7.0, true],
		# West-Bank Terraced Cluster across BR-01 & BR-02 (completes the two-bank village of Image 2!)
		[22.0, 98.0, 7.4, 6.2, 4.0, 14.0, true],
		[28.0, 132.0, 7.8, 6.4, 4.3, 12.0, true],
	]

	for i in range(infill_specs.size()):
		var sp: Array = infill_specs[i] as Array
		var wpos := _plan_to_world(float(sp[0]), float(sp[1]), 0.0)
		var m_mat: Material = mud_mats[i % mud_mats.size()] as Material
		var r_mat: Material = rug_mats[i % rug_mats.size()] as Material
		_build_infill_house(
			container, wpos,
			float(sp[2]), float(sp[3]), float(sp[4]), float(sp[5]), bool(sp[6]),
			m_mat, stone_mat, wood_mat, win_mat, r_mat
		)

	# 2b. Two roof-yard houses (بامِ خانه پایین = حیاطِ خانه بالا): one west of the north stair, one on the east slope
	var pot_mat := _mat(Color(0.64, 0.37, 0.24), 0.86)
	var yard_specs: Array = [
		# [center_px, low_s, low_e, up_s, up_e, width]
		[134.2, 129.4, 136.8, 146.4, 151.8, 6.0],
		[173.0, 124.4, 131.8, 141.4, 146.8, 6.8],
	]
	for yi in range(yard_specs.size()):
		var ys: Array = yard_specs[yi] as Array
		_build_roof_yard_house(
			container, float(ys[0]), float(ys[1]), float(ys[2]), float(ys[3]), float(ys[4]), float(ys[5]),
			mud_mats[yi % mud_mats.size()] as Material, mud_mats[(yi + 1) % mud_mats.size()] as Material,
			stone_mat, wood_mat, win_mat, rug_mats[yi % rug_mats.size()] as Material, pot_mat
		)

	# 3. Three Iconic Persian Sabats (ساباط) spanning over narrow terraced alleys; the third covers the EL-5 stair landing
	var sabat_specs: Array = [
		[96.0, 127.0, 3.6, 4.2, 90.0],
		[138.0, 125.0, 3.6, 4.2, 90.0],
		[117.8, 147.0, 5.4, 3.6, 0.0],
	]
	for si in range(sabat_specs.size()):
		var sb: Array = sabat_specs[si] as Array
		var spos := _plan_to_world(float(sb[0]), float(sb[1]), 0.0)
		_build_sabat_arch(container, spos, float(sb[2]), float(sb[3]), float(sb[4]), mud_mats[si % mud_mats.size()] as Material, stone_mat, wood_mat)

	return container
