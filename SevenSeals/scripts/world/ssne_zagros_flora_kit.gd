extends RefCounted
## ==============================================================================
## SEVEN SEALS — ZAGROS NATIVE FLORA KIT (PURE VERTEX-TESSELLATION LOD ENGINE)
## Book I: روستای چنار (Chenar Village — Zagros Foothills, ~500 BCE)
## ==============================================================================
## 5 Native Trees: "chenar", "baloot", "sarv", "anar", "beneh"
## 5 Native Shrubs: "gavan", "zereshk", "badam", "dermaneh", "nastaran"
##
## PURE CONSTANT-SILHOUETTE VERTEX-TESSELLATION LOD (Godot 4.7.2 / Android ES 3.0):
## - ZERO shape popping! 100% of trunks, roots, branches, canopy clusters, and
##   shrub envelopes stay IDENTICAL in position, count, size, and silhouette
##   across LOD0, LOD1, and LOD2.
## - ONLY polygon/vertex tessellation reduces with distance:
##   * Wood tubes (trunks/branches/roots): radial sides 8->5->3 & path segs 5->3->2
##   * Foliage cards: curved 2x2 dome (8 tris) -> 1x2 bow (4 tris) -> 1x1 quad (2 tris)
##   * Limestone outcrops: all 4 sub-boulders kept, radial sides 8->5->3
## ==============================================================================

const LOD_ALGO = preload("res://scripts/world/ssne_tessellation_lod_algo.gd")

const TREE_SPECIES: Array[String] = ["chenar", "baloot", "sarv", "anar", "beneh"]
const SHRUB_SPECIES: Array[String] = ["gavan", "zereshk", "badam", "dermaneh", "nastaran"]

const TREE_LOD0_END: float = 24.0
const TREE_LOD1_END: float = 54.0
const TREE_LOD2_END: float = 152.0

const SHRUB_LOD0_END: float = 15.0
const SHRUB_LOD1_END: float = 34.0
const SHRUB_LOD2_END: float = 82.0

static var _mesh_cache: Dictionary = {}
static var _bark_mat_cache: Dictionary = {}
static var _leaf_mat_cache: Dictionary = {}
static var _wind_shader: Shader = null
static var _bark_snow_shader: Shader = null
static var _rock_snow_shader: Shader = null
static var _active_season: String = "autumn"
static var _active_season_progress: float = 0.5
static var _active_day_of_year: int = 196


# ==============================================================================
# PUBLIC API
# ==============================================================================
static func spawn_tree(parent: Node3D, species: String, pos: Vector3, scale_mult: float = 1.0, yaw_deg: float = -1.0, add_collider: bool = true) -> Node3D:
	var sp: String = species if TREE_SPECIES.has(species) else "baloot"
	var root := Node3D.new()
	root.name = "FloraTree_%s" % sp
	root.position = pos
	var final_yaw: float = yaw_deg if yaw_deg >= 0.0 else fmod(absf(pos.x * 37.3 + pos.z * 19.7 + float(sp.length()) * 53.0), 360.0)
	root.rotation_degrees.y = final_yaw
	root.scale = Vector3.ONE * scale_mult
	parent.add_child(root)

	_attach_lod_tier(root, sp, 0, 0.0, TREE_LOD0_END, true)
	_attach_lod_tier(root, sp, 1, TREE_LOD0_END, TREE_LOD1_END, true)
	_attach_lod_tier(root, sp, 2, TREE_LOD1_END, TREE_LOD2_END, false)

	if add_collider:
		var col_r: float = _get_trunk_collider_radius(sp)
		var col_h: float = 2.8 if sp != "anar" else 1.8
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = col_r
		cyl.height = col_h
		cs.shape = cyl
		cs.position = Vector3(0.0, col_h * 0.5, 0.0)
		sb.add_child(cs)
		root.add_child(sb)
	return root


static func spawn_shrub(parent: Node3D, species: String, pos: Vector3, scale_mult: float = 1.0, yaw_deg: float = -1.0) -> Node3D:
	var sp: String = species if SHRUB_SPECIES.has(species) else "dermaneh"
	var root := Node3D.new()
	root.name = "FloraShrub_%s" % sp
	root.position = pos
	var final_yaw: float = yaw_deg if yaw_deg >= 0.0 else fmod(absf(pos.x * 41.1 + pos.z * 29.3 + float(sp.length()) * 17.0), 360.0)
	root.rotation_degrees.y = final_yaw
	root.scale = Vector3.ONE * scale_mult
	parent.add_child(root)

	_attach_lod_tier(root, sp, 0, 0.0, SHRUB_LOD0_END, true)
	_attach_lod_tier(root, sp, 1, SHRUB_LOD0_END, SHRUB_LOD1_END, false)
	_attach_lod_tier(root, sp, 2, SHRUB_LOD1_END, SHRUB_LOD2_END, false)
	return root


static func prewarm_all() -> void:
	for sp in TREE_SPECIES:
		for lod in range(3):
			_get_or_build_mesh(sp, lod)
	for sp in SHRUB_SPECIES:
		for lod in range(3):
			_get_or_build_mesh(sp, lod)


static func _attach_lod_tier(parent: Node3D, species: String, lod: int, r_begin: float, r_end: float, cast_shadows: bool) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "LOD%d" % lod
	mi.mesh = _get_or_build_mesh(species, lod)
	mi.visibility_range_begin = r_begin
	mi.visibility_range_end = r_end
	mi.visibility_range_begin_margin = 2.0 if r_begin > 0.0 else 0.0
	mi.visibility_range_end_margin = 2.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


static func _get_trunk_collider_radius(species: String) -> float:
	match species:
		"chenar": return 0.52
		"baloot": return 0.44
		"sarv": return 0.30
		"anar": return 0.34
		"beneh": return 0.38
		_: return 0.36


static func _get_or_build_mesh(species: String, lod: int) -> ArrayMesh:
	var key: String = "%s_lod%d" % [species, lod]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh

	var st_wood := SurfaceTool.new()
	st_wood.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_leaf := SurfaceTool.new()
	st_leaf.begin(Mesh.PRIMITIVE_TRIANGLES)

	var is_shrub: bool = SHRUB_SPECIES.has(species)
	if is_shrub:
		_build_shrub_geometry(st_wood, st_leaf, species, lod)
	else:
		_build_tree_geometry(st_wood, st_leaf, species, lod)

	var mesh := ArrayMesh.new()
	st_wood.commit(mesh)
	var wood_surf_idx: int = mesh.get_surface_count() - 1
	if wood_surf_idx >= 0:
		mesh.surface_set_material(wood_surf_idx, _get_bark_material(species))

	st_leaf.commit(mesh)
	var leaf_surf_idx: int = mesh.get_surface_count() - 1
	if leaf_surf_idx >= 0:
		mesh.surface_set_material(leaf_surf_idx, _get_leaf_material(species, lod))

	_mesh_cache[key] = mesh
	return mesh


