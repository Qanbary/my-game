extends RefCounted
class_name SSNEZagrosGroundDetailsKit
## Book I — سیستم علوفه، مراتع و عناصر سه‌بعدی زاگرس (نسخه سینمایی AAA Mobile / OpenGL ES 3.0)
## تکنیک‌های حرفه‌ای اعمال‌شده:
## 1. Synchronized Scrolling Cloud Shadows (هماهنگ با شیدر زمین: سایه ابرها همزمان روی زمین و چمن‌ها حرکت می‌کند)
## 2. Constant-Silhouette 3-Tier Vertex-Tessellation LOD (حفظ ۱۰۰٪ قد و فرم، کاهش واقعی سگمنت در ۳ فاصله: 3 -> 2 -> 1)
## 3. Silky Curved-Blade Specular Rim + Native Backlight SSS + Root Contact AO
## 4. Natural Ecological Drifts (خوشه‌بندی طبیعی گل‌های وحشی و تفکیک بومی علوفه دشت، استپ طلایی، شبدر و جگن رودخانه)

const TERRACE_TERRAIN = preload("res://scripts/world/ssne_zagros_terrace_terrain.gd")
const PLAN_CENTER_X: float = 110.0
const PLAN_CENTER_Y: float = 90.0
const SCALE_XY: float = 1.0

static var _grass_mats: Array = []
static var _flower_mat: ShaderMaterial = null
static var _prop_mats: Array = []
static var _current_day: int = 196
static var _current_weather: String = "clear"


static func _plan_to_world(px: float, py: float, y_out: float = 0.0) -> Vector3:
	var wx: float = (px - PLAN_CENTER_X) * SCALE_XY
	var wz: float = -(py - PLAN_CENTER_Y) * SCALE_XY
	return Vector3(wx, TERRACE_TERRAIN.get_height(wx, wz) + y_out, wz)


static func _make_tessellated_tuft_mesh(width: float, height: float, blades: int, segs: int, arch_ratio: float = 0.28) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in range(blades):
		var ang: float = float(b) * (TAU / float(blades)) + (0.31 if (b % 2 == 1) else 0.0)
		var dir_x: float = cos(ang)
		var dir_z: float = sin(ang)
		var perp_x: float = -dir_z
		var perp_z: float = dir_x

		var b_h: float = height * (0.82 + 0.34 * fmod(float(b) * 0.618, 1.0))
		var b_w: float = width * (0.18 + 0.08 * fmod(float(b) * 0.382, 1.0))
		var arch: float = b_h * (arch_ratio + 0.12 * fmod(float(b) * 0.47, 1.0))
		var offset_r: float = width * 0.18
		var ox: float = dir_x * offset_r
		var oz: float = dir_z * offset_r

		for s in range(segs):
			var t0: float = float(s) / float(segs)
			var t1: float = float(s + 1) / float(segs)
			var w0: float = b_w * (1.0 - t0 * 0.90)
			var w1: float = b_w * (1.0 - t1 * 0.90)
			var y0: float = b_h * t0
			var y1: float = b_h * t1
			var bend0: float = arch * t0 * t0
			var bend1: float = arch * t1 * t1

			var c0 := Vector3(ox + dir_x * bend0, y0, oz + dir_z * bend0)
			var c1 := Vector3(ox + dir_x * bend1, y1, oz + dir_z * bend1)

			var p00 := c0 - Vector3(perp_x * w0, 0.0, perp_z * w0)
			var p10 := c0 + Vector3(perp_x * w0, 0.0, perp_z * w0)
			var p01 := c1 - Vector3(perp_x * w1, 0.0, perp_z * w1)
			var p11 := c1 + Vector3(perp_x * w1, 0.0, perp_z * w1)

			# Subtle V-fold normal tilt so sunlight creates silky highlights across curved blades
			var n0 := Vector3(dir_x * 0.25, 1.0, dir_z * 0.25).normalized()
			var n1 := Vector3(dir_x * 0.48, 0.88, dir_z * 0.48).normalized()

			st.set_normal(n0); st.set_uv(Vector2(0.0, 1.0 - t0)); st.add_vertex(p00)
			st.set_normal(n0); st.set_uv(Vector2(1.0, 1.0 - t0)); st.add_vertex(p10)
			st.set_normal(n1); st.set_uv(Vector2(1.0, 1.0 - t1)); st.add_vertex(p11)

			st.set_normal(n0); st.set_uv(Vector2(0.0, 1.0 - t0)); st.add_vertex(p00)
			st.set_normal(n1); st.set_uv(Vector2(1.0, 1.0 - t1)); st.add_vertex(p11)
			st.set_normal(n1); st.set_uv(Vector2(0.0, 1.0 - t1)); st.add_vertex(p01)
	return st.commit()


