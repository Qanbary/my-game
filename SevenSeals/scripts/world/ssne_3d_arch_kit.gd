class_name SSNE3DArchKit
extends RefCounted
const ART_BIBLE = preload("res://scripts/world/ssne_art_bible.gd")
## Seven Seals — Master Visual Reset: Modular 3D Achaemenid Pixel-Art Architectural & Storytelling Kit
## - Articulated 3D structures, stepped Persepolis crenelations, fluted columns, multi-layered braziers
## - Modular ground transitions (layered stone/gravel/road pads with beveled kerbs & wear decals)
## - Environmental storytelling props: caravan carts, Royal Road milestones, garden terraces,
##   scribe clay-tablet racks, water troughs, market carpets, amphora clusters, broken columns
## - Restrained SSNEArtBible-colored contextual ground beacons.

static func add_box(parent: Node3D, pos: Vector3, sz: Vector3, mat_key: String, with_collision: bool = true, rot_y_deg: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = SSNE3DPixelMaterials.get_material(mat_key)
	mi.position = pos
	mi.rotation_degrees.y = rot_y_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)

	if with_collision:
		var body := StaticBody3D.new()
		body.position = pos
		body.rotation_degrees.y = rot_y_deg
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = sz
		col.shape = shape
		body.add_child(col)
		parent.add_child(body)
	return mi


static func add_cylinder(parent: Node3D, pos: Vector3, rad_top: float, rad_bot: float, height: float, mat_key: String, with_collision: bool = true, segs: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rad_top
	cm.bottom_radius = rad_bot
	cm.height = height
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = SSNE3DPixelMaterials.get_material(mat_key)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)

	if with_collision:
		var body := StaticBody3D.new()
		body.position = pos
		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = maxf(rad_top, rad_bot)
		shape.height = height
		col.shape = shape
		body.add_child(col)
		parent.add_child(body)
	return mi


# Layered ground pad with optional beveled stone kerb & subtle edge transitions (breaks grid repetition!)
static func build_ground_patch(parent: Node3D, pos: Vector3, size_xz: Vector2, mat_key: String, y_top: float = 0.04, with_kerb: bool = false, kerb_mat: String = "carved_limestone") -> void:
	var h: float = maxf(0.03, y_top)
	var pad := add_box(parent, Vector3(pos.x, y_top - h * 0.5, pos.z), Vector3(size_xz.x, h, size_xz.y), mat_key, false)
	pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if with_kerb:
		var kw: float = 0.36
		var kh: float = y_top + 0.045
		var ew_len: float = maxf(0.1, size_xz.y - kw)
		add_box(parent, Vector3(pos.x, kh * 0.5, pos.z - size_xz.y * 0.5), Vector3(size_xz.x + kw, kh, kw), kerb_mat, false)
		add_box(parent, Vector3(pos.x, kh * 0.5, pos.z + size_xz.y * 0.5), Vector3(size_xz.x + kw, kh, kw), kerb_mat, false)
		add_box(parent, Vector3(pos.x - size_xz.x * 0.5, kh * 0.5, pos.z), Vector3(kw, kh, ew_len), kerb_mat, false)
		add_box(parent, Vector3(pos.x + size_xz.x * 0.5, kh * 0.5, pos.z), Vector3(kw, kh, ew_len), kerb_mat, false)


# Subtle scattered stone/dust/gravel ground decals to break large flat planes
static func add_ground_wear_stones(parent: Node3D, center: Vector3, count: int, spread_xz: Vector2, mat_key: String = "carved_limestone", seed_val: int = 11) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for _i in range(count):
		var px: float = center.x + rng.randf_range(-spread_xz.x, spread_xz.x)
		var pz: float = center.z + rng.randf_range(-spread_xz.y, spread_xz.y)
		var sx: float = rng.randf_range(0.38, 1.05)
		var sz: float = rng.randf_range(0.32, 0.90)
		var rot: float = rng.randf_range(-28.0, 28.0)
		var slab := add_box(parent, Vector3(px, 0.035, pz), Vector3(sx, 0.04, sz), mat_key, false, rot)
		slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# Restrained ground-hugging contextual interaction ring (colored strictly by SSNEArtBible)
