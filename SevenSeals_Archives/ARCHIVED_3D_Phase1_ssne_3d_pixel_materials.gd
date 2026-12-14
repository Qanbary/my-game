class_name SSNE3DPixelMaterials
extends RefCounted
## Seven Seals — True 3D Pixel-Art PBR Material & Procedural Texture Generator
## Generates crisp nearest-neighbor pixel-art Albedo + Normal maps with world-space triplanar mapping
## so every 3D wall, column, floor, and step shares uniform pixel density and reacts to real 3D lights & shadows.
## Godot 4.7.2-stable gl_compatibility (Android Galaxy S20 FE) safe.

static var _cache: Dictionary = {}


static func clear_cache() -> void:
	_cache.clear()


static func get_material(mat_key: String) -> StandardMaterial3D:
	if _cache.has(mat_key):
		return _cache[mat_key] as StandardMaterial3D
	var mat: StandardMaterial3D = _build_material(mat_key)
	_cache[mat_key] = mat
	return mat


static func _hash(x: int, y: int, seed_val: int) -> float:
	var n: int = (x * 374761393 + y * 668265263 + seed_val * 1442695041) & 0x7fffffff
	n = ((n >> 13) ^ n) & 0x7fffffff
	n = (n * 1274126177) & 0x7fffffff
	return float((n >> 16) & 0xFFFF) / 65535.0


static func _build_normal_from_height(heights: PackedFloat32Array, w: int, h: int, strength: float = 2.6) -> ImageTexture:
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