static func _make_wildflower_lod_mesh(height: float, petal_count: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in range(2):
		var ang: float = float(b) * (PI * 0.5)
		var dx: float = cos(ang) * 0.030
		var dz: float = sin(ang) * 0.030
		var v0 := Vector3(-dx, 0.0, -dz)
		var v1 := Vector3(dx, 0.0, dz)
		var v2 := Vector3(dx * 0.5, height * 0.84, dz * 0.5)
		var v3 := Vector3(-dx * 0.5, height * 0.84, -dz * 0.5)
		var n := Vector3(0.0, 1.0, 0.0)
		st.set_normal(n); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(v0)
		st.set_normal(n); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(v1)
		st.set_normal(n); st.set_uv(Vector2(1.0, 0.42)); st.add_vertex(v2)
		st.set_normal(n); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(v0)
		st.set_normal(n); st.set_uv(Vector2(1.0, 0.42)); st.add_vertex(v2)
		st.set_normal(n); st.set_uv(Vector2(0.0, 0.42)); st.add_vertex(v3)

	var center := Vector3(0.0, height * 0.84, 0.0)
	for p in range(petal_count):
		var pang: float = float(p) * (TAU / float(petal_count))
		var dx: float = cos(pang)
		var dz: float = sin(pang)
		var px: float = -dz
		var pz: float = dx
		var tip := center + Vector3(dx * 0.125, 0.055, dz * 0.125)
		var left := center + Vector3(dx * 0.05 - px * 0.058, 0.02, dz * 0.05 - pz * 0.058)
		var right := center + Vector3(dx * 0.05 + px * 0.058, 0.02, dz * 0.05 + pz * 0.058)
		var n := Vector3(dx * 0.3, 0.95, dz * 0.3).normalized()
		st.set_normal(n); st.set_uv(Vector2(0.5, 0.25)); st.add_vertex(center)
		st.set_normal(n); st.set_uv(Vector2(0.0, 0.10)); st.add_vertex(left)
		st.set_normal(n); st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(tip)
		st.set_normal(n); st.set_uv(Vector2(0.5, 0.25)); st.add_vertex(center)
		st.set_normal(n); st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(tip)
		st.set_normal(n); st.set_uv(Vector2(1.0, 0.10)); st.add_vertex(right)
	return st.commit()


static func _make_sculpted_pebble_mesh() -> ArrayMesh:
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 0.66
	sm.radial_segments = 7
	sm.rings = 3
	var arrays: Array = sm.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in range(verts.size()):
		var v: Vector3 = verts[i]
		var jitter: float = 0.84 + 0.28 * sin(v.x * 7.3 + v.z * 5.1 + v.y * 4.7)
		v.x *= jitter
		v.z *= (0.86 + 0.24 * cos(v.z * 6.4 - v.x * 4.2))
		if v.y < 0.0:
			v.y *= 0.45
		verts[i] = v
	arrays[Mesh.ARRAY_VERTEX] = verts
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var st := SurfaceTool.new()
	st.create_from(am, 0)
	st.generate_normals()
	return st.commit()


## AAA Mobile Foliage Shader synced with Terrain Cloud Shadows + Backlight SSS + Constant Silhouette
static func _make_pro_grass_shader(is_river: bool = false, is_flower: bool = false, tint_shift: Color = Color(1.0, 1.0, 1.0)) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform vec3 base_color : source_color = vec3(0.18, 0.34, 0.12);
uniform vec3 tip_color : source_color = vec3(0.48, 0.66, 0.22);
uniform vec3 tint_mult : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 snow_color : source_color = vec3(0.92, 0.95, 0.98);
uniform float wind_strength = 0.16;
uniform float snow_amount = 0.0;
uniform float wetness = 0.0;
uniform float height_scale = 1.0;
uniform float visibility_cut = 1.0;
uniform float is_flower_mode = 0.0;
uniform float cloud_shadow_strength = 0.22;
uniform vec3 player_world_pos = vec3(0.0, -50.0, 0.0);

varying float v_tip;
varying vec3 v_inst_col;
varying float v_gust;
varying vec2 v_world_xz;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
	           mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	v_tip = clamp(1.0 - UV.y, 0.0, 1.0);
	v_inst_col = COLOR.rgb;
	vec3 world_v = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_xz = world_v.xz;

	// Constant silhouette: never shrunk by camera distance
	VERTEX.y *= height_scale * clamp(visibility_cut, 0.0, 1.0);

	// Dual-frequency rolling wind gust field
	float macro_gust = sin(TIME * 0.95 + world_v.x * 0.09 + world_v.z * 0.07) * 0.5 + 0.5;
	v_gust = macro_gust;
	float gust_amp = wind_strength * (0.55 + macro_gust * 1.15);
	float sway_x = sin(TIME * 2.4 + world_v.x * 0.55 + world_v.z * 0.42) * gust_amp * v_tip * v_tip;
	float sway_z = cos(TIME * 1.85 + world_v.z * 0.62 - world_v.x * 0.30) * (gust_amp * 0.55) * v_tip * v_tip;
	VERTEX.x += sway_x;
	VERTEX.z += sway_z;

	// Soft interactive player-wake bending
	vec2 to_p = world_v.xz - player_world_pos.xz;
	float dist = length(to_p);
	if (dist < 1.85 && dist > 0.001) {
		float push = smoothstep(1.85, 0.25, dist) * 0.58 * v_tip;
		vec2 dir = to_p / dist;
		VERTEX.x += dir.x * push;
		VERTEX.z += dir.y * push;
		VERTEX.y -= push * 0.35;
	}
}

