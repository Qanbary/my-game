class_name Chenar3DArchBuilder
extends RefCounted
## Seven Seals — High-Detail Volumetric 3D Zagros Vernacular Architecture & Nature Kit
## Handcrafted multi-part 3D architecture matched to SSNEArtBible & SSNE3DPixelMaterials:
## - Stepped limestone plinths, corner stone quoins, exposed cedar vigas, parapet rugs,
##   wooden roof ladders, stone benches, stacked amphorae, firewood & glowing night windows.
## - Animated rising smoke plumes for kilns/ovens/forges, rotating 3D waterwheel, glowing
##   village street lanterns, multi-cluster branching Zagros oaks, walnuts & karst rock strata.

const ART_BIBLE = preload("res://scripts/world/ssne_art_bible.gd")
const FX_KIT = preload("res://scripts/world/chenar_visual_fx_kit.gd")
const FLORA_KIT = preload("res://scripts/world/ssne_zagros_flora_kit.gd")

const ARCH_SCALE_STANDARD: float = 1.42
const ARCH_SCALE_MONUMENT: float = 1.52

static var _triplanar_cache: Dictionary = {}


static func _get_triplanar_mat(mat_key: String) -> Material:
	if _triplanar_cache.has(mat_key):
		return _triplanar_cache[mat_key] as Material
	var preset: String = ""
	match mat_key:
		"mudbrick_wall": preset = "mudbrick"
		"weathered_mudbrick": preset = "weathered_mudbrick"
		"carved_limestone": preset = "limestone"
		"red_rock": preset = "red_rock"
		"karst_ridge": preset = "karst_ridge"
	if preset.is_empty():
		return null
	var m := FX_KIT.make_arch_weathering_material(preset)
	_triplanar_cache[mat_key] = m
	return m


static func _box(parent: Node3D, pos: Vector3, sz: Vector3, mat: String, col: bool = false, rot_y: float = 0.0, rot_x: float = 0.0, rot_z: float = 0.0) -> MeshInstance3D:
	var base_key: String = "carved_limestone" if mat == "karst_ridge" else mat
	var mi := SSNE3DArchKit.add_box(parent, pos, sz, base_key, col, rot_y)
	var tri := _get_triplanar_mat(mat)
	if tri != null:
		mi.material_override = tri
	if rot_x != 0.0:
		mi.rotation_degrees.x = rot_x
	if rot_z != 0.0:
		mi.rotation_degrees.z = rot_z
	return mi


static func _cyl(parent: Node3D, pos: Vector3, rt: float, rb: float, h: float, mat: String, col: bool = false, segs: int = 10) -> MeshInstance3D:
	return SSNE3DArchKit.add_cylinder(parent, pos, rt, rb, h, mat, col, segs)