# ==============================================================================
# 5 NATIVE TREES — 100% IDENTICAL FORM & SILHOUETTE, PURE VERTEX TESSELLATION LOD
# ==============================================================================
static func _build_tree_geometry(st_wood: SurfaceTool, st_leaf: SurfaceTool, species: String, lod: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7001 + species.hash()

	var trunk_sides: int = 8 if lod == 0 else (5 if lod == 1 else 3)
	var branch_sides: int = 6 if lod == 0 else (4 if lod == 1 else 3)
	var root_sides: int = 5 if lod == 0 else (4 if lod == 1 else 3)

	match species:
		"chenar":
			var trunk_pts: Array[Vector3] = [
				Vector3(0.0, -0.18, 0.0), Vector3(0.05, 0.70, 0.02),
				Vector3(-0.04, 1.55, 0.05), Vector3(0.06, 2.35, -0.04), Vector3(0.02, 3.05, 0.0)
			]
			var trunk_rads: Array[float] = [0.48, 0.35, 0.30, 0.26, 0.20]
			_add_tapered_tube(st_wood, _simplify_path(trunk_pts, lod), _simplify_rads(trunk_rads, lod), trunk_sides, Color(0.56, 0.53, 0.47), Color(0.82, 0.78, 0.70))
			_add_buttress_roots(st_wood, 5, 0.40, 1.32, 0.23, Color(0.66, 0.64, 0.59), rng, root_sides, lod)

			# Low, wide fork: the crown starts around 3.5 m on the square tree, so it reads from eye height.
			var branches: Array = [
				[Vector3(0.04, 2.20, 0.0), Vector3(-1.65, 3.35, 0.70), Vector3(-3.15, 4.05, 1.20), 0.18, 0.06],
				[Vector3(0.05, 2.35, 0.0), Vector3(1.75, 3.45, -0.55), Vector3(3.20, 4.10, -1.00), 0.17, 0.06],
				[Vector3(0.02, 2.45, 0.0), Vector3(0.55, 3.65, 1.80), Vector3(1.10, 4.30, 2.90), 0.16, 0.05],
				[Vector3(0.02, 2.55, 0.0), Vector3(-0.85, 3.70, -1.70), Vector3(-1.55, 4.35, -2.85), 0.16, 0.05],
				[Vector3(0.02, 2.85, 0.0), Vector3(0.20, 4.30, 0.12), Vector3(-0.10, 5.25, 0.20), 0.15, 0.05],
				[Vector3(0.03, 2.65, 0.0), Vector3(1.65, 3.80, 1.25), Vector3(2.65, 4.35, 2.05), 0.14, 0.04],
				[Vector3(0.03, 2.70, 0.0), Vector3(-1.55, 3.85, -1.15), Vector3(-2.55, 4.40, -1.90), 0.14, 0.04],
			]
			_add_tree_branches(st_wood, branches, lod, branch_sides, Color(0.66, 0.63, 0.56))

			var clusters: Array = [
				[Vector3(0.0, 5.55, 0.10), 1.85, 1.30],
				[Vector3(-2.95, 4.35, 1.15), 1.55, 1.15],
				[Vector3(3.00, 4.45, -0.95), 1.55, 1.15],
				[Vector3(1.05, 4.65, 2.70), 1.50, 1.10],
				[Vector3(-1.55, 4.70, -2.65), 1.50, 1.10],
				[Vector3(2.05, 4.85, 1.50), 1.45, 1.05],
				[Vector3(-2.15, 4.80, -0.85), 1.45, 1.05],
				[Vector3(2.55, 4.75, 2.15), 1.35, 1.00],
				[Vector3(-2.45, 4.70, 2.20), 1.35, 1.00],
				[Vector3(0.45, 5.15, -1.40), 1.40, 1.05],
				[Vector3(-0.65, 5.20, 1.60), 1.40, 1.05],
				[Vector3(1.65, 4.20, -1.95), 1.35, 1.00],
				[Vector3(-1.95, 4.25, 1.85), 1.35, 1.00],
				[Vector3(0.95, 4.90, -2.45), 1.35, 1.00],
				[Vector3(-1.05, 4.95, 2.50), 1.35, 1.00],
			]
			_add_canopy_clusters(st_leaf, clusters, Vector3(0.0, 4.60, 0.0), 4.2, lod, Color(0.34, 0.42, 0.20), Color(0.80, 0.88, 0.46), rng)

		"baloot":
			var trunk_pts: Array[Vector3] = [
				Vector3(0.0, -0.18, 0.0), Vector3(0.14, 0.75, -0.08),
				Vector3(-0.10, 1.65, 0.10), Vector3(0.06, 2.55, 0.02)
			]
			var trunk_rads: Array[float] = [0.58, 0.39, 0.32, 0.22]
			_add_tapered_tube(st_wood, _simplify_path(trunk_pts, lod), _simplify_rads(trunk_rads, lod), trunk_sides, Color(0.55, 0.48, 0.42), Color(0.82, 0.74, 0.66))
			_add_buttress_roots(st_wood, 4, 0.36, 1.18, 0.20, Color(0.52, 0.45, 0.38), rng, root_sides, lod)

			var branches: Array = [
				[Vector3(0.0, 2.05, 0.05), Vector3(-1.25, 2.95, 0.45), Vector3(-2.35, 3.45, 0.85), 0.18, 0.06],
				[Vector3(0.04, 2.20, 0.0), Vector3(1.30, 3.05, -0.35), Vector3(2.30, 3.60, -0.70), 0.17, 0.06],
				[Vector3(0.04, 2.35, 0.02), Vector3(0.35, 3.35, 1.25), Vector3(0.65, 3.95, 2.05), 0.16, 0.05],
				[Vector3(0.02, 2.30, 0.0), Vector3(-0.55, 3.25, -1.20), Vector3(-1.05, 3.85, -1.95), 0.16, 0.05],
				[Vector3(0.05, 2.50, 0.02), Vector3(-0.08, 3.75, 0.05), Vector3(0.06, 4.55, -0.05), 0.14, 0.05],
			]
			_add_tree_branches(st_wood, branches, lod, branch_sides, Color(0.76, 0.68, 0.60))

			var clusters: Array = [
				[Vector3(0.0, 4.75, 0.0), 1.85, 1.25],
				[Vector3(-2.05, 3.65, 0.70), 1.55, 1.10],
				[Vector3(2.05, 3.75, -0.60), 1.55, 1.10],
				[Vector3(0.65, 4.05, 1.80), 1.45, 1.05],
				[Vector3(-0.95, 3.95, -1.75), 1.45, 1.05],
				[Vector3(1.35, 4.35, 1.05), 1.35, 0.98],
			]
			_add_canopy_clusters(st_leaf, clusters, Vector3(0.0, 3.95, 0.0), 3.0, lod, Color(0.46, 0.56, 0.42), Color(0.92, 0.98, 0.78), rng)

		"sarv":
			var trunk_pts: Array[Vector3] = [
				Vector3(0.0, -0.15, 0.0), Vector3(0.02, 1.20, 0.0),
				Vector3(-0.01, 2.80, 0.02), Vector3(0.0, 5.40, 0.0)
			]
			var trunk_rads: Array[float] = [0.34, 0.21, 0.14, 0.05]
			_add_tapered_tube(st_wood, _simplify_path(trunk_pts, lod), _simplify_rads(trunk_rads, lod), trunk_sides, Color(0.64, 0.46, 0.36), Color(0.84, 0.64, 0.52))
			_add_buttress_roots(st_wood, 4, 0.22, 0.68, 0.12, Color(0.58, 0.40, 0.30), rng, root_sides, lod)

			var clusters: Array = [
				[Vector3(0.0, 2.25, 0.0), 0.95, 1.15],
				[Vector3(0.0, 3.25, 0.0), 1.08, 1.25],
				[Vector3(0.0, 4.35, 0.0), 0.92, 1.20],
				[Vector3(0.0, 5.40, 0.0), 0.72, 1.15],
				[Vector3(0.0, 6.35, 0.0), 0.50, 1.05],
				[Vector3(0.0, 7.15, 0.0), 0.32, 0.85],
			]
			_add_cypress_plumes(st_leaf, clusters, lod, Color(0.32, 0.48, 0.34), Color(0.74, 0.92, 0.62), rng)

		"anar":
			var stems: Array = [
				[Vector3(0.0, -0.14, 0.0), Vector3(-0.45, 0.95, 0.28), Vector3(-1.25, 1.95, 0.58), 0.22, 0.07],
				[Vector3(0.0, -0.14, 0.0), Vector3(0.52, 1.02, -0.22), Vector3(1.32, 2.02, -0.52), 0.21, 0.07],
				[Vector3(0.0, -0.14, 0.0), Vector3(0.12, 1.10, 0.48), Vector3(0.35, 2.15, 1.25), 0.19, 0.06],
				[Vector3(0.0, -0.14, 0.0), Vector3(-0.22, 1.05, -0.45), Vector3(-0.55, 2.10, -1.15), 0.18, 0.06],
			]
			for i in range(stems.size()):
				var s: Array = stems[i]
				var pts: Array[Vector3] = [s[0] as Vector3, s[1] as Vector3, s[2] as Vector3]
				var rads: Array[float] = [float(s[3]), (float(s[3]) + float(s[4])) * 0.52, float(s[4])]
				_add_tapered_tube(st_wood, _simplify_path(pts, lod), _simplify_rads(rads, lod), branch_sides, Color(0.58, 0.50, 0.42), Color(0.84, 0.76, 0.66))
			_add_buttress_roots(st_wood, 4, 0.26, 0.85, 0.13, Color(0.54, 0.46, 0.38), rng, root_sides, lod)

			var clusters: Array = [
				[Vector3(0.0, 2.85, 0.0), 1.45, 1.05],
				[Vector3(-1.25, 2.25, 0.55), 1.25, 0.92],
				[Vector3(1.30, 2.30, -0.45), 1.25, 0.92],
				[Vector3(0.35, 2.40, 1.15), 1.15, 0.88],
				[Vector3(-0.55, 2.35, -1.05), 1.15, 0.88],
			]
			_add_canopy_clusters(st_leaf, clusters, Vector3(0.0, 2.30, 0.0), 2.3, lod, Color(0.52, 0.64, 0.36), Color(0.98, 1.02, 0.74), rng)

		"beneh":
			var trunk_pts: Array[Vector3] = [
				Vector3(0.0, -0.16, 0.0), Vector3(0.24, 0.82, 0.06),
				Vector3(0.42, 1.75, -0.05), Vector3(0.28, 2.65, 0.04)
			]
			var trunk_rads: Array[float] = [0.50, 0.34, 0.26, 0.17]
			_add_tapered_tube(st_wood, _simplify_path(trunk_pts, lod), _simplify_rads(trunk_rads, lod), trunk_sides, Color(0.60, 0.54, 0.48), Color(0.86, 0.80, 0.72))
			_add_buttress_roots(st_wood, 4, 0.32, 1.05, 0.18, Color(0.55, 0.49, 0.43), rng, root_sides, lod)

			var branches: Array = [
				[Vector3(0.34, 2.05, 0.0), Vector3(-0.95, 2.85, 0.35), Vector3(-1.95, 3.25, 0.65), 0.15, 0.05],
				[Vector3(0.32, 2.25, 0.02), Vector3(1.45, 3.00, -0.28), Vector3(2.35, 3.35, -0.52), 0.15, 0.05],
				[Vector3(0.30, 2.45, 0.04), Vector3(0.35, 3.35, 1.15), Vector3(0.55, 3.75, 1.75), 0.13, 0.05],
				[Vector3(0.28, 2.55, 0.0), Vector3(-0.25, 3.45, -1.05), Vector3(-0.45, 3.95, -1.65), 0.13, 0.04],
			]
			_add_tree_branches(st_wood, branches, lod, branch_sides, Color(0.80, 0.74, 0.66))

			var clusters: Array = [
				[Vector3(0.15, 4.25, 0.05), 1.85, 0.82],
				[Vector3(-1.75, 3.45, 0.55), 1.50, 0.68],
				[Vector3(2.10, 3.55, -0.45), 1.50, 0.68],
				[Vector3(0.50, 3.85, 1.55), 1.35, 0.65],
				[Vector3(-0.40, 3.95, -1.45), 1.35, 0.65],
			]
			_add_canopy_clusters(st_leaf, clusters, Vector3(0.15, 3.65, 0.0), 2.8, lod, Color(0.62, 0.54, 0.32), Color(1.04, 0.90, 0.58), rng)


# ==============================================================================
# 5 NATIVE SHRUBS — 100% IDENTICAL FORM & CARD POSITIONS, PURE VERTEX TESSELLATION LOD
# ==============================================================================
static func _build_shrub_geometry(st_wood: SurfaceTool, st_leaf: SurfaceTool, species: String, lod: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001 + species.hash()

	var r_xz: float = 0.85
	var h: float = 1.05
	var stem_cnt: int = 4
	var c_in := Color(0.50, 0.58, 0.44)
	var c_out := Color(0.95, 0.98, 0.84)
	var card_count: int = 12
	var aspect: float = 1.0

	match species:
		"gavan":
			r_xz = 0.92; h = 0.78; stem_cnt = 3
			c_in = Color(0.54, 0.62, 0.54); c_out = Color(0.96, 0.98, 0.86)
			card_count = 12; aspect = 0.88
		"zereshk":
			r_xz = 1.10; h = 1.38; stem_cnt = 4
			c_in = Color(0.54, 0.56, 0.38); c_out = Color(1.02, 0.96, 0.82)
			card_count = 14; aspect = 1.02
		"badam":
			r_xz = 0.92; h = 1.85; stem_cnt = 4
			c_in = Color(0.58, 0.62, 0.42); c_out = Color(1.00, 0.98, 0.84)
			card_count = 12; aspect = 1.32
		"dermaneh":
			r_xz = 0.86; h = 1.02; stem_cnt = 3
			c_in = Color(0.52, 0.64, 0.62); c_out = Color(0.90, 0.98, 0.96)
			card_count = 11; aspect = 1.08
		"nastaran":
			r_xz = 1.15; h = 1.28; stem_cnt = 4
			c_in = Color(0.46, 0.60, 0.38); c_out = Color(0.98, 1.02, 0.88)
			card_count = 14; aspect = 0.96

	# ALL stems stay present across LOD0/1/2 — only radial sides (5->4->3) & path segments reduce
	var stem_sides: int = 5 if lod == 0 else (4 if lod == 1 else 3)
	for i in range(stem_cnt):
		var ang: float = TAU * float(i) / float(stem_cnt) + rng.randf_range(-0.22, 0.22)
		var spread: float = r_xz * (0.48 if species == "badam" else 0.58)
		var sh: float = h * (0.68 if species == "badam" else 0.52)
		var p0 := Vector3(0.0, -0.06, 0.0)
		var p1 := Vector3(cos(ang) * spread * 0.45, sh * 0.52, sin(ang) * spread * 0.45)
		var p2 := Vector3(cos(ang) * spread, sh, sin(ang) * spread)
		var pts: Array[Vector3] = [p0, p1, p2]
		var rads: Array[float] = [0.075, 0.048, 0.022]
		_add_tapered_tube(st_wood, _simplify_path(pts, lod), _simplify_rads(rads, lod), stem_sides, Color(0.56, 0.48, 0.40), Color(0.80, 0.72, 0.62))

	# ALL foliage cards stay at IDENTICAL positions, sizes, and angles across LOD0/1/2!
	# Only per-card vertex tessellation scales down: LOD0 = 2x2 dome (8 tris), LOD1 = 1x2 bow (4 tris), LOD2 = 1x1 quad (2 tris)
	for i in range(card_count):
		var t: float = (float(i) + 0.5) / float(card_count)
		var phi: float = 2.3999632 * float(i)
		var ring_r: float = r_xz * sqrt(t) * 0.62
		var cy: float = h * (0.28 + (1.0 - t * 0.65) * 0.48) + rng.randf_range(-0.06, 0.06) * h
		var pos := Vector3(cos(phi) * ring_r, cy, sin(phi) * ring_r)
		var cw: float = r_xz * rng.randf_range(0.88, 1.14)
		var ch: float = cw * aspect * rng.randf_range(0.90, 1.12)
		var yaw: float = phi + rng.randf_range(-0.32, 0.32)
		var tilt: float = rng.randf_range(-0.36, 0.36)
		var shade_t: float = clampf(cy / maxf(0.1, h), 0.15, 1.0)
		var c_bot: Color = c_in.lerp(c_out, shade_t * 0.45)
		var c_top: Color = c_in.lerp(c_out, clampf(shade_t + 0.35, 0.0, 1.0))
		_add_tessellated_foliage_card(st_leaf, pos, cw, ch, yaw, tilt, c_bot, c_top, lod)


# ==============================================================================
# LOW-LEVEL GEOMETRY BUILDERS (PURE VERTEX-TESSELLATION LOD)
# ==============================================================================
static func _simplify_path(pts: Array[Vector3], lod: int) -> Array[Vector3]:
	if lod == 0 or pts.size() <= 2:
		return pts
	if lod == 1 and pts.size() >= 4:
		return [pts[0], pts[pts.size() / 2], pts[pts.size() - 1]]
	return [pts[0], pts[pts.size() - 1]]


static func _simplify_rads(rads: Array[float], lod: int) -> Array[float]:
	if lod == 0 or rads.size() <= 2:
		return rads
	if lod == 1 and rads.size() >= 4:
		return [rads[0], rads[rads.size() / 2], rads[rads.size() - 1]]
	return [rads[0], rads[rads.size() - 1]]


static func _add_tapered_tube(st: SurfaceTool, pts: Array[Vector3], rads: Array[float], sides: int, col_bot: Color, col_top: Color) -> void:
	var target_segs: int = maxi(1, pts.size() - 1)
	LOD_ALGO.add_constant_silhouette_tube(st, pts, rads, sides, target_segs, col_bot, col_top)


static func _add_buttress_roots(st: SurfaceTool, count: int, start_h: float, reach: float, base_r: float, col: Color, rng: RandomNumberGenerator, sides: int, lod: int) -> void:
	for i in range(count):
		var ang: float = TAU * float(i) / float(count) + rng.randf_range(-0.24, 0.24)
		var r_len: float = reach * rng.randf_range(0.84, 1.18)
		var p0 := Vector3(cos(ang) * base_r * 0.55, start_h, sin(ang) * base_r * 0.55)
		var p1 := Vector3(cos(ang) * r_len * 0.52, start_h * 0.32, sin(ang) * r_len * 0.52)
		var p2 := Vector3(cos(ang) * r_len, -0.10, sin(ang) * r_len)
		var pts: Array[Vector3] = [p0, p1, p2]
		var rads: Array[float] = [base_r, base_r * 0.58, 0.04]
		_add_tapered_tube(st, _simplify_path(pts, lod), _simplify_rads(rads, lod), sides, col * 0.85, col)


static func _add_tree_branches(st: SurfaceTool, branches: Array, lod: int, sides: int, col: Color) -> void:
	# ALL primary & secondary branches stay present across LOD0/1/2 — only tube sides & segments reduce!
	var twig_sides: int = 4 if lod == 0 else 3
	for i in range(branches.size()):
		var b: Array = branches[i]
		var p0: Vector3 = b[0] as Vector3
		var p1: Vector3 = b[1] as Vector3
		var p2: Vector3 = b[2] as Vector3
		var r0: float = float(b[3])
		var r2: float = float(b[4])
		var pts: Array[Vector3] = [p0, p1, p2]
		var rads: Array[float] = [r0, (r0 + r2) * 0.54, r2]
		_add_tapered_tube(st, _simplify_path(pts, lod), _simplify_rads(rads, lod), sides, col * 0.82, col)
		var perp := Vector3(-(p2.z - p0.z), 0.35, p2.x - p0.x).normalized() * 0.65
		var twig_end := p1.lerp(p2, 0.68) + perp + Vector3(0.0, 0.42, 0.0)
		_add_tapered_tube(st, [p1, twig_end], [r0 * 0.48, r2 * 0.58], twig_sides, col * 0.88, col)


static func _add_canopy_clusters(st: SurfaceTool, clusters: Array, canopy_center: Vector3, max_r: float, lod: int, col_inner: Color, col_outer: Color, rng: RandomNumberGenerator) -> void:
	# 100% IDENTICAL card count, positions, sizes & angles across LOD0, LOD1, LOD2!
	# Only per-card vertex tessellation scales down: 8 tris (LOD0) -> 4 tris (LOD1) -> 2 tris (LOD2)
	var cards_per_cluster: int = 8
	for cl_idx in range(clusters.size()):
		var cl: Array = clusters[cl_idx]
		var cpos: Vector3 = cl[0] as Vector3
		var rad: float = float(cl[1])
		var h_r: float = float(cl[2])
		for k in range(cards_per_cluster):
			var ang: float = TAU * float(k) / float(cards_per_cluster) + float(cl_idx) * 0.72
			var dist_f: float = rng.randf_range(0.14, 0.42)
			var off := Vector3(cos(ang) * rad * dist_f, rng.randf_range(-0.22, 0.28) * h_r, sin(ang) * rad * dist_f)
			var p := cpos + off
			var radial_t: float = clampf(p.distance_to(canopy_center) / maxf(0.5, max_r), 0.0, 1.0)
			var height_t: float = clampf((p.y - canopy_center.y + max_r * 0.45) / maxf(0.5, max_r * 1.1), 0.0, 1.0)
			var light_f: float = clampf(radial_t * 0.55 + height_t * 0.45, 0.08, 1.0)
			var c_bot: Color = col_inner.lerp(col_outer, light_f * 0.52)
			var c_top: Color = col_inner.lerp(col_outer, clampf(light_f + 0.28, 0.0, 1.0))
			var cw: float = rad * rng.randf_range(1.04, 1.26)
			var ch: float = h_r * rng.randf_range(1.05, 1.28)
			var tilt: float = rng.randf_range(-0.42, 0.42)
			_add_tessellated_foliage_card(st, p, cw, ch, ang + PI * 0.5, tilt, c_bot, c_top, lod)
		# Top crown cap: slightly bowed, never a flat horizontal plate
		_add_tessellated_foliage_card(st, cpos + Vector3(0.0, h_r * 0.30, 0.0), rad * 1.14, rad * 1.10, float(cl_idx) * 1.1, 0.52, col_inner.lerp(col_outer, 0.55), col_outer, lod)


static func _add_cypress_plumes(st: SurfaceTool, tiers: Array, lod: int, col_inner: Color, col_outer: Color, rng: RandomNumberGenerator) -> void:
	# 100% IDENTICAL 6 tiers x 3 cards across LOD0, LOD1, LOD2 — only per-card vertex tessellation scales!
	var cards_per_tier: int = 3
	for ti in range(tiers.size()):
		var t_arr: Array = tiers[ti]
		var cpos: Vector3 = t_arr[0] as Vector3
		var rad: float = float(t_arr[1])
		var h_r: float = float(t_arr[2])
		var h_frac: float = float(ti) / maxf(1.0, float(tiers.size() - 1))
		for k in range(cards_per_tier):
			var ang: float = TAU * float(k) / float(cards_per_tier) + float(ti) * 0.62
			var off := Vector3(cos(ang) * rad * 0.18, rng.randf_range(-0.08, 0.08), sin(ang) * rad * 0.18)
			var cb: Color = col_inner.lerp(col_outer, h_frac * 0.45)
			var ct: Color = col_inner.lerp(col_outer, clampf(h_frac * 0.65 + 0.35, 0.0, 1.0))
			var tilt: float = rng.randf_range(-0.14, 0.14)
			_add_tessellated_foliage_card(st, cpos + off, rad * 1.98, h_r * 1.54, ang, tilt, cb, ct, lod)


## Pure Vertex-Tessellation Foliage Card:
## - LOD0: 2x2 subdivided softly-domed card (9 verts, 8 tris)
## - LOD1: 1x2 subdivided bowed card (6 verts, 4 tris)
## - LOD2: 1x1 flat quad (4 verts, 2 tris)
## Outer silhouette & UV bounds are 100% IDENTICAL across all 3 LODs!
static func _add_tessellated_foliage_card(st: SurfaceTool, center: Vector3, w: float, h: float, yaw: float, tilt: float, col_bot: Color, col_top: Color, lod: int) -> void:
	var canopy_origin := Vector3(0.0, maxf(0.4, center.y - 1.1), 0.0)
	LOD_ALGO.add_constant_silhouette_foliage_card(st, center, canopy_origin, w, h, yaw, tilt, col_bot, col_top, lod)


# ==============================================================================
# PROCEDURAL SPECIES-SPECIFIC MATERIALS & BOTANICAL TEXTURES (ES 3.0 SAFE)
# ==============================================================================
static func _get_wind_shader() -> Shader:
	if _wind_shader != null:
		return _wind_shader
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float wind_strength : hint_range(0.0, 0.35) = 0.08;
uniform float wind_speed : hint_range(0.0, 4.0) = 1.35;
uniform float alpha_cut : hint_range(0.1, 1.05) = 0.42;
uniform vec3 season_tint : source_color = vec3(1.0, 1.0, 1.0);
uniform float season_scale = 1.0;
uniform float snow_amount : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_n;

void vertex() {
	VERTEX.xz *= season_scale;
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float phase = TIME * wind_speed + world_pos.x * 0.45 + world_pos.z * 0.37;
	float sway = sin(phase) * 0.65 + cos(phase * 1.7 + world_pos.y) * 0.35;
	float weight = COLOR.a * clamp(VERTEX.y * 0.28, 0.15, 1.0);
	VERTEX.x += sway * wind_strength * weight;
	VERTEX.z += cos(phase * 0.85) * wind_strength * 0.55 * weight;
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.58));
	v_world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	vec3 base_col = tex.rgb * COLOR.rgb * season_tint;
	float frost_mask = smoothstep(0.32, 0.78, v_world_n.y) * snow_amount;
	ALBEDO = mix(base_col, vec3(0.92, 0.95, 0.99), frost_mask * 0.82);
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	ROUGHNESS = mix(0.86, 0.65, frost_mask);
	METALLIC = 0.0;
}
"""
	_wind_shader = sh
	return _wind_shader


static func _get_bark_snow_shader() -> Shader:
	if _bark_snow_shader != null:
		return _bark_snow_shader
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D bark_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float snow_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec3 bark_tint : source_color = vec3(1.0, 1.0, 1.0);

varying vec3 v_world_n;

void vertex() {
	v_world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 col = texture(bark_tex, UV).rgb * COLOR.rgb * bark_tint;
	float snow_mask = smoothstep(0.38, 0.78, v_world_n.y) * snow_amount;
	ALBEDO = mix(col, vec3(0.91, 0.94, 0.98), snow_mask * 0.86);
	ROUGHNESS = mix(0.92, 0.68, snow_mask);
	METALLIC = 0.0;
}
"""
	_bark_snow_shader = sh
	return _bark_snow_shader