void fragment() {
	if (visibility_cut < 0.05) {
		discard;
	}
	float ao = mix(0.44, 1.0, smoothstep(0.0, 0.44, v_tip));
	vec3 col;
	if (is_flower_mode > 0.5) {
		float petal_mask = smoothstep(0.62, 0.74, v_tip);
		vec3 stem_col = mix(base_color, tip_color, v_tip);
		col = mix(stem_col, v_inst_col, petal_mask) * ao;
	} else {
		col = mix(base_color, tip_color, smoothstep(0.06, 0.92, v_tip)) * tint_mult;
		col *= mix(vec3(0.84), vec3(1.16), v_inst_col);
		col *= (0.94 + v_gust * 0.12 * v_tip);
		col *= ao;
	}
	col = mix(col, col * 0.70, wetness * 0.62);
	float snow_mask = smoothstep(0.38, 0.92, v_tip) * snow_amount;
	col = mix(col, snow_color, clamp(snow_mask, 0.0, 0.92));

	// Synchronized Scrolling Cloud Shadows (matches terrain shader!)
	vec2 cloud_uv = v_world_xz * 0.014 + vec2(TIME * 0.012, TIME * 0.007);
	float cloud_n = vnoise(cloud_uv) * 0.65 + vnoise(cloud_uv * 2.04) * 0.35;
	float cloud_sh = smoothstep(0.46, 0.72, cloud_n) * cloud_shadow_strength;
	col *= (1.0 - cloud_sh);

	ALBEDO = col;
	ROUGHNESS = mix(0.76, 0.24, wetness);
	SPECULAR = mix(0.32, 0.72, wetness);
	BACKLIGHT = col * (0.52 * v_tip * (1.0 - snow_amount * 0.7) * (1.0 - cloud_sh * 0.6));
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.64));
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("tint_mult", tint_shift)
	if is_flower:
		mat.set_shader_parameter("base_color", Color(0.18, 0.38, 0.14))
		mat.set_shader_parameter("tip_color", Color(0.32, 0.56, 0.20))
		mat.set_shader_parameter("wind_strength", 0.13)
		mat.set_shader_parameter("is_flower_mode", 1.0)
	elif is_river:
		mat.set_shader_parameter("base_color", Color(0.12, 0.32, 0.18))
		mat.set_shader_parameter("tip_color", Color(0.30, 0.58, 0.28))
		mat.set_shader_parameter("wind_strength", 0.22)
		mat.set_shader_parameter("is_flower_mode", 0.0)
	else:
		mat.set_shader_parameter("base_color", Color(0.20, 0.36, 0.14))
		mat.set_shader_parameter("tip_color", Color(0.50, 0.64, 0.22))
		mat.set_shader_parameter("wind_strength", 0.17)
		mat.set_shader_parameter("is_flower_mode", 0.0)
	return mat