static func build_contextual_beacon(parent: Node3D, pos: Vector3, col: Color, radius: float = 0.95) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = radius * 0.88
	tm.outer_radius = radius
	tm.rings = 20
	tm.ring_segments = 8
	ring.mesh = tm
	ring.position = Vector3(pos.x, maxf(pos.y + 0.025, 0.056), pos.z)
	ring.scale = Vector3(1.0, 0.08, 1.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(col.r, col.g, col.b, 0.56)
	rmat.emission_enabled = true
	rmat.emission = col
	rmat.emission_energy_multiplier = 1.25
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = rmat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ring)
	return ring


# Stepped Persepolis Crenelation Row
static func add_merlon_row(parent: Node3D, start_pos: Vector3, dir_vec: Vector3, count: int, spacing: float, mat_key: String = "carved_limestone") -> void:
	for i in range(count):
		var p: Vector3 = start_pos + dir_vec * (float(i) * spacing)
		add_box(parent, p + Vector3(0.0, 0.14, 0.0), Vector3(0.54, 0.28, 0.26), mat_key, false)
		add_box(parent, p + Vector3(0.0, 0.38, 0.0), Vector3(0.32, 0.22, 0.24), mat_key, false)


static func build_achaemenid_column(parent: Node3D, pos: Vector3, height: float = 3.8) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	add_box(root, Vector3(0.0, 0.16, 0.0), Vector3(1.26, 0.32, 1.26), "carved_limestone", true)
	add_box(root, Vector3(0.0, 0.40, 0.0), Vector3(0.96, 0.18, 0.96), "carved_limestone", false)
	add_cylinder(root, Vector3(0.0, 0.56, 0.0), 0.42, 0.48, 0.18, "carved_limestone", false, 12)
	add_cylinder(root, Vector3(0.0, 0.65 + height * 0.5, 0.0), 0.31, 0.36, height, "column_fluted", false, 14)
	var top_y: float = 0.65 + height
	add_cylinder(root, Vector3(0.0, top_y + 0.12, 0.0), 0.44, 0.33, 0.24, "lapis_frieze", false, 12)
	add_box(root, Vector3(0.0, top_y + 0.38, 0.0), Vector3(1.36, 0.30, 0.72), "carved_limestone", false)
	add_box(root, Vector3(-0.56, top_y + 0.60, 0.0), Vector3(0.28, 0.22, 0.64), "carved_limestone", false)
	add_box(root, Vector3(0.56, top_y + 0.60, 0.0), Vector3(0.28, 0.22, 0.64), "carved_limestone", false)


static func build_broken_column(parent: Node3D, pos: Vector3, rot_y_deg: float = 18.0) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root)
	add_box(root, Vector3(0.0, 0.16, 0.0), Vector3(1.22, 0.32, 1.22), "limestone_ruined", true)
	add_cylinder(root, Vector3(0.0, 0.85, 0.0), 0.34, 0.38, 1.12, "column_fluted", false, 12)
	var fallen := add_cylinder(root, Vector3(1.45, 0.34, 0.35), 0.33, 0.35, 1.65, "column_fluted", true, 12)
	fallen.rotation_degrees.z = 86.0
	fallen.rotation_degrees.y = 22.0