static func _get_bark_material(species: String) -> Material:
	if _bark_mat_cache.has(species):
		return _bark_mat_cache[species] as Material
	var mat := ShaderMaterial.new()
	mat.shader = _get_bark_snow_shader()
	mat.set_shader_parameter("bark_tex", _generate_bark_texture(species))
	mat.set_shader_parameter("snow_amount", 0.78 if _active_season == "winter" else 0.0)
	mat.set_shader_parameter("bark_tint", Color(0.88, 0.91, 0.96) if _active_season == "winter" else Color(1.0, 1.0, 1.0))
	_bark_mat_cache[species] = mat
	return mat


static func _get_leaf_material(species: String, lod: int) -> ShaderMaterial:
	var key: String = "%s_lod%d" % [species, lod]
	if _leaf_mat_cache.has(key):
		return _leaf_mat_cache[key] as ShaderMaterial
	var mat := ShaderMaterial.new()
	mat.shader = _get_wind_shader()
	mat.set_shader_parameter("albedo_tex", _generate_leaf_texture(species))
	var ws: float = 0.0 if lod >= 2 else (0.045 if species == "sarv" or species == "gavan" else 0.085)
	mat.set_shader_parameter("wind_strength", ws)
	mat.set_shader_parameter("wind_speed", 1.25 if TREE_SPECIES.has(species) else 1.65)
	mat.set_shader_parameter("alpha_cut", 0.42)
	_apply_season_to_leaf_mat(mat, species, lod, _active_season, _active_season_progress)
	_leaf_mat_cache[key] = mat
	return mat