static func _sphere(parent: Node3D, pos: Vector3, radius: float, scale_v: Vector3, mat: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 10
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = SSNE3DPixelMaterials.get_material(mat)
	mi.position = pos
	mi.scale = scale_v
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


static func _sphere_shader(parent: Node3D, pos: Vector3, radius: float, scale_v: Vector3, sh_mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "FacetedFoliageCluster"
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 1.85
	# Crisp low-poly faceted crystal/leaf cluster (zero smooth balloon look!)
	sm.radial_segments = 6
	sm.rings = 3
	mi.mesh = sm
	mi.material_override = sh_mat
	mi.position = pos
	mi.scale = scale_v
	mi.rotation_degrees = Vector3(14.0, fmod(absf(pos.x * 37.0 + pos.z * 53.0), 360.0), 9.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


static func _add_collider(parent: Node3D, pos: Vector3, sz: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = sz
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)


static func _add_label(parent: Node3D, text_fa: String, height_y: float) -> void:
	if text_fa.is_empty():
		return
	var lbl := Label3D.new()
	lbl.text = text_fa
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 24
	lbl.pixel_size = 0.0095
	lbl.no_depth_test = false
	lbl.render_priority = 1
	lbl.visibility_range_end = 34.0
	lbl.visibility_range_end_margin = 6.0
	lbl.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	lbl.modulate = Color(0.98, 0.94, 0.80, 0.96)
	lbl.outline_modulate = Color(0.08, 0.06, 0.05, 0.94)
	lbl.outline_size = 6
	lbl.position = Vector3(0.0, height_y, 0.0)
	parent.add_child(lbl)


static func _add_fire_light(parent: Node3D, local_pos: Vector3, fire_lights: Array, color: Color, energy: float = 1.6, range_m: float = 9.0) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = range_m
	light.omni_attenuation = 1.6
	light.position = local_pos
	parent.add_child(light)
	fire_lights.append({"light": light, "base_e": energy, "phase": randf() * TAU, "flame": null})


static func _add_smoke_emitter(parent: Node3D, local_pos: Vector3, _smoke_puffs: Array, count: int = 3) -> void:
	FX_KIT.add_smoke_plume(parent, local_pos, maxi(8, count * 4), 0.9 + float(count) * 0.12)


static func _add_apron(parent: Node3D, w: float, d: float, mat: String = "limestone_courtyard") -> void:
	var ap := _box(parent, Vector3(0.0, 0.04, 0.2), Vector3(w, 0.08, d), mat)
	ap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _add_corner_quoins(parent: Node3D, center: Vector3, w: float, h: float, d: float) -> void:
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(parent, center + Vector3(sx * (w * 0.5 - 0.08), 0.0, sz * (d * 0.5 - 0.08)), Vector3(0.32, h + 0.04, 0.32), "carved_limestone")


static func _add_rafters(parent: Node3D, y_pos: float, z_pos: float, span_x: float, count: int) -> void:
	for i in range(count):
		var t: float = float(i) / maxf(1.0, float(count - 1))
		var rx: float = lerpf(-span_x * 0.45, span_x * 0.45, t)
		_box(parent, Vector3(rx, y_pos, z_pos), Vector3(0.16, 0.16, 0.85), "cedar_timber")


static func _add_ladder(parent: Node3D, pos: Vector3, height: float = 2.8, rot_y: float = 0.0) -> void:
	var ld := Node3D.new()
	ld.position = pos
	ld.rotation_degrees.y = rot_y
	ld.rotation_degrees.x = -14.0
	parent.add_child(ld)
	# Stone footing, so the ladder never looks like it floats above the yard.
	_box(parent, pos + Vector3(0.0, 0.06, 0.0), Vector3(0.78, 0.12, 0.56), "carved_limestone")
	_box(ld, Vector3(-0.24, height * 0.5, 0.0), Vector3(0.08, height, 0.08), "cedar_timber")
	_box(ld, Vector3(0.24, height * 0.5, 0.0), Vector3(0.08, height, 0.08), "cedar_timber")
	var rungs: int = int(height / 0.45)
	for i in range(1, rungs):
		_box(ld, Vector3(0.0, float(i) * 0.44, 0.0), Vector3(0.52, 0.06, 0.06), "cedar_timber")


static func _add_cloth_panel(parent: Node3D, pos: Vector3, w: float, h: float, variant: String = "crimson", rot_y: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(w, h)
	qm.subdivide_width = 8
	qm.subdivide_depth = 12
	mi.mesh = qm
	mi.material_override = FX_KIT.make_cloth_wind_material(variant)
	mi.position = pos
	mi.rotation_degrees.y = rot_y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


static func _add_draped_rug(parent: Node3D, pos: Vector3, w: float = 1.25, h: float = 1.05, mat: String = "crimson_cloth") -> void:
	var variant: String = "lapis" if mat.contains("lapis") else ("ivory" if mat.contains("ivory") else "crimson")
	_add_cloth_panel(parent, pos + Vector3(0.0, 0.0, 0.05), w, h, variant)
	_box(parent, pos + Vector3(0.0, h * 0.5, -0.14), Vector3(w, 0.08, 0.34), mat)


static func _add_recessed_arch_niche(parent: Node3D, pos: Vector3, w: float = 0.82, h: float = 1.15, rot_y: float = 0.0) -> void:
	# Vernacular Zagros arched wall alcove (طاقچه فرورفته) with stepped stone lintel & amphora
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = rot_y
	parent.add_child(n)
	_box(n, Vector3(0.0, 0.0, 0.0), Vector3(w, h, 0.18), "dark_basalt")
	_box(n, Vector3(0.0, h * 0.5 + 0.09, 0.08), Vector3(w + 0.30, 0.16, 0.28), "carved_limestone")
	_box(n, Vector3(0.0, h * 0.5 + 0.22, 0.06), Vector3(w * 0.65, 0.14, 0.26), "carved_limestone")
	_box(n, Vector3(0.0, -h * 0.5 - 0.06, 0.10), Vector3(w + 0.28, 0.12, 0.32), "carved_limestone")
	_box(n, Vector3(-w * 0.5 - 0.08, 0.0, 0.06), Vector3(0.14, h, 0.24), "carved_limestone")
	_box(n, Vector3(w * 0.5 + 0.08, 0.0, 0.06), Vector3(0.14, h, 0.24), "carved_limestone")
	_cyl(n, Vector3(0.0, -h * 0.5 + 0.24, 0.08), 0.12, 0.16, 0.44, "terracotta_pot", false, 8)


static func _add_timber_eave_canopy(parent: Node3D, pos: Vector3, w: float = 2.2, d: float = 0.95) -> void:
	# Cantilevered Zagros cedar doorway overhang with diagonal brackets (سایه‌بان چوبی با پشت‌بند)
	var e := Node3D.new()
	e.position = pos
	parent.add_child(e)
	_box(e, Vector3(0.0, 0.0, d * 0.5), Vector3(w, 0.14, d), "cedar_timber", false, 0.0, 12.0)
	for sx in [-w * 0.38, w * 0.38]:
		_box(e, Vector3(sx, -0.34, d * 0.32), Vector3(0.12, 0.72, 0.12), "cedar_timber", false, 0.0, -38.0)


static func _add_courtyard_vine_pergola(parent: Node3D, pos: Vector3, w: float = 2.6, d: float = 2.2) -> void:
	# Open cedar-beam vine trellis draped with wind-swaying greenery
	var pg := Node3D.new()
	pg.position = pos
	parent.add_child(pg)
	for sx in [-w * 0.45, w * 0.45]:
		for sz in [-d * 0.45, d * 0.45]:
			_box(pg, Vector3(sx, 1.25, sz), Vector3(0.14, 2.5, 0.14), "cedar_timber")
	_box(pg, Vector3(0.0, 2.52, -d * 0.45), Vector3(w + 0.3, 0.12, 0.14), "cedar_timber")
	_box(pg, Vector3(0.0, 2.52, d * 0.45), Vector3(w + 0.3, 0.12, 0.14), "cedar_timber")
	for bx in [-w * 0.3, 0.0, w * 0.3]:
		_box(pg, Vector3(bx, 2.58, 0.0), Vector3(0.10, 0.10, d + 0.2), "cedar_timber")
	_sphere_shader(pg, Vector3(0.0, 2.75, 0.0), 0.95, Vector3(w * 0.56, 0.32, d * 0.54), FX_KIT.make_foliage_wind_material("oak"))


static func _add_doorway(parent: Node3D, pos: Vector3, w: float = 1.05, h: float = 1.85, rot_y: float = 0.0) -> void:
	var d := Node3D.new()
	d.position = pos
	d.rotation_degrees.y = rot_y
	parent.add_child(d)
	_box(d, Vector3(0.0, 0.08, 0.25), Vector3(w + 0.55, 0.16, 0.65), "carved_limestone")
	_box(d, Vector3(0.0, h * 0.5, 0.0), Vector3(w, h, 0.24), "dark_basalt")
	_box(d, Vector3(0.0, h + 0.14, 0.08), Vector3(w + 0.44, 0.24, 0.36), "cedar_timber")
	_box(d, Vector3(-w * 0.5 - 0.10, h * 0.5, 0.05), Vector3(0.18, h, 0.28), "cedar_timber")
	_box(d, Vector3(w * 0.5 + 0.10, h * 0.5, 0.05), Vector3(0.18, h, 0.28), "cedar_timber")


static func _add_window(parent: Node3D, pos: Vector3, w: float = 0.76, h: float = 0.80, rot_y: float = 0.0, warm_glow: bool = true) -> void:
	var win := Node3D.new()
	win.position = pos
	win.rotation_degrees.y = rot_y
	parent.add_child(win)
	var pane := _box(win, Vector3.ZERO, Vector3(w, h, 0.18), "dark_basalt")
	if warm_glow:
		pane.material_override = FX_KIT.get_night_window_material()
	_box(win, Vector3(0.0, 0.0, 0.06), Vector3(0.08, h, 0.08), "cedar_timber")
	_box(win, Vector3(0.0, 0.0, 0.06), Vector3(w, 0.08, 0.08), "cedar_timber")
	_box(win, Vector3(0.0, h * 0.5 + 0.08, 0.05), Vector3(w + 0.24, 0.14, 0.26), "cedar_timber")
	_box(win, Vector3(0.0, -h * 0.5 - 0.06, 0.06), Vector3(w + 0.28, 0.12, 0.28), "carved_limestone")


static func _add_parapet_roof(parent: Node3D, center_xz: Vector2, sz_xz: Vector2, roof_y: float, mat: String = "mudbrick_wall") -> void:
	_box(parent, Vector3(center_xz.x, roof_y, center_xz.y), Vector3(sz_xz.x, 0.22, sz_xz.y), "limestone_worn_path")
	var ph: float = 0.46
	var pt: float = 0.26
	_box(parent, Vector3(center_xz.x, roof_y + ph * 0.5, center_xz.y - sz_xz.y * 0.5 + pt * 0.5), Vector3(sz_xz.x, ph, pt), mat)
	_box(parent, Vector3(center_xz.x, roof_y + ph * 0.5, center_xz.y + sz_xz.y * 0.5 - pt * 0.5), Vector3(sz_xz.x, ph, pt), mat)
	_box(parent, Vector3(center_xz.x - sz_xz.x * 0.5 + pt * 0.5, roof_y + ph * 0.5, center_xz.y), Vector3(pt, ph, sz_xz.y), mat)
	_box(parent, Vector3(center_xz.x + sz_xz.x * 0.5 - pt * 0.5, roof_y + ph * 0.5, center_xz.y), Vector3(pt, ph, sz_xz.y), mat)


# ==============================================================================
# MASTER DISPATCHER FOR ALL 24 UNIQUE BUILDINGS, WORKSHOPS & LANDMARKS
# ==============================================================================
static func build_structure(
	parent: Node3D,
	bid: String,
	pos: Vector3,
	name_fa: String,
	fire_lights: Array,
	embers: Array,
	animated_wheels: Array,
	smoke_puffs: Array,
	water_mats: Array = [],
	night_fixtures: Array = []
) -> Node3D:
	var root := Node3D.new()
	root.name = "Bld_" + bid
	root.position = pos
	var arch_sc: float = ARCH_SCALE_MONUMENT if bid in ["C01", "C02", "L01", "W02"] else ARCH_SCALE_STANDARD
	root.scale = Vector3.ONE * arch_sc
	parent.add_child(root)

	match bid:
		"H01": _build_h01_mehrayin(root)
		"H02": _build_h02_azarbod(root)
		"H03": _build_h03_woodcutter(root, smoke_puffs)
		"H04": _build_h04_baker(root, smoke_puffs)
		"H05": _build_h05_smith(root)
		"H06": _build_h06_farmer(root)
		"H07": _build_h07_potter(root)
		"H08": _build_h08_shepherd(root)
		"H09": _build_h09_copper(root)
		"H10": _build_h10_elder_cabin(root, smoke_puffs)
		"W01": _build_w01_woodcutter_yard(root, fire_lights, smoke_puffs)
		"W02": _build_w02_watermill(root, animated_wheels)
		"W03": _build_w03_bakery(root, fire_lights, smoke_puffs)
		"W04": _build_w04_blacksmith(root, fire_lights, embers, smoke_puffs)
		"W05": _build_w05_pottery(root, fire_lights, smoke_puffs)
		"W06": _build_w06_coppersmith(root, fire_lights)
		"W07": _build_w07_carpenter(root)
		"W08": _build_w08_weaver_dye(root)
		"W09": _build_w09_livestock(root)
		"W10": _build_w10_tannery(root)
		"W11": _build_w11_herbalist(root)
		"C01": _build_c01_chenar_square(root, water_mats)
		"C02": _build_c02_caravanserai(root, fire_lights, embers)
		"L01": _build_l01_nameless_stone(root, fire_lights)
		_:
			SSNE3DArchKit.build_courtyard_house(root, Vector3.ZERO, 0.0, false)

	# Mount authentic historical Achaemenid wall torches & hammered-copper oil lamps (ignite automatically at dusk/night!)
	match bid:
		"H01":
			FX_KIT.add_wall_torch_sconce(root, Vector3(1.15, 1.95, 0.02), night_fixtures, 0.0, true)
			FX_KIT.add_copper_oil_lamp(root, Vector3(-1.35, 2.55, 1.85), night_fixtures, true, false)
		"H02":
			FX_KIT.add_wall_torch_sconce(root, Vector3(0.65, 2.15, 1.72), night_fixtures, 0.0, true)
			FX_KIT.add_copper_oil_lamp(root, Vector3(-1.55, 4.75, 2.05), night_fixtures, true, false)
			FX_KIT.add_copper_oil_lamp(root, Vector3(0.95, 4.75, 2.05), night_fixtures, true, false)
		"H03":
			FX_KIT.add_wall_torch_sconce(root, Vector3(0.85, 2.25, 1.22), night_fixtures, 0.0, true)
		"H04":
			FX_KIT.add_wall_torch_sconce(root, Vector3(1.45, 1.90, 1.12), night_fixtures, 0.0, true)
		"H05":
			FX_KIT.add_wall_torch_sconce(root, Vector3(0.60, 2.05, 1.92), night_fixtures, 0.0, true)
		"H06":
			FX_KIT.add_wall_torch_sconce(root, Vector3(0.25, 1.90, 0.92), night_fixtures, 0.0, true)
		"H07":
			FX_KIT.add_wall_torch_sconce(root, Vector3(0.55, 1.80, 1.22), night_fixtures, 0.0, true)
		"H08":
			FX_KIT.add_wall_torch_sconce(root, Vector3(-0.20, 1.75, 1.32), night_fixtures, 0.0, true)
		"H09":
			# Coppersmith's House — twin hammered-copper hanging lanterns + doorway sconce!
			FX_KIT.add_copper_oil_lamp(root, Vector3(-1.35, 2.35, 0.95), night_fixtures, true, true)
			FX_KIT.add_copper_oil_lamp(root, Vector3(1.35, 2.35, 0.95), night_fixtures, true, false)
		"H10":
			FX_KIT.add_wall_torch_sconce(root, Vector3(0.35, 1.85, 1.82), night_fixtures, 0.0, true)
		"W02":
			FX_KIT.add_copper_oil_lamp(root, Vector3(-0.25, 2.45, 2.08), night_fixtures, true, true)
		"W03":
			FX_KIT.add_copper_oil_lamp(root, Vector3(0.60, 2.25, 2.35), night_fixtures, true, true)
		"W05":
			FX_KIT.add_copper_oil_lamp(root, Vector3(-1.10, 2.15, 2.25), night_fixtures, true, true)
		"W06":
			# Coppersmith Workshop (مسگری) — 3 gleaming hammered-copper hanging oil lanterns!
			FX_KIT.add_copper_oil_lamp(root, Vector3(-1.90, 2.42, 1.85), night_fixtures, true, false)
			FX_KIT.add_copper_oil_lamp(root, Vector3(0.00, 2.42, 1.85), night_fixtures, true, true)
			FX_KIT.add_copper_oil_lamp(root, Vector3(1.90, 2.42, 1.85), night_fixtures, true, false)
		"W07":
			FX_KIT.add_copper_oil_lamp(root, Vector3(0.0, 2.85, 1.72), night_fixtures, true, true)
		"W08":
			FX_KIT.add_copper_oil_lamp(root, Vector3(0.60, 2.55, 0.72), night_fixtures, true, true)
		"W11":
			# Herbalist Bazaar Stall — twin warm copper hanging lamps over spice bowls
			FX_KIT.add_copper_oil_lamp(root, Vector3(-1.35, 2.65, 1.35), night_fixtures, true, true)
			FX_KIT.add_copper_oil_lamp(root, Vector3(1.35, 2.65, 1.35), night_fixtures, true, false)
		"C01":
			# Ancient Chenar Square — 4 hanging copper lamps around the sacred tree branches
			for ci in range(4):
				var ang: float = float(ci) * (TAU / 4.0) + PI * 0.25
				FX_KIT.add_copper_oil_lamp(root, Vector3(cos(ang) * 3.2, 3.6, sin(ang) * 3.2), night_fixtures, true, ci % 2 == 0)
		"C02":
			# Royal Caravanserai — twin bronze entrance torches flanking the lapis arch
			FX_KIT.add_wall_torch_sconce(root, Vector3(-1.85, 2.75, 5.05), night_fixtures, 0.0, true)
			FX_KIT.add_wall_torch_sconce(root, Vector3(1.85, 2.75, 5.05), night_fixtures, 0.0, true)
	if bid.begins_with("H"):
		FX_KIT.add_window_light_spill(root, Vector3(0.0, 0.09, 2.25), Vector2(3.8, 2.4), night_fixtures)

	if bid in ["C01", "C02", "L01"] or bid.begins_with("W"):
		var lh: float = 6.8 if bid == "C01" else (5.8 if bid in ["C02", "L01"] else 4.9)
		_add_label(root, name_fa, lh)
	elif bid in ["H01", "H02"]:
		_add_label(root, name_fa, 5.6)

	return root


# ==============================================================================
# 10 COMPLETELY UNIQUE, RICHLY DETAILED 3D ZAGROS HOUSES (H01–H10)
# ==============================================================================
static func _build_h01_mehrayin(r: Node3D) -> void:
	_add_apron(r, 8.8, 7.6, "limestone_courtyard")
	_box(r, Vector3(0.0, 0.28, 0.0), Vector3(7.6, 0.56, 6.4), "carved_limestone")
	_box(r, Vector3(-0.6, 1.9, -1.5), Vector3(6.0, 2.75, 2.7), "mudbrick_wall")
	_add_corner_quoins(r, Vector3(-0.6, 1.9, -1.5), 6.0, 2.75, 2.7)
	_box(r, Vector3(-2.35, 1.9, 0.85), Vector3(2.5, 2.75, 2.4), "mudbrick_wall")
	_add_parapet_roof(r, Vector2(-0.6, -1.5), Vector2(6.1, 2.8), 3.30)
	_add_parapet_roof(r, Vector2(-2.35, 0.85), Vector2(2.6, 2.5), 3.30)
	_add_rafters(r, 3.10, -0.10, 5.4, 7)
	_add_doorway(r, Vector3(0.2, 0.56, -0.14), 1.15, 1.92)
	_add_timber_eave_canopy(r, Vector3(0.2, 2.72, -0.12), 2.3, 0.95)
	_add_recessed_arch_niche(r, Vector3(-2.35, 1.85, 2.08), 0.78, 1.08)
	_add_courtyard_vine_pergola(r, Vector3(1.65, 0.56, 1.25), 2.5, 2.0)
	_add_window(r, Vector3(-1.35, 1.95, -0.14), 0.74, 0.78)
	_add_window(r, Vector3(1.65, 1.95, -0.14), 0.74, 0.78)
	_add_draped_rug(r, Vector3(-2.35, 3.05, 2.14), 1.35, 1.0, "lapis_cloth")
	_add_ladder(r, Vector3(2.15, 0.56, 0.18), 2.9, 0.0)
	# Courtyard wall, turquoise qanat pool & stone bench
	_box(r, Vector3(1.1, 1.12, 2.75), Vector3(4.8, 1.12, 0.34), "carved_limestone")
	_box(r, Vector3(3.35, 1.12, 0.55), Vector3(0.34, 1.12, 4.6), "carved_limestone")
	_box(r, Vector3(0.95, 0.62, 1.15), Vector3(2.0, 0.28, 1.6), "turquoise_tile")
	_box(r, Vector3(0.95, 0.74, 1.15), Vector3(1.55, 0.10, 1.18), "qanat_water")
	_box(r, Vector3(-0.7, 0.78, 1.95), Vector3(1.4, 0.42, 0.48), "carved_limestone")
	_add_collider(r, Vector3(0.0, 1.6, -0.2), Vector3(7.4, 3.2, 6.0))


static func _build_h02_azarbod(r: Node3D) -> void:
	_add_apron(r, 7.6, 6.8, "limestone_courtyard")
	_box(r, Vector3(0.0, 0.38, 0.0), Vector3(6.4, 0.76, 5.6), "carved_limestone")
	_box(r, Vector3(-0.3, 2.05, -0.4), Vector3(4.7, 2.7, 3.9), "carved_limestone")
	_box(r, Vector3(-0.3, 4.45, -0.4), Vector3(4.5, 2.2, 3.7), "mudbrick_wall")
	_add_corner_quoins(r, Vector3(-0.3, 4.45, -0.4), 4.5, 2.2, 3.7)
	_add_parapet_roof(r, Vector2(-0.3, -0.4), Vector2(4.6, 3.8), 5.60)
	_add_rafters(r, 5.40, 1.52, 4.0, 6)
	# Carved timber mashrabiya balcony
	_box(r, Vector3(-0.3, 3.48, 1.72), Vector3(3.6, 0.20, 0.96), "cedar_timber")
	_box(r, Vector3(-0.3, 4.30, 2.12), Vector3(3.6, 1.12, 0.16), "cedar_timber")
	_add_window(r, Vector3(-1.3, 4.55, 1.48), 0.72, 0.80)
	_add_window(r, Vector3(0.7, 4.55, 1.48), 0.72, 0.80)
	# External stepped limestone staircase
	for s in range(6):
		_box(r, Vector3(2.55, 0.76 + s * 0.46, 1.35 - s * 0.46), Vector3(1.0, 0.46, 0.62), "carved_limestone")
	# Rooftop shaded parchment pavilion
	for px in [-1.55, 0.95]:
		for pz in [-1.45, 0.45]:
			_box(r, Vector3(px, 6.35, pz), Vector3(0.14, 1.55, 0.14), "cedar_timber")
	_box(r, Vector3(-0.3, 7.15, -0.5), Vector3(2.9, 0.12, 2.3), "ivory_cloth")
	_add_doorway(r, Vector3(-0.3, 0.76, 1.56), 1.08, 1.88)
	_add_recessed_arch_niche(r, Vector3(-1.65, 2.05, 1.58), 0.74, 1.02)
	_add_recessed_arch_niche(r, Vector3(1.05, 2.05, 1.58), 0.74, 1.02)
	SSNE3DArchKit.build_archive_tablet_rack(r, Vector3(-2.4, 0.76, 1.8), 16.0)
	_add_collider(r, Vector3(0.0, 2.7, 0.0), Vector3(6.2, 5.4, 5.2))


static func _place_persian_house_glb(r: Node3D, pos: Vector3, sc: Vector3 = Vector3.ONE, yaw_deg: float = 0.0) -> bool:
	var h_glb := FX_KIT.instantiate_sculptural_glb("res://assets/models/sculptural_lowpoly/persian_arch_house.glb", true)
	if h_glb == null:
		return false
	h_glb.position = pos
	h_glb.scale = sc
	h_glb.rotation_degrees.y = yaw_deg
	r.add_child(h_glb)
	return true


static func _build_h03_woodcutter(r: Node3D, smoke_puffs: Array) -> void:
	_add_apron(r, 7.6, 6.2, "gravel_path")
	_box(r, Vector3(0.0, 0.48, 0.0), Vector3(6.6, 0.96, 5.0), "carved_limestone")
	_box(r, Vector3(0.0, 2.22, -0.5), Vector3(5.8, 2.55, 3.1), "weathered_mudbrick")
	_add_corner_quoins(r, Vector3(0.0, 2.22, -0.5), 5.8, 2.55, 3.1)
	_box(r, Vector3(-0.4, 1.92, 1.5), Vector3(4.4, 0.20, 1.38), "cedar_timber")
	for vx in [-2.4, -0.4, 1.6]:
		_box(r, Vector3(vx, 1.72, 2.1), Vector3(0.18, 2.7, 0.18), "cedar_timber")
	_box(r, Vector3(-0.4, 2.42, 2.1), Vector3(4.4, 0.14, 0.14), "cedar_timber")
	_box(r, Vector3(0.0, 3.62, 0.15), Vector3(6.4, 0.24, 4.6), "cedar_timber", false, 0.0, 8.0)
	_box(r, Vector3(1.85, 4.35, -1.0), Vector3(0.80, 1.55, 0.80), "carved_limestone")
	_add_smoke_emitter(r, Vector3(1.85, 5.25, -1.0), smoke_puffs, 2)
	for ly in range(3):
		_cyl(r, Vector3(-1.4, 1.12 + ly * 0.24, 1.6), 0.14, 0.14, 1.55, "cedar_timber")
	_add_doorway(r, Vector3(1.65, 0.96, 1.06), 1.0, 1.82)
	_add_window(r, Vector3(-1.2, 2.3, 1.06), 0.72, 0.74)
	_add_collider(r, Vector3(0.0, 1.8, 0.0), Vector3(6.4, 3.6, 4.8))


static func _build_h04_baker(r: Node3D, smoke_puffs: Array) -> void:
	_add_apron(r, 7.6, 6.4, "limestone_courtyard")
	if _place_persian_house_glb(r, Vector3(0.45, 0.0, -0.35), Vector3(0.92, 0.94, 0.86), 0.0):
		_add_draped_rug(r, Vector3(0.45, 2.95, 1.55), 1.2, 0.95, "crimson_cloth")
	else:
		_box(r, Vector3(0.0, 0.22, 0.0), Vector3(6.6, 0.44, 5.4), "limestone_courtyard")
		_box(r, Vector3(0.5, 1.7, -0.7), Vector3(5.0, 2.55, 3.3), "mudbrick_wall")
		_add_parapet_roof(r, Vector2(0.5, -0.7), Vector2(5.1, 3.4), 3.00)
		_add_rafters(r, 2.82, 0.98, 4.4, 6)
		_add_doorway(r, Vector3(0.6, 0.44, 0.96), 1.05, 1.82)
		_add_timber_eave_canopy(r, Vector3(0.6, 2.52, 0.98), 2.1, 0.88)
		_add_recessed_arch_niche(r, Vector3(-0.75, 1.65, 0.98), 0.72, 0.98)
		_add_window(r, Vector3(2.0, 1.85, 0.96), 0.70, 0.72)
		_add_draped_rug(r, Vector3(0.5, 2.8, 1.02), 1.2, 0.95, "crimson_cloth")
	# Domed clay oven in front-left yard
	_cyl(r, Vector3(-2.35, 0.98, 0.6), 0.88, 1.08, 1.25, "terracotta_pot")
	_sphere(r, Vector3(-2.35, 1.6, 0.6), 0.88, Vector3(1.0, 0.78, 1.0), "terracotta_pot")
	_box(r, Vector3(-2.35, 0.88, 1.48), Vector3(0.64, 0.64, 0.35), "ember_glow")
	_add_smoke_emitter(r, Vector3(-2.35, 2.45, 0.6), smoke_puffs, 2)
	_box(r, Vector3(-0.2, 0.88, 2.35), Vector3(4.6, 0.92, 0.28), "weathered_mudbrick")
	_cyl(r, Vector3(2.25, 0.86, 1.45), 0.24, 0.32, 0.78, "terracotta_pot")
	_cyl(r, Vector3(2.75, 0.80, 1.55), 0.20, 0.28, 0.66, "terracotta_pot")
	_add_collider(r, Vector3(0.0, 1.5, 0.0), Vector3(6.4, 3.0, 5.0))


static func _build_h05_smith(r: Node3D) -> void:
	_add_apron(r, 7.0, 6.0, "gravel_path")
	if not _place_persian_house_glb(r, Vector3(0.0, 0.0, -0.15), Vector3(0.96, 1.02, 0.92), 0.0):
		_box(r, Vector3(0.0, 0.30, 0.0), Vector3(6.0, 0.60, 5.0), "carved_limestone")
		_box(r, Vector3(0.0, 1.9, -0.2), Vector3(5.4, 2.65, 3.9), "carved_limestone")
		_add_parapet_roof(r, Vector2(0.0, -0.2), Vector2(5.5, 4.0), 3.24, "carved_limestone")
		SSNE3DArchKit.add_merlon_row(r, Vector3(-2.2, 3.78, 1.72), Vector3(1.0, 0.0, 0.0), 5, 1.1, "carved_limestone")
		_add_doorway(r, Vector3(-0.3, 0.60, 1.76), 1.12, 1.88)
		_add_timber_eave_canopy(r, Vector3(-0.3, 2.74, 1.78), 2.2, 0.90)
		_add_window(r, Vector3(1.45, 1.95, 1.76), 0.70, 0.74)
	SSNE3DArchKit.build_water_trough(r, Vector3(2.1, 0.60, 2.3), 0.0)
	_add_collider(r, Vector3(0.0, 1.7, 0.0), Vector3(5.8, 3.4, 4.8))


static func _build_h06_farmer(r: Node3D) -> void:
	_add_apron(r, 8.0, 6.6, "zagros_earth")
	if not _place_persian_house_glb(r, Vector3(0.35, 0.0, -0.65), Vector3(0.88, 0.92, 0.82), 0.0):
		_box(r, Vector3(0.0, 0.22, 0.0), Vector3(7.0, 0.44, 5.6), "limestone_worn_path")
		_box(r, Vector3(0.2, 1.7, -0.8), Vector3(4.8, 2.55, 3.1), "mudbrick_wall")
		_add_parapet_roof(r, Vector2(0.2, -0.8), Vector2(4.9, 3.2), 3.00)
		_add_rafters(r, 2.82, 0.78, 4.2, 5)
	_cyl(r, Vector3(-2.7, 1.8, -0.5), 0.98, 1.18, 2.95, "weathered_mudbrick")
	_sphere(r, Vector3(-2.7, 3.28, -0.5), 0.98, Vector3(1.0, 0.88, 1.0), "weathered_mudbrick")
	for px in [0.4, 2.7]:
		for pz in [0.85, 2.4]:
			_box(r, Vector3(px, 1.45, pz), Vector3(0.16, 2.3, 0.16), "cedar_timber")
	_box(r, Vector3(1.55, 2.62, 1.62), Vector3(2.7, 0.16, 2.0), "cedar_timber")
	_sphere(r, Vector3(1.55, 2.82, 1.62), 0.98, Vector3(1.55, 0.36, 1.15), "pomegranate_foliage")
	_add_doorway(r, Vector3(-0.6, 0.44, 0.76), 1.0, 1.82)
	_add_window(r, Vector3(1.2, 1.82, 0.76), 0.70, 0.72)
	_add_collider(r, Vector3(0.0, 1.6, 0.0), Vector3(6.8, 3.2, 5.2))


static func _build_h07_potter(r: Node3D) -> void:
	_add_apron(r, 7.6, 6.2, "gravel_path")
	if not _place_persian_house_glb(r, Vector3(0.45, 0.0, -0.55), Vector3(0.84, 0.92, 0.84), 0.0):
		_box(r, Vector3(-2.15, 1.65, -1.2), Vector3(2.7, 3.3, 2.9), "red_rock", false, 14.0)
		_box(r, Vector3(0.6, 1.6, -0.6), Vector3(4.3, 2.75, 3.3), "mudbrick_wall")
		_add_parapet_roof(r, Vector2(0.6, -0.6), Vector2(4.4, 3.4), 3.00)
	_box(r, Vector3(1.65, 2.3, 1.65), Vector3(2.9, 0.12, 1.7), "cedar_timber", false, 0.0, 10.0)
	_box(r, Vector3(0.4, 1.22, 2.4), Vector3(0.14, 2.15, 0.14), "cedar_timber")
	_box(r, Vector3(2.9, 1.22, 2.4), Vector3(0.14, 2.15, 0.14), "cedar_timber")
	for i in range(4):
		_cyl(r, Vector3(0.7 + i * 0.65, 0.44, 1.75), 0.18, 0.26, 0.66, "terracotta_pot")
	_add_doorway(r, Vector3(-0.3, 0.2, 1.06), 0.98, 1.78)
	_add_window(r, Vector3(1.5, 1.75, 1.06), 0.68, 0.72)
	_add_collider(r, Vector3(0.0, 1.6, 0.0), Vector3(6.6, 3.2, 5.0))


static func _build_h08_shepherd(r: Node3D) -> void:
	_add_apron(r, 7.0, 6.4, "gravel_path")
	_box(r, Vector3(0.0, 1.22, -0.6), Vector3(5.8, 2.45, 3.5), "carved_limestone")
	_box(r, Vector3(0.9, 3.15, -0.6), Vector3(3.3, 1.55, 3.1), "cedar_timber")
	_box(r, Vector3(0.9, 4.05, -0.6), Vector3(3.7, 0.22, 3.5), "weathered_mudbrick", false, 0.0, 9.0)
	_add_ladder(r, Vector3(-1.2, 0.0, 1.35), 2.7, 0.0)
	_box(r, Vector3(0.0, 0.64, 2.35), Vector3(5.8, 1.28, 0.34), "carved_limestone")
	_box(r, Vector3(-2.75, 0.64, 1.1), Vector3(0.34, 1.28, 2.5), "carved_limestone")
	_box(r, Vector3(2.75, 0.64, 1.1), Vector3(0.34, 1.28, 2.5), "carved_limestone")
	_add_doorway(r, Vector3(-1.1, 0.0, 1.16), 1.05, 1.82)
	_add_collider(r, Vector3(0.0, 1.7, 0.2), Vector3(6.0, 3.4, 5.4))


static func _build_h09_copper(r: Node3D) -> void:
	_add_apron(r, 7.6, 6.4, "limestone_courtyard")
	if not _place_persian_house_glb(r, Vector3(0.0, 0.0, -0.45), Vector3(1.02, 0.98, 0.92), 0.0):
		_box(r, Vector3(0.0, 0.24, 0.0), Vector3(6.6, 0.48, 5.4), "limestone_courtyard")
		_box(r, Vector3(0.0, 1.7, -1.2), Vector3(6.2, 2.55, 2.3), "weathered_mudbrick")
		_box(r, Vector3(-2.15, 1.7, 0.72), Vector3(1.85, 2.55, 2.1), "weathered_mudbrick")
		_box(r, Vector3(2.15, 1.7, 0.72), Vector3(1.85, 2.55, 2.1), "weathered_mudbrick")
		_add_parapet_roof(r, Vector2(0.0, -1.2), Vector2(6.3, 2.4), 3.00, "red_rock")
		_add_doorway(r, Vector3(0.0, 0.48, -0.04), 1.12, 1.86)
		_add_timber_eave_canopy(r, Vector3(0.0, 2.60, -0.02), 2.3, 0.92)
		_add_recessed_arch_niche(r, Vector3(-2.15, 1.65, 1.80), 0.74, 1.02)
		_add_recessed_arch_niche(r, Vector3(2.15, 1.65, 1.80), 0.74, 1.02)
		_add_window(r, Vector3(-1.8, 1.85, -0.04), 0.68, 0.72)
		_add_window(r, Vector3(1.8, 1.85, -0.04), 0.68, 0.72)
	for cx in [-0.72, 0.72]:
		_cyl(r, Vector3(cx, 0.72, 0.58), 0.34, 0.28, 0.16, "aged_copper")
	SSNE3DArchKit.build_pomegranate_shrub(r, Vector3(0.65, 0.48, 1.5))
	_add_collider(r, Vector3(0.0, 1.5, 0.0), Vector3(6.4, 3.0, 5.0))


static func _build_h10_elder_cabin(r: Node3D, smoke_puffs: Array) -> void:
	_add_apron(r, 6.8, 5.6, "gravel_path")
	if _place_persian_house_glb(r, Vector3(-0.2, 0.0, -0.15), Vector3(0.86, 0.88, 0.82), 0.0):
		_box(r, Vector3(1.15, 3.85, -0.9), Vector3(0.82, 1.35, 0.82), "smoke_basalt")
		_add_smoke_emitter(r, Vector3(1.15, 4.65, -0.9), smoke_puffs, 2)
	else:
		_box(r, Vector3(0.0, 0.28, 0.0), Vector3(5.8, 0.56, 4.6), "smoke_basalt")
		_box(r, Vector3(-0.3, 1.6, -0.1), Vector3(4.8, 2.25, 3.5), "carved_limestone")
		_box(r, Vector3(-0.3, 2.88, -0.1), Vector3(5.4, 0.34, 4.1), "cedar_timber")
		_box(r, Vector3(-0.3, 3.12, -0.1), Vector3(5.0, 0.22, 3.7), "zagros_earth")
		_box(r, Vector3(1.15, 3.65, -0.9), Vector3(0.88, 1.55, 0.88), "smoke_basalt")
		_add_smoke_emitter(r, Vector3(1.15, 4.55, -0.9), smoke_puffs, 2)
		_box(r, Vector3(2.55, 1.8, 0.0), Vector3(1.25, 0.14, 2.7), "cedar_timber", false, 0.0, 0.0, -16.0)
		_box(r, Vector3(2.5, 0.92, 0.0), Vector3(0.84, 0.82, 1.9), "cedar_timber")
		_add_doorway(r, Vector3(-0.5, 0.56, 1.66), 0.96, 1.74)
		_add_window(r, Vector3(1.1, 1.65, 1.66), 0.65, 0.68)
	_add_collider(r, Vector3(0.0, 1.5, 0.0), Vector3(6.0, 3.0, 4.4))


# ==============================================================================
# 14 DISTINCT, HIGH-DETAIL 3D WORKSHOPS, CIVIC HUBS & LANDMARKS
# ==============================================================================
static func _build_w01_woodcutter_yard(r: Node3D, fire_lights: Array, smoke_puffs: Array) -> void:
	_add_apron(r, 8.6, 6.0, "gravel_path")
	for px in [-2.7, 0.9]:
		for pz in [-1.8, 1.2]:
			_box(r, Vector3(px, 1.55, pz), Vector3(0.24, 3.1, 0.24), "cedar_timber")
	_box(r, Vector3(-0.9, 3.18, -0.3), Vector3(4.4, 0.22, 3.8), "cedar_timber", false, 0.0, 7.0)
	for row in range(3):
		for col_i in range(4 - row):
			_cyl(r, Vector3(-2.1 + col_i * 0.44 + row * 0.22, 0.28 + row * 0.34, 1.75), 0.18, 0.18, 2.3, "cedar_timber")
	_cyl(r, Vector3(2.6, 0.78, -0.2), 1.15, 1.50, 1.35, "smoke_basalt")
	_sphere(r, Vector3(2.6, 1.45, -0.2), 1.18, Vector3(1.0, 0.75, 1.0), "smoke_basalt")
	_box(r, Vector3(2.6, 0.50, 1.18), Vector3(0.68, 0.54, 0.35), "ember_glow")
	_add_fire_light(r, Vector3(2.6, 1.4, 1.5), fire_lights, Color(1.0, 0.48, 0.14), 1.5, 8.5)
	_add_smoke_emitter(r, Vector3(2.6, 2.35, -0.2), smoke_puffs, 3)
	_add_collider(r, Vector3(0.0, 1.5, 0.0), Vector3(7.6, 3.0, 4.8))


static func _build_w02_watermill(r: Node3D, animated_wheels: Array) -> void:
	_add_apron(r, 7.8, 6.2, "limestone_worn_path")
	_box(r, Vector3(-0.6, 1.75, -0.2), Vector3(4.9, 3.5, 4.1), "carved_limestone")
	_add_parapet_roof(r, Vector2(-0.6, -0.2), Vector2(5.0, 4.2), 3.55, "carved_limestone")
	_add_rafters(r, 3.35, 1.88, 4.4, 6)
	_add_doorway(r, Vector3(-1.2, 0.0, 1.86), 1.12, 1.92)
	_add_window(r, Vector3(0.8, 2.1, 1.86), 0.74, 0.78)
	_box(r, Vector3(-1.2, 0.30, 2.5), Vector3(3.6, 0.26, 1.5), "cedar_timber")
	_cyl(r, Vector3(-2.3, 0.78, 2.45), 0.34, 0.40, 0.74, "ivory_cloth")
	_cyl(r, Vector3(-1.55, 0.74, 2.6), 0.30, 0.36, 0.70, "ivory_cloth")
	_box(r, Vector3(2.35, 2.5, -1.6), Vector3(0.78, 0.36, 3.3), "cedar_timber", false, 0.0, 12.0)
	_box(r, Vector3(2.35, 2.62, -1.6), Vector3(0.50, 0.12, 3.2), "qanat_water", false, 0.0, 12.0)
	var wheel := Node3D.new()
	wheel.position = Vector3(2.3, 1.5, 0.3)
	r.add_child(wheel)
	_cyl(wheel, Vector3.ZERO, 0.24, 0.24, 0.90, "cedar_timber")
	for sp_i in range(6):
		var spoke := _box(wheel, Vector3.ZERO, Vector3(0.48, 2.65, 0.16), "cedar_timber")
		spoke.rotation_degrees.x = float(sp_i) * 30.0
	animated_wheels.append(wheel)
	FX_KIT.add_waterwheel_splash(r, Vector3(2.3, 0.45, 0.45), 20)
	_add_collider(r, Vector3(0.0, 1.7, 0.0), Vector3(6.4, 3.4, 5.0))


static func _build_w03_bakery(r: Node3D, fire_lights: Array, smoke_puffs: Array) -> void:
	_add_apron(r, 8.2, 6.4, "limestone_courtyard")
	_box(r, Vector3(0.5, 1.7, -0.4), Vector3(4.9, 3.2, 3.9), "mudbrick_wall")
	_add_corner_quoins(r, Vector3(0.5, 1.7, -0.4), 4.9, 3.2, 3.9)
	_add_parapet_roof(r, Vector2(0.5, -0.4), Vector2(5.0, 4.0), 3.35)
	_add_rafters(r, 3.12, 1.58, 4.4, 6)
	_cyl(r, Vector3(-2.4, 1.08, 0.2), 1.18, 1.38, 1.75, "terracotta_pot")
	_sphere(r, Vector3(-2.4, 1.95, 0.2), 1.20, Vector3(1.0, 0.84, 1.0), "terracotta_pot")
	_box(r, Vector3(-2.4, 2.98, 0.2), Vector3(0.58, 1.15, 0.58), "terracotta_pot")
	_box(r, Vector3(-2.4, 0.98, 1.42), Vector3(0.78, 0.74, 0.36), "flame_core")
	_add_smoke_emitter(r, Vector3(-2.4, 3.68, 0.2), smoke_puffs, 3)
	FX_KIT.add_forge_sparks(r, Vector3(-2.4, 1.35, 1.35), 10)
	_box(r, Vector3(0.6, 0.56, 2.1), Vector3(3.4, 0.94, 0.90), "cedar_timber")
	_box(r, Vector3(0.6, 2.42, 2.1), Vector3(3.8, 0.14, 1.7), "ivory_cloth", false, 0.0, 12.0)
	_add_fire_light(r, Vector3(-2.35, 1.45, 1.95), fire_lights, Color(1.0, 0.58, 0.20), 1.9, 10.0)
	_add_collider(r, Vector3(-0.2, 1.6, 0.2), Vector3(7.2, 3.2, 5.4))


static func _build_w04_blacksmith(r: Node3D, fire_lights: Array, embers: Array, smoke_puffs: Array) -> void:
	_add_apron(r, 8.2, 6.6, "gravel_path")
	_box(r, Vector3(0.0, 0.20, 0.0), Vector3(7.0, 0.40, 5.4), "smoke_basalt")
	for px in [-3.0, 3.0]:
		for pz in [-2.1, 2.1]:
			_box(r, Vector3(px, 1.9, pz), Vector3(0.28, 3.5, 0.28), "cedar_timber")
	_box(r, Vector3(0.0, 3.72, 0.0), Vector3(7.0, 0.26, 5.2), "cedar_timber", false, 0.0, 8.0)
	_box(r, Vector3(-0.4, 1.5, -1.2), Vector3(2.5, 2.6, 1.9), "smoke_basalt")
	_box(r, Vector3(-0.4, 3.7, -1.4), Vector3(1.2, 2.7, 1.2), "terracotta_pot")
	_add_smoke_emitter(r, Vector3(-0.4, 5.15, -1.4), smoke_puffs, 4)
	FX_KIT.add_forge_sparks(r, Vector3(-0.4, 1.35, -0.05), 16)
	_box(r, Vector3(-0.4, 1.18, -0.20), Vector3(1.25, 0.88, 0.36), "flame_outer")
	_box(r, Vector3(-0.4, 1.12, -0.08), Vector3(0.78, 0.54, 0.25), "flame_core")
	_cyl(r, Vector3(0.65, 0.58, 0.92), 0.38, 0.44, 0.74, "cedar_timber")
	_box(r, Vector3(0.65, 1.10, 0.92), Vector3(0.98, 0.36, 0.46), "dark_basalt")
	_cyl(r, Vector3(-1.65, 0.68, 1.05), 0.46, 0.42, 0.96, "cedar_timber")
	_cyl(r, Vector3(-1.65, 1.12, 1.05), 0.40, 0.40, 0.08, "qanat_water")
	SSNE3DArchKit.build_fire_brazier(r, r, Vector3(2.2, 0.40, 1.25), fire_lights, embers, 1.7, 9.5)
	_add_fire_light(r, Vector3(-0.4, 1.55, 0.65), fire_lights, Color(1.0, 0.46, 0.14), 2.2, 11.5)
	_add_collider(r, Vector3(0.0, 1.8, 0.0), Vector3(6.8, 3.6, 5.0))


static func _build_w05_pottery(r: Node3D, fire_lights: Array, smoke_puffs: Array) -> void:
	_add_apron(r, 8.2, 6.4, "limestone_courtyard")
	_box(r, Vector3(-1.1, 1.7, -0.4), Vector3(4.3, 3.2, 3.7), "mudbrick_wall")
	_add_parapet_roof(r, Vector2(-1.1, -0.4), Vector2(4.4, 3.8), 3.35)
	_box(r, Vector3(-1.1, 2.3, 2.05), Vector3(4.1, 0.12, 1.85), "cedar_timber", false, 0.0, 10.0)
	_cyl(r, Vector3(2.45, 1.18, -0.1), 1.08, 1.42, 2.15, "terracotta_pot")
	_sphere(r, Vector3(2.45, 2.25, -0.1), 1.10, Vector3(1.0, 0.96, 1.0), "terracotta_pot")
	_box(r, Vector3(2.45, 0.74, 1.32), Vector3(0.70, 0.76, 0.34), "flame_mid")
	_add_smoke_emitter(r, Vector3(2.45, 3.35, -0.1), smoke_puffs, 3)
	FX_KIT.add_forge_sparks(r, Vector3(2.45, 1.15, 1.25), 10)
	for i in range(5):
		_cyl(r, Vector3(-2.65 + i * 0.74, 0.46, 2.15), 0.22, 0.30, 0.78, "terracotta_pot")
	_add_fire_light(r, Vector3(2.45, 1.25, 1.75), fire_lights, Color(1.0, 0.54, 0.18), 1.8, 9.5)
	_add_collider(r, Vector3(0.2, 1.6, 0.2), Vector3(7.2, 3.2, 5.4))


static func _build_w06_coppersmith(r: Node3D, fire_lights: Array) -> void:
	_add_apron(r, 7.2, 6.2, "limestone_courtyard")
	_box(r, Vector3(0.0, 1.7, -0.9), Vector3(5.6, 3.2, 3.1), "weathered_mudbrick")
	_add_parapet_roof(r, Vector2(0.0, -0.9), Vector2(5.7, 3.2), 3.35)
	for px in [-2.5, 0.0, 2.5]:
		_box(r, Vector3(px, 1.35, 1.95), Vector3(0.18, 2.6, 0.18), "cedar_timber")
	_box(r, Vector3(0.0, 2.68, 1.22), Vector3(5.8, 0.14, 2.3), "cedar_timber", false, 0.0, 10.0)
	_box(r, Vector3(0.85, 0.54, 1.38), Vector3(2.9, 0.88, 0.92), "cedar_timber")
	for cx in [-0.1, 0.78, 1.66]:
		_cyl(r, Vector3(cx, 1.15, 1.38), 0.36, 0.26, 0.40, "aged_copper")
	_cyl(r, Vector3(-1.55, 0.44, 1.32), 0.60, 0.70, 0.78, "smoke_basalt")
	_cyl(r, Vector3(-1.55, 0.86, 1.32), 0.46, 0.46, 0.12, "ember_glow")
	_add_fire_light(r, Vector3(-1.55, 1.35, 1.55), fire_lights, Color(1.0, 0.56, 0.22), 1.5, 8.5)
	_add_collider(r, Vector3(0.0, 1.6, 0.2), Vector3(6.0, 3.2, 5.0))


static func _build_w07_carpenter(r: Node3D) -> void:
	_add_apron(r, 7.8, 5.8, "gravel_path")
	for px in [-3.1, 0.0, 3.1]:
		for pz in [-1.65, 1.65]:
			_box(r, Vector3(px, 1.6, pz), Vector3(0.24, 3.2, 0.24), "cedar_timber")
	_box(r, Vector3(0.0, 3.28, 0.0), Vector3(7.0, 0.20, 4.1), "cedar_timber", false, 0.0, 7.0)
	_box(r, Vector3(-1.15, 0.56, 0.0), Vector3(2.7, 0.90, 1.05), "cedar_timber")
	_box(r, Vector3(1.85, 0.44, -0.4), Vector3(2.3, 0.68, 1.25), "cedar_timber")
	SSNE3DArchKit.build_caravan_cart(r, Vector3(1.45, 0.0, 2.35), 18.0, false)
	_add_collider(r, Vector3(0.0, 1.6, 0.0), Vector3(6.8, 3.2, 4.4))


static func _build_w08_weaver_dye(r: Node3D) -> void:
	_add_apron(r, 7.8, 6.6, "limestone_courtyard")
	_box(r, Vector3(0.6, 1.85, -1.0), Vector3(5.2, 3.5, 3.1), "mudbrick_wall")
	_add_parapet_roof(r, Vector2(0.6, -1.0), Vector2(5.3, 3.2), 3.65)
	_add_draped_rug(r, Vector3(1.6, 3.3, 0.64), 1.12, 0.94, "crimson_cloth")
	_box(r, Vector3(-0.2, 0.18, 1.55), Vector3(6.6, 0.36, 3.1), "limestone_courtyard")
	var dye_mats: Array = ["lapis_frieze", "crimson_cloth", "turquoise_tile", "aged_copper"]
	for i in range(4):
		var vx: float = -2.15 + float(i) * 1.28
		_cyl(r, Vector3(vx, 0.50, 1.4), 0.50, 0.56, 0.64, "carved_limestone")
		_cyl(r, Vector3(vx, 0.80, 1.4), 0.40, 0.40, 0.08, str(dye_mats[i]))
	_box(r, Vector3(-2.7, 1.45, -0.5), Vector3(0.14, 2.7, 0.14), "cedar_timber")
	_box(r, Vector3(-2.7, 1.45, 1.25), Vector3(0.14, 2.7, 0.14), "cedar_timber")
	_box(r, Vector3(-2.7, 2.7, 0.38), Vector3(0.14, 0.14, 1.95), "cedar_timber")
	_add_cloth_panel(r, Vector3(-2.7, 1.92, 0.0), 0.72, 1.48, "crimson", 90.0)
	_add_cloth_panel(r, Vector3(-2.7, 1.92, 0.78), 0.72, 1.48, "lapis", 90.0)
	_add_collider(r, Vector3(0.0, 1.7, 0.2), Vector3(6.8, 3.4, 5.4))


static func _build_w09_livestock(r: Node3D) -> void:
	_box(r, Vector3(0.0, 0.64, -2.9), Vector3(8.4, 1.28, 0.40), "carved_limestone")
	_box(r, Vector3(0.0, 0.64, 2.9), Vector3(8.4, 1.28, 0.40), "carved_limestone")
	_box(r, Vector3(-4.1, 0.64, 0.0), Vector3(0.40, 1.28, 5.8), "carved_limestone")
	_box(r, Vector3(4.1, 0.64, 0.0), Vector3(0.40, 1.28, 5.8), "carved_limestone")
	for px in [-3.5, 0.0, 3.5]:
		_box(r, Vector3(px, 1.38, -0.85), Vector3(0.22, 2.7, 0.22), "cedar_timber")
	_box(r, Vector3(0.0, 2.72, -1.75), Vector3(7.8, 0.18, 2.5), "cedar_timber", false, 0.0, 10.0)
	SSNE3DArchKit.build_water_trough(r, Vector3(-1.85, 0.0, 1.45), 0.0)
	for sp in [Vector3(-1.6, 0.56, -0.2), Vector3(0.4, 0.56, 0.85), Vector3(2.15, 0.56, -0.4), Vector3(1.15, 0.56, 1.55), Vector3(-2.6, 0.56, -1.1)]:
		_sphere(r, sp as Vector3, 0.44, Vector3(1.32, 0.92, 0.92), "ivory_cloth")
		_sphere(r, (sp as Vector3) + Vector3(0.50, 0.14, 0.0), 0.21, Vector3(1.0, 1.0, 1.0), "smoke_basalt")
	_add_collider(r, Vector3(0.0, 1.2, 0.0), Vector3(8.4, 2.4, 6.0))


static func _build_w10_tannery(r: Node3D) -> void:
	_add_apron(r, 8.0, 6.0, "gravel_path")
	_box(r, Vector3(1.45, 1.5, -1.1), Vector3(3.9, 2.8, 3.1), "weathered_mudbrick")
	_add_parapet_roof(r, Vector2(1.45, -1.1), Vector2(4.0, 3.2), 2.95)
	_box(r, Vector3(-1.45, 0.18, 0.55), Vector3(4.3, 0.36, 3.9), "carved_limestone")
	for px in [-2.35, -0.55]:
		for pz in [-0.35, 1.45]:
			_box(r, Vector3(px, 0.38, pz), Vector3(1.38, 0.10, 1.38), "smoke_basalt")
	_box(r, Vector3(2.7, 1.3, 1.45), Vector3(1.55, 1.65, 0.12), "terracotta_pot", false, 18.0)
	_add_collider(r, Vector3(0.0, 1.4, 0.0), Vector3(7.0, 2.8, 5.0))


static func _build_w11_herbalist(r: Node3D) -> void:
	_add_apron(r, 5.8, 4.4, "limestone_courtyard")
	for px in [-2.25, 2.25]:
		for pz in [-1.55, 1.55]:
			_box(r, Vector3(px, 1.5, pz), Vector3(0.18, 3.0, 0.18), "cedar_timber")
	_box(r, Vector3(-1.5, 3.02, 0.0), Vector3(1.65, 0.12, 3.5), "crimson_cloth", false, 0.0, 8.0)
	_box(r, Vector3(0.0, 3.02, 0.0), Vector3(1.45, 0.12, 3.5), "ivory_cloth", false, 0.0, 8.0)
	_box(r, Vector3(1.5, 3.02, 0.0), Vector3(1.65, 0.12, 3.5), "lapis_cloth", false, 0.0, 8.0)
	_box(r, Vector3(0.0, 0.54, -0.4), Vector3(3.9, 0.88, 1.05), "cedar_timber")
	for bx in [-1.3, -0.45, 0.45, 1.3]:
		_cyl(r, Vector3(bx, 1.14, -0.4), 0.25, 0.20, 0.36, "terracotta_pot")
	_add_collider(r, Vector3(0.0, 1.4, 0.0), Vector3(4.8, 2.8, 3.4))


static func _make_water_disc(radius: float, segs: int = 40) -> ArrayMesh:
	# Flat disc with UVs centred on the middle, so the radial-pool foam ring and depth gradient work.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(segs):
		var a0: float = TAU * float(i) / float(segs)
		var a1: float = TAU * float(i + 1) / float(segs)
		var p0 := Vector3(cos(a0) * radius, 0.0, sin(a0) * radius)
		var p1 := Vector3(cos(a1) * radius, 0.0, sin(a1) * radius)
		var uv0 := Vector2(p0.x / (radius * 2.0) + 0.5, p0.z / (radius * 2.0) + 0.5)
		var uv1 := Vector2(p1.x / (radius * 2.0) + 0.5, p1.z / (radius * 2.0) + 0.5)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(Vector3.ZERO)
		st.set_normal(Vector3.UP)
		st.set_uv(uv0)
		st.add_vertex(p0)
		st.set_normal(Vector3.UP)
		st.set_uv(uv1)
		st.add_vertex(p1)
	return st.commit()


static func _build_c01_chenar_square(r: Node3D, water_mats: Array = []) -> void:
	# Stepped Octagonal Stone Pool (Stylized Water Shader) + Wind-Swaying 3D Ancient Chenar Tree + Drifting Leaves
	_cyl(r, Vector3(0.0, 0.24, 0.0), 4.8, 5.15, 0.48, "carved_limestone", false, 8)
	_cyl(r, Vector3(0.0, 0.56, 0.0), 4.05, 4.25, 0.48, "turquoise_tile", false, 8)
	var pool_mi := MeshInstance3D.new()
	pool_mi.mesh = _make_water_disc(4.02, 40)
	var pool_mat := FX_KIT.make_stylized_water_material(true, 0.26)
	pool_mat.set_shader_parameter("deep_color", Color(0.05, 0.30, 0.38, 0.985))
	pool_mat.set_shader_parameter("shallow_color", Color(0.09, 0.46, 0.50, 0.975))
	pool_mat.set_shader_parameter("foam_color", Color(0.78, 0.90, 0.90, 0.97))
	pool_mat.set_shader_parameter("foam_width", 0.09)
	pool_mat.set_shader_parameter("roughness_val", 0.34)
	pool_mat.set_shader_parameter("fresnel_mix", 0.14)
	pool_mat.set_shader_parameter("foam_mix", 0.55)
	pool_mat.set_shader_parameter("wave_amp", 0.012)
	pool_mi.material_override = pool_mat
	# Round water disc resting just above the turquoise tile floor (0.80), so the basin shows water.
	pool_mi.position = Vector3(0.0, 0.806, 0.0)
	pool_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(pool_mi)
	water_mats.append(pool_mat)
	_cyl(r, Vector3(0.0, 0.88, 0.0), 1.65, 1.88, 0.58, "carved_limestone", false, 8)
	# Monumental ancient Chenar: real trunk, branches and airy leaf cards (no faceted crown).
	var ancient := FLORA_KIT.spawn_tree(r, "chenar", Vector3(0.0, 0.86, 0.0), 1.65, 18.0, false)
	ancient.name = "AncientChenarTree"
	FX_KIT.add_falling_chenar_leaves(r, Vector3(0.0, 4.6, 0.0))
	# 4 Carved stone plaza benches around the octagonal pool
	for a_i in range(4):
		var ang: float = float(a_i) * (TAU / 4.0) + PI * 0.25
		_box(r, Vector3(cos(ang) * 5.8, 0.35, sin(ang) * 5.8), Vector3(1.8, 0.52, 0.55), "carved_limestone", false, rad_to_deg(-ang))
	_add_collider(r, Vector3(0.0, 1.6, 0.0), Vector3(5.8, 3.2, 5.8))


static func _build_c02_caravanserai(r: Node3D, fire_lights: Array, embers: Array) -> void:
	_box(r, Vector3(0.0, 0.26, 0.0), Vector3(12.2, 0.52, 10.2), "limestone_plaza")
	_box(r, Vector3(0.0, 2.2, -4.3), Vector3(11.2, 3.7, 1.25), "mudbrick_wall")
	_box(r, Vector3(-5.0, 2.2, 0.0), Vector3(1.25, 3.7, 9.0), "mudbrick_wall")
	_box(r, Vector3(5.0, 2.2, 0.0), Vector3(1.25, 3.7, 9.0), "mudbrick_wall")
	_box(r, Vector3(-3.4, 2.2, 4.3), Vector3(4.3, 3.7, 1.25), "mudbrick_wall")
	_box(r, Vector3(3.4, 2.2, 4.3), Vector3(4.3, 3.7, 1.25), "mudbrick_wall")
	_box(r, Vector3(0.0, 3.95, 4.3), Vector3(3.6, 1.55, 1.48), "carved_limestone")
	_box(r, Vector3(0.0, 4.86, 4.3), Vector3(3.8, 0.36, 1.58), "lapis_frieze")
	for cx in [-5.25, 5.25]:
		for cz in [-4.45, 4.45]:
			_box(r, Vector3(cx, 2.75, cz), Vector3(1.95, 4.9, 1.95), "carved_limestone")
	SSNE3DArchKit.add_merlon_row(r, Vector3(-4.3, 4.18, 4.3), Vector3(1.0, 0.0, 0.0), 8, 1.22, "carved_limestone")
	_add_recessed_arch_niche(r, Vector3(-3.3, 2.1, 4.96), 0.96, 1.38)
	_add_recessed_arch_niche(r, Vector3(3.3, 2.1, 4.96), 0.96, 1.38)
	SSNE3DArchKit.build_fire_brazier(r, r, Vector3(-2.2, 0.52, 5.4), fire_lights, embers, 1.9, 12.0)
	SSNE3DArchKit.build_fire_brazier(r, r, Vector3(2.2, 0.52, 5.4), fire_lights, embers, 1.9, 12.0)
	_add_collider(r, Vector3(0.0, 2.2, -0.5), Vector3(11.6, 4.4, 8.6))


static func _build_l01_nameless_stone(r: Node3D, fire_lights: Array) -> void:
	_box(r, Vector3(0.0, 0.34, 0.0), Vector3(7.6, 0.68, 5.8), "carved_limestone")
	_box(r, Vector3(0.0, 0.82, -0.6), Vector3(5.6, 0.46, 4.0), "carved_limestone")
	_box(r, Vector3(2.2, 1.75, -0.9), Vector3(2.5, 2.3, 1.9), "carved_limestone")
	_box(r, Vector3(2.2, 1.38, 0.02), Vector3(1.2, 1.4, 0.44), "dark_basalt")
	_box(r, Vector3(2.2, 0.88, 0.90), Vector3(2.0, 0.44, 1.9), "turquoise_tile")
	_box(r, Vector3(2.2, 1.06, 0.90), Vector3(1.55, 0.16, 1.48), "qanat_water")
	FX_KIT.add_waterwheel_splash(r, Vector3(2.2, 1.15, 0.42), 12)
	_box(r, Vector3(-1.15, 2.9, -0.5), Vector3(1.42, 4.1, 1.12), "dark_basalt")
	for ly in [1.75, 2.18, 2.61, 3.04, 3.47, 3.90, 4.33]:
		_box(r, Vector3(-1.15, ly, 0.08), Vector3(1.02, 0.08, 0.08), "lapis_frieze")
	_add_fire_light(r, Vector3(-1.15, 2.8, 1.0), fire_lights, Color(0.28, 0.58, 0.98), 2.1, 11.5)
	_add_collider(r, Vector3(0.0, 1.8, -0.5), Vector3(6.4, 3.6, 4.4))


# ==============================================================================
# TRUE 3D STREET LANTERNS, BRIDGES, RETAINING WALLS & ZAGROS NATURE
# ==============================================================================
static func build_street_lantern(parent: Node3D, pos: Vector3, night_fixtures: Array) -> void:
	FX_KIT.add_copper_lantern_post(parent, pos, night_fixtures)


static func build_stone_bridge(parent: Node3D, pos: Vector3, yaw_deg: float = 0.0) -> void:
	var b := Node3D.new()
	b.position = pos
	b.rotation_degrees.y = yaw_deg
	b.scale = Vector3.ONE * 1.48
	parent.add_child(b)
	var br_glb := FX_KIT.instantiate_sculptural_glb("res://assets/models/sculptural_lowpoly/persian_stone_arch_bridge.glb", true)
	if br_glb != null:
		b.add_child(br_glb)
		_add_collider(b, Vector3(-2.0, 0.92, 0.0), Vector3(0.45, 0.90, 6.8))
		_add_collider(b, Vector3(2.0, 0.92, 0.0), Vector3(0.45, 0.90, 6.8))
		return
	_box(b, Vector3(0.0, 0.44, 0.0), Vector3(4.4, 0.36, 6.8), "limestone_plaza")
	_box(b, Vector3(-2.05, 0.92, 0.0), Vector3(0.40, 0.78, 6.8), "carved_limestone", true)
	_box(b, Vector3(2.05, 0.92, 0.0), Vector3(0.40, 0.78, 6.8), "carved_limestone", true)
	_box(b, Vector3(0.0, 0.20, -3.7), Vector3(4.4, 0.24, 1.2), "limestone_worn_path", false, 0.0, 14.0)
	_box(b, Vector3(0.0, 0.20, 3.7), Vector3(4.4, 0.24, 1.2), "limestone_worn_path", false, 0.0, -14.0)


static func build_wood_bridge(parent: Node3D, pos: Vector3, yaw_deg: float = 0.0) -> void:
	var b := Node3D.new()
	b.position = pos
	b.rotation_degrees.y = yaw_deg
	b.scale = Vector3.ONE * 1.45
	parent.add_child(b)
	_box(b, Vector3(0.0, 0.34, 0.0), Vector3(3.2, 0.22, 4.8), "cedar_timber")
	for px in [-1.5, 1.5]:
		_box(b, Vector3(px, 0.86, 0.0), Vector3(0.14, 0.14, 4.8), "cedar_timber")
		for pz in [-2.1, 0.0, 2.1]:
			_box(b, Vector3(px, 0.58, pz), Vector3(0.16, 0.92, 0.16), "cedar_timber", true)


static func build_retaining_wall(parent: Node3D, pos: Vector3, length_m: float = 6.5, yaw_deg: float = 0.0) -> void:
	var w := Node3D.new()
	w.position = pos
	w.rotation_degrees.y = yaw_deg
	w.scale = Vector3.ONE * 1.38
	parent.add_child(w)
	var wall_glb := FX_KIT.instantiate_sculptural_glb("res://assets/models/sculptural_lowpoly/persian_terrace_wall.glb", true)
	if wall_glb != null:
		wall_glb.scale = Vector3(maxf(0.55, length_m / 6.8), 1.0, 1.0)
		w.add_child(wall_glb)
		_add_collider(w, Vector3(0.0, 0.72, 0.0), Vector3(length_m, 1.44, 1.20))
		return
	_box(w, Vector3(0.0, 0.68, 0.0), Vector3(length_m, 1.36, 1.15), "carved_limestone", true)
	_box(w, Vector3(0.0, 1.40, 0.0), Vector3(length_m + 0.22, 0.18, 1.30), "limestone_worn_path")
	for bx in [-length_m * 0.35, 0.0, length_m * 0.35]:
		_box(w, Vector3(bx, 0.58, 0.68), Vector3(0.68, 1.16, 0.48), "carved_limestone")


static func build_amphora_cluster(parent: Node3D, pos: Vector3, yaw_deg: float = 0.0, sc: float = 1.0) -> void:
	var a := Node3D.new()
	a.position = pos
	a.rotation_degrees.y = yaw_deg
	a.scale = Vector3.ONE * sc
	parent.add_child(a)
	var amp_glb := FX_KIT.instantiate_sculptural_glb("res://assets/models/sculptural_lowpoly/persian_amphora_cluster.glb", true)
	if amp_glb != null:
		a.add_child(amp_glb)
		return
	_cyl(a, Vector3(-0.22, 0.38, 0.0), 0.18, 0.24, 0.76, "terracotta_pot")
	_cyl(a, Vector3(0.24, 0.28, 0.12), 0.16, 0.20, 0.56, "terracotta_pot")


static func build_zagros_oak(parent: Node3D, pos: Vector3, sc: float = 1.0, is_shrub: bool = false) -> void:
	if is_shrub:
		var sh_sp: String = "gavan" if int(absf(pos.x + pos.z)) % 2 == 0 else "dermaneh"
		FLORA_KIT.spawn_shrub(parent, sh_sp, pos, sc * 1.05)
	else:
		var tr_sp: String = "baloot" if int(absf(pos.x * 3.0 + pos.z)) % 3 != 0 else "beneh"
		FLORA_KIT.spawn_tree(parent, tr_sp, pos, sc * 1.02)


static func build_walnut_tree(parent: Node3D, pos: Vector3, sc: float = 1.0) -> void:
	FLORA_KIT.spawn_tree(parent, "chenar", pos, sc * 1.05)


# ==============================================================================
# ZAGROS FOOTHILL MOUNTAIN BACKDROP, MICRO-PROPS & VILLAGE WILDLIFE
# ==============================================================================
static func build_zagros_mountain_backdrop(parent: Node3D) -> void:
	# Monumental sculpted triangulated Zagros karst limestone peaks framing the North & NW horizon
	var peak_specs: Array = [
		[Vector3(-76.0, -1.5, -80.0), Vector3(1.75, 1.08, 1.55), 14.0],
		[Vector3(-34.0, -1.5, -86.0), Vector3(2.05, 1.28, 1.65), -11.0],
		[Vector3(14.0, -1.5, -88.0), Vector3(2.25, 1.42, 1.72), 8.0],
		[Vector3(58.0, -1.5, -82.0), Vector3(1.85, 1.15, 1.55), -16.0],
		[Vector3(88.0, -1.5, -68.0), Vector3(1.45, 0.88, 1.45), -32.0],
		[Vector3(-92.0, -1.5, -50.0), Vector3(1.55, 0.92, 1.65), 62.0],
		# Lower terraced karst foothills blending into northern village slopes
		[Vector3(-52.0, -2.0, -68.0), Vector3(1.22, 0.56, 1.12), 22.0],
		[Vector3(-6.0, -2.0, -70.0), Vector3(1.38, 0.64, 1.18), -18.0],
		[Vector3(38.0, -2.0, -69.0), Vector3(1.26, 0.58, 1.12), 11.0],
	]
	var placed_any: bool = false
	for ps in peak_specs:
		var m_glb := FX_KIT.instantiate_sculptural_glb("res://assets/models/sculptural_lowpoly/zagros_karst_mountain.glb", false)
		if m_glb != null:
			m_glb.position = ps[0] as Vector3
			m_glb.scale = ps[1] as Vector3
			m_glb.rotation_degrees.y = float(ps[2])
			parent.add_child(m_glb)
			placed_any = true
	if placed_any:
		return
	# Fallback if .glb files have not synced yet
	var ridge_specs: Array = [
		[Vector3(-72.0, 11.5, -78.0), Vector3(44.0, 24.0, 24.0), "red_rock", 8.0],
		[Vector3(-32.0, 14.5, -82.0), Vector3(48.0, 30.0, 26.0), "karst_ridge", -6.0],
		[Vector3(12.0, 17.5, -84.0), Vector3(52.0, 36.0, 26.0), "karst_ridge", 5.0],
		[Vector3(54.0, 13.5, -79.0), Vector3(44.0, 28.0, 24.0), "red_rock", -10.0],
	]
	for rs in ridge_specs:
		var mi := _box(parent, rs[0] as Vector3, rs[1] as Vector3, str(rs[2]), false, float(rs[3]))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func build_bazaar_carpet_display(parent: Node3D, pos: Vector3, yaw_deg: float = 0.0) -> void:
	var c := Node3D.new()
	c.position = pos
	c.rotation_degrees.y = yaw_deg
	parent.add_child(c)
	_box(c, Vector3(0.0, 0.05, 0.0), Vector3(2.8, 0.06, 1.9), "crimson_cloth")
	_box(c, Vector3(0.0, 0.08, 0.0), Vector3(2.1, 0.04, 1.3), "lapis_cloth")
	_cyl(c, Vector3(-0.95, 0.36, -0.55), 0.20, 0.26, 0.58, "terracotta_pot")
	_cyl(c, Vector3(0.92, 0.30, -0.50), 0.24, 0.20, 0.42, "aged_copper")


static func build_wheat_sheaves_cluster(parent: Node3D, pos: Vector3) -> void:
	var g := Node3D.new()
	g.position = pos
	parent.add_child(g)
	for off in [Vector3(-0.7, 0.55, 0.0), Vector3(0.0, 0.62, -0.5), Vector3(0.75, 0.52, 0.25)]:
		_cyl(g, off as Vector3, 0.22, 0.44, 1.15, "ivory_cloth", false, 8)
		_cyl(g, (off as Vector3) + Vector3(0.0, 0.08, 0.0), 0.30, 0.30, 0.12, "cedar_timber", false, 8)


static func build_royal_banner_post(parent: Node3D, pos: Vector3, use_crimson: bool = true) -> void:
	var p := Node3D.new()
	p.position = pos
	p.scale = Vector3.ONE * 1.26
	parent.add_child(p)
	_box(p, Vector3(0.0, 0.18, 0.0), Vector3(0.55, 0.36, 0.55), "carved_limestone")
	_cyl(p, Vector3(0.0, 2.1, 0.0), 0.08, 0.11, 3.9, "cedar_timber", false, 8)
	_box(p, Vector3(0.45, 3.62, 0.0), Vector3(0.92, 0.09, 0.09), "cedar_timber")
	_box(p, Vector3(0.48, 2.02, 0.0), Vector3(0.74, 0.06, 0.06), "cedar_timber")
	_add_cloth_panel(p, Vector3(0.48, 2.82, 0.0), 0.68, 1.52, "crimson" if use_crimson else "lapis")
	for ti in range(5):
		var tx: float = 0.22 + float(ti) * 0.13
		_box(p, Vector3(tx, 1.95, 0.0), Vector3(0.032, 0.12, 0.032), "aged_copper")


static func build_river_reeds(parent: Node3D, pos: Vector3) -> void:
	var rd := Node3D.new()
	rd.position = pos
	parent.add_child(rd)
	for i in range(5):
		var ox: float = (float(i) - 2.0) * 0.28
		var oz: float = sin(float(i) * 1.7) * 0.25
		_box(rd, Vector3(ox, 0.55, oz), Vector3(0.08, 1.1 + float(i % 2) * 0.3, 0.08), "cypress_foliage", false, float(i) * 22.0, 8.0)


static func build_village_animal(parent: Node3D, pos: Vector3, is_dog: bool = false) -> Node3D:
	var a := Node3D.new()
	a.position = pos
	parent.add_child(a)
	if is_dog:
		_box(a, Vector3(0.0, 0.42, 0.0), Vector3(0.85, 0.42, 0.38), "weathered_mudbrick")
		_box(a, Vector3(0.48, 0.58, 0.0), Vector3(0.32, 0.30, 0.30), "cedar_timber")
		_box(a, Vector3(-0.48, 0.55, 0.0), Vector3(0.24, 0.10, 0.10), "cedar_timber", false, 0.0, 0.0, 28.0)
	else:
		# Village chicken
		_sphere(a, Vector3(0.0, 0.24, 0.0), 0.18, Vector3(1.2, 0.9, 0.9), "ivory_cloth")
		_sphere(a, Vector3(0.18, 0.36, 0.0), 0.10, Vector3(1.0, 1.0, 1.0), "terracotta_pot")
	return a


static func build_wet_riverbank_cluster(parent: Node3D, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var c := Node3D.new()
	c.position = pos
	parent.add_child(c)
	var wmat := FX_KIT.get_wet_stone_material()
	for i in range(4):
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = rng.randf_range(0.32, 0.62)
		sm.height = sm.radius * 1.25
		sm.radial_segments = 8
		sm.rings = 5
		mi.mesh = sm
		mi.material_override = wmat
		mi.position = Vector3(rng.randf_range(-1.1, 1.1), sm.radius * 0.35, rng.randf_range(-1.1, 1.1))
		mi.scale = Vector3(rng.randf_range(0.9, 1.4), rng.randf_range(0.5, 0.8), rng.randf_range(0.9, 1.3))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		c.add_child(mi)


static func build_river_stepping_stones(parent: Node3D, pos: Vector3, yaw_deg: float = 0.0) -> void:
	var f := Node3D.new()
	f.position = pos
	f.rotation_degrees.y = yaw_deg
	parent.add_child(f)
	var wmat := FX_KIT.get_wet_stone_material()
	for i in range(6):
		var ox: float = (float(i) - 2.5) * 1.22
		var oz: float = sin(float(i) * 1.3) * 0.32
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.48
		cm.bottom_radius = 0.56
		cm.height = 0.32
		cm.radial_segments = 8
		mi.mesh = cm
		mi.material_override = wmat
		mi.position = Vector3(ox, 0.14, oz)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.add_child(mi)