static func build_fire_brazier(parent: Node3D, world_root: Node3D, pos: Vector3, fire_lights: Array, embers: Array, energy: float = 2.0, light_range: float = 11.5) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	add_box(root, Vector3(0.0, 0.12, 0.0), Vector3(0.96, 0.24, 0.96), "carved_limestone", true)
	add_box(root, Vector3(0.0, 0.52, 0.0), Vector3(0.68, 0.58, 0.68), "carved_limestone", false)
	add_cylinder(root, Vector3(0.0, 0.96, 0.0), 0.58, 0.32, 0.30, "bronze_metal", false, 10)
	add_cylinder(root, Vector3(0.0, 1.12, 0.0), 0.62, 0.56, 0.08, "bronze_metal", false, 10)

	var flame_group := Node3D.new()
	flame_group.position = Vector3(0.0, 1.15, 0.0)
	root.add_child(flame_group)

	var f_outer := add_cylinder(flame_group, Vector3(0.0, 0.34, 0.0), 0.04, 0.32, 0.70, "flame_outer", false, 6)
	f_outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var f_mid := add_cylinder(flame_group, Vector3(0.04, 0.28, -0.02), 0.03, 0.22, 0.54, "flame_mid", false, 6)
	f_mid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var f_core := add_cylinder(flame_group, Vector3(-0.02, 0.20, 0.02), 0.02, 0.13, 0.36, "flame_core", false, 6)
	f_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 1.95, 0.0)
	light.light_color = Color(1.0, 0.54, 0.22)
	light.light_energy = energy
	light.omni_range = light_range
	light.omni_attenuation = 1.45
	light.shadow_enabled = false
	root.add_child(light)

	var ph: float = float(fire_lights.size()) * 1.93 + 0.4
	fire_lights.append({
		"light": light,
		"flame": flame_group,
		"base_e": energy,
		"phase": ph,
	})

	for _i in range(5):
		var em := MeshInstance3D.new()
		var eb := BoxMesh.new()
		eb.size = Vector3(0.075, 0.075, 0.075)
		em.mesh = eb
		em.material_override = SSNE3DPixelMaterials.get_material("flame_core")
		em.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world_root.add_child(em)
		embers.append({
			"mesh": em,
			"origin": pos + Vector3(0.0, 1.42, 0.0),
			"rise": randf_range(0.0, 1.0),
			"speed": randf_range(0.24, 0.48),
			"phase": randf_range(0.0, TAU),
		})


static func build_black_stone_sanctuary(parent: Node3D, world_root: Node3D, pos: Vector3, fire_lights: Array, embers: Array) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	add_box(root, Vector3(0.0, 0.14, 0.0), Vector3(6.8, 0.28, 5.0), "carved_limestone", false)
	add_box(root, Vector3(0.0, 0.38, 0.0), Vector3(5.0, 0.22, 3.5), "dark_basalt", false)
	add_box(root, Vector3(0.0, 0.58, 0.0), Vector3(3.2, 0.18, 2.2), "dark_basalt", false)

	add_box(root, Vector3(0.0, 1.95, 0.0), Vector3(1.36, 2.65, 0.90), "dark_basalt", true)
	add_box(root, Vector3(0.0, 3.42, 0.0), Vector3(1.04, 0.36, 0.72), "dark_basalt", false)
	add_box(root, Vector3(0.0, 3.70, 0.0), Vector3(0.68, 0.22, 0.52), "dark_basalt", false)

	for i in range(7):
		var lx: float = -0.42 + float(i) * 0.14
		var lh: float = 0.85 + 0.35 * sin(float(i) * 1.1)
		var slit := add_box(root, Vector3(lx, 2.05, 0.46), Vector3(0.045, lh, 0.04), "flame_mid", false)
		slit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	build_fire_brazier(parent, world_root, pos + Vector3(-2.65, 0.28, 1.45), fire_lights, embers, 2.1, 12.0)
	build_fire_brazier(parent, world_root, pos + Vector3(2.65, 0.28, 1.45), fire_lights, embers, 2.1, 12.0)
	build_contextual_beacon(parent, pos + Vector3(0.0, 0.04, 2.75), ART_BIBLE.COL_QUEST_OBJECTIVE, 1.15)