static func _generate_bark_texture(species: String) -> ImageTexture:
	var w: int = 64
	var h: int = 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var base_c := Color(0.38, 0.28, 0.20)
	var stripe_c := Color(0.24, 0.17, 0.12)
	var mottle_c := Color(0.55, 0.48, 0.40)
	var mottled: bool = false

	match species:
		"chenar":
			base_c = Color(0.46, 0.43, 0.37)
			stripe_c = Color(0.26, 0.24, 0.20)
			mottle_c = Color(0.70, 0.66, 0.56)
			mottled = true
		"baloot":
			base_c = Color(0.32, 0.24, 0.18)
			stripe_c = Color(0.18, 0.13, 0.09)
		"sarv":
			base_c = Color(0.46, 0.28, 0.19)
			stripe_c = Color(0.28, 0.16, 0.11)
		"anar":
			base_c = Color(0.42, 0.34, 0.26)
			stripe_c = Color(0.26, 0.20, 0.15)
		"beneh":
			base_c = Color(0.46, 0.40, 0.34)
			stripe_c = Color(0.28, 0.24, 0.20)
		_:
			base_c = Color(0.38, 0.30, 0.22)
			stripe_c = Color(0.24, 0.18, 0.13)

	for y in range(h):
		for x in range(w):
			var fx: float = float(x) / float(w)
			var fy: float = float(y) / float(h)
			var furrow: float = 0.5 + 0.5 * sin(fx * TAU * 7.0 + sin(fy * TAU * 2.0) * 1.4)
			var grain: float = 0.5 + 0.5 * sin((fx * 19.0 + fy * 3.0) * PI)
			var col: Color = stripe_c.lerp(base_c, clampf(furrow * 0.72 + grain * 0.28, 0.0, 1.0))
			if mottled:
				var patch: float = sin(fx * TAU * 3.0 + 0.7) * cos(fy * TAU * 2.0 - 0.4)
				if patch > 0.28:
					col = col.lerp(mottle_c, 0.72)
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _generate_leaf_texture(species: String) -> ImageTexture:
	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var rng := RandomNumberGenerator.new()
	rng.seed = 4401 + species.hash()

	match species:
		"chenar":
			_paint_leaf_cluster(img, 36, Color(0.14, 0.28, 0.10), Color(0.62, 0.74, 0.30), Color(0.38, 0.54, 0.20), 10.0, 0.72, true, rng)
		"baloot":
			_paint_leaf_cluster(img, 26, Color(0.26, 0.35, 0.22), Color(0.58, 0.68, 0.46), Color(0.44, 0.54, 0.36), 13.0, 0.66, false, rng)
		"sarv":
			_paint_cypress_plume_tex(img, Color(0.14, 0.26, 0.16), Color(0.38, 0.56, 0.30), rng)
		"anar":
			_paint_leaf_cluster(img, 26, Color(0.22, 0.38, 0.16), Color(0.52, 0.70, 0.30), Color(0.38, 0.56, 0.24), 11.5, 0.56, false, rng)
			_paint_berries(img, 6, 6.2, Color(0.76, 0.12, 0.14), Color(0.98, 0.34, 0.26), rng)
		"beneh":
			_paint_leaf_cluster(img, 28, Color(0.40, 0.34, 0.18), Color(0.80, 0.64, 0.32), Color(0.60, 0.54, 0.28), 10.5, 0.48, false, rng)
		"gavan":
			_paint_spiky_cushion_tex(img, Color(0.34, 0.44, 0.36), Color(0.72, 0.80, 0.70), Color(0.98, 0.88, 0.58), rng)
		"zereshk":
			_paint_leaf_cluster(img, 26, Color(0.26, 0.36, 0.18), Color(0.56, 0.64, 0.30), Color(0.42, 0.50, 0.24), 10.0, 0.58, false, rng)
			_paint_berries(img, 14, 3.8, Color(0.78, 0.10, 0.14), Color(1.0, 0.30, 0.24), rng)
		"badam":
			_paint_upright_twig_tex(img, Color(0.34, 0.44, 0.22), Color(0.64, 0.72, 0.40), Color(0.98, 0.94, 0.84), rng)
		"dermaneh":
			_paint_leaf_cluster(img, 28, Color(0.32, 0.44, 0.42), Color(0.68, 0.78, 0.76), Color(0.52, 0.64, 0.62), 11.0, 0.44, false, rng)
		"nastaran":
			_paint_leaf_cluster(img, 26, Color(0.18, 0.34, 0.16), Color(0.44, 0.62, 0.28), Color(0.30, 0.48, 0.22), 11.5, 0.62, false, rng)
			_paint_wild_roses(img, 7, 6.8, Color(0.98, 0.92, 0.90), Color(0.96, 0.78, 0.30), rng)
		_:
			_paint_leaf_cluster(img, 22, Color(0.28, 0.40, 0.22), Color(0.62, 0.74, 0.44), Color(0.46, 0.58, 0.32), 12.0, 0.62, false, rng)

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _paint_leaf_cluster(img: Image, count: int, c_dark: Color, c_light: Color, c_mid: Color, leaf_r: float, aspect: float, palmate: bool, rng: RandomNumberGenerator) -> void:
	var sz: int = img.get_width()
	var ctr := Vector2(float(sz) * 0.5, float(sz) * 0.52)
	for i in range(count):
		var t: float = float(i) / maxf(1.0, float(count - 1))
		var ang: float = 2.3999632 * float(i) + rng.randf_range(-0.25, 0.25)
		var dist: float = sqrt(t) * float(sz) * 0.35
		var lp := ctr + Vector2(cos(ang) * dist, sin(ang) * dist * 0.88)
		var l_col: Color = c_dark.lerp(c_mid, t * 0.75).lerp(c_light, clampf((1.0 - lp.y / float(sz)) * 0.85, 0.0, 1.0))
		var rot: float = ang + rng.randf_range(-0.4, 0.4)
		var lr: float = leaf_r * rng.randf_range(0.84, 1.18)
		if palmate:
			_draw_ellipse_leaf(img, lp, lr, lr * aspect, rot, l_col)
			_draw_ellipse_leaf(img, lp + Vector2(cos(rot + 0.85), sin(rot + 0.85)) * lr * 0.42, lr * 0.72, lr * 0.50, rot + 0.75, l_col * 1.05)
			_draw_ellipse_leaf(img, lp + Vector2(cos(rot - 0.85), sin(rot - 0.85)) * lr * 0.42, lr * 0.72, lr * 0.50, rot - 0.75, l_col * 0.96)
		else:
			_draw_ellipse_leaf(img, lp, lr, lr * aspect, rot, l_col)