static func _spawn_lod_multimesh_chunks(parent: Node3D, base_name: String, lod_meshes: Array, mat: Material, transforms: Array, colors: Array) -> void:
	if transforms.is_empty():
		return
	var chunks_xf: Dictionary = {}
	var chunks_col: Dictionary = {}
	var cell_sz: float = 36.0
	for i in range(transforms.size()):
		var xf: Transform3D = transforms[i] as Transform3D
		var cx: int = int(floor(xf.origin.x / cell_sz))
		var cz: int = int(floor(xf.origin.z / cell_sz))
		var key := Vector2i(cx, cz)
		if not chunks_xf.has(key):
			chunks_xf[key] = []
			chunks_col[key] = []
		(chunks_xf[key] as Array).append(xf)
		(chunks_col[key] as Array).append(colors[i])

	var ranges: Array = [
		[0.0, 19.0, 0.0, 2.5],
		[17.0, 44.0, 2.5, 4.0],
		[41.0, 96.0, 4.0, 6.0],
	]

	for key in chunks_xf.keys():
		var xfs: Array = chunks_xf[key] as Array
		var cols: Array = chunks_col[key] as Array
		for tier in range(mini(3, lod_meshes.size())):
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "%s_%d_%d_L%d" % [base_name, (key as Vector2i).x, (key as Vector2i).y, tier]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.instance_count = xfs.size()
			mm.mesh = lod_meshes[tier] as Mesh
			for j in range(xfs.size()):
				mm.set_instance_transform(j, xfs[j] as Transform3D)
				mm.set_instance_color(j, cols[j] as Color)
			mmi.multimesh = mm
			mmi.material_override = mat
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var r: Array = ranges[tier] as Array
			mmi.visibility_range_begin = float(r[0])
			mmi.visibility_range_end = float(r[1])
			mmi.visibility_range_begin_margin = float(r[2])
			mmi.visibility_range_end_margin = float(r[3])
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			parent.add_child(mmi)


static func _spawn_multimesh_layer(parent: Node3D, node_name: String, mesh: Mesh, mat: Material, transforms: Array, colors: Array) -> MultiMeshInstance3D:
	if transforms.is_empty():
		return null
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = transforms.size()
	mm.mesh = mesh
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i] as Transform3D)
		mm.set_instance_color(i, colors[i] as Color)
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)
	return mmi


static func _is_spot_clear(px: float, py: float, wpos: Vector3, zone_world_pos: Dictionary, min_bldg_dist: float) -> bool:
	if Vector2(px - 110.0, py - 90.0).length() < 17.5:
		return false
	if Vector2(px - 144.0, py - 92.0).length() < 16.5:
		return false
	if absf(py - 90.0) < 5.0 and px > 34.0 and px < 188.0:
		return false
	for bpos_var in zone_world_pos.values():
		var bp: Vector3 = bpos_var as Vector3
		if Vector2(wpos.x - bp.x, wpos.z - bp.z).length() < min_bldg_dist:
			return false
	return true


