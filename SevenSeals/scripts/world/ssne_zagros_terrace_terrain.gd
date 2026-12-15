extends RefCounted
class_name SSNEZagrosTerraceTerrain
## Book I — موتور ارتفاعی ۷ترازه پلکانی و کوهستان طبیعی زاگرس (نسخه Master Plan v3 / OpenGL ES 3.0 Safe)
## مختصات جغرافیایی مبنا: 30°48'20" N, 51°28'40" E (دامنه‌های زاگرس جنوبی / محور راه شاهی، ارتفاع ۱۸۵۰ متر)
## کدهای ارتفاعی (Elevation Codes):
##   EL-0 (+0.0m) : بستر رودخانه چنار، اسکله و آسیاب آبی
##   EL-1 (+2.0m) : باغ‌های انار، گندمزارهای پلکانی جنوب و دامداری
##   EL-2 (+4.5m) : قلب روستا — میدان چنار، کاروانسرای بزرگ راه شاهی و بازارچه مرکزی
##   EL-3 (+7.8m) : پله اول — راسته کارگاه‌ها و ردیف اول خانه‌های پلکانی (دو کرانه رودخانه)
##   EL-4 (+11.2m): پله دوم مسکونی (بام-حیاط) — خانه مهرآیین، بایگانی آذربد و محله میانی
##   EL-5 (+14.8m): پله سوم مسکونی بالادست مشرف به دره
##   EL-6 (+19.0m): بلندای شمالی — سنگ سیاه بی‌نام، مظهر قنات و دامنه‌های زاگرس

const PLAN_CENTER_X: float = 110.0
const PLAN_CENTER_Y: float = 90.0
const SCALE_XY: float = 1.0

const TERRAIN_W: float = 260.0
const TERRAIN_D: float = 220.0
const GRID_X: int = 104
const GRID_Z: int = 88

static var _mtn_mats: Array = []
static var _current_day: int = 196
static var _current_weather: String = "clear"

## North stair axis (میدان چنار → سنگ بی‌نام): landings and flights from south to north.
## Each row: [py_start, py_end, x_start, x_end, y_start, y_end, kind, width].
## The terrain is cut to this profile, so the stone flights and landings sit flush with the ground.
const NORTH_STAIR_AXIS: Array = [
	[98.2, 102.8, 112.0, 112.0, 4.62, 4.62, "landing", 5.2],
	[102.8, 110.8, 112.0, 112.0, 4.62, 8.20, "flight", 4.2],
	[110.8, 120.8, 112.8, 112.8, 8.20, 8.20, "landing", 6.8],
	[120.8, 129.2, 113.6, 113.6, 8.20, 11.60, "flight", 4.2],
	[129.2, 137.4, 114.6, 114.6, 11.60, 11.60, "landing", 7.2],
	[137.4, 145.6, 115.6, 115.6, 11.60, 15.20, "flight", 4.2],
	[145.6, 149.2, 117.8, 117.8, 15.20, 15.20, "landing", 9.6],
	[149.2, 157.0, 120.0, 120.0, 15.20, 19.30, "flight", 4.2],
	[157.0, 159.6, 121.0, 121.0, 19.30, 19.30, "landing", 7.2],
]


## Returns (axis center x, profile y, width) of the north stair axis at plan py.
static func north_stair_axis_at(py: float) -> Vector3:
	for seg_v in NORTH_STAIR_AXIS:
		var seg: Array = seg_v as Array
		if py <= float(seg[1]):
			var py0: float = float(seg[0])
			var py1: float = float(seg[1])
			var t: float = clampf((py - py0) / maxf(0.001, py1 - py0), 0.0, 1.0)
			return Vector3(lerpf(float(seg[2]), float(seg[3]), t), lerpf(float(seg[4]), float(seg[5]), t), float(seg[7]))
	var last: Array = NORTH_STAIR_AXIS[NORTH_STAIR_AXIS.size() - 1] as Array
	return Vector3(float(last[3]), float(last[5]), float(last[7]))