static func _paint_cypress_plume_tex(img: Image, c_dark: Color, c_light: Color, rng: RandomNumberGenerator) -> void:
	var sz: int = img.get_width()
	for i in range(42):
		var fy: float = float(i) / 41.0
		var y: float = lerpf(float(sz) * 0.90, float(sz) * 0.10, fy)
		var half_w: float = float(sz) * 0.34 * sin(clampf(fy * 0.92 + 0.08, 0.0, 1.0) * PI) * (1.0 - fy * 0.38)
		var x: float = float(sz) * 0.5 + rng.randf_range(-half_w, half_w)
		var col: Color = c_dark.lerp(c_light, clampf(fy * 0.72 + (x / float(sz)) * 0.28, 0.0, 1.0))
		_draw_ellipse_leaf(img, Vector2(x, y), rng.randf_range(10.0, 16.0), rng.randf_range(5.0, 8.5), -PI * 0.5 + rng.randf_range(-0.35, 0.35), col)


static func _paint_spiky_cushion_tex(img: Image, c_dark: Color, c_light: Color, c_flower: Color, rng: RandomNumberGenerator) -> void:
	var sz: int = img.get_width()
	var ctr := Vector2(float(sz) * 0.5, float(sz) * 0.62)
	for i in range(44):
		var ang: float = lerpf(-PI * 0.96, -0.04, float(i) / 43.0) + rng.randf_range(-0.08, 0.08)
		var dist: float = rng.randf_range(14.0, 42.0)
		var p := ctr + Vector2(cos(ang) * dist, sin(ang) * dist * 0.85)
		var col: Color = c_dark.lerp(c_light, clampf((dist - 10.0) / 36.0, 0.0, 1.0))
		_draw_ellipse_leaf(img, p, rng.randf_range(12.0, 19.0), 3.6, ang, col)
	_paint_berries(img, 9, 3.6, c_flower * 0.88, c_flower, rng)


