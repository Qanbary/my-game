extends RefCounted
class_name SSNEZagrosLivingDetailsKit
## Book I — مرحله ۳ (نسخه اصلاح‌شده): کرسی سنگی عمیق زیر همه ساختمان‌ها + جزئیات بام-حیاط تراز + چایخانه و قایق‌ها
## OpenGL ES 3.0 Mobile Safe

const TERRACE_TERRAIN = preload("res://scripts/world/ssne_zagros_terrace_terrain.gd")
const PLAN_CENTER_X: float = 110.0
const PLAN_CENTER_Y: float = 90.0

static var _bobbing_boats: Array = []
static var _sim_t: float = 0.0


static func _plan_to_world(px: float, py: float, y_out: float = 0.0) -> Vector3:
	var wx: float = px - PLAN_CENTER_X
	var wz: float = -(py - PLAN_CENTER_Y)
	return Vector3(wx, TERRACE_TERRAIN.get_height(wx, wz) + y_out, wz)


static func _mat(col: Color, rough: float = 0.88, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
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


static func _add_cyl(parent: Node3D, pos: Vector3, r_top: float, r_bot: float, h: float, mat: Material, segs: int = 8) -> MeshInstance3D:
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


## 0. Deep Dry-Stone Foundation Plinths under ALL buildings (completely eliminates floating corners on slopes!)
static func _build_building_foundations(parent: Node3D, zone_world_pos: Dictionary, building_info: Dictionary) -> void:
	var plinth_mat := _mat(Color(0.54, 0.49, 0.41), 0.94)
	var trim_mat := _mat(Color(0.68, 0.62, 0.52), 0.88)

	var f_root := Node3D.new()
	f_root.name = "BuildingStoneFoundations3D"
	parent.add_child(f_root)

	for bid_var in zone_world_pos.keys():
		var bid: String = str(bid_var)
		if bid.begins_with("AGR-") or bid == "FOREST" or bid == "C01":
			continue
		var wpos: Vector3 = zone_world_pos[bid] as Vector3
		var binfo: Dictionary = building_info.get(bid, {}) as Dictionary
		var bw: float = clampf(float(binfo.get("w", 9.0)), 6.5, 24.0)
		var bh: float = clampf(float(binfo.get("h", 8.0)), 6.0, 18.0)

		# Deep 3.8m dry-stone retaining plinth extending downward into the hillside
		var depth_m: float = 3.8
		_add_box(f_root, wpos + Vector3(0.0, -depth_m * 0.5 + 0.08, 0.0), Vector3(bw + 0.55, depth_m, bh + 0.55), plinth_mat)
		# Dressed limestone water-table trim right at the base of the mudbrick walls
		_add_box(f_root, wpos + Vector3(0.0, 0.04, 0.0), Vector3(bw + 0.72, 0.24, bh + 0.72), trim_mat)


## 1. Traditional Persian Tea-House Takhts & Brass Samovar under the Ancient Chenar Tree (C01)
static func _build_chenar_teahouse_seating(parent: Node3D, c01_pos: Vector3, wood_mat: Material, rug_red: Material, rug_blue: Material, brass_mat: Material) -> void:
	var root := Node3D.new()
	root.name = "ChenarTeahouseSeating"
	root.position = c01_pos
	parent.add_child(root)

	var takht_specs: Array = [
		[Vector3(-4.2, 0.0, 4.6), 18.0, rug_red],
		[Vector3(4.4, 0.0, 4.4), -22.0, rug_blue],
		[Vector3(0.2, 0.0, 6.2), 0.0, rug_red],
	]
	for ts in takht_specs:
		var tpos: Vector3 = ts[0] as Vector3
		var tyaw: float = float(ts[1])
		var rmat: Material = ts[2] as Material
		var tnode := Node3D.new()
		tnode.position = tpos
		tnode.rotation_degrees.y = tyaw
		root.add_child(tnode)

		_add_box(tnode, Vector3(0.0, 0.42, 0.0), Vector3(2.3, 0.14, 1.35), wood_mat)
		for lx in [-1.02, 1.02]:
			for lz in [-0.56, 0.56]:
				_add_box(tnode, Vector3(lx, 0.21, lz), Vector3(0.11, 0.42, 0.11), wood_mat)
		_add_box(tnode, Vector3(0.0, 0.78, -0.62), Vector3(2.3, 0.58, 0.09), wood_mat)
		_add_box(tnode, Vector3(-1.10, 0.66, 0.0), Vector3(0.09, 0.36, 1.32), wood_mat)
		_add_box(tnode, Vector3(1.10, 0.66, 0.0), Vector3(0.09, 0.36, 1.32), wood_mat)
		_add_box(tnode, Vector3(0.0, 0.52, 0.02), Vector3(2.05, 0.07, 1.15), rmat)
		_add_cyl(tnode, Vector3(-0.78, 0.64, -0.36), 0.14, 0.14, 0.48, rug_blue if rmat == rug_red else rug_red, 6).rotation_degrees.z = 90.0
		_add_cyl(tnode, Vector3(0.78, 0.64, -0.36), 0.14, 0.14, 0.48, rug_blue if rmat == rug_red else rug_red, 6).rotation_degrees.z = 90.0

	var tbl_pos := Vector3(0.1, 0.0, 4.4)
	_add_box(root, tbl_pos + Vector3(0.0, 0.38, 0.0), Vector3(1.15, 0.08, 0.85), wood_mat)
	for lx in [-0.46, 0.46]:
		for lz in [-0.32, 0.32]:
			_add_box(root, tbl_pos + Vector3(lx, 0.19, lz), Vector3(0.08, 0.38, 0.08), wood_mat)
	_add_cyl(root, tbl_pos + Vector3(0.0, 0.62, 0.0), 0.16, 0.12, 0.40, brass_mat, 8)
	_add_cyl(root, tbl_pos + Vector3(0.0, 0.86, 0.0), 0.08, 0.11, 0.12, brass_mat, 8)


## 2. Lived-In Forecourt & Terrace Life (Grounded flush on stone platforms — zero floating props!)
static func _build_terrace_forecourt_life(parent: Node3D, zone_world_pos: Dictionary, rng: RandomNumberGenerator, wood_mat: Material, rug_red: Material, rug_blue: Material, rug_gold: Material) -> void:
	var tray_mat := _mat(Color(0.70, 0.56, 0.36), 0.88)
	var apricot_mat := _mat(Color(0.95, 0.58, 0.14), 0.78)
	var pomeg_mat := _mat(Color(0.84, 0.18, 0.16), 0.72)
	var herb_mat := _mat(Color(0.32, 0.58, 0.22), 0.86)
	var deck_mat := _mat(Color(0.74, 0.65, 0.50), 0.90)
	var fruit_mats: Array = [apricot_mat, pomeg_mat, herb_mat]
	var rug_mats: Array = [rug_red, rug_blue, rug_gold]

	var house_ids: Array = ["H01", "H02", "H03", "H04", "H05", "H06", "H07", "H08", "H09", "H10", "H11", "H12", "H13", "H14"]
	for i in range(house_ids.size()):
		var hid: String = str(house_ids[i])
		if not zone_world_pos.has(hid):
			continue
		var hpos: Vector3 = zone_world_pos[hid] as Vector3

		# Grounded southern front terrace deck right in front of the house (never floats!)
		var deck_pos := hpos + Vector3(0.0, 0.12, 4.4)
		var r_root := Node3D.new()
		r_root.name = "ForecourtLife_" + hid
		r_root.position = deck_pos
		parent.add_child(r_root)

		# Solid stone-backed terrace deck extending down into slope
		_add_box(r_root, Vector3(0.0, -1.1, 0.0), Vector3(5.6, 2.2, 2.4), deck_mat)

		# Woven Persian rug flush on the terrace deck
		var rmat: Material = rug_mats[i % rug_mats.size()] as Material
		_add_box(r_root, Vector3(-1.1, 0.03, 0.0), Vector3(2.2, 0.05, 1.5), rmat)

		# 2 Round Wooden Fruit-Drying Trays sitting flush on the terrace
		for t_idx in range(2):
			var tx: float = 0.8 + float(t_idx) * 1.25
			var tz: float = -0.15 + float(t_idx) * 0.3
			_add_cyl(r_root, Vector3(tx, 0.05, tz), 0.52, 0.46, 0.08, tray_mat, 10)
			_add_cyl(r_root, Vector3(tx, 0.10, tz), 0.44, 0.44, 0.05, fruit_mats[(i + t_idx) % fruit_mats.size()] as Material, 8)

		# Hanging kilim draped neatly over the front southern edge of the terrace deck
		var kilim_mat: Material = rug_mats[(i + 1) % rug_mats.size()] as Material
		_add_box(r_root, Vector3(rng.randf_range(-1.4, 1.4), -0.58, 1.22), Vector3(1.20, 1.25, 0.07), kilim_mat)


## 3. Small Moored Wooden Rowboats & Timber Jetties along the Winding River (EL-0)
static func _build_river_boats_and_jetties(parent: Node3D, wood_mat: Material, dark_wood: Material) -> void:
	var boat_spots: Array = [
		[Vector2(61.0, 96.0), 14.0],
		[Vector2(57.5, 68.0), -18.0],
		[Vector2(66.5, 42.0), 22.0],
	]
	for idx in range(boat_spots.size()):
		var pt: Vector2 = boat_spots[idx][0] as Vector2
		var yaw: float = float(boat_spots[idx][1])
		var wpos := _plan_to_world(pt.x, pt.y, 0.16)

		var jetty := Node3D.new()
		jetty.name = "RiverJetty_%d" % idx
		jetty.position = wpos + Vector3(2.6, 0.18, 0.0)
		parent.add_child(jetty)
		_add_box(jetty, Vector3(0.0, 0.0, 0.0), Vector3(2.4, 0.12, 1.5), wood_mat)
		for px in [-1.0, 1.0]:
			for pz in [-0.6, 0.6]:
				_add_cyl(jetty, Vector3(px, -0.35, pz), 0.08, 0.09, 0.9, dark_wood, 6)

		var boat := Node3D.new()
		boat.name = "RiverBoat_%d" % idx
		boat.position = wpos
		boat.rotation_degrees.y = yaw
		parent.add_child(boat)
		_add_box(boat, Vector3(0.0, 0.08, 0.0), Vector3(1.15, 0.24, 2.75), wood_mat)
		_add_box(boat, Vector3(-0.52, 0.24, 0.0), Vector3(0.10, 0.26, 2.65), dark_wood)
		_add_box(boat, Vector3(0.52, 0.24, 0.0), Vector3(0.10, 0.26, 2.65), dark_wood)
		_add_box(boat, Vector3(0.0, 0.24, 0.0), Vector3(0.98, 0.07, 0.28), wood_mat)
		_add_box(boat, Vector3(0.0, 0.24, -0.78), Vector3(0.86, 0.07, 0.26), wood_mat)

		_bobbing_boats.append({"node": boat, "base_y": wpos.y, "phase": float(idx) * 2.1})


static func build_living_details(world_root: Node3D, zone_world_pos: Dictionary, rng: RandomNumberGenerator, building_info: Dictionary = {}) -> Node3D:
	_bobbing_boats.clear()
	var container := Node3D.new()
	container.name = "ZagrosLivingDetails3D"
	world_root.add_child(container)

	var wood_mat := _mat(Color(0.46, 0.32, 0.20), 0.88)
	var dark_wood := _mat(Color(0.32, 0.22, 0.14), 0.90)
	var rug_red := _mat(Color(0.68, 0.20, 0.16), 0.92)
	var rug_blue := _mat(Color(0.18, 0.34, 0.56), 0.92)
	var rug_gold := _mat(Color(0.84, 0.62, 0.22), 0.90)
	var brass_mat := _mat(Color(0.88, 0.68, 0.26), 0.28, 0.82)

	_build_building_foundations(container, zone_world_pos, building_info)
	var c01_pos: Vector3 = zone_world_pos.get("C01", _plan_to_world(110.0, 90.0)) as Vector3
	_build_chenar_teahouse_seating(container, c01_pos, wood_mat, rug_red, rug_blue, brass_mat)
	_build_terrace_forecourt_life(container, zone_world_pos, rng, wood_mat, rug_red, rug_blue, rug_gold)
	_build_river_boats_and_jetties(container, wood_mat, dark_wood)
	return container


static func update(delta: float) -> void:
	_sim_t += delta
	for b_var in _bobbing_boats:
		var bd: Dictionary = b_var as Dictionary
		var bn: Node3D = bd["node"] as Node3D
		if bn != null and is_instance_valid(bn):
			var ph: float = float(bd["phase"])
			bn.position.y = float(bd["base_y"]) + sin(_sim_t * 1.8 + ph) * 0.055
			bn.rotation_degrees.z = sin(_sim_t * 1.3 + ph) * 2.4