static func build_courtyard_house(parent: Node3D, pos: Vector3, rot_y_deg: float, weathered: bool = false) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root)

	var wall_m: String = "weathered_mudbrick" if weathered else "mudbrick_wall"
	add_box(root, Vector3(0.0, 1.85, 0.0), Vector3(6.4, 3.7, 5.2), wall_m, true)
	add_box(root, Vector3(-1.5, 4.35, -0.7), Vector3(3.0, 1.35, 3.1), wall_m, false)
	add_box(root, Vector3(0.0, 0.22, 0.0), Vector3(6.65, 0.44, 5.45), "carved_limestone", false)
	add_merlon_row(root, Vector3(-2.6, 3.72, 2.48), Vector3(1.0, 0.0, 0.0), 6, 1.04, wall_m)

	add_box(root, Vector3(0.7, 1.10, 2.62), Vector3(1.30, 2.15, 0.16), "cedar_timber", false)
	add_box(root, Vector3(0.7, 2.28, 2.68), Vector3(1.72, 0.24, 0.28), "cedar_timber", false)
	add_box(root, Vector3(0.7, 0.10, 2.85), Vector3(1.65, 0.20, 0.55), "carved_limestone", false)

	for rx in [-2.4, -1.2, 0.0, 1.2, 2.4]:
		add_box(root, Vector3(rx, 3.38, 2.74), Vector3(0.18, 0.18, 0.54), "cedar_timber", false)

	add_box(root, Vector3(-1.55, 2.15, 2.63), Vector3(0.86, 0.92, 0.14), "cedar_timber", false)
	var win := add_box(root, Vector3(-1.55, 2.15, 2.68), Vector3(0.56, 0.62, 0.08), "flame_mid", false)
	win.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	add_cylinder(root, Vector3(1.85, 0.42, 2.95), 0.16, 0.28, 0.78, "terracotta_pot", false, 8)
	add_cylinder(root, Vector3(2.30, 0.34, 2.85), 0.12, 0.22, 0.62, "terracotta_pot", false, 8)


static func build_kiln_smithy(parent: Node3D, world_root: Node3D, pos: Vector3, fire_lights: Array, embers: Array) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	add_box(root, Vector3(-1.3, 0.20, 0.0), Vector3(5.2, 0.40, 4.8), "carved_limestone", false)
	add_box(root, Vector3(-1.3, 1.75, 0.0), Vector3(4.8, 3.1, 4.4), "weathered_mudbrick", true)
	add_merlon_row(root, Vector3(-3.2, 3.32, 2.08), Vector3(1.0, 0.0, 0.0), 4, 1.25, "weathered_mudbrick")

	add_cylinder(root, Vector3(2.15, 1.45, 0.15), 1.18, 1.62, 2.9, "mudbrick_wall", true, 12)
	add_cylinder(root, Vector3(2.15, 3.30, 0.15), 0.62, 1.05, 0.92, "carved_limestone", false, 12)
	add_cylinder(root, Vector3(2.15, 3.92, 0.15), 0.46, 0.58, 0.42, "carved_limestone", false, 10)
	var mouth := add_box(root, Vector3(2.15, 0.76, 1.56), Vector3(0.92, 0.96, 0.26), "flame_outer", false)
	mouth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mouth_core := add_box(root, Vector3(2.15, 0.68, 1.66), Vector3(0.56, 0.56, 0.12), "flame_core", false)
	mouth_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	add_box(root, Vector3(-0.6, 0.42, 2.9), Vector3(0.85, 0.72, 0.52), "bronze_metal", true)
	add_cylinder(root, Vector3(-1.7, 0.40, 2.95), 0.18, 0.28, 0.74, "terracotta_pot", false, 8)
	# Quenching water trough beside smithy anvil
	build_water_trough(root, Vector3(-2.8, 0.0, 2.85), 0.0)

	build_fire_brazier(parent, world_root, pos + Vector3(2.15, 0.0, 2.55), fire_lights, embers, 2.2, 12.0)