static func _paint_upright_twig_tex(img: Image, c_dark: Color, c_light: Color, c_bud: Color, rng: RandomNumberGenerator) -> void:
	var sz: int = img.get_width()
	var base := Vector2(float(sz) * 0.5, float(sz) * 0.92)
	for s in range(5):
		var ang: float = lerpf(-PI * 0.72, -PI * 0.28, float(s) / 4.0)
		for k in range(7):
			var t: float = float(k + 1) / 7.5
			var p := base + Vector2(cos(ang), sin(ang)) * (t * float(sz) * 0.78) + Vector2(rng.randf_range(-4.0, 4.0), 0.0)
			var col: Color = c_dark.lerp(c_light, t)
			_draw_ellipse_leaf(img, p, 9.5, 3.6, ang + (0.55 if k % 2 == 0 else -0.55), col)
			if k >= 2 and k % 2 == 1:
				_draw_disc(img, p + Vector2(0.0, -3.0), 3.2, c_bud)


static func _paint_berries(img: Image, count: int, rad: float, c_base: Color, c_hi: Color, rng: RandomNumberGenerator) -> void:
	var sz: int = img.get_width()
	var ctr := Vector2(float(sz) * 0.5, float(sz) * 0.52)
	for i in range(count):
		var ang: float = TAU * float(i) / float(count) + rng.randf_range(-0.35, 0.35)
		var dist: float = rng.randf_range(8.0, float(sz) * 0.30)
		var p := ctr + Vector2(cos(ang) * dist, sin(ang) * dist)
		_draw_disc(img, p, rad, c_base)
		_draw_disc(img, p + Vector2(-rad * 0.28, -rad * 0.28), rad * 0.42, c_hi)


static func _paint_wild_roses(img: Image, count: int, rad: float, c_petal: Color, c_center: Color, rng: RandomNumberGenerator) -> void:
	var sz: int = img.get_width()
	var ctr := Vector2(float(sz) * 0.5, float(sz) * 0.50)
	for i in range(count):
		var ang: float = TAU * float(i) / float(count) + rng.randf_range(-0.3, 0.3)
		var dist: float = rng.randf_range(10.0, float(sz) * 0.31)
		var p := ctr + Vector2(cos(ang) * dist, sin(ang) * dist * 0.85)
		for pet in range(5):
			var pa: float = TAU * float(pet) / 5.0
			_draw_disc(img, p + Vector2(cos(pa), sin(pa)) * (rad * 0.45), rad * 0.48, c_petal)
		_draw_disc(img, p, rad * 0.34, c_center)


static func _draw_ellipse_leaf(img: Image, center: Vector2, rx: float, ry: float, rot: float, col: Color) -> void:
	var sz: int = img.get_width()
	var max_r: int = int(ceil(maxf(rx, ry))) + 1
	var min_x: int = maxi(0, int(center.x) - max_r)
	var max_x: int = mini(sz - 1, int(center.x) + max_r)
	var min_y: int = maxi(0, int(center.y) - max_r)
	var max_y: int = mini(sz - 1, int(center.y) + max_r)
	var ca: float = cos(-rot)
	var sa: float = sin(-rot)
	var inv_rx2: float = 1.0 / maxf(1.0, rx * rx)
	var inv_ry2: float = 1.0 / maxf(1.0, ry * ry)
	for py in range(min_y, max_y + 1):
		var dy: float = float(py) - center.y
		for px in range(min_x, max_x + 1):
			var dx: float = float(px) - center.x
			var lx: float = dx * ca - dy * sa
			var ly: float = dx * sa + dy * ca
			var d: float = lx * lx * inv_rx2 + ly * ly * inv_ry2
			if d <= 1.0:
				var shade: float = 1.06 - d * 0.16
				var c := Color(clampf(col.r * shade, 0.0, 1.0), clampf(col.g * shade, 0.0, 1.0), clampf(col.b * shade, 0.0, 1.0), 1.0)
				img.set_pixel(px, py, c)


static func _draw_disc(img: Image, center: Vector2, rad: float, col: Color) -> void:
	var sz: int = img.get_width()
	var ir: int = int(ceil(rad)) + 1
	var min_x: int = maxi(0, int(center.x) - ir)
	var max_x: int = mini(sz - 1, int(center.x) + ir)
	var min_y: int = maxi(0, int(center.y) - ir)
	var max_y: int = mini(sz - 1, int(center.y) + ir)
	var r2: float = rad * rad
	for py in range(min_y, max_y + 1):
		var dy: float = float(py) - center.y
		for px in range(min_x, max_x + 1):
			var dx: float = float(px) - center.x
			if dx * dx + dy * dy <= r2:
				img.set_pixel(px, py, Color(col.r, col.g, col.b, 1.0))


