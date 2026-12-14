class_name SSNE3DPixelMaterials
extends RefCounted
## Seven Seals — Phase 2: High-Craft 3D Pixel-Art PBR Material & Procedural Texture Library
## - 64x64 finely detailed nearest-neighbor pixel art with natural weathering, subtle dusty grout,
##   and matching procedural Normal Maps + world-space triplanar mapping.
## - Dedicated fluted column texture, weathered kähgel plaster/mudbrick, lapis glazed frieze,
##   3-tier firelight shaders, and animated scrolling 3D Qanat water shader.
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

void fragment() {
	vec2 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec2 p = floor(wp * 8.0) / 8.0;
	float t = TIME * 1.1;
	float w1 = sin(p.x * 2.6 - t * 2.2 + sin(p.y * 1.9)) * 0.5 + 0.5;
	float w2 = cos(p.x * 4.1 - t * 1.4 - p.y * 3.2) * 0.5 + 0.5;
	float ripple = w1 * 0.6 + w2 * 0.4;
	vec3 deep_c = vec3(0.03, 0.11, 0.14);
	vec3 mid_c  = vec3(0.07, 0.23, 0.26);
	vec3 foam_c = vec3(0.24, 0.48, 0.48);
	vec3 col = mix(deep_c, mid_c, ripple);
	col = mix(col, foam_c, smoothstep(0.84, 0.96, ripple) * 0.55);
	ALBEDO = col;
	ROUGHNESS = mix(0.18, 0.06, ripple);
	METALLIC = 0.12;
	EMISSION = col * 0.22;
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


static func _build_normal_from_height(heights: PackedFloat32Array, w: int, h: int, strength: float = 2.0) -> ImageTexture:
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


static func _make_std_mat(albedo_img: Image, heights: PackedFloat32Array, w: int, h: int, roughness: float, metallic: float, triplanar_scale: float, normal_strength: float = 2.0, emission_col: Color = Color.BLACK, emission_energy: float = 0.0, use_triplanar: bool = true) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(albedo_img)
	mat.normal_enabled = true
	mat.normal_texture = _build_normal_from_height(heights, w, h, normal_strength)
	mat.normal_scale = 0.9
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

	if mat_key == "limestone_plaza":
		# Finely weathered Achaemenid dressed limestone flagstones (subtle dusty grout, natural cracks)
		for y in range(sz):
			var row: int = y / 16
			var off_x: int = 12 if (row % 2 == 1) else 0
			for x in range(sz):
				var sx: int = (x + off_x) % sz
				var lx: int = sx % 24 if (row % 2 == 0) else sx % 16
				var ly: int = y % 16
				var bx: int = sx / (24 if row % 2 == 0 else 16)
				var b_var: float = _hash(bx, row, 17)
				var g1: float = _hash(x / 2, y / 2, 29)
				var g2: float = _hash(x, y, 43)
				var is_grout: bool = (lx == 0 or ly == 0)
				var is_bevel: bool = (lx == 1 or ly == 1)
				var is_crack: bool = (g1 < 0.08 and g2 < 0.35 and not is_grout)
				if is_grout:
					var d_col := Color(0.14 + g2 * 0.04, 0.115 + g2 * 0.03, 0.095 + g2 * 0.025)
					img.set_pixel(x, y, d_col)
					hts[y * sz + x] = 0.25
				elif is_crack:
					img.set_pixel(x, y, Color(0.15, 0.13, 0.11))
					hts[y * sz + x] = 0.32
				else:
					# Warm dusty sandstone-ochre mixed with cool weathered limestone
					var warm_mix: float = 0.28 + b_var * 0.10
					var c := Color(warm_mix, warm_mix * 0.85, warm_mix * 0.69)
					c = c * (0.91 + g1 * 0.10 + g2 * 0.08)
					if is_bevel:
						c = c.lightened(0.06)
					img.set_pixel(x, y, c)
					hts[y * sz + x] = 0.76 + b_var * 0.10 + g2 * 0.08
		return _make_std_mat(img, hts, sz, sz, 0.78, 0.0, 0.20, 2.0)

	elif mat_key == "zagros_earth":
		# Rich dark Zagros foothill soil with wind-rippled dust, pebbles & dry cracks
		for y in range(sz):
			for x in range(sz):
				var ripple: float = sin(float(x) * 0.22 + float(y) * 0.14) * 0.5 + 0.5
				var n1: float = _hash(x / 3, y / 3, 53)
				var n2: float = _hash(x, y, 71)
				var pebble: bool = n2 > 0.965
				var c := Color(0.19 + n1 * 0.06 + ripple * 0.03, 0.145 + n1 * 0.045 + ripple * 0.02, 0.105 + n1 * 0.035)
				if pebble:
					c = Color(0.30, 0.25, 0.20)
					hts[y * sz + x] = 0.92
				else:
					c = c * (0.90 + n2 * 0.18)
					hts[y * sz + x] = 0.45 + ripple * 0.22 + n2 * 0.18
				img.set_pixel(x, y, c)
		return _make_std_mat(img, hts, sz, sz, 0.94, 0.0, 0.18, 1.8)

	elif mat_key == "mudbrick_wall":
		# Authentic Persian Kähgel (straw-clay plaster) flaking in patches to expose sun-baked mudbrick
		for y in range(sz):
			var row: int = y / 6
			var off_x: int = 6 if (row % 2 == 1) else 0
			for x in range(sz):
				var patch: float = _hash(x / 8, y / 8, 83)
				var g1: float = _hash(x / 2, y / 2, 97)
				var g2: float = _hash(x, y, 109)
				var lx: int = (x + off_x) % 12
				var ly: int = y % 6
				if patch > 0.62:
					# Exposed mudbrick courses
					if lx == 0 or ly == 0:
						img.set_pixel(x, y, Color(0.20, 0.145, 0.105))
						hts[y * sz + x] = 0.30
					else:
						var bv: float = _hash(((x + off_x) % sz) / 12, row, 113)
						var c := Color(0.39 + bv * 0.08, 0.27 + bv * 0.06, 0.18 + bv * 0.04) * (0.92 + g2 * 0.14)
						img.set_pixel(x, y, c)
						hts[y * sz + x] = 0.68 + g2 * 0.14
				else:
					# Weathered warm clay plaster with tiny straw flecks
					var straw: bool = g2 > 0.94
					var c := Color(0.36 + g1 * 0.06, 0.275 + g1 * 0.045, 0.195 + g1 * 0.035) * (0.93 + g2 * 0.12)
					if straw:
						c = Color(0.48, 0.39, 0.25)
					img.set_pixel(x, y, c)
					hts[y * sz + x] = 0.80 + g2 * 0.10
		return _make_std_mat(img, hts, sz, sz, 0.88, 0.0, 0.26, 2.0)

	elif mat_key == "carved_limestone":
		# Dressed Persepolis monumental limestone masonry
		for y in range(sz):
			var row: int = y / 16
			var off_x: int = 16 if (row % 2 == 1) else 0
			for x in range(sz):
				var lx: int = (x + off_x) % 32
				var ly: int = y % 16
				var bv: float = _hash(((x + off_x) % sz) / 32, row, 127)
				var g: float = _hash(x, y, 139)
				if lx == 0 or ly == 0:
					img.set_pixel(x, y, Color(0.20, 0.18, 0.155))
					hts[y * sz + x] = 0.26
				else:
					var c := Color(0.44 + bv * 0.07, 0.39 + bv * 0.06, 0.32 + bv * 0.05) * (0.93 + g * 0.12)
					if lx == 1 or ly == 1:
						c = c.lightened(0.05)
					img.set_pixel(x, y, c)
					hts[y * sz + x] = 0.78 + g * 0.12
		return _make_std_mat(img, hts, sz, sz, 0.70, 0.0, 0.24, 2.0)

	elif mat_key == "column_fluted":
		# Dedicated vertical fluted Achaemenid stone column (NO horizontal stripes!)
		for y in range(sz):
			for x in range(sz):
				var flute_phase: float = sin(float(x) / 4.0 * TAU) * 0.5 + 0.5
				var g: float = _hash(x, y, 149)
				var base_v: float = 0.34 + flute_phase * 0.15
				var c := Color(base_v, base_v * 0.89, base_v * 0.75) * (0.93 + g * 0.12)
				img.set_pixel(x, y, c)
				hts[y * sz + x] = 0.30 + flute_phase * 0.65
		return _make_std_mat(img, hts, sz, sz, 0.66, 0.0, 1.0, 3.0, Color.BLACK, 0.0, false)

	elif mat_key == "lapis_frieze":
		# Royal Achaemenid glazed lapis-lazuli & gold-ochre geometric relief frieze
		for y in range(sz):
			for x in range(sz):
				var g: float = _hash(x, y, 163)
				var border: bool = (y < 6 or y >= sz - 6)
				var rosette: bool = ((x % 16) >= 6 and (x % 16) <= 10 and y >= 24 and y <= 40)
				if border or rosette:
					img.set_pixel(x, y, Color(0.68, 0.50, 0.20) * (0.92 + g * 0.15))
					hts[y * sz + x] = 0.88
				else:
					img.set_pixel(x, y, Color(0.09, 0.19, 0.36) * (0.90 + g * 0.18))
					hts[y * sz + x] = 0.52
		return _make_std_mat(img, hts, sz, sz, 0.38, 0.22, 0.45, 2.2)

	elif mat_key == "dark_basalt":
		# Cracked ancient obsidian-basalt for the Black Stone Sanctuary
		for y in range(sz):
			for x in range(sz):
				var n1: float = _hash(x / 2, y / 2, 179)
				var n2: float = _hash(x, y, 193)
				var vein: bool = ((x + y * 2) % 23 == 0) and n2 > 0.62
				if vein:
					img.set_pixel(x, y, Color(0.32, 0.12, 0.07))
					hts[y * sz + x] = 0.15
				else:
					var v: float = 0.08 + n1 * 0.05 + n2 * 0.03
					img.set_pixel(x, y, Color(v * 0.95, v * 0.92, v * 1.15))
					hts[y * sz + x] = 0.65 + n2 * 0.25
		return _make_std_mat(img, hts, sz, sz, 0.42, 0.20, 0.32, 2.8)

	elif mat_key == "cedar_timber":
		for y in range(sz):
			for x in range(sz):
				var plank: bool = (x % 12 == 0)
				var g: float = _hash(x, y / 3, 211)
				if plank:
					img.set_pixel(x, y, Color(0.09, 0.055, 0.035))
					hts[y * sz + x] = 0.22
				else:
					var c := Color(0.24 + g * 0.07, 0.145 + g * 0.05, 0.085 + g * 0.03)
					img.set_pixel(x, y, c)
					hts[y * sz + x] = 0.72 + g * 0.18
		return _make_std_mat(img, hts, sz, sz, 0.80, 0.0, 0.38, 2.0)

	elif mat_key == "crimson_cloth":
		for y in range(sz):
			for x in range(sz):
				var stripe: bool = ((x / 8) % 2 == 0)
				var weave: float = _hash(x, y, 227) * 0.14
				var c: Color = Color(0.48, 0.10, 0.09) if stripe else Color(0.36, 0.22, 0.11)
				img.set_pixel(x, y, c * (0.92 + weave))
				hts[y * sz + x] = 0.55 + weave
		return _make_std_mat(img, hts, sz, sz, 0.86, 0.0, 0.42, 1.4)

	elif mat_key == "lapis_cloth":
		for y in range(sz):
			for x in range(sz):
				var stripe: bool = ((x / 8) % 2 == 0)
				var weave: float = _hash(x, y, 233) * 0.14
				var c: Color = Color(0.11, 0.20, 0.36) if stripe else Color(0.34, 0.26, 0.14)
				img.set_pixel(x, y, c * (0.92 + weave))
				hts[y * sz + x] = 0.55 + weave
		return _make_std_mat(img, hts, sz, sz, 0.86, 0.0, 0.42, 1.4)

	elif mat_key == "bronze_metal":
		for y in range(sz):
			for x in range(sz):
				var n: float = _hash(x, y, 241)
				img.set_pixel(x, y, Color(0.38 + n * 0.08, 0.26 + n * 0.06, 0.14 + n * 0.04))
				hts[y * sz + x] = 0.65 + n * 0.20
		return _make_std_mat(img, hts, sz, sz, 0.38, 0.72, 0.50, 1.6)

	elif mat_key == "terracotta_pot":
		for y in range(sz):
			for x in range(sz):
				var n: float = _hash(x, y, 251)
				img.set_pixel(x, y, Color(0.52 + n * 0.08, 0.25 + n * 0.05, 0.15 + n * 0.03))
				hts[y * sz + x] = 0.60 + n * 0.20
		return _make_std_mat(img, hts, sz, sz, 0.76, 0.0, 0.60, 1.6)

	elif mat_key == "cypress_foliage":
		for y in range(sz):
			for x in range(sz):
				var n1: float = _hash(x / 2, y / 2, 263)
				var n2: float = _hash(x, y, 271)
				var c := Color(0.07 + n1 * 0.04, 0.17 + n1 * 0.08 + n2 * 0.04, 0.09 + n1 * 0.04)
				img.set_pixel(x, y, c)
				hts[y * sz + x] = 0.25 + n2 * 0.65
		return _make_std_mat(img, hts, sz, sz, 0.90, 0.0, 0.48, 2.8)

	elif mat_key == "pomegranate_foliage":
		for y in range(sz):
			for x in range(sz):
				var n: float = _hash(x, y, 281)
				if n > 0.93:
					img.set_pixel(x, y, Color(0.68, 0.14, 0.11)) # Ripe Persian pomegranate
					hts[y * sz + x] = 0.95
				else:
					img.set_pixel(x, y, Color(0.11 + n * 0.05, 0.22 + n * 0.09, 0.09 + n * 0.04))
					hts[y * sz + x] = 0.40 + n * 0.45
		return _make_std_mat(img, hts, sz, sz, 0.88, 0.0, 0.55, 2.4)

	elif mat_key == "flame_outer":
		var fm := StandardMaterial3D.new()
		fm.albedo_color = Color(0.95, 0.22, 0.04, 0.78)
		fm.emission_enabled = true
		fm.emission = Color(0.96, 0.24, 0.04)
		fm.emission_energy_multiplier = 2.2
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		return fm

	elif mat_key == "flame_mid":
		var fm := StandardMaterial3D.new()
		fm.albedo_color = Color(1.0, 0.52, 0.08, 0.90)
		fm.emission_enabled = true
		fm.emission = Color(1.0, 0.54, 0.08)
		fm.emission_energy_multiplier = 2.8
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		return fm

	elif mat_key == "flame_core" or mat_key == "ember_glow":
		var fm := StandardMaterial3D.new()
		fm.albedo_color = Color(1.0, 0.88, 0.45, 1.0)
		fm.emission_enabled = true
		fm.emission = Color(1.0, 0.76, 0.28)
		fm.emission_energy_multiplier = 3.4
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		return fm

	for i in range(sz * sz):
		img.set_pixel(i % sz, i / sz, Color(0.24, 0.22, 0.20))
		hts[i] = 0.5
	return _make_std_mat(img, hts, sz, sz, 0.82, 0.0, 0.35, 1.8)
