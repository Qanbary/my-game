class_name SSNE3DArchKit
extends RefCounted
## Seven Seals — Phase 2: Modular 3D Achaemenid Pixel-Art Architectural Kit
## Builds richly articulated 3D structures, stepped Persepolis crenelations (merlons),
## fluted columns with double-bull/horned capitals, multi-layered organic fire braziers,
## courtyard walls, bazaar stalls with amphorae & carpets, and Zagros foliage.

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


# Stepped Persepolis Crenelation Row (کنگره‌های پلکانی هخامنشی)
static func add_merlon_row(parent: Node3D, start_pos: Vector3, dir_vec: Vector3, count: int, spacing: float, mat_key: String = "carved_limestone") -> void:
	for i in range(count):
		var p: Vector3 = start_pos + dir_vec * (float(i) * spacing)
		add_box(parent, p + Vector3(0.0, 0.14, 0.0), Vector3(0.54, 0.28, 0.26), mat_key, false)
		add_box(parent, p + Vector3(0.0, 0.38, 0.0), Vector3(0.32, 0.22, 0.24), mat_key, false)


static func build_achaemenid_column(parent: Node3D, pos: Vector3, height: float = 3.8) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	# Double-stepped Persepolis stone plinth + torus base
	add_box(root, Vector3(0.0, 0.16, 0.0), Vector3(1.26, 0.32, 1.26), "carved_limestone", true)
	add_box(root, Vector3(0.0, 0.40, 0.0), Vector3(0.96, 0.18, 0.96), "carved_limestone", false)
	add_cylinder(root, Vector3(0.0, 0.56, 0.0), 0.42, 0.48, 0.18, "carved_limestone", false, 12)
	# Vertical fluted shaft (uses dedicated column_fluted material!)
	add_cylinder(root, Vector3(0.0, 0.65 + height * 0.5, 0.0), 0.31, 0.36, height, "column_fluted", false, 14)
	# Sculpted Achaemenid double-horned/bull capital + lapis collar
	var top_y: float = 0.65 + height
	add_cylinder(root, Vector3(0.0, top_y + 0.12, 0.0), 0.44, 0.33, 0.24, "lapis_frieze", false, 12)
	add_box(root, Vector3(0.0, top_y + 0.38, 0.0), Vector3(1.36, 0.30, 0.72), "carved_limestone", false)
	add_box(root, Vector3(-0.56, top_y + 0.60, 0.0), Vector3(0.28, 0.22, 0.64), "carved_limestone", false)
	add_box(root, Vector3(0.56, top_y + 0.60, 0.0), Vector3(0.28, 0.22, 0.64), "carved_limestone", false)


static func build_fire_brazier(parent: Node3D, world_root: Node3D, pos: Vector3, fire_lights: Array, embers: Array, energy: float = 2.4, light_range: float = 12.5) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	# Stepped carved stone pedestal + bronze tripod bowl
	add_box(root, Vector3(0.0, 0.12, 0.0), Vector3(0.96, 0.24, 0.96), "carved_limestone", true)
	add_box(root, Vector3(0.0, 0.52, 0.0), Vector3(0.68, 0.58, 0.68), "carved_limestone", false)
	add_cylinder(root, Vector3(0.0, 0.96, 0.0), 0.58, 0.32, 0.30, "bronze_metal", false, 10)
	add_cylinder(root, Vector3(0.0, 1.12, 0.0), 0.62, 0.56, 0.08, "bronze_metal", false, 10)

	# Multi-layered Organic 3D Pixel Flame Cluster (3 nested tapered cones — NO blocky yellow cube!)
	var flame_group := Node3D.new()
	flame_group.position = Vector3(0.0, 1.15, 0.0)
	root.add_child(flame_group)

	var f_outer := add_cylinder(flame_group, Vector3(0.0, 0.36, 0.0), 0.04, 0.34, 0.74, "flame_outer", false, 6)
	f_outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var f_mid := add_cylinder(flame_group, Vector3(0.04, 0.30, -0.02), 0.03, 0.24, 0.58, "flame_mid", false, 6)
	f_mid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var f_core := add_cylinder(flame_group, Vector3(-0.02, 0.22, 0.02), 0.02, 0.14, 0.38, "flame_core", false, 6)
	f_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 1.95, 0.0)
	light.light_color = Color(1.0, 0.46, 0.13)
	light.light_energy = energy
	light.omni_range = light_range
	light.omni_attenuation = 1.38
	light.shadow_enabled = false
	root.add_child(light)

	var ph: float = float(fire_lights.size()) * 1.93 + 0.4
	fire_lights.append({
		"light": light,
		"flame": flame_group,
		"base_e": energy,
		"phase": ph,
	})

	for i in range(6):
		var em := MeshInstance3D.new()
		var eb := BoxMesh.new()
		eb.size = Vector3(0.08, 0.08, 0.08)
		em.mesh = eb
		em.material_override = SSNE3DPixelMaterials.get_material("flame_core")
		em.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world_root.add_child(em)
		embers.append({
			"mesh": em,
			"origin": pos + Vector3(0.0, 1.42, 0.0),
			"rise": randf_range(0.0, 1.0),
			"speed": randf_range(0.26, 0.54),
			"phase": randf_range(0.0, TAU),
		})