static func build_scribe_archive(parent: Node3D, pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	add_box(root, Vector3(0.0, 0.18, 0.0), Vector3(8.4, 0.36, 6.8), "carved_limestone", false)
	add_box(root, Vector3(0.0, 0.44, -0.2), Vector3(7.6, 0.20, 6.0), "carved_limestone", false)
	add_box(root, Vector3(0.0, 2.75, -0.7), Vector3(7.0, 4.45, 4.5), "carved_limestone", true)
	add_box(root, Vector3(0.0, 4.65, 0.6), Vector3(7.4, 0.48, 4.2), "lapis_frieze", false)
	add_box(root, Vector3(0.0, 5.05, 0.6), Vector3(7.6, 0.34, 4.4), "carved_limestone", false)
	add_merlon_row(root, Vector3(-3.2, 5.22, 2.68), Vector3(1.0, 0.0, 0.0), 7, 1.06, "carved_limestone")

	build_achaemenid_column(root, Vector3(-2.35, 0.54, 2.25), 3.35)
	build_achaemenid_column(root, Vector3(2.35, 0.54, 2.25), 3.35)
	add_box(root, Vector3(0.0, 1.75, 1.58), Vector3(1.85, 2.65, 0.22), "cedar_timber", false)
	# Clay-tablet archive rack flanking the portico
	build_archive_tablet_rack(root, Vector3(-3.4, 0.36, 2.4), 0.0)


static func build_bazaar_stall(parent: Node3D, pos: Vector3, use_lapis: bool = false) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	for cx in [-1.6, 1.6]:
		for cz in [-1.05, 1.05]:
			add_box(root, Vector3(cx, 1.40, cz), Vector3(0.18, 2.8, 0.18), "cedar_timber", false)
	var canopy := add_box(root, Vector3(0.0, 2.88, 0.0), Vector3(3.85, 0.18, 2.75), "lapis_cloth" if use_lapis else "crimson_cloth", false)
	canopy.rotation_degrees.x = 13.0
	add_box(root, Vector3(0.0, 0.52, 0.0), Vector3(3.0, 1.04, 1.25), "cedar_timber", true)
	add_cylinder(root, Vector3(-0.85, 1.28, 0.0), 0.14, 0.22, 0.52, "terracotta_pot", false, 8)
	add_cylinder(root, Vector3(-0.35, 1.22, 0.15), 0.12, 0.18, 0.38, "aged_copper", false, 8)
	add_box(root, Vector3(0.65, 1.18, 0.0), Vector3(0.95, 0.28, 0.68), "crimson_cloth" if use_lapis else "lapis_cloth", false)
	# Persian woven carpet laid out in front of the stall
	var rug := add_box(root, Vector3(0.0, 0.025, 1.35), Vector3(2.8, 0.03, 1.5), "lapis_cloth" if use_lapis else "crimson_cloth", false)
	rug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func build_east_gatehouse(parent: Node3D, world_root: Node3D, pos: Vector3, fire_lights: Array, embers: Array) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	add_box(root, Vector3(0.0, 3.0, -4.6), Vector3(3.8, 6.0, 3.8), "carved_limestone", true)
	add_box(root, Vector3(0.0, 3.0, 4.6), Vector3(3.8, 6.0, 3.8), "carved_limestone", true)
	add_box(root, Vector3(0.0, 5.75, -4.6), Vector3(4.0, 0.42, 4.0), "lapis_frieze", false)
	add_box(root, Vector3(0.0, 5.75, 4.6), Vector3(4.0, 0.42, 4.0), "lapis_frieze", false)
	add_merlon_row(root, Vector3(-1.4, 6.0, -2.85), Vector3(1.0, 0.0, 0.0), 3, 1.4, "carved_limestone")
	add_merlon_row(root, Vector3(-1.4, 6.0, 6.35), Vector3(1.0, 0.0, 0.0), 3, 1.4, "carved_limestone")
	add_box(root, Vector3(0.0, 4.85, 0.0), Vector3(3.3, 1.55, 5.6), "mudbrick_wall", false)
	add_box(root, Vector3(0.0, 5.68, 0.0), Vector3(3.5, 0.32, 5.6), "lapis_frieze", false)
	add_box(root, Vector3(0.9, 1.85, -2.55), Vector3(1.85, 3.7, 0.24), "cedar_timber", false)
	add_box(root, Vector3(0.9, 1.85, 2.55), Vector3(1.85, 3.7, 0.24), "cedar_timber", false)

	build_fire_brazier(parent, world_root, pos + Vector3(-2.5, 0.0, -2.65), fire_lights, embers, 2.0, 11.5)
	build_fire_brazier(parent, world_root, pos + Vector3(-2.5, 0.0, 2.65), fire_lights, embers, 2.0, 11.5)


static func build_stone_well(parent: Node3D, pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	add_cylinder(root, Vector3(0.0, 0.48, 0.0), 0.92, 0.98, 0.96, "carved_limestone", true, 10)
	add_cylinder(root, Vector3(0.0, 0.88, 0.0), 0.68, 0.68, 0.14, "qanat_water", false, 10)
	add_box(root, Vector3(-0.82, 1.55, 0.0), Vector3(0.16, 2.15, 0.16), "cedar_timber", false)
	add_box(root, Vector3(0.82, 1.55, 0.0), Vector3(0.16, 2.15, 0.16), "cedar_timber", false)
	add_box(root, Vector3(0.0, 2.62, 0.0), Vector3(2.15, 0.20, 1.25), "cedar_timber", false)


static func build_water_trough(parent: Node3D, pos: Vector3, rot_y_deg: float = 0.0) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root)
	add_box(root, Vector3(0.0, 0.34, 0.0), Vector3(1.65, 0.68, 0.85), "carved_limestone", true)
	add_box(root, Vector3(0.0, 0.64, 0.0), Vector3(1.32, 0.10, 0.56), "qanat_water", false)


static func build_archive_tablet_rack(parent: Node3D, pos: Vector3, rot_y_deg: float = 0.0) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root)
	add_box(root, Vector3(-0.62, 0.72, 0.0), Vector3(0.14, 1.44, 0.44), "cedar_timber", false)
	add_box(root, Vector3(0.62, 0.72, 0.0), Vector3(0.14, 1.44, 0.44), "cedar_timber", false)
	for sy in [0.42, 0.86, 1.28]:
		add_box(root, Vector3(0.0, sy, 0.0), Vector3(1.32, 0.10, 0.40), "cedar_timber", false)
		add_box(root, Vector3(-0.26, sy + 0.14, 0.0), Vector3(0.36, 0.18, 0.24), "terracotta_pot", false)
		add_box(root, Vector3(0.24, sy + 0.14, 0.0), Vector3(0.38, 0.18, 0.24), "carved_limestone", false)