static func _make_std_mat(albedo_img: Image, heights: PackedFloat32Array, w: int, h: int, roughness: float, metallic: float, triplanar_scale: float, normal_strength: float = 2.4, emission_col: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(albedo_img)
	mat.normal_enabled = true
	mat.normal_texture = _build_normal_from_height(heights, w, h, normal_strength)
	mat.normal_scale = 1.0
	mat.roughness = roughness
	mat.metallic = metallic
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(triplanar_scale, triplanar_scale, triplanar_scale)
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission_col
		mat.emission_energy_multiplier = emission_energy
	return mat


static func _build_material(mat_key: String) -> StandardMaterial3D:
	var sz: int = 32
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var hts := PackedFloat32Array()
	hts.resize(sz * sz)

	if mat_key == "limestone_plaza":
		# Weathered Achaemenid dressed stone flagstones with dark mortar joints
		for y in range(sz):
			var row: int = y / 8
			var off_x: int = 8 if (row % 2 == 1) else 0
			for x in range(sz):
				var lx: int = (x + off_x) % 16
				var ly: int = y % 8
				var bx: int = ((x + off_x) % sz) / 16
				var b_var: float = _hash(bx, row, 11)
				var grain: float = _hash(x, y, 23)
				var is_mortar: bool = (lx == 0 or ly == 0)
				var is_bevel: bool = (lx == 1 or ly == 1)
				var base_c := Color(0.28 + b_var * 0.09, 0.24 + b_var * 0.07, 0.19 + b_var * 0.05)
				if is_mortar:
					img.set_pixel(x, y, Color(0.08, 0.07, 0.065))
					hts[y * sz + x] = 0.10
				else:
					var c: Color = base_c * (0.90 + grain * 0.18)
					if is_bevel:
						c = c.lightened(0.08)
					img.set_pixel(x, y, c)
					hts[y * sz + x] = 0.72 + b_var * 0.15 + grain * 0.10
		return _make_std_mat(img, hts, sz, sz, 0.74, 0.0, 0.34, 3.0)

	elif mat_key == "zagros_earth":
		# Dark arid Zagros foothill soil with pebbles & dry cracks
		for y in range(sz):
			for x in range(sz):
				var n1: float = _hash(x / 2, y / 2, 31)
				var n2: float = _hash(x, y, 47)
				var pebble: bool = n2 > 0.93
				var crack: bool = n1 < 0.14 and n2 < 0.35
				var c := Color(0.18 + n1 * 0.07, 0.14 + n1 * 0.05, 0.105 + n1 * 0.04)
				if pebble:
					c = Color(0.28, 0.24, 0.19)
					hts[y * sz + x] = 0.92
				elif crack:
					c = Color(0.07, 0.055, 0.045)
					hts[y * sz + x] = 0.15
				else:
					c = c * (0.88 + n2 * 0.22)
					hts[y * sz + x] = 0.45 + n1 * 0.25 + n2 * 0.15
				img.set_pixel(x, y, c)
		return _make_std_mat(img, hts, sz, sz, 0.94, 0.0, 0.28, 2.2)

	elif mat_key == "mudbrick_wall":
		# Sun-baked Achaemenid mudbrick courses with warm oxidized clay tones
		for y in range(sz):
			var row: int = y / 4
			var off_x: int = 4 if (row % 2 == 1) else 0
			for x in range(sz):
				var lx: int = (x + off_x) % 8
				var ly: int = y % 4
				var b_var: float = _hash(((x + off_x) % sz) / 8, row, 61)
				var grain: float = _hash(x, y, 73)
				var mortar: bool = (ly == 0 or lx == 0)
				if mortar:
					img.set_pixel(x, y, Color(0.16, 0.115, 0.085))
					hts[y * sz + x] = 0.20
				else:
					var c := Color(0.36 + b_var * 0.09, 0.25 + b_var * 0.06, 0.17 + b_var * 0.04)
					c = c * (0.90 + grain * 0.18)
					img.set_pixel(x, y, c)
					hts[y * sz + x] = 0.70 + grain * 0.20
		return _make_std_mat(img, hts, sz, sz, 0.88, 0.0, 0.42, 2.8)

	elif mat_key == "carved_limestone":
		# Monumental carved Persepolis limestone masonry for archive, columns & gatehouse
		for y in range(sz):
			var row: int = y / 8
			var off_x: int = 8 if (row % 2 == 1) else 0
			for x in range(sz):
				var lx: int = (x + off_x) % 16
				var ly: int = y % 8
				var b_var: float = _hash(((x + off_x) % sz) / 16, row, 89)
				var grain: float = _hash(x, y, 97)
				if ly == 0 or lx == 0:
					img.set_pixel(x, y, Color(0.14, 0.125, 0.11))
					hts[y * sz + x] = 0.15
				else:
					var c := Color(0.42 + b_var * 0.08, 0.37 + b_var * 0.07, 0.30 + b_var * 0.06)
					c = c * (0.92 + grain * 0.14)
					img.set_pixel(x, y, c)
					hts[y * sz + x] = 0.78 + grain * 0.14
		return _make_std_mat(img, hts, sz, sz, 0.68, 0.0, 0.42, 2.8)

	elif mat_key == "dark_basalt":
		# Ancient cracked obsidian-basalt for the Black Stone Sanctuary
		for y in range(sz):
			for x in range(sz):
				var n: float = _hash(x, y, 107)
				var vein: bool = ((x + y * 2) % 19 == 0) and n > 0.55
				if vein:
					img.set_pixel(x, y, Color(0.28, 0.12, 0.08))
					hts[y * sz + x] = 0.12
				else:
					var v: float = 0.09 + n * 0.06
					img.set_pixel(x, y, Color(v * 0.95, v * 0.92, v * 1.12))
					hts[y * sz + x] = 0.65 + n * 0.25
		return _make_std_mat(img, hts, sz, sz, 0.44, 0.18, 0.45, 3.2)

	elif mat_key == "qanat_water":
		# Deep dark turquoise-obsidian Qanat water with subtle pixel ripples
		for y in range(sz):
			for x in range(sz):
				var wave: float = sin(float(x) * 0.4 + float(y) * 0.25) * 0.5 + 0.5
				var n: float = _hash(x, y, 131)
				var c := Color(0.05 + wave * 0.05, 0.17 + wave * 0.09, 0.20 + wave * 0.10)
				if n > 0.90:
					c = c.lightened(0.22)
				img.set_pixel(x, y, c)
				hts[y * sz + x] = 0.4 + wave * 0.35
		return _make_std_mat(img, hts, sz, sz, 0.14, 0.12, 0.40, 1.4, Color(0.05, 0.20, 0.24), 0.18)

	elif mat_key == "cedar_timber":
		# Smoked dark cedar wood planks for doors, beams & market frames
		for y in range(sz):
			for x in range(sz):
				var plank: bool = (x % 8 == 0)
				var grain: float = _hash(x, y / 2, 151)
				if plank:
					img.set_pixel(x, y, Color(0.08, 0.05, 0.03))
					hts[y * sz + x] = 0.18
				else:
					var c := Color(0.22 + grain * 0.07, 0.13 + grain * 0.05, 0.07 + grain * 0.03)
					img.set_pixel(x, y, c)
					hts[y * sz + x] = 0.68 + grain * 0.20
		return _make_std_mat(img, hts, sz, sz, 0.80, 0.0, 0.55, 2.4)

	elif mat_key == "crimson_cloth":
		# Deep Achaemenid royal crimson & ochre woven bazaar canopy
		for y in range(sz):
			for x in range(sz):
				var stripe: bool = ((x / 4) % 2 == 0)
				var weave: float = _hash(x, y, 173) * 0.14
				var c: Color = Color(0.46, 0.10, 0.09) if stripe else Color(0.32, 0.18, 0.10)
				img.set_pixel(x, y, c * (0.92 + weave))
				hts[y * sz + x] = 0.55 + weave
		return _make_std_mat(img, hts, sz, sz, 0.86, 0.0, 0.55, 1.6)

	elif mat_key == "bronze_metal":
		# Aged forged bronze for fire braziers & architectural trim
		for y in range(sz):
			for x in range(sz):
				var n: float = _hash(x, y, 191)
				img.set_pixel(x, y, Color(0.36 + n * 0.08, 0.25 + n * 0.06, 0.14 + n * 0.04))
				hts[y * sz + x] = 0.65 + n * 0.20
		return _make_std_mat(img, hts, sz, sz, 0.42, 0.68, 0.60, 1.8)

	elif mat_key == "cypress_foliage":
		# Deep emerald-olive Persian cypress pixel foliage
		for y in range(sz):
			for x in range(sz):
				var n: float = _hash(x, y, 211)
				var c := Color(0.08 + n * 0.05, 0.18 + n * 0.09, 0.10 + n * 0.04)
				img.set_pixel(x, y, c)
				hts[y * sz + x] = 0.30 + n * 0.60
		return _make_std_mat(img, hts, sz, sz, 0.90, 0.0, 0.65, 3.0)

	elif mat_key == "ember_glow":
		for y in range(sz):
			for x in range(sz):
				var n: float = _hash(x, y, 223)
				img.set_pixel(x, y, Color(1.0, 0.56 + n * 0.28, 0.14))
				hts[y * sz + x] = 0.8
		return _make_std_mat(img, hts, sz, sz, 0.3, 0.0, 1.0, 0.5, Color(1.0, 0.48, 0.10), 2.8)

	# Default fallback dark stone
	for i in range(sz * sz):
		img.set_pixel(i % sz, i / sz, Color(0.22, 0.20, 0.19))
		hts[i] = 0.5
	return _make_std_mat(img, hts, sz, sz, 0.82, 0.0, 0.40, 2.0)