static func _add_contact_ao_disc(parent: Node3D, pos: Vector3, radius: float) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = 0.02
	cm.radial_segments = 10
	mi.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.06, 0.05, 0.04, 0.34)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	mi.position = Vector3(pos.x, pos.y + 0.018, pos.z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


static func build_all_ground_details(world_root: Node3D, zone_world_pos: Dictionary, rng: RandomNumberGenerator) -> void:
	_grass_mats.clear()
	_prop_mats.clear()
	_flower_mat = null

	var container := Node3D.new()
	container.name = "ZagrosGroundDetails3D"
	world_root.add_child(container)

	var cluster_centers: Array = []
	for _c in range(48):
		cluster_centers.append(Vector2(rng.randf_range(14.0, 206.0), rng.randf_range(14.0, 166.0)))

	# TYPE 1: Fine-Scale Dense Meadow Grass (~2,100 tufts, 3-Tier Tessellation LOD)
	var meadow_xforms: Array = []
	var meadow_cols: Array = []
	var attempts: int = 0
	while meadow_xforms.size() < 2100 and attempts < 5600:
		attempts += 1
		var px: float
		var py: float
		if rng.randf() < 0.78:
			var cc: Vector2 = cluster_centers[rng.randi() % cluster_centers.size()] as Vector2
			var rad: float = rng.randf_range(0.5, 11.2)
			var ang: float = rng.randf_range(0.0, TAU)
			px = clampf(cc.x + cos(ang) * rad, 14.0, 206.0)
			py = clampf(cc.y + sin(ang) * rad, 14.0, 166.0)
		else:
			px = rng.randf_range(14.0, 206.0)
			py = rng.randf_range(14.0, 166.0)
		var river_x: float = TERRACE_TERRAIN.get_river_plan_x(py)
		if absf(px - river_x) < 4.8 and py > 16.0 and py < 122.0:
			continue
		var wpos := _plan_to_world(px, py, 0.0)
		if not _is_spot_clear(px, py, wpos, zone_world_pos, 5.2):
			continue
		var yaw: float = rng.randf_range(0.0, TAU)
		var sc: float = rng.randf_range(0.56, 1.06)
		meadow_xforms.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(sc, sc * rng.randf_range(0.84, 1.18), sc)), wpos))
		var v: float = rng.randf_range(0.76, 1.0)
		meadow_cols.append(Color(v * rng.randf_range(0.92, 1.06), v, v * rng.randf_range(0.86, 0.96)))

	var meadow_lods: Array = [
		_make_tessellated_tuft_mesh(0.42, 0.36, 5, 3, 0.30),
		_make_tessellated_tuft_mesh(0.42, 0.36, 5, 2, 0.30),
		_make_tessellated_tuft_mesh(0.42, 0.36, 5, 1, 0.30),
	]
	var meadow_mat := _make_pro_grass_shader(false, false, Color(1.0, 1.0, 1.0))
	_grass_mats.append(meadow_mat)
	_spawn_lod_multimesh_chunks(container, "FineMeadowGrass", meadow_lods, meadow_mat, meadow_xforms, meadow_cols)

	# TYPE 2: Tall Golden-Tipped Wild Steppe Grass (~650 tufts, concentrated on foothills & outer pastures)
	var steppe_xforms: Array = []
	var steppe_cols: Array = []
	for si in range(mini(650, meadow_xforms.size())):
		var base_xf: Transform3D = meadow_xforms[(si * 3) % meadow_xforms.size()] as Transform3D
		var sc: float = rng.randf_range(0.70, 1.14)
		var off := Vector3(rng.randf_range(-0.6, 0.6), 0.0, rng.randf_range(-0.6, 0.6))
		steppe_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sc, sc, sc)), base_xf.origin + off))
		steppe_cols.append(Color(rng.randf_range(0.92, 1.08), rng.randf_range(0.88, 1.0), rng.randf_range(0.72, 0.86)))

	var steppe_lods: Array = [
		_make_tessellated_tuft_mesh(0.34, 0.54, 4, 3, 0.38),
		_make_tessellated_tuft_mesh(0.34, 0.54, 4, 2, 0.38),
		_make_tessellated_tuft_mesh(0.34, 0.54, 4, 1, 0.38),
	]
	var steppe_mat := _make_pro_grass_shader(false, false, Color(1.12, 1.04, 0.84))
	_grass_mats.append(steppe_mat)
	_spawn_lod_multimesh_chunks(container, "WildSteppeGrass", steppe_lods, steppe_mat, steppe_xforms, steppe_cols)

	# TYPE 3: Low Clover & Groundcover Carpets (~550 tufts)
	var clover_xforms: Array = []
	var clover_cols: Array = []
	for ci in range(mini(550, meadow_xforms.size())):
		var base_xf: Transform3D = meadow_xforms[(ci * 3 + 1) % meadow_xforms.size()] as Transform3D
		var sc: float = rng.randf_range(0.66, 1.10)
		clover_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sc, sc, sc)), base_xf.origin))
		clover_cols.append(Color(rng.randf_range(0.76, 0.92), rng.randf_range(0.92, 1.06), rng.randf_range(0.78, 0.92)))

	var clover_lods: Array = [
		_make_tessellated_tuft_mesh(0.50, 0.21, 6, 2, 0.42),
		_make_tessellated_tuft_mesh(0.50, 0.21, 6, 1, 0.42),
		_make_tessellated_tuft_mesh(0.50, 0.21, 6, 1, 0.42),
	]
	var clover_mat := _make_pro_grass_shader(false, false, Color(0.86, 1.06, 0.88))
	_grass_mats.append(clover_mat)
	_spawn_lod_multimesh_chunks(container, "LowCloverCover", clover_lods, clover_mat, clover_xforms, clover_cols)

	# TYPE 4: Riverbank & Canal Lush Arching Sedges (~520 tufts)
	var river_xforms: Array = []
	var river_cols: Array = []
	for _r in range(780):
		if river_xforms.size() >= 520:
			break
		var py: float = rng.randf_range(18.0, 122.0)
		var river_x: float = TERRACE_TERRAIN.get_river_plan_x(py)
		var side: float = -1.0 if rng.randf() < 0.5 else 1.0
		var px: float = river_x + side * rng.randf_range(3.8, 7.6)
		var wpos := _plan_to_world(px, py, 0.0)
		if not _is_spot_clear(px, py, wpos, zone_world_pos, 4.4):
			continue
		var yaw: float = rng.randf_range(0.0, TAU)
		var sc: float = rng.randf_range(0.76, 1.30)
		river_xforms.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(sc, sc * 1.12, sc)), wpos))
		river_cols.append(Color(rng.randf_range(0.78, 1.0), rng.randf_range(0.88, 1.0), rng.randf_range(0.80, 0.96)))

	var river_lods: Array = [
		_make_tessellated_tuft_mesh(0.52, 0.76, 5, 3, 0.34),
		_make_tessellated_tuft_mesh(0.52, 0.76, 5, 2, 0.34),
		_make_tessellated_tuft_mesh(0.52, 0.76, 5, 1, 0.34),
	]
	var river_mat := _make_pro_grass_shader(true, false, Color(1.0, 1.0, 1.0))
	_grass_mats.append(river_mat)
	_spawn_lod_multimesh_chunks(container, "RiverbankSedges", river_lods, river_mat, river_xforms, river_cols)

	# TYPE 5: 6 Native Zagros 3D Wildflowers in Natural Ecological Drifts (~520 blossoms)
	var flower_xforms: Array = []
	var flower_cols: Array = []
	var flower_palette: Array = [
		Color(0.96, 0.22, 0.16), # شقایق زاگرس
		Color(0.98, 0.94, 0.64), # بابونه کوهی
		Color(0.62, 0.48, 0.92), # مریم‌گلی وحشی
		Color(0.96, 0.72, 0.22), # همیشه‌بهار طلایی
		Color(0.98, 0.68, 0.78), # گل نسترن صورتی
		Color(0.42, 0.68, 0.96), # گل گندم لاجوردی
	]
	# Create 22 natural wildflower drift patches (each patch dominated by 1-2 species)
	for drift_i in range(22):
		var dc: Vector2 = cluster_centers[drift_i % cluster_centers.size()] as Vector2
		var primary_col: Color = flower_palette[drift_i % flower_palette.size()] as Color
		var secondary_col: Color = flower_palette[(drift_i + 1) % flower_palette.size()] as Color
		for _f in range(24):
			var r_d: float = rng.randf_range(0.3, 4.8)
			var a_d: float = rng.randf_range(0.0, TAU)
			var fpx: float = clampf(dc.x + cos(a_d) * r_d, 14.0, 206.0)
			var fpy: float = clampf(dc.y + sin(a_d) * r_d, 14.0, 166.0)
			var fwpos := _plan_to_world(fpx, fpy, 0.0)
			if not _is_spot_clear(fpx, fpy, fwpos, zone_world_pos, 5.2):
				continue
			var f_sc: float = rng.randf_range(0.60, 1.04)
			flower_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(f_sc, f_sc, f_sc)), fwpos))
			flower_cols.append(primary_col if rng.randf() < 0.75 else secondary_col)

	var flower_lods: Array = [
		_make_wildflower_lod_mesh(0.36, 5),
		_make_wildflower_lod_mesh(0.36, 5),
		_make_wildflower_lod_mesh(0.36, 5),
	]
	_flower_mat = _make_pro_grass_shader(false, true, Color(1.0, 1.0, 1.0))
	_spawn_lod_multimesh_chunks(container, "ZagrosWildflowers", flower_lods, _flower_mat, flower_xforms, flower_cols)

	# 3D Roadside Pebbles, Weathered Orchard Fences, Mossy Logs & Trail Cairns
	var pebble_xforms: Array = []
	var pebble_cols: Array = []
	for _p in range(580):
		var is_road_edge: bool = rng.randf() < 0.68
		var px: float
		var py: float
		if is_road_edge:
			px = rng.randf_range(38.0, 158.0)
			var side: float = -1.0 if rng.randf() < 0.5 else 1.0
			py = 78.0 + side * rng.randf_range(3.6, 6.4)
		else:
			px = rng.randf_range(18.0, 168.0)
			py = rng.randf_range(18.0, 142.0)
		var wpos := _plan_to_world(px, py, 0.02)
		var sx: float = rng.randf_range(0.16, 0.48)
		var sy: float = rng.randf_range(0.09, 0.24)
		var sz: float = rng.randf_range(0.14, 0.44)
		pebble_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sx, sy, sz)), wpos))
		var g: float = rng.randf_range(0.56, 0.84)
		pebble_cols.append(Color(g * 1.05, g * 0.99, g * 0.90))

	var pebble_mesh := _make_sculpted_pebble_mesh()
	var pebble_mat := StandardMaterial3D.new()
	pebble_mat.vertex_color_use_as_albedo = true
	pebble_mat.albedo_color = Color(0.78, 0.74, 0.66)
	pebble_mat.roughness = 0.90
	_prop_mats.append(pebble_mat)
	_spawn_multimesh_layer(container, "RoadsidePebbles3D", pebble_mesh, pebble_mat, pebble_xforms, pebble_cols)

	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.40, 0.28, 0.18)
	wood_mat.roughness = 0.90
	_prop_mats.append(wood_mat)

	var moss_mat := StandardMaterial3D.new()
	moss_mat.albedo_color = Color(0.24, 0.40, 0.18)
	moss_mat.roughness = 0.94
	_prop_mats.append(moss_mat)

	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.68, 0.63, 0.55)
	stone_mat.roughness = 0.92
	_prop_mats.append(stone_mat)

	var fence_segments: Array = [
		[Vector2(78.0, 56.0), Vector2(108.0, 56.0)],
		[Vector2(78.0, 36.0), Vector2(108.0, 36.0)],
		[Vector2(78.0, 36.0), Vector2(78.0, 56.0)],
	]
	for seg in fence_segments:
		var a := _plan_to_world((seg[0] as Vector2).x, (seg[0] as Vector2).y, 0.0)
		var b := _plan_to_world((seg[1] as Vector2).x, (seg[1] as Vector2).y, 0.0)
		var diff := b - a
		var total_len: float = diff.length()
		var steps: int = maxi(2, int(total_len / 3.6))
		var yaw: float = atan2(diff.x, diff.z)
		for s in range(steps):
			var p0 := a.lerp(b, float(s) / float(steps))
			var p1 := a.lerp(b, float(s + 1) / float(steps))
			var mid := (p0 + p1) * 0.5
			var seg_l: float = p0.distance_to(p1)
			var post := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 0.065
			pm.bottom_radius = 0.095
			pm.height = 0.98
			pm.radial_segments = 6
			post.mesh = pm
			post.material_override = wood_mat
			post.position = p0 + Vector3(0.0, 0.48, 0.0)
			post.rotation_degrees = Vector3(rng.randf_range(-2.5, 2.5), rng.randf_range(0.0, 180.0), rng.randf_range(-2.5, 2.5))
			container.add_child(post)
			for ry in [0.34, 0.72]:
				var rail := MeshInstance3D.new()
				var rm := BoxMesh.new()
				rm.size = Vector3(0.09, 0.075, seg_l)
				rail.mesh = rm
				rail.material_override = wood_mat
				rail.position = mid + Vector3(0.0, ry, 0.0)
				rail.rotation.y = yaw
				container.add_child(rail)

	for cp in [Vector2(88.0, 102.0), Vector2(96.0, 112.0), Vector2(92.0, 124.0), Vector2(54.0, 82.0), Vector2(128.0, 72.0), Vector2(146.0, 92.0), Vector2(68.0, 48.0), Vector2(120.0, 34.0)]:
		var cpos := _plan_to_world(cp.x, cp.y, 0.0)
		_add_contact_ao_disc(container, cpos, 0.58)
		var cur_y: float = 0.0
		for tier in range(4):
			var r_sz: float = 0.44 - float(tier) * 0.09
			var h_sz: float = 0.20 - float(tier) * 0.025
			var st_mi := MeshInstance3D.new()
			st_mi.mesh = pebble_mesh
			st_mi.material_override = stone_mat
			st_mi.scale = Vector3(r_sz * 2.0, h_sz * 1.9, r_sz * 1.85)
			st_mi.position = cpos + Vector3(rng.randf_range(-0.04, 0.04), cur_y + h_sz * 0.48, rng.randf_range(-0.04, 0.04))
			st_mi.rotation.y = rng.randf_range(0.0, TAU)
			container.add_child(st_mi)
			cur_y += h_sz * 0.88

	for lp in [Vector2(38.0, 118.0), Vector2(44.0, 104.0), Vector2(50.0, 62.0), Vector2(62.0, 32.0), Vector2(142.0, 118.0), Vector2(158.0, 56.0)]:
		var lpos := _plan_to_world(lp.x, lp.y, 0.19)
		var lyaw: float = rng.randf_range(0.0, 180.0)
		var llen: float = rng.randf_range(2.3, 3.5)
		_add_contact_ao_disc(container, lpos, 0.85)
		var log_mi := MeshInstance3D.new()
		var lm := CylinderMesh.new()
		lm.top_radius = 0.17
		lm.bottom_radius = 0.24
		lm.height = llen
		lm.radial_segments = 7
		log_mi.mesh = lm
		log_mi.material_override = wood_mat
		log_mi.position = lpos
		log_mi.rotation_degrees = Vector3(90.0, lyaw, 0.0)
		container.add_child(log_mi)
		var moss_mi := MeshInstance3D.new()
		var mm_box := BoxMesh.new()
		mm_box.size = Vector3(0.22, 0.07, llen * 0.55)
		moss_mi.mesh = mm_box
		moss_mi.material_override = moss_mat
		moss_mi.position = lpos + Vector3(0.0, 0.19, 0.0)
		moss_mi.rotation_degrees = Vector3(0.0, lyaw, 0.0)
		container.add_child(moss_mi)

	apply_day_of_year(_current_day)
	set_weather_mode(_current_weather)