# ==============================================================================
# 3-TIER LOD ZAGROS LIMESTONE ROCK OUTCROPS (100% IDENTICAL SILHOUETTE)
# ==============================================================================
static var _rock_mesh_cache: Dictionary = {}
static var _rock_mat_cache: ShaderMaterial = null


static func spawn_limestone_outcrop(parent: Node3D, pos: Vector3, scale_mult: float = 1.0, yaw_deg: float = -1.0) -> Node3D:
	var root := Node3D.new()
	root.name = "ZagrosLimestoneLOD"
	root.position = pos
	root.rotation_degrees.y = yaw_deg if yaw_deg >= 0.0 else fmod(absf(pos.x * 53.7 + pos.z * 23.1), 360.0)
	root.scale = Vector3.ONE * scale_mult
	parent.add_child(root)

	var ranges: Array = [[0, 0.0, 22.0, true], [1, 22.0, 50.0, false], [2, 50.0, 125.0, false]]
	for r in ranges:
		var lod: int = int(r[0])
		var mi := MeshInstance3D.new()
		mi.name = "RockLOD%d" % lod
		mi.mesh = _get_or_build_rock_mesh(lod)
		mi.visibility_range_begin = float(r[1])
		mi.visibility_range_end = float(r[2])
		mi.visibility_range_begin_margin = 2.0 if float(r[1]) > 0.0 else 0.0
		mi.visibility_range_end_margin = 2.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(r[3]) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	return root


static func _get_or_build_rock_mesh(lod: int) -> ArrayMesh:
	if _rock_mesh_cache.has(lod):
		return _rock_mesh_cache[lod] as ArrayMesh
	if _rock_mat_cache == null:
		if _rock_snow_shader == null:
			var rsh := Shader.new()
			rsh.code = """shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform float snow_amount : hint_range(0.0, 1.0) = 0.0;
varying vec3 v_world_n;
void vertex() { v_world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	float sn = smoothstep(0.42, 0.80, v_world_n.y) * snow_amount;
	ALBEDO = mix(COLOR.rgb, vec3(0.92, 0.95, 0.99), sn * 0.88);
	ROUGHNESS = mix(0.94, 0.66, sn);
	METALLIC = 0.0;
}
"""
			_rock_snow_shader = rsh
		var rm := ShaderMaterial.new()
		rm.shader = _rock_snow_shader
		rm.set_shader_parameter("snow_amount", 0.82 if _active_season == "winter" else 0.0)
		_rock_mat_cache = rm

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides_main: int = 8 if lod == 0 else (5 if lod == 1 else 3)
	var sides_sub: int = 6 if lod == 0 else (4 if lod == 1 else 3)
	_add_faceted_rock(st, Vector3(0.0, 0.0, 0.0), Vector3(0.95, 0.58, 0.82), sides_main, Color(0.56, 0.50, 0.42), Color(0.84, 0.78, 0.68))
	_add_faceted_rock(st, Vector3(0.72, -0.04, 0.34), Vector3(0.52, 0.34, 0.48), sides_sub, Color(0.50, 0.45, 0.38), Color(0.78, 0.72, 0.62))
	_add_faceted_rock(st, Vector3(-0.68, -0.05, -0.28), Vector3(0.42, 0.24, 0.38), sides_sub, Color(0.48, 0.44, 0.38), Color(0.74, 0.68, 0.58))
	_add_faceted_rock(st, Vector3(0.22, -0.06, -0.66), Vector3(0.28, 0.16, 0.26), 4 if lod == 0 else 3, Color(0.52, 0.46, 0.38), Color(0.76, 0.70, 0.60))

	st.generate_normals()
	var mesh := ArrayMesh.new()
	st.commit(mesh)
	if mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _rock_mat_cache)
	_rock_mesh_cache[lod] = mesh
	return mesh


static func _add_faceted_rock(st: SurfaceTool, center: Vector3, ext: Vector3, sides: int, col_bot: Color, col_top: Color) -> void:
	var bot_ring: Array[Vector3] = []
	var mid_ring: Array[Vector3] = []
	var top_pt := center + Vector3(ext.x * 0.08, ext.y, -ext.z * 0.05)
	for s in range(sides):
		var a: float = TAU * float(s) / float(sides)
		var wob: float = 0.86 + 0.24 * sin(float(s) * 2.7 + center.x * 3.1)
		var rx_c: float = LOD_ALGO.get_silhouette_radius(ext.x, sides)
		var rz_c: float = LOD_ALGO.get_silhouette_radius(ext.z, sides)
		bot_ring.append(center + Vector3(cos(a) * rx_c * wob, -0.08, sin(a) * rz_c * wob))
		mid_ring.append(center + Vector3(cos(a + 0.18) * rx_c * 0.78 * wob, ext.y * 0.56, sin(a + 0.18) * rz_c * 0.78 * wob))
	var col_mid: Color = col_bot.lerp(col_top, 0.62)
	for s in range(sides):
		var sn: int = (s + 1) % sides
		st.set_color(col_bot); st.add_vertex(bot_ring[s])
		st.set_color(col_mid); st.add_vertex(mid_ring[sn])
		st.set_color(col_bot); st.add_vertex(bot_ring[sn])
		st.set_color(col_bot); st.add_vertex(bot_ring[s])
		st.set_color(col_mid); st.add_vertex(mid_ring[s])
		st.set_color(col_mid); st.add_vertex(mid_ring[sn])
		st.set_color(col_mid); st.add_vertex(mid_ring[s])
		st.set_color(col_top); st.add_vertex(top_pt)
		st.set_color(col_mid); st.add_vertex(mid_ring[sn])


# ==============================================================================
# UNIVERSAL 4-SEASON BOTANICAL FORMULA (STRUCTURE + COLOR + FROST FOR ALL FLORA)
# ==============================================================================
static func apply_day_of_year(day_of_year: int) -> void:
	_active_day_of_year = clampi(day_of_year, 1, 365)
	var sid: String = "spring"
	var prog: float = 0.5
	if _active_day_of_year <= 90:
		sid = "spring"
		prog = clampf(float(_active_day_of_year - 1) / 89.0, 0.0, 1.0)
	elif _active_day_of_year <= 180:
		sid = "summer"
		prog = clampf(float(_active_day_of_year - 91) / 89.0, 0.0, 1.0)
	elif _active_day_of_year <= 270:
		sid = "autumn"
		prog = clampf(float(_active_day_of_year - 181) / 89.0, 0.0, 1.0)
	else:
		sid = "winter"
		prog = clampf(float(_active_day_of_year - 271) / 94.0, 0.0, 1.0)
	apply_season(sid, prog)


static func apply_season(season_id: String, season_progress: float = 0.5) -> void:
	_active_season = season_id
	_active_season_progress = clampf(season_progress, 0.0, 1.0)
	var is_winter: bool = (season_id == "winter")
	var bark_snow: float = (0.72 + 0.16 * _active_season_progress) if is_winter else 0.0
	var bark_tint: Color = Color(0.86, 0.90, 0.96) if is_winter else (Color(1.03, 0.98, 0.92) if season_id == "autumn" else Color(1.0, 1.0, 1.0))

	for k in _leaf_mat_cache.keys():
		var ks: String = str(k)
		var parts: PackedStringArray = ks.split("_lod")
		if parts.size() == 2:
			var mat: ShaderMaterial = _leaf_mat_cache[k] as ShaderMaterial
			if mat != null:
				_apply_season_to_leaf_mat(mat, parts[0], int(parts[1]), _active_season, _active_season_progress)

	for bk in _bark_mat_cache.keys():
		var bmat: ShaderMaterial = _bark_mat_cache[bk] as ShaderMaterial
		if bmat != null:
			bmat.set_shader_parameter("snow_amount", bark_snow)
			bmat.set_shader_parameter("bark_tint", bark_tint)

	if _rock_mat_cache != null:
		_rock_mat_cache.set_shader_parameter("snow_amount", 0.85 if is_winter else 0.0)