static func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	var t: float = clampf((x - edge0) / maxf(0.0001, edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _hash2(x: float, z: float) -> float:
	var n: float = sin(x * 127.1 + z * 311.7) * 43758.5453
	return n - floor(n)


static func _vnoise(x: float, z: float) -> float:
	var ix: float = floor(x)
	var iz: float = floor(z)
	var fx: float = x - ix
	var fz: float = z - iz
	var ux: float = fx * fx * (3.0 - 2.0 * fx)
	var uz: float = fz * fz * (3.0 - 2.0 * fz)
	var a: float = _hash2(ix, iz)
	var b: float = _hash2(ix + 1.0, iz)
	var c: float = _hash2(ix, iz + 1.0)
	var d: float = _hash2(ix + 1.0, iz + 1.0)
	return lerpf(lerpf(a, b, ux), lerpf(c, d, ux), uz)


static func _fbm(x: float, z: float) -> float:
	var v: float = 0.0
	var amp: float = 0.5
	var fx: float = x
	var fz: float = z
	for _i in range(3):
		v += amp * _vnoise(fx, fz)
		fx *= 2.03
		fz *= 2.03
		amp *= 0.5
	return v


## Winding mountain river centerline X in plan coordinates for any plan Y (0..180)
static func get_river_plan_x(py: float) -> float:
	var t: float = clampf(py / 180.0, 0.0, 1.0)
	return lerpf(82.0, 50.0, t) + sin(t * PI * 2.2 + 0.4) * 7.5


## Core deterministic 3D Heightmap for Chenar Grand Terraced Village (7 Elevation Codes: EL-0 .. EL-6)
static func get_height(wx: float, wz: float) -> float:
	var px: float = (wx / SCALE_XY) + PLAN_CENTER_X
	var py: float = (-wz / SCALE_XY) + PLAN_CENTER_Y

	# Gentle amphitheater bowl curvature opening toward the southern sunlit valley
	var bowl_shift: float = ((px - 118.0) * (px - 118.0)) * 0.0018
	var eff_py: float = py + bowl_shift

	# 7 Walkable Terraced Elevation Codes (EL-1 -> EL-6 rising Northward)
	# EL-1: Southern Orchards, Wheat Fields & Livestock (+2.0m)
	var h: float = 2.0
	# EL-2: Heart of Village — Central Chenar Square (C01) & Grand Caravanserai (C02) (+4.5m)
	h += 2.5 * _smoothstep(68.0, 77.0, eff_py)
	# EL-3: First Terraced Row — Workshops & Lower Houses (+7.8m)
	h += 3.3 * _smoothstep(103.0, 111.0, eff_py)
	# EL-4: Second Residential Terrace — Rooftop Courtyards (+11.2m)
	h += 3.4 * _smoothstep(122.0, 129.5, eff_py)
	# EL-5: Third Upper Residential Terrace (+14.8m)
	h += 3.6 * _smoothstep(138.0, 145.5, eff_py)
	# EL-6: Northern Sanctuary — Nameless Black Stone (L01) & Qanat Head (+19.0m)
	h += 4.2 * _smoothstep(154.0, 162.0, eff_py)

	# West-Bank Terraced Hillside (across the stone bridges, like Image 2!)
	var river_px: float = get_river_plan_x(py)
	if px < river_px:
		var west_dist: float = river_px - px
		var h_west: float = 2.0
		h_west += 2.5 * _smoothstep(10.0, 20.0, west_dist) # EL-2 riverside lane (+4.5m)
		h_west += 3.3 * _smoothstep(24.0, 34.0, west_dist) # EL-3 west houses (+7.8m)
		h_west += 3.4 * _smoothstep(38.0, 48.0, west_dist) # EL-4 upper west houses (+11.2m)
		h_west += 3.6 * _smoothstep(50.0, 62.0, west_dist) # EL-5 timber yard & oak ridge (+14.8m)
		# Add subtle northward rise on west bank too
		h_west += clampf((py - 70.0) * 0.045, 0.0, 4.5)
		var west_blend: float = _smoothstep(4.0, 14.0, west_dist)
		h = lerpf(h, h_west, west_blend)

	# Keep Civic Heart (C01 Maidan + C02 Grand Caravanserai) cleanly leveled at EL-2 (+4.5m)
	var d_c01: float = Vector2((px - 110.0) * 0.9, (py - 90.0) * 1.1).length()
	var flat_c01: float = 1.0 - _smoothstep(13.0, 21.0, d_c01)
	h = lerpf(h, 4.5, flat_c01)

	var d_c02: float = Vector2((px - 144.0) * 0.85, (py - 92.0) * 1.1).length()
	var flat_c02: float = 1.0 - _smoothstep(14.0, 22.0, d_c02)
	h = lerpf(h, 4.5, flat_c02)

	# Keep Northern Sanctuary (L01) cleanly leveled at EL-6 (+19.0m)
	var d_l01: float = Vector2(px - 122.0, py - 164.0).length()
	var flat_l01: float = 1.0 - _smoothstep(9.0, 16.0, d_l01)
	h = lerpf(h, 19.0, flat_l01)

	# Carve Winding Mountain River Valley down to EL-0 (0.0m)
	var d_river: float = absf(px - river_px)
	var river_carve: float = 1.0 - _smoothstep(6.0, 18.0, d_river)
	h = lerpf(h, 0.0, river_carve)

	# North stair corridor (میدان چنار → سنگ بی‌نام): cut the terrain to the stair profile,
	# so the flights and landings sit flush and no grass bump pokes through a step.
	var stair_w: float = 0.0
	if py > 96.0 and py < 162.0 and px > 102.0 and px < 132.0:
		var ax: Vector3 = north_stair_axis_at(py)
		var stair_hw: float = ax.z * 0.5
		stair_w = (1.0 - _smoothstep(stair_hw, stair_hw + 1.8, absf(px - ax.x))) * _smoothstep(96.0, 98.2, py) * (1.0 - _smoothstep(159.6, 161.6, py))
		h = lerpf(h, ax.y, stair_w)

	# Natural Foothill Rise beyond the playable northern & outer mountain perimeter
	if py > 170.0:
		var north_t: float = clampf((py - 170.0) / 42.0, 0.0, 1.0)
		var ridge_n: float = _fbm(wx * 0.04 + 2.3, wz * 0.04 - 1.5)
		h += north_t * north_t * (20.0 + ridge_n * 24.0)

	# Subtle natural micro-undulation outside flat civic plazas & river bed
	var micro_mask: float = clampf(1.0 - maxf(flat_c01, maxf(flat_c02, maxf(flat_l01, river_carve))), 0.0, 1.0) * (1.0 - stair_w)
	var micro: float = (_fbm(wx * 0.055, wz * 0.055) - 0.5) * 0.55 * micro_mask
	h += micro

	return maxf(0.0, h)


static func get_plan_height(px: float, py: float) -> float:
	var wx: float = (px - PLAN_CENTER_X) * SCALE_XY
	var wz: float = -(py - PLAN_CENTER_Y) * SCALE_XY
	return get_height(wx, wz)


## Builds the 3D Terraced Terrain Mesh + Accurate Walkable Trimesh Collider
static func build_terraced_terrain(world_root: Node3D, mat: Material = null) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half_w: float = TERRAIN_W * 0.5
	var half_d: float = TERRAIN_D * 0.5
	var dx: float = TERRAIN_W / float(GRID_X)
	var dz: float = TERRAIN_D / float(GRID_Z)

	var grid_pts: Array = []
	for iz in range(GRID_Z + 1):
		var z: float = -half_d + float(iz) * dz
		var row: Array = []
		for ix in range(GRID_X + 1):
			var x: float = -half_w + float(ix) * dx
			row.append(Vector3(x, get_height(x, z), z))
		grid_pts.append(row)

	for iz in range(GRID_Z):
		var v0: float = float(iz) / float(GRID_Z)
		var v1: float = float(iz + 1) / float(GRID_Z)
		var r0: Array = grid_pts[iz] as Array
		var r1: Array = grid_pts[iz + 1] as Array
		for ix in range(GRID_X):
			var u0: float = float(ix) / float(GRID_X)
			var u1: float = float(ix + 1) / float(GRID_X)
			var p00: Vector3 = r0[ix] as Vector3
			var p10: Vector3 = r0[ix + 1] as Vector3
			var p11: Vector3 = r1[ix + 1] as Vector3
			var p01: Vector3 = r1[ix] as Vector3

			st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)

			st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)

	st.generate_normals()
	var mesh: ArrayMesh = st.commit()

	var mi := MeshInstance3D.new()
	mi.name = "ZagrosTerracedTerrain3D"
	mi.mesh = mesh
	if mat != null:
		mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(mi)

	var sb := StaticBody3D.new()
	sb.name = "ZagrosTerrainCollider"
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	sb.add_child(cs)
	world_root.add_child(sb)

	return mi