static func update_player_position(p_pos: Vector3) -> void:
	for gm in _grass_mats:
		if gm is ShaderMaterial:
			(gm as ShaderMaterial).set_shader_parameter("player_world_pos", p_pos)
	if _flower_mat != null:
		_flower_mat.set_shader_parameter("player_world_pos", p_pos)


static func _season_profile(season_idx: int) -> Dictionary:
	match season_idx:
		0: return {"base": Color(0.18, 0.44, 0.14), "tip": Color(0.46, 0.74, 0.22), "h": 1.08, "snow": 0.0, "flower": 1.0}
		1: return {"base": Color(0.30, 0.40, 0.14), "tip": Color(0.68, 0.62, 0.24), "h": 1.16, "snow": 0.0, "flower": 0.65}
		2: return {"base": Color(0.40, 0.32, 0.14), "tip": Color(0.74, 0.50, 0.20), "h": 0.88, "snow": 0.0, "flower": 0.0}
		_: return {"base": Color(0.44, 0.40, 0.32), "tip": Color(0.76, 0.74, 0.68), "h": 0.62, "snow": 0.80, "flower": 0.0}


static func apply_day_of_year(day_of_year: int) -> void:
	_current_day = clampi(day_of_year, 1, 365)
	var s_idx: int = 0
	var local_t: float = 0.0
	if _current_day <= 90:
		s_idx = 0
		local_t = float(_current_day - 1) / 90.0
	elif _current_day <= 180:
		s_idx = 1
		local_t = float(_current_day - 91) / 90.0
	elif _current_day <= 270:
		s_idx = 2
		local_t = float(_current_day - 181) / 90.0
	else:
		s_idx = 3
		local_t = float(_current_day - 271) / 95.0

	var p0: Dictionary = _season_profile(s_idx)
	var p1: Dictionary = _season_profile((s_idx + 1) % 4)
	var blend: float = clampf((local_t - 0.66) / 0.34, 0.0, 1.0)

	var base_col: Color = (p0["base"] as Color).lerp(p1["base"] as Color, blend)
	var tip_col: Color = (p0["tip"] as Color).lerp(p1["tip"] as Color, blend)
	var h_scale: float = lerpf(float(p0["h"]), float(p1["h"]), blend)
	var snow_amt: float = lerpf(float(p0["snow"]), float(p1["snow"]), blend)
	var flower_vis: float = lerpf(float(p0["flower"]), float(p1["flower"]), blend)

	if _current_weather == "snow":
		snow_amt = maxf(snow_amt, 0.88)

	for gm in _grass_mats:
		if gm is ShaderMaterial:
			var sm: ShaderMaterial = gm as ShaderMaterial
			sm.set_shader_parameter("base_color", base_col)
			sm.set_shader_parameter("tip_color", tip_col)
			sm.set_shader_parameter("height_scale", h_scale)
			sm.set_shader_parameter("snow_amount", snow_amt)

	if _flower_mat != null:
		_flower_mat.set_shader_parameter("visibility_cut", flower_vis)
		_flower_mat.set_shader_parameter("height_scale", h_scale)
		_flower_mat.set_shader_parameter("snow_amount", snow_amt)


static func set_weather_mode(mode: String) -> void:
	_current_weather = mode
	var wet: float = 0.88 if mode == "rain" else 0.0
	var wind: float = 0.34 if mode == "rain" else (0.24 if mode == "snow" else 0.17)
	var cloud_str: float = 0.38 if mode == "rain" else (0.32 if mode == "snow" else 0.22)
	for gm in _grass_mats:
		if gm is ShaderMaterial:
			var sm: ShaderMaterial = gm as ShaderMaterial
			sm.set_shader_parameter("wetness", wet)
			sm.set_shader_parameter("wind_strength", wind)
			sm.set_shader_parameter("cloud_shadow_strength", cloud_str)
	if _flower_mat != null:
		_flower_mat.set_shader_parameter("wetness", wet)
		_flower_mat.set_shader_parameter("wind_strength", wind * 0.78)
		_flower_mat.set_shader_parameter("cloud_shadow_strength", cloud_str)
	for pm in _prop_mats:
		if pm is StandardMaterial3D:
			(pm as StandardMaterial3D).roughness = 0.38 if mode == "rain" else 0.92
	apply_day_of_year(_current_day)