static func _get_species_season_profile(species: String, season_id: String) -> Dictionary:
	match species:
		"chenar":
			match season_id:
				"spring": return {"tint": Color(0.62, 1.18, 0.56), "alpha_cut": 0.44, "scale": 0.97, "snow": 0.0}
				"summer": return {"tint": Color(0.54, 1.06, 0.48), "alpha_cut": 0.36, "scale": 1.07, "snow": 0.0}
				"autumn": return {"tint": Color(1.14, 0.92, 0.62), "alpha_cut": 0.50, "scale": 0.96, "snow": 0.0}
				"winter": return {"tint": Color(0.75, 0.78, 0.84), "alpha_cut": 1.02, "scale": 0.80, "snow": 0.80}
		"baloot":
			match season_id:
				"spring": return {"tint": Color(0.86, 1.16, 0.78), "alpha_cut": 0.43, "scale": 0.98, "snow": 0.0}
				"summer": return {"tint": Color(0.78, 1.04, 0.72), "alpha_cut": 0.37, "scale": 1.06, "snow": 0.0}
				"autumn": return {"tint": Color(1.22, 0.86, 0.52), "alpha_cut": 0.54, "scale": 0.95, "snow": 0.0}
				"winter": return {"tint": Color(0.78, 0.76, 0.74), "alpha_cut": 1.02, "scale": 0.82, "snow": 0.82}
		"sarv":
			match season_id:
				"spring": return {"tint": Color(0.92, 1.12, 0.90), "alpha_cut": 0.42, "scale": 1.00, "snow": 0.0}
				"summer": return {"tint": Color(0.88, 1.02, 0.84), "alpha_cut": 0.38, "scale": 1.03, "snow": 0.0}
				"autumn": return {"tint": Color(0.94, 0.98, 0.84), "alpha_cut": 0.41, "scale": 1.00, "snow": 0.0}
				"winter": return {"tint": Color(0.82, 0.94, 0.96), "alpha_cut": 0.42, "scale": 1.00, "snow": 0.85}
		"anar":
			match season_id:
				"spring": return {"tint": Color(1.06, 1.14, 0.84), "alpha_cut": 0.44, "scale": 0.96, "snow": 0.0}
				"summer": return {"tint": Color(1.02, 1.06, 0.90), "alpha_cut": 0.36, "scale": 1.06, "snow": 0.0}
				"autumn": return {"tint": Color(1.20, 0.84, 0.54), "alpha_cut": 0.54, "scale": 0.94, "snow": 0.0}
				"winter": return {"tint": Color(0.76, 0.78, 0.82), "alpha_cut": 1.02, "scale": 0.80, "snow": 0.78}
		"beneh":
			match season_id:
				"spring": return {"tint": Color(0.76, 1.16, 0.64), "alpha_cut": 0.44, "scale": 0.98, "snow": 0.0}
				"summer": return {"tint": Color(0.78, 1.06, 0.66), "alpha_cut": 0.37, "scale": 1.05, "snow": 0.0}
				"autumn": return {"tint": Color(1.16, 0.88, 0.56), "alpha_cut": 0.52, "scale": 0.95, "snow": 0.0}
				"winter": return {"tint": Color(0.76, 0.78, 0.82), "alpha_cut": 1.02, "scale": 0.82, "snow": 0.80}
		"gavan":
			match season_id:
				"spring": return {"tint": Color(1.04, 1.14, 0.94), "alpha_cut": 0.41, "scale": 1.02, "snow": 0.0}
				"summer": return {"tint": Color(1.02, 0.98, 0.84), "alpha_cut": 0.40, "scale": 1.04, "snow": 0.0}
				"autumn": return {"tint": Color(1.06, 0.92, 0.74), "alpha_cut": 0.46, "scale": 0.97, "snow": 0.0}
				"winter": return {"tint": Color(0.86, 0.94, 1.00), "alpha_cut": 0.50, "scale": 0.92, "snow": 0.82}
		"zereshk":
			match season_id:
				"spring": return {"tint": Color(0.88, 1.16, 0.78), "alpha_cut": 0.43, "scale": 0.98, "snow": 0.0}
				"summer": return {"tint": Color(1.04, 1.04, 0.86), "alpha_cut": 0.37, "scale": 1.06, "snow": 0.0}
				"autumn": return {"tint": Color(1.22, 0.80, 0.58), "alpha_cut": 0.52, "scale": 0.95, "snow": 0.0}
				"winter": return {"tint": Color(0.80, 0.78, 0.82), "alpha_cut": 0.92, "scale": 0.84, "snow": 0.76}
		"badam":
			match season_id:
				"spring": return {"tint": Color(1.12, 1.12, 1.06), "alpha_cut": 0.40, "scale": 1.02, "snow": 0.0}
				"summer": return {"tint": Color(0.88, 1.06, 0.78), "alpha_cut": 0.38, "scale": 1.05, "snow": 0.0}
				"autumn": return {"tint": Color(1.14, 0.88, 0.56), "alpha_cut": 0.55, "scale": 0.93, "snow": 0.0}
				"winter": return {"tint": Color(0.80, 0.82, 0.88), "alpha_cut": 0.94, "scale": 0.82, "snow": 0.78}
		"dermaneh":
			match season_id:
				"spring": return {"tint": Color(0.92, 1.12, 1.04), "alpha_cut": 0.42, "scale": 1.00, "snow": 0.0}
				"summer": return {"tint": Color(0.94, 1.04, 0.96), "alpha_cut": 0.39, "scale": 1.04, "snow": 0.0}
				"autumn": return {"tint": Color(1.00, 0.94, 0.86), "alpha_cut": 0.47, "scale": 0.96, "snow": 0.0}
				"winter": return {"tint": Color(0.88, 0.95, 1.02), "alpha_cut": 0.54, "scale": 0.90, "snow": 0.84}
		"nastaran":
			match season_id:
				"spring": return {"tint": Color(1.08, 1.14, 1.02), "alpha_cut": 0.39, "scale": 1.03, "snow": 0.0}
				"summer": return {"tint": Color(0.98, 1.06, 0.90), "alpha_cut": 0.36, "scale": 1.07, "snow": 0.0}
				"autumn": return {"tint": Color(1.16, 0.86, 0.62), "alpha_cut": 0.54, "scale": 0.94, "snow": 0.0}
				"winter": return {"tint": Color(0.80, 0.82, 0.86), "alpha_cut": 0.94, "scale": 0.82, "snow": 0.78}
	match season_id:
		"spring": return {"tint": Color(0.92, 1.14, 0.86), "alpha_cut": 0.43, "scale": 0.98, "snow": 0.0}
		"summer": return {"tint": Color(0.90, 1.05, 0.82), "alpha_cut": 0.37, "scale": 1.06, "snow": 0.0}
		"autumn": return {"tint": Color(1.16, 0.86, 0.56), "alpha_cut": 0.53, "scale": 0.95, "snow": 0.0}
		_: return {"tint": Color(0.82, 0.86, 0.92), "alpha_cut": 1.02, "scale": 0.82, "snow": 0.80}


static func _next_season_id(season_id: String) -> String:
	match season_id:
		"spring": return "summer"
		"summer": return "autumn"
		"autumn": return "winter"
		_: return "spring"


static func _apply_season_to_leaf_mat(mat: ShaderMaterial, species: String, lod: int, season_id: String, progress: float) -> void:
	var cur_p: Dictionary = _get_species_season_profile(species, season_id)
	var nxt_p: Dictionary = _get_species_season_profile(species, _next_season_id(season_id))
	var blend_t: float = clampf((progress - 0.65) / 0.35, 0.0, 1.0)
	var tint: Color = (cur_p["tint"] as Color).lerp(nxt_p["tint"] as Color, blend_t)
	var acut: float = lerpf(float(cur_p["alpha_cut"]), float(nxt_p["alpha_cut"]), blend_t)
	var sc_val: float = lerpf(float(cur_p["scale"]), float(nxt_p["scale"]), blend_t)
	var snow_v: float = lerpf(float(cur_p["snow"]), float(nxt_p["snow"]), blend_t)
	mat.set_shader_parameter("season_tint", Vector3(tint.r, tint.g, tint.b))
	mat.set_shader_parameter("alpha_cut", acut)
	mat.set_shader_parameter("season_scale", sc_val)
	mat.set_shader_parameter("snow_amount", snow_v)