## Warm Golden Zagros Karst Mountain Shader (ES 3.0 Safe, inspired by Image 2 watercolor horizon)
static func _make_zagros_mountain_shader(depth_tint: Color, haze_factor: float) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode diffuse_burley;

uniform vec3 rock_low : source_color = vec3(0.56, 0.46, 0.36);
uniform vec3 rock_high : source_color = vec3(0.76, 0.65, 0.50);
uniform vec3 grass_col : source_color = vec3(0.46, 0.52, 0.26);
uniform vec3 snow_col : source_color = vec3(0.94, 0.96, 0.99);
uniform vec3 haze_col : source_color = vec3(0.88, 0.76, 0.58);
uniform float snow_line_y = 44.0;
uniform float snow_boost = 0.0;
uniform float haze_amount = 0.25;

varying vec3 v_wpos;
varying vec3 v_wnorm;

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float strata = sin(v_wpos.y * 0.38 + sin(v_wpos.x * 0.05) * 2.5) * 0.5 + 0.5;
	vec3 rock = mix(rock_low, rock_high, strata * 0.60 + clamp(v_wpos.y / 70.0, 0.0, 1.0) * 0.40);

	float slope_flat = smoothstep(0.48, 0.84, v_wnorm.y);
	float low_alt = 1.0 - smoothstep(18.0, 38.0, v_wpos.y);
	vec3 col = mix(rock, grass_col, slope_flat * low_alt * 0.76);

	float eff_line = snow_line_y - snow_boost * 24.0;
	float snow_m = smoothstep(eff_line - 6.0, eff_line + 8.0, v_wpos.y) * smoothstep(0.32, 0.72, v_wnorm.y);
	col = mix(col, snow_col, clamp(snow_m, 0.0, 0.94));

	col = mix(col, haze_col, haze_amount);

	ALBEDO = col;
	ROUGHNESS = mix(0.92, 0.72, snow_m);
	METALLIC = 0.0;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("haze_col", depth_tint)
	mat.set_shader_parameter("haze_amount", haze_factor)
	_mtn_mats.append(mat)
	return mat