static func build_milestone_stele(parent: Node3D, pos: Vector3, rot_y_deg: float = 0.0) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root)
	add_box(root, Vector3(0.0, 0.16, 0.0), Vector3(0.95, 0.32, 0.75), "carved_limestone", true)
	add_box(root, Vector3(0.0, 1.02, 0.0), Vector3(0.56, 1.45, 0.36), "carved_limestone", false)
	add_box(root, Vector3(0.0, 1.38, 0.0), Vector3(0.60, 0.22, 0.40), "lapis_frieze", false)


static func build_caravan_cart(parent: Node3D, pos: Vector3, rot_y_deg: float = 0.0, broken: bool = false) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root)
	var bed := add_box(root, Vector3(0.0, 0.68 if not broken else 0.52, 0.0), Vector3(2.45, 0.26, 1.38), "cedar_timber", true)
	if broken:
		bed.rotation_degrees.z = 11.0
	add_box(root, Vector3(0.0, 0.96, -0.64), Vector3(2.40, 0.42, 0.12), "cedar_timber", false)
	add_box(root, Vector3(0.0, 0.96, 0.64), Vector3(2.40, 0.42, 0.12), "cedar_timber", false)
	# Cargo amphorae & cloth bundles
	add_cylinder(root, Vector3(-0.55, 1.15, 0.0), 0.16, 0.24, 0.62, "terracotta_pot", false, 8)
	add_box(root, Vector3(0.45, 1.06, 0.0), Vector3(0.95, 0.48, 0.85), "ivory_cloth", false)
	# Wheels
	var w1 := add_cylinder(root, Vector3(0.0, 0.46, 0.78), 0.46, 0.46, 0.14, "cedar_timber", false, 10)
	w1.rotation_degrees.x = 90.0
	var w2 := add_cylinder(root, Vector3(0.0 if not broken else 1.25, 0.46 if not broken else 0.10, -0.78 if not broken else -1.15), 0.46, 0.46, 0.14, "cedar_timber", false, 10)
	if not broken:
		w2.rotation_degrees.x = 90.0