static func build_black_stone_sanctuary(parent: Node3D, world_root: Node3D, pos: Vector3, fire_lights: Array, embers: Array) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	# 3-Tiered Monumental Sanctuary Dais
	add_box(root, Vector3(0.0, 0.14, 0.0), Vector3(6.6, 0.28, 4.8), "carved_limestone", false)
	add_box(root, Vector3(0.0, 0.38, 0.0), Vector3(5.0, 0.22, 3.5), "dark_basalt", false)
	add_box(root, Vector3(0.0, 0.58, 0.0), Vector3(3.2, 0.18, 2.2), "dark_basalt", false)

	# Tapered Ancient Black Stone Monolith ("سنگ سیاه — هفت خط")
	add_box(root, Vector3(0.0, 1.95, 0.0), Vector3(1.36, 2.65, 0.90), "dark_basalt", true)
	add_box(root, Vector3(0.0, 3.42, 0.0), Vector3(1.04, 0.36, 0.72), "dark_basalt", false)
	add_box(root, Vector3(0.0, 3.70, 0.0), Vector3(0.68, 0.22, 0.52), "dark_basalt", false)

	# Seven Engraved Glowing Cuneiform Lines across the Black Stone's South Face
	for i in range(7):
		var lx: float = -0.42 + float(i) * 0.14
		var lh: float = 0.85 + 0.35 * sin(float(i) * 1.1)
		var slit := add_box(root, Vector3(lx, 2.05, 0.46), Vector3(0.045, lh, 0.04), "flame_mid", false)
		slit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Flanking Sanctuary Fire Braziers
	build_fire_brazier(parent, world_root, pos + Vector3(-2.65, 0.28, 1.45), fire_lights, embers, 2.6, 13.0)
	build_fire_brazier(parent, world_root, pos + Vector3(2.65, 0.28, 1.45), fire_lights, embers, 2.6, 13.0)


static func build_courtyard_house(parent: Node3D, pos: Vector3, rot_y_deg: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root)

	# Main Kähgel-plastered house block + raised wind-catcher/upper room
	add_box(root, Vector3(0.0, 1.85, 0.0), Vector3(6.4, 3.7, 5.2), "mudbrick_wall", true)
	add_box(root, Vector3(-1.5, 4.35, -0.7), Vector3(3.0, 1.35, 3.1), "mudbrick_wall", false)
	# Stone foundation plinth (prevents wall-floor seam!)
	add_box(root, Vector3(0.0, 0.22, 0.0), Vector3(6.65, 0.44, 5.45), "carved_limestone", false)

	# Stepped Persepolis crenelations along front roof parapet
	add_merlon_row(root, Vector3(-2.6, 3.72, 2.48), Vector3(1.0, 0.0, 0.0), 6, 1.04, "mudbrick_wall")

	# Recessed dark cedar portal + timber lintel + stone threshold
	add_box(root, Vector3(0.7, 1.10, 2.62), Vector3(1.30, 2.15, 0.16), "cedar_timber", false)
	add_box(root, Vector3(0.7, 2.28, 2.68), Vector3(1.72, 0.24, 0.28), "cedar_timber", false)
	add_box(root, Vector3(0.7, 0.10, 2.85), Vector3(1.65, 0.20, 0.55), "carved_limestone", false)

	# Protruding Persian cedar roof rafters
	for rx in [-2.4, -1.2, 0.0, 1.2, 2.4]:
		add_box(root, Vector3(rx, 3.38, 2.74), Vector3(0.18, 0.18, 0.54), "cedar_timber", false)

	# Recessed shuttered window with warm interior hearth light
	add_box(root, Vector3(-1.55, 2.15, 2.63), Vector3(0.86, 0.92, 0.14), "cedar_timber", false)
	var win := add_box(root, Vector3(-1.55, 2.15, 2.68), Vector3(0.56, 0.62, 0.08), "flame_mid", false)
	win.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Courtyard amphorae beside entrance
	add_cylinder(root, Vector3(1.85, 0.42, 2.95), 0.16, 0.28, 0.78, "terracotta_pot", false, 8)
	add_cylinder(root, Vector3(2.30, 0.34, 2.85), 0.12, 0.22, 0.62, "terracotta_pot", false, 8)