static func _build_eroded_ridge_mesh(length_x: float, depth_z: float, max_h: float, seed_off: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx: int = 28
	var nz: int = 12
	var pts: Array = []
	for iz in range(nz + 1):
		var tz: float = float(iz) / float(nz)
		var z: float = (tz - 0.5) * depth_z
		var z_prof: float = sin(tz * PI)
		var row: Array = []
		for ix in range(nx + 1):
			var tx: float = float(ix) / float(nx)
			var x: float = (tx - 0.5) * length_x
			var x_prof: float = sin(tx * PI)
			var n1: float = 1.0 - absf(_vnoise(tx * 4.2 + seed_off, tz * 2.5 + seed_off) * 2.0 - 1.0)
			var n2: float = 1.0 - absf(_vnoise(tx * 9.0 - seed_off, tz * 5.0) * 2.0 - 1.0)
			var h: float = max_h * pow(x_prof, 0.75) * pow(z_prof, 0.85) * (0.48 + n1 * 0.42 + n2 * 0.22)
			row.append(Vector3(x, h - 2.0, z))
		pts.append(row)

	for iz in range(nz):
		var r0: Array = pts[iz] as Array
		var r1: Array = pts[iz + 1] as Array
		for ix in range(nx):
			var p00: Vector3 = r0[ix] as Vector3
			var p10: Vector3 = r0[ix + 1] as Vector3
			var p11: Vector3 = r1[ix + 1] as Vector3
			var p01: Vector3 = r1[ix] as Vector3
			st.add_vertex(p00); st.add_vertex(p10); st.add_vertex(p11)
			st.add_vertex(p00); st.add_vertex(p11); st.add_vertex(p01)
	st.generate_normals()
	return st.commit()


static func build_natural_zagros_mountains(world_root: Node3D, day_of_year: int) -> Node3D:
	_mtn_mats.clear()
	_current_day = clampi(day_of_year, 1, 365)

	var container := Node3D.new()
	container.name = "NaturalZagrosMountainRange3D"
	world_root.add_child(container)

	var mat_near := _make_zagros_mountain_shader(Color(0.84, 0.72, 0.56), 0.12)
	var mat_mid := _make_zagros_mountain_shader(Color(0.86, 0.76, 0.62), 0.30)
	var mat_far := _make_zagros_mountain_shader(Color(0.90, 0.80, 0.66), 0.52)

	# Layer 1: Near Foothills cradling the enlarged 260x220 valley
	var near_specs: Array = [
		[Vector3(-88.0, 4.0, -126.0), 135.0, 62.0, 38.0, 14.0, 1.3],
		[Vector3(22.0, 6.0, -138.0), 150.0, 68.0, 44.0, -6.0, 2.7],
		[Vector3(118.0, 3.0, -118.0), 125.0, 58.0, 36.0, -22.0, 4.1],
		[Vector3(-152.0, 0.0, -28.0), 135.0, 58.0, 32.0, 82.0, 5.5],
		[Vector3(156.0, 0.0, -22.0), 135.0, 56.0, 30.0, -84.0, 6.9],
	]
	for sp in near_specs:
		var mi := MeshInstance3D.new()
		mi.mesh = _build_eroded_ridge_mesh(float(sp[1]), float(sp[2]), float(sp[3]), float(sp[5]))
		mi.material_override = mat_near
		mi.position = sp[0] as Vector3
		mi.rotation_degrees.y = float(sp[4])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		container.add_child(mi)

	# Layer 2: Mid Stratified Zagros Ridges
	var mid_specs: Array = [
		[Vector3(-115.0, 6.0, -188.0), 215.0, 88.0, 62.0, 12.0, 8.2],
		[Vector3(58.0, 6.0, -198.0), 225.0, 92.0, 68.0, -10.0, 9.6],
		[Vector3(-192.0, 2.0, -106.0), 175.0, 78.0, 52.0, 54.0, 11.1],
		[Vector3(195.0, 2.0, -102.0), 180.0, 78.0, 54.0, -52.0, 12.4],
	]
	for sp in mid_specs:
		var mi := MeshInstance3D.new()
		mi.mesh = _build_eroded_ridge_mesh(float(sp[1]), float(sp[2]), float(sp[3]), float(sp[5]))
		mi.material_override = mat_mid
		mi.position = sp[0] as Vector3
		mi.rotation_degrees.y = float(sp[4])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		container.add_child(mi)

	# Layer 3: Towering Distant Horizon Peaks
	var far_specs: Array = [
		[Vector3(-75.0, 8.0, -275.0), 320.0, 120.0, 96.0, 6.0, 15.3],
		[Vector3(128.0, 8.0, -282.0), 300.0, 118.0, 90.0, -8.0, 18.7],
	]
	for sp in far_specs:
		var mi := MeshInstance3D.new()
		mi.mesh = _build_eroded_ridge_mesh(float(sp[1]), float(sp[2]), float(sp[3]), float(sp[5]))
		mi.material_override = mat_far
		mi.position = sp[0] as Vector3
		mi.rotation_degrees.y = float(sp[4])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		container.add_child(mi)

	apply_day_of_year(_current_day)
	return container


static func apply_day_of_year(day_of_year: int) -> void:
	_current_day = clampi(day_of_year, 1, 365)
	var grass_c := Color(0.46, 0.52, 0.26)
	var snow_b: float = 0.0
	if _current_day <= 90:
		grass_c = Color(0.32, 0.56, 0.24)
		snow_b = 0.35
	elif _current_day <= 180:
		grass_c = Color(0.54, 0.50, 0.26)
		snow_b = 0.0
	elif _current_day <= 270:
		grass_c = Color(0.58, 0.44, 0.24)
		snow_b = 0.15
	else:
		grass_c = Color(0.48, 0.46, 0.42)
		snow_b = 0.95
	if _current_weather == "snow":
		snow_b = 1.0
	for m in _mtn_mats:
		if m is ShaderMaterial:
			var sm: ShaderMaterial = m as ShaderMaterial
			sm.set_shader_parameter("grass_col", grass_c)
			sm.set_shader_parameter("snow_boost", snow_b)


static func set_weather_mode(mode: String) -> void:
	_current_weather = mode
	apply_day_of_year(_current_day)