static func build_crate_amphora_cluster(parent: Node3D, pos: Vector3, rot_y_deg: float = 0.0) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root)
	add_box(root, Vector3(0.0, 0.40, 0.0), Vector3(0.86, 0.80, 0.86), "cedar_timber", true)
	add_box(root, Vector3(0.88, 0.30, 0.18), Vector3(0.68, 0.60, 0.68), "cedar_timber", false, 14.0)
	add_cylinder(root, Vector3(-0.68, 0.42, 0.32), 0.16, 0.25, 0.82, "terracotta_pot", false, 8)
	add_cylinder(root, Vector3(-0.34, 0.32, 0.72), 0.13, 0.20, 0.62, "aged_copper", false, 8)


static func build_garden_terrace(parent: Node3D, pos: Vector3, size_xz: Vector2) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	add_box(root, Vector3(0.0, 0.14, 0.0), Vector3(size_xz.x, 0.28, size_xz.y), "carved_limestone", false)
	add_box(root, Vector3(0.0, 0.26, 0.0), Vector3(size_xz.x - 0.55, 0.10, size_xz.y - 0.55), "garden_soil", false)
	# Turquoise glazed water-channel inlay strip
	add_box(root, Vector3(0.0, 0.29, 0.0), Vector3(size_xz.x - 0.75, 0.06, 0.32), "turquoise_tile", false)


static func build_cypress(parent: Node3D, pos: Vector3, sc: float = 1.0) -> void:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3(sc, sc, sc)
	parent.add_child(root)
	add_cylinder(root, Vector3(0.0, 0.85, 0.0), 0.18, 0.26, 1.7, "cedar_timber", true, 8)
	add_cylinder(root, Vector3(0.0, 2.45, 0.0), 0.74, 1.12, 1.9, "cypress_foliage", false, 8)
	add_cylinder(root, Vector3(0.0, 4.00, 0.0), 0.44, 0.80, 1.75, "cypress_foliage", false, 8)
	add_cylinder(root, Vector3(0.0, 5.35, 0.0), 0.06, 0.46, 1.35, "cypress_foliage", false, 8)


static func build_pomegranate_shrub(parent: Node3D, pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	add_cylinder(root, Vector3(0.0, 0.35, 0.0), 0.10, 0.14, 0.7, "cedar_timber", false, 6)
	add_box(root, Vector3(0.0, 0.92, 0.0), Vector3(1.15, 0.85, 1.15), "pomegranate_foliage", false, 22.0)
	add_box(root, Vector3(0.32, 0.72, 0.25), Vector3(0.75, 0.62, 0.75), "pomegranate_foliage", false, -18.0)


static func build_zagros_boulder(parent: Node3D, pos: Vector3, sc: float = 1.0) -> void:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3(sc, sc, sc)
	parent.add_child(root)
	add_box(root, Vector3(0.0, 0.45, 0.0), Vector3(1.65, 0.95, 1.35), "zagros_earth", true, 24.0)
	add_box(root, Vector3(0.35, 0.75, -0.15), Vector3(0.95, 0.75, 0.88), "carved_limestone", false, -15.0)