static func build_kiln_smithy(parent: Node3D, world_root: Node3D, pos: Vector3, fire_lights: Array, embers: Array) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	# Stone foundation + workshop hall
	add_box(root, Vector3(-1.3, 0.20, 0.0), Vector3(5.2, 0.40, 4.8), "carved_limestone", false)
	add_box(root, Vector3(-1.3, 1.75, 0.0), Vector3(4.8, 3.1, 4.4), "mudbrick_wall", true)
	add_merlon_row(root, Vector3(-3.2, 3.32, 2.08), Vector3(1.0, 0.0, 0.0), 4, 1.25, "mudbrick_wall")

	# Domed brick pottery kiln + tapered stone chimney
	add_cylinder(root, Vector3(2.15, 1.45, 0.15), 1.18, 1.62, 2.9, "mudbrick_wall", true, 12)
	add_cylinder(root, Vector3(2.15, 3.30, 0.15), 0.62, 1.05, 0.92, "carved_limestone", false, 12)
	add_cylinder(root, Vector3(2.15, 3.92, 0.15), 0.46, 0.58, 0.42, "carved_limestone", false, 10)
	# Glowing forge mouth
	var mouth := add_box(root, Vector3(2.15, 0.76, 1.56), Vector3(0.92, 0.96, 0.26), "flame_outer", false)
	mouth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mouth_core := add_box(root, Vector3(2.15, 0.68, 1.66), Vector3(0.56, 0.56, 0.12), "flame_core", false)
	mouth_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Bronze smithy anvil + clay jars
	add_box(root, Vector3(-0.6, 0.42, 2.9), Vector3(0.85, 0.72, 0.52), "bronze_metal", true)
	add_cylinder(root, Vector3(-1.7, 0.40, 2.95), 0.18, 0.28, 0.74, "terracotta_pot", false, 8)

	build_fire_brazier(parent, world_root, pos + Vector3(2.15, 0.0, 2.55), fire_lights, embers, 2.7, 13.5)


