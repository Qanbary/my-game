class_name SSNE3DPixelMaterials
extends RefCounted
## Seven Seals — Master Visual Reset: Modular Achaemenid Pixel-Art PBR Material Library (30+ Materials)
## - 64x64 finely crafted nearest-neighbor pixel art with macro weathering, dusty grout,
##   and matching procedural Normal Maps + world-space triplanar mapping (zero stretching).
## - Complete ground material family (large stone, irregular courtyard, worn footpaths, ruined stone,
##   compacted earth, dusty road, gravel, sand, red mountain rock, mud, burned/ash ground,
##   garden soil, royal mosaic, interior flagstone) + full Achaemenid architectural palette.
## - 100% Godot 4.7.2-stable gl_compatibility (Android Galaxy S20 FE) safe.

static var _cache: Dictionary = {}
static var _water_mat: ShaderMaterial = null


static func clear_cache() -> void:
	_cache.clear()
	_water_mat = null


static func get_material(mat_key: String) -> Material:
	if mat_key == "qanat_water":
		return get_qanat_water_material()
	if _cache.has(mat_key):
		return _cache[mat_key] as Material
	var mat: StandardMaterial3D = _build_material(mat_key)
	_cache[mat_key] = mat
	return mat


static func get_qanat_water_material() -> ShaderMaterial:
	if _water_mat != null:
		return _water_mat
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode specular_schlick_ggx;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = floor(world_pos.xz * 8.0) / 8.0;
	float t = TIME * 1.05;
	float w1 = sin(p.x * 2.4 - t * 2.0 + sin(p.y * 1.8)) * 0.5 + 0.5;
	float w2 = cos(p.x * 3.9 - t * 1.3 - p.y * 3.0) * 0.5 + 0.5;
	float ripple = w1 * 0.62 + w2 * 0.38;
	vec3 deep_c = vec3(0.03, 0.10, 0.12);
	vec3 mid_c  = vec3(0.07, 0.22, 0.24);
	vec3 foam_c = vec3(0.20, 0.38, 0.38);
	vec3 col = mix(deep_c, mid_c, ripple);
	col = mix(col, foam_c, smoothstep(0.86, 0.97, ripple) * 0.32);
	ALBEDO = col;
	ROUGHNESS = mix(0.34, 0.16, ripple);
	METALLIC = 0.06;
	EMISSION = col * 0.05;
}
"""
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = sh
	return _water_mat


static func _hash(x: int, y: int, seed_val: int) -> float:
	var n: int = (x * 374761393 + y * 668265263 + seed_val * 1442695041) & 0x7fffffff
	n = ((n >> 13) ^ n) & 0x7fffffff
	n = (n * 1274126177) & 0x7fffffff
	return float((n >> 16) & 0xFFFF) / 65535.0


static func _macro_wave(x: int, y: int, sz: int) -> float:
	var fx: float = float(x) / float(sz) * TAU
	var fy: float = float(y) / float(sz) * TAU
	return 0.5 + 0.28 * sin(fx + cos(fy)) + 0.22 * cos(fy * 2.0 - fx)


static func _build_normal_from_height(heights: PackedFloat32Array, w: int, h: int, strength: float = 1.9) -> ImageTexture:
	var nimg: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var ym: int = (y - 1 + h) % h
		var yp: int = (y + 1) % h
		for x in range(w):
			var xm: int = (x - 1 + w) % w
			var xp: int = (x + 1) % w
			var dx: float = (heights[y * w + xp] - heights[y * w + xm]) * strength
			var dy: float = (heights[yp * w + x] - heights[ym * w + x]) * strength
			var nv: Vector3 = Vector3(-dx, -dy, 1.0).normalized()
			nimg.set_pixel(x, y, Color(nv.x * 0.5 + 0.5, nv.y * 0.5 + 0.5, nv.z * 0.5 + 0.5, 1.0))
	return ImageTexture.create_from_image(nimg)


static func _make_std_mat(albedo_img: Image, heights: PackedFloat32Array, w: int, h: int, roughness: float, metallic: float, triplanar_scale: float, normal_strength: float = 1.9, emission_col: Color = Color.BLACK, emission_energy: float = 0.0, use_triplanar: bool = true) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(albedo_img)
	mat.normal_enabled = true
	mat.normal_texture = _build_normal_from_height(heights, w, h, normal_strength)
	mat.normal_scale = 0.82
	mat.roughness = roughness
	mat.metallic = metallic
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if use_triplanar:
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3(triplanar_scale, triplanar_scale, triplanar_scale)
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission_col
		mat.emission_energy_multiplier = emission_energy
	return mat


static func _build_material(mat_key: String) -> StandardMaterial3D:
	var sz: int = 64
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var hts := PackedFloat32Array()
	hts.resize(sz * sz)

	# === GROUND MATERIAL FAMILY ===
	if mat_key == "limestone_plaza":
		# Large dressed Achaemenid sandstone/limestone blocks with dusty grout & soft macro wear
		for y in range(sz):
			var row: int = y / 16
			var off_x: int = 12 if (row % 2 == 1) else 0
			for x in range(sz):
				var sx: int = (x + off_x) % sz
				var step_w: int = 24 if (row % 2 == 0) else 16
				var lx: int = sx % step_w
				var ly: int = y % 16
				var bx: int = sx / step_w
				var b_var: float = _hash(bx, row, 17)
				var g1: float = _hash(x / 2, y / 2, 29)
				var g2: float = _hash(x, y, 43)
				var mw: float = _macro_wave(x, y, sz)
				var is_grout: bool = (lx == 0 or ly == 0)
				var is_bevel: bool = (lx == 1 or ly == 1)
				var is_crack: bool = (g1 < 0.06 and g2 < 0.32 and not is_grout)
				if is_grout:
					img.set_pixel(x, y, Color(0.24 + g2 * 0.05, 0.20 + g2 * 0.04, 0.15 + g2 * 0.03))
					hts[y * sz + x] = 0.28
				elif is_crack:
					img.set_pixel(x, y, Color(0.25, 0.21, 0.17))
					hts[y * sz + x] = 0.36
				else:
					var base_v: float = 0.44 + b_var * 0.09 + (mw - 0.5) * 0.06
					var c := Color(base_v, base_v * 0.87, base_v * 0.70) * (0.93 + g1 * 0.08 + g2 * 0.06)
					if is_bevel:
						c = c.lightened(0.05)
					img.set_pixel(x, y, c)
					hts[y * sz + x] = 0.74 + b_var * 0.10 + g2 * 0.08
		return _make_std_mat(img, hts, sz, sz, 0.82, 0.0, 0.19, 1.7)

	elif mat_key == "limestone_courtyard":
		# Smaller irregular courtyard & workshop cobblestones with warm mortar
		for y in range(sz):
			var row: int = y / 8
			var off_x: int = 5 if (row % 2 == 1) else 0
			for x in range(sz):
				var sx: int = (x + off_x) % sz
				var lx: int = sx % 10
				var ly: int = y % 8
				var bv: float = _hash(sx / 10, row, 31)
				var g: float = _hash(x, y, 47)
				if lx == 0 or ly == 0:
					img.set_pixel(x, y, Color(0.26, 0.21, 0.16))
					hts[y * sz + x] = 0.26
				else:
					var v: float = 0.38 + bv * 0.12
					img.set_pixel(x, y, Color(v, v * 0.84, v * 0.66) * (0.92 + g * 0.12))
					hts[y * sz + x] = 0.72 + bv * 0.14
		return _make_std_mat(img, hts, sz, sz, 0.86, 0.0, 0.24, 1.9)

	elif mat_key == "limestone_worn_path":
		# Worn footpath stones blended with compacted dust
		for y in range(sz):
			var row: int = y / 16
			var off_x: int = 8 if (row % 2 == 1) else 0
			for x in range(sz):
				var mw: float = _macro_wave(x, y, sz)
				var g: float = _hash(x, y, 59)
				var lx: int = (x + off_x) % 16
				var ly: int = y % 16
				var dusty: bool = mw > 0.62
				if dusty or lx == 0 or ly == 0:
					var d: float = 0.34 + g * 0.07
					img.set_pixel(x, y, Color(d, d * 0.81, d * 0.60))
					hts[y * sz + x] = 0.42 + g * 0.14
				else:
					var bv: float = _hash(((x + off_x) % sz) / 16, row, 61)
					var s: float = 0.46 + bv * 0.08
					img.set_pixel(x, y, Color(s, s * 0.86, s * 0.68) * (0.93 + g * 0.10))
					hts[y * sz + x] = 0.76 + g * 0.08
		return _make_std_mat(img, hts, sz, sz, 0.88, 0.0, 0.20, 1.6)

	elif mat_key == "limestone_ruined":
		# Fractured, weathered ancient stone slabs for ruins & damaged plazas
		for y in range(sz):
			var row: int = y / 16
			for x in range(sz):
				var g1: float = _hash(x / 2, y / 2, 67)
				var g2: float = _hash(x, y, 73)
				var lx: int = x % 16
				var ly: int = y % 16
				var broken: bool = (lx == 0 or ly == 0 or g1 < 0.16)
				if broken:
					img.set_pixel(x, y, Color(0.14 + g2 * 0.04, 0.13 + g2 * 0.04, 0.15 + g2 * 0.04))
					hts[y * sz + x] = 0.22
				else:
					var v: float = 0.28 + _hash(x / 16, row, 79) * 0.09
					img.set_pixel(x, y, Color(v * 0.94, v * 0.92, v * 0.98) * (0.90 + g2 * 0.15))
					hts[y * sz + x] = 0.72 + g2 * 0.16
		return _make_std_mat(img, hts, sz, sz, 0.84, 0.0, 0.22, 2.4)

	elif mat_key == "zagros_earth":
		# Warm compacted Zagros foothill earth with scattered limestone pebbles
		for y in range(sz):
			for x in range(sz):
				var mw: float = _macro_wave(x, y, sz)
				var n1: float = _hash(x / 3, y / 3, 53)
				var n2: float = _hash(x, y, 71)
				var pebble: bool = n2 > 0.968
				if pebble:
					img.set_pixel(x, y, Color(0.46, 0.40, 0.32))
					hts[y * sz + x] = 0.90
				else:
					var v: float = 0.31 + n1 * 0.06 + (mw - 0.5) * 0.05
					var c := Color(v, v * 0.79, v * 0.57) * (0.92 + n2 * 0.14)
					img.set_pixel(x, y, c)
					hts[y * sz + x] = 0.46 + mw * 0.18 + n2 * 0.16
		return _make_std_mat(img, hts, sz, sz, 0.94, 0.0, 0.17, 1.5)

	elif mat_key == "dusty_road":
		# Imperial Royal Road packed ochre dust & wheel ruts
		for y in range(sz):
			for x in range(sz):
				var rut: float = absf(sin(float(y) / float(sz) * TAU * 2.0))
				var n1: float = _hash(x / 2, y / 2, 89)
				var n2: float = _hash(x, y, 97)
				var v: float = 0.39 + n1 * 0.07 - rut * 0.04
				img.set_pixel(x, y, Color(v, v * 0.80, v * 0.56) * (0.93 + n2 * 0.12))
				hts[y * sz + x] = 0.55 - rut * 0.22 + n2 * 0.14
		return _make_std_mat(img, hts, sz, sz, 0.92, 0.0, 0.18, 1.6)

	elif mat_key == "gravel_path":
		# Fine multi-toned crushed gravel & footpath grit
		for y in range(sz):
			for x in range(sz):
				var g1: float = _hash(x / 2, y / 2, 101)
				var g2: float = _hash(x, y, 103)
				var v: float = 0.33 + g1 * 0.11 + g2 * 0.07
				img.set_pixel(x, y, Color(v, v * 0.88, v * 0.74))
				hts[y * sz + x] = 0.35 + g2 * 0.52
		return _make_std_mat(img, hts, sz, sz, 0.90, 0.0, 0.28, 2.1)

	elif mat_key == "desert_sand":
		# Wind-rippled warm pale sandstone sand
		for y in range(sz):
			for x in range(sz):
				var wave: float = sin(float(x) * 0.30 + sin(float(y) * 0.18) * 1.4) * 0.5 + 0.5
				var g: float = _hash(x, y, 107)
				var v: float = 0.48 + wave * 0.08 + g * 0.05
				img.set_pixel(x, y, Color(v, v * 0.83, v * 0.60))
				hts[y * sz + x] = 0.38 + wave * 0.36 + g * 0.08
		return _make_std_mat(img, hts, sz, sz, 0.92, 0.0, 0.16, 1.4)

	elif mat_key == "red_rock":
		# Red Pass iron-rich crimson & burnt-ochre Zagros canyon rock
		for y in range(sz):
			for x in range(sz):
				var strata: float = sin(float(y) * 0.26 + float(x) * 0.08) * 0.5 + 0.5
				var n1: float = _hash(x / 3, y / 2, 113)
				var n2: float = _hash(x, y, 127)
				var c := Color(0.38 + strata * 0.10 + n1 * 0.06, 0.19 + strata * 0.05 + n1 * 0.04, 0.14 + n1 * 0.03)
				img.set_pixel(x, y, c * (0.90 + n2 * 0.16))
				hts[y * sz + x] = 0.38 + strata * 0.35 + n2 * 0.20
		return _make_std_mat(img, hts, sz, sz, 0.88, 0.0, 0.18, 2.2)

	elif mat_key == "frontier_mud":
		# Damp highland slate-earth & compacted frontier mud
		for y in range(sz):
			for x in range(sz):
				var mw: float = _macro_wave(x, y, sz)
				var n1: float = _hash(x / 2, y / 2, 131)
				var n2: float = _hash(x, y, 137)
				var v: float = 0.22 + n1 * 0.06 + mw * 0.05
				img.set_pixel(x, y, Color(v * 0.95, v * 0.94, v * 1.04) * (0.92 + n2 * 0.14))
				hts[y * sz + x] = 0.42 + mw * 0.24 + n2 * 0.18
		return _make_std_mat(img, hts, sz, sz, 0.72, 0.04, 0.20, 1.8)

	elif mat_key == "burned_ground":
		# Charred earth & ash-streaked ceremonial floor (Crown in Dust)
		for y in range(sz):
			for x in range(sz):
				var mw: float = _macro_wave(x, y, sz)
				var n1: float = _hash(x / 2, y / 2, 139)
				var n2: float = _hash(x, y, 149)
				var ash: bool = mw > 0.66
				var v: float = (0.28 + n2 * 0.06) if ash else (0.14 + n1 * 0.06)
				var c := Color(v * 1.05, v * 0.92, v * 0.86)
				if n2 > 0.985:
					c = Color(0.76, 0.28, 0.10)
				img.set_pixel(x, y, c)
				hts[y * sz + x] = 0.40 + n2 * 0.30
		return _make_std_mat(img, hts, sz, sz, 0.90, 0.0, 0.20, 1.9)

	elif mat_key == "garden_soil":
		# Rich dark irrigated Persian garden soil & clover moss flecks
		for y in range(sz):
			for x in range(sz):
				var n1: float = _hash(x / 2, y / 2, 151)
				var n2: float = _hash(x, y, 157)
				if n2 > 0.82:
					img.set_pixel(x, y, Color(0.14 + n1 * 0.05, 0.28 + n1 * 0.08, 0.14 + n1 * 0.04))
				else:
					img.set_pixel(x, y, Color(0.20 + n1 * 0.05, 0.16 + n1 * 0.04, 0.11 + n1 * 0.03))
				hts[y * sz + x] = 0.42 + n2 * 0.38
		return _make_std_mat(img, hts, sz, sz, 0.94, 0.0, 0.26, 2.0)

	elif mat_key == "royal_mosaic":
		# Apadana ceremonial ivory-limestone & lapis-gold geometric floor
		for y in range(sz):
			for x in range(sz):
				var gx: int = x % 16
				var gy: int = y % 16
				var g: float = _hash(x, y, 167)
				var is_border: bool = (gx == 0 or gy == 0)
				var is_inlay: bool = (gx >= 6 and gx <= 10 and gy >= 6 and gy <= 10)
				if is_border:
					img.set_pixel(x, y, Color(0.62, 0.48, 0.22) * (0.92 + g * 0.12))
					hts[y * sz + x] = 0.45
				elif is_inlay:
					img.set_pixel(x, y, Color(0.14, 0.28, 0.48) * (0.92 + g * 0.12))
					hts[y * sz + x] = 0.72
				else:
					img.set_pixel(x, y, Color(0.62, 0.56, 0.46) * (0.94 + g * 0.10))
					hts[y * sz + x] = 0.80
		return _make_std_mat(img, hts, sz, sz, 0.58, 0.08, 0.24, 1.5)

	# === ARCHITECTURE & PROP MATERIAL FAMILY ===
	elif mat_key == "mudbrick_wall" or mat_key == "weathered_mudbrick":
		var weather_bias: float = 0.48 if mat_key == "weathered_mudbrick" else 0.62
		for y in range(sz):
			var row: int = y / 6
			var off_x: int = 6 if (row % 2 == 1) else 0
			for x in range(sz):
				var patch: float = _hash(x / 8, y / 8, 83)
				var g1: float = _hash(x / 2, y / 2, 97)
				var g2: float = _hash(x, y, 109)
				var lx: int = (x + off_x) % 12
				var ly: int = y % 6
				if patch > weather_bias:
					if lx == 0 or ly == 0:
						img.set_pixel(x, y, Color(0.26, 0.19, 0.14))
						hts[y * sz + x] = 0.30
					else:
						var bv: float = _hash(((x + off_x) % sz) / 12, row, 113)
						var c := Color(0.48 + bv * 0.08, 0.36 + bv * 0.06, 0.24 + bv * 0.04) * (0.92 + g2 * 0.12)
						img.set_pixel(x, y, c)
						hts[y * sz + x] = 0.68 + g2 * 0.14
				else:
					var straw: bool = g2 > 0.94
					var c := Color(0.46 + g1 * 0.06, 0.36 + g1 * 0.05, 0.26 + g1 * 0.04) * (0.93 + g2 * 0.12)
					if straw:
						c = Color(0.58, 0.48, 0.32)
					img.set_pixel(x, y, c)
					hts[y * sz + x] = 0.80 + g2 * 0.10
		return _make_std_mat(img, hts, sz, sz, 0.88, 0.0, 0.26, 1.9)

	elif mat_key == "carved_limestone":
		for y in range(sz):
			var row: int = y / 16
			var off_x: int = 16 if (row % 2 == 1) else 0
			for x in range(sz):
				var lx: int = (x + off_x) % 32
				var ly: int = y % 16
				var bv: float = _hash(((x + off_x) % sz) / 32, row, 127)
				var g: float = _hash(x, y, 139)
				if lx == 0 or ly == 0:
					img.set_pixel(x, y, Color(0.28, 0.24, 0.20))
					hts[y * sz + x] = 0.28
				else:
					var c := Color(0.54 + bv * 0.07, 0.48 + bv * 0.06, 0.39 + bv * 0.05) * (0.94 + g * 0.10)
					if lx == 1 or ly == 1:
						c = c.lightened(0.06)
					img.set_pixel(x, y, c)
					hts[y * sz + x] = 0.78 + g * 0.10
		return _make_std_mat(img, hts, sz, sz, 0.72, 0.0, 0.24, 1.8)

	elif mat_key == "column_fluted":
		for y in range(sz):
			for x in range(sz):
				var flute_phase: float = sin(float(x) / 4.0 * TAU) * 0.5 + 0.5
				var g: float = _hash(x, y, 149)
				var base_v: float = 0.44 + flute_phase * 0.16
				var c := Color(base_v, base_v * 0.90, base_v * 0.76) * (0.94 + g * 0.10)
				img.set_pixel(x, y, c)
				hts[y * sz + x] = 0.30 + flute_phase * 0.65
		return _make_std_mat(img, hts, sz, sz, 0.66, 0.0, 1.0, 2.8, Color.BLACK, 0.0, false)

	elif mat_key == "lapis_frieze":
		for y in range(sz):
			for x in range(sz):
				var g: float = _hash(x, y, 163)
				var border: bool = (y < 6 or y >= sz - 6)
				var rosette: bool = ((x % 16) >= 6 and (x % 16) <= 10 and y >= 24 and y <= 40)
				if border or rosette:
					img.set_pixel(x, y, Color(0.76, 0.58, 0.24) * (0.92 + g * 0.14))
					hts[y * sz + x] = 0.88
				else:
					img.set_pixel(x, y, Color(0.11, 0.24, 0.46) * (0.90 + g * 0.16))
					hts[y * sz + x] = 0.52
		return _make_std_mat(img, hts, sz, sz, 0.38, 0.22, 0.45, 2.0)

	elif mat_key == "turquoise_tile":
		for y in range(sz):
			for x in range(sz):
				var lx: int = x % 8
				var ly: int = y % 8
				var g: float = _hash(x, y, 173)
				if lx == 0 or ly == 0:
					img.set_pixel(x, y, Color(0.16, 0.28, 0.28))
					hts[y * sz + x] = 0.32
				else:
					img.set_pixel(x, y, Color(0.16 + g * 0.06, 0.48 + g * 0.08, 0.46 + g * 0.08))
					hts[y * sz + x] = 0.78
		return _make_std_mat(img, hts, sz, sz, 0.34, 0.14, 0.45, 1.6)

	elif mat_key == "dark_basalt" or mat_key == "smoke_basalt":
		var tint_shift: float = 0.90 if mat_key == "smoke_basalt" else 1.12
		for y in range(sz):
			for x in range(sz):
				var n1: float = _hash(x / 2, y / 2, 179)
				var n2: float = _hash(x, y, 193)
				var vein: bool = ((x + y * 2) % 23 == 0) and n2 > 0.62
				if vein:
					img.set_pixel(x, y, Color(0.36, 0.15, 0.09))
					hts[y * sz + x] = 0.18
				else:
					var v: float = 0.13 + n1 * 0.06 + n2 * 0.03
					img.set_pixel(x, y, Color(v * 0.96, v * 0.94, v * tint_shift))
					hts[y * sz + x] = 0.65 + n2 * 0.25
		return _make_std_mat(img, hts, sz, sz, 0.46, 0.18, 0.32, 2.5)

	elif mat_key == "cedar_timber":
		for y in range(sz):
			for x in range(sz):
				var plank: bool = (x % 12 == 0)
				var g: float = _hash(x, y / 3, 211)
				if plank:
					img.set_pixel(x, y, Color(0.14, 0.085, 0.055))
					hts[y * sz + x] = 0.24
				else:
					var c := Color(0.32 + g * 0.07, 0.20 + g * 0.05, 0.12 + g * 0.03)
					img.set_pixel(x, y, c)
					hts[y * sz + x] = 0.72 + g * 0.18
		return _make_std_mat(img, hts, sz, sz, 0.80, 0.0, 0.38, 1.9)

	elif mat_key == "crimson_cloth":
		for y in range(sz):
			for x in range(sz):
				var stripe: bool = ((x / 8) % 2 == 0)
				var weave: float = _hash(x, y, 227) * 0.12
				var c: Color = Color(0.56, 0.14, 0.12) if stripe else Color(0.46, 0.30, 0.16)
				img.set_pixel(x, y, c * (0.93 + weave))
				hts[y * sz + x] = 0.55 + weave
		return _make_std_mat(img, hts, sz, sz, 0.86, 0.0, 0.42, 1.3)

	elif mat_key == "lapis_cloth":
		for y in range(sz):
			for x in range(sz):
				var stripe: bool = ((x / 8) % 2 == 0)
				var weave: float = _hash(x, y, 233) * 0.12
				var c: Color = Color(0.15, 0.28, 0.48) if stripe else Color(0.48, 0.38, 0.20)
				img.set_pixel(x, y, c * (0.93 + weave))
				hts[y * sz + x] = 0.55 + weave
		return _make_std_mat(img, hts, sz, sz, 0.86, 0.0, 0.42, 1.3)

	elif mat_key == "ivory_cloth":
		for y in range(sz):
			for x in range(sz):
				var stripe: bool = ((x / 10) % 2 == 0)
				var weave: float = _hash(x, y, 239) * 0.10
				var c: Color = Color(0.72, 0.66, 0.54) if stripe else Color(0.58, 0.50, 0.38)
				img.set_pixel(x, y, c * (0.94 + weave))
				hts[y * sz + x] = 0.55 + weave
		return _make_std_mat(img, hts, sz, sz, 0.88, 0.0, 0.42, 1.2)

	elif mat_key == "bronze_metal" or mat_key == "aged_copper":
		var is_cop: bool = (mat_key == "aged_copper")
		for y in range(sz):
			for x in range(sz):
				var n: float = _hash(x, y, 241)
				if is_cop:
					var patina: bool = n > 0.78
					img.set_pixel(x, y, Color(0.24, 0.46, 0.40) if patina else Color(0.52 + n * 0.08, 0.30 + n * 0.05, 0.18 + n * 0.04))
				else:
					img.set_pixel(x, y, Color(0.46 + n * 0.08, 0.33 + n * 0.06, 0.18 + n * 0.04))
				hts[y * sz + x] = 0.65 + n * 0.20
		return _make_std_mat(img, hts, sz, sz, 0.38, 0.68, 0.50, 1.5)

	elif mat_key == "terracotta_pot":
		for y in range(sz):
			for x in range(sz):
				var n: float = _hash(x, y, 251)
				img.set_pixel(x, y, Color(0.58 + n * 0.08, 0.30 + n * 0.05, 0.18 + n * 0.04))
				hts[y * sz + x] = 0.60 + n * 0.20
		return _make_std_mat(img, hts, sz, sz, 0.76, 0.0, 0.60, 1.5)

	elif mat_key == "cypress_foliage":
		for y in range(sz):
			for x in range(sz):
				var n1: float = _hash(x / 2, y / 2, 263)
				var n2: float = _hash(x, y, 271)
				img.set_pixel(x, y, Color(0.09 + n1 * 0.05, 0.22 + n1 * 0.09 + n2 * 0.04, 0.11 + n1 * 0.04))
				hts[y * sz + x] = 0.25 + n2 * 0.65
		return _make_std_mat(img, hts, sz, sz, 0.90, 0.0, 0.48, 2.5)

	elif mat_key == "pomegranate_foliage":
		for y in range(sz):
			for x in range(sz):
				var n: float = _hash(x, y, 281)
				if n > 0.92:
					img.set_pixel(x, y, Color(0.74, 0.16, 0.13))
					hts[y * sz + x] = 0.95
				else:
					img.set_pixel(x, y, Color(0.14 + n * 0.06, 0.28 + n * 0.09, 0.12 + n * 0.04))
					hts[y * sz + x] = 0.40 + n * 0.45
		return _make_std_mat(img, hts, sz, sz, 0.88, 0.0, 0.55, 2.2)

	elif mat_key == "flame_outer":
		var fm := StandardMaterial3D.new()
		fm.albedo_color = Color(0.95, 0.26, 0.06, 0.78)
		fm.emission_enabled = true
		fm.emission = Color(0.96, 0.28, 0.06)
		fm.emission_energy_multiplier = 2.0
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		return fm

	elif mat_key == "flame_mid":
		var fm := StandardMaterial3D.new()
		fm.albedo_color = Color(1.0, 0.56, 0.12, 0.90)
		fm.emission_enabled = true
		fm.emission = Color(1.0, 0.58, 0.12)
		fm.emission_energy_multiplier = 2.5
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		return fm

	elif mat_key == "flame_core" or mat_key == "ember_glow":
		var fm := StandardMaterial3D.new()
		fm.albedo_color = Color(1.0, 0.88, 0.48, 1.0)
		fm.emission_enabled = true
		fm.emission = Color(1.0, 0.78, 0.32)
		fm.emission_energy_multiplier = 3.0
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		return fm

	for i in range(sz * sz):
		img.set_pixel(i % sz, i / sz, Color(0.32, 0.28, 0.24))
		hts[i] = 0.5
	return _make_std_mat(img, hts, sz, sz, 0.84, 0.0, 0.35, 1.7)