static func build_scribe_archive(parent: Node3D, pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	# Monumental 2-stepped Persepolis stone terrace
	add_box(root, Vector3(0.0, 0.18, 0.0), Vector3(8.4, 0.36, 6.8), "carved_limestone", false)
	add_box(root, Vector3(0.0, 0.44, -0.2), Vector3(7.6, 0.20, 6.0), "carved_limestone", false)
	# Main limestone archive building
	add_box(root, Vector3(0.0, 2.75, -0.7), Vector3(7.0, 4.45, 4.5), "carved_limestone", true)
	# Lapis-lazuli & gold Achaemenid frieze band around upper entablature!
	add_box(root, Vector3(0.0, 4.65, 0.6), Vector3(7.4, 0.48, 4.2), "lapis_frieze", false)
	add_box(root, Vector3(0.0, 5.05, 0.6), Vector3(7.6, 0.34, 4.4), "carved_limestone", false)
	add_merlon_row(root, Vector3(-3.2, 5.22, 2.68), Vector3(1.0, 0.0, 0.0), 7, 1.06, "carved_limestone")

	# Portico twin fluted columns with capitals + heavy cedar double doors
	build_achaemenid_column(root, Vector3(-2.35, 0.54, 2.25), 3.35)
	build_achaemenid_column(root, Vector3(2.35, 0.54, 2.25), 3.35)
	add_box(root, Vector3(0.0, 1.75, 1.58), Vector3(1.85, 2.65, 0.22), "cedar_timber", false)


static func build_bazaar_stall(parent: Node3D, pos: Vector3, use_lapis: bool = false) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	for cx in [-1.6, 1.6]:
		for cz in [-1.05, 1.05]:
			add_box(root, Vector3(cx, 1.40, cz), Vector3(0.18, 2.8, 0.18), "cedar_timber", false)
	var canopy := add_box(root, Vector3(0.0, 2.88, 0.0), Vector3(3.85, 0.18, 2.75), "lapis_cloth" if use_lapis else "crimson_cloth", false)
	canopy.rotation_degrees.x = 13.0
	# Counter + Persian pottery & trade goods
	add_box(root, Vector3(0.0, 0.52, 0.0), Vector3(3.0, 1.04, 1.25), "cedar_timber", true)
	add_cylinder(root, Vector3(-0.85, 1.28, 0.0), 0.14, 0.22, 0.52, "terracotta_pot", false, 8)
	add_cylinder(root, Vector3(-0.35, 1.22, 0.15), 0.12, 0.18, 0.38, "bronze_metal", false, 8)
	add_box(root, Vector3(0.65, 1.18, 0.0), Vector3(0.95, 0.28, 0.68), "crimson_cloth" if use_lapis else "lapis_cloth", false)


static func build_east_gatehouse(parent: Node3D, world_root: Node3D, pos: Vector3, fire_lights: Array, embers: Array) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	# Twin Fortified Watchtowers flanking the walkable Royal Road
	add_box(root, Vector3(0.0, 3.0, -4.6), Vector3(3.8, 6.0, 3.8), "carved_limestone", true)
	add_box(root, Vector3(0.0, 3.0, 4.6), Vector3(3.8, 6.0, 3.8), "carved_limestone", true)
	# Lapis royal frieze & Persepolis merlons atop both towers
	add_box(root, Vector3(0.0, 5.75, -4.6), Vector3(4.0, 0.42, 4.0), "lapis_frieze", false)
	add_box(root, Vector3(0.0, 5.75, 4.6), Vector3(4.0, 0.42, 4.0), "lapis_frieze", false)
	add_merlon_row(root, Vector3(-1.4, 6.0, -2.85), Vector3(1.0, 0.0, 0.0), 3, 1.4, "carved_limestone")
	add_merlon_row(root, Vector3(-1.4, 6.0, 6.35), Vector3(1.0, 0.0, 0.0), 3, 1.4, "carved_limestone")
	# Overhead bridge connecting towers
	add_box(root, Vector3(0.0, 4.85, 0.0), Vector3(3.3, 1.55, 5.6), "mudbrick_wall", false)
	add_box(root, Vector3(0.0, 5.68, 0.0), Vector3(3.5, 0.32, 5.6), "lapis_frieze", false)
	# Open heavy cedar gate leaves pinned back against the towers
	add_box(root, Vector3(0.9, 1.85, -2.55), Vector3(1.85, 3.7, 0.24), "cedar_timber", false)
	add_box(root, Vector3(0.9, 1.85, 2.55), Vector3(1.85, 3.7, 0.24), "cedar_timber", false)

	build_fire_brazier(parent, world_root, pos + Vector3(-2.5, 0.0, -2.65), fire_lights, embers, 2.4, 12.5)
	build_fire_brazier(parent, world_root, pos + Vector3(-2.5, 0.0, 2.65), fire_lights, embers, 2.4, 12.5)


static func build_stone_well(parent: Node3D, pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	add_cylinder(root, Vector3(0.0, 0.48, 0.0), 0.92, 0.98, 0.96, "carved_limestone", true, 10)
	add_cylinder(root, Vector3(0.0, 0.88, 0.0), 0.68, 0.68, 0.14, "qanat_water", false, 10)
	add_box(root, Vector3(-0.82, 1.55, 0.0), Vector3(0.16, 2.15, 0.16), "cedar_timber", false)
	add_box(root, Vector3(0.82, 1.55, 0.0), Vector3(0.16, 2.15, 0.16), "cedar_timber", false)
	add_box(root, Vector3(0.0, 2.62, 0.0), Vector3(2.15, 0.20, 1.25), "cedar_timber", false)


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
