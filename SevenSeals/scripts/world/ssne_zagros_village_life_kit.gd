extends RefCounted
class_name SSNEZagrosVillageLifeKit
## Book I — مرحله ۵: حیات پویای روستا (گله گوسفند روی پل، بازارچه رنگارنگ، اردک‌های رودخانه و قاطر باربر راه شاهی)
## OpenGL ES 3.0 Mobile Safe — الهام مستقیم از تصاویر مصوب روستا

const TERRACE_TERRAIN = preload("res://scripts/world/ssne_zagros_terrace_terrain.gd")
const FX_KIT = preload("res://scripts/world/chenar_visual_fx_kit.gd")
const PLAN_CENTER_X: float = 110.0
const PLAN_CENTER_Y: float = 90.0

static var _flock_sheep: Array = []
static var _river_ducks: Array = []
static var _pack_donkeys: Array = []
static var _sim_t: float = 0.0


static func _plan_to_world(px: float, py: float, y_out: float = 0.0) -> Vector3:
	var wx: float = px - PLAN_CENTER_X
	var wz: float = -(py - PLAN_CENTER_Y)
	return Vector3(wx, TERRACE_TERRAIN.get_height(wx, wz) + y_out, wz)


static func _mat(col: Color, rough: float = 0.88) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m


static func _add_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, yaw_deg: float = 0.0, pitch_deg: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = Vector3(pitch_deg, yaw_deg, 0.0)
	parent.add_child(mi)
	return mi


static func _add_cyl(parent: Node3D, pos: Vector3, r_top: float, r_bot: float, h: float, mat: Material, segs: int = 6) -> MeshInstance3D:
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


## 1. Colorful Persian Bazaar Stalls & Awnings around Maidan (C01) & Caravanserai (C02)
static func _build_bazaar_stalls(parent: Node3D) -> void:
	var wood_mat := _mat(Color(0.42, 0.28, 0.17), 0.90)
	# Woven striped awnings instead of flat bright boxes
	var awning_mats: Array = [
		FX_KIT.make_striped_awning_material(Color(0.62, 0.17, 0.14), Color(0.90, 0.80, 0.56), Color(0.20, 0.14, 0.12)), # Crimson
		FX_KIT.make_striped_awning_material(Color(0.16, 0.30, 0.54), Color(0.88, 0.82, 0.62), Color(0.62, 0.20, 0.14)), # Lapis
		FX_KIT.make_striped_awning_material(Color(0.82, 0.56, 0.16), Color(0.93, 0.86, 0.68), Color(0.42, 0.20, 0.12)), # Saffron
		FX_KIT.make_striped_awning_material(Color(0.84, 0.78, 0.64), Color(0.24, 0.40, 0.50), Color(0.62, 0.22, 0.16)), # Cream linen
	]
	var goods_mats: Array = [
		_mat(Color(0.86, 0.18, 0.16), 0.72), # Pomegranates
		_mat(Color(0.95, 0.62, 0.14), 0.76), # Apricots / Oranges
		_mat(Color(0.32, 0.58, 0.22), 0.84), # Fresh herbs
		_mat(Color(0.88, 0.76, 0.42), 0.82), # Fresh bread / grain
	]

	# 8 Bazaar stalls framing the Central Square (C01) & Caravanserai (C02) entrance
	var stall_specs: Array = [
		[100.0, 96.0, -16.0, 0],
		[104.0, 82.0, 14.0, 1],
		[126.5, 93.0, 22.0, 2],
		[114.5, 77.5, -18.0, 3],
		[132.0, 86.0, -6.0, 0],
		[136.0, 97.0, 10.0, 2],
		[92.0, 91.0, 84.0, 1],
		[152.0, 84.0, -12.0, 3],
	]

	for i in range(stall_specs.size()):
		var sp: Array = stall_specs[i] as Array
		var wpos := _plan_to_world(float(sp[0]), float(sp[1]), 0.0)
		var yaw: float = float(sp[2])
		var a_idx: int = int(sp[3])

		var sroot := Node3D.new()
		sroot.name = "BazaarStall_%d" % i
		sroot.position = wpos
		sroot.rotation_degrees.y = yaw
		parent.add_child(sroot)

		# 4 Wooden corner posts
		for px in [-1.45, 1.45]:
			for pz in [-0.95, 0.95]:
				var post_h: float = 2.45 if pz < 0.0 else 2.15
				_add_cyl(sroot, Vector3(px, post_h * 0.5, pz), 0.055, 0.065, post_h, wood_mat, 6)

		# Sloped woven fabric awning with a short hanging front valance
		var awn_mat: Material = awning_mats[a_idx % awning_mats.size()] as Material
		_add_box(sroot, Vector3(0.0, 2.32, 0.0), Vector3(3.25, 0.08, 2.35), awn_mat, 0.0, 9.0)
		_add_box(sroot, Vector3(0.0, 2.10, 1.12), Vector3(3.25, 0.30, 0.05), awn_mat)
		# Solid counter collider, so the player walks around the stall instead of through the table
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(3.0, 1.0, 1.15)
		cs.shape = bx
		sb.position = Vector3(0.0, 0.5, 0.35)
		sb.add_child(cs)
		sroot.add_child(sb)
		# Front wooden counter table
		_add_box(sroot, Vector3(0.0, 0.82, 0.35), Vector3(2.85, 0.10, 0.95), wood_mat)
		_add_box(sroot, Vector3(-1.2, 0.41, 0.35), Vector3(0.12, 0.82, 0.85), wood_mat)
		_add_box(sroot, Vector3(1.2, 0.41, 0.35), Vector3(0.12, 0.82, 0.85), wood_mat)

		# 3 Wooden produce crates filled with colorful goods
		for ci in range(3):
			var cx: float = -0.88 + float(ci) * 0.88
			_add_box(sroot, Vector3(cx, 0.96, 0.35), Vector3(0.72, 0.22, 0.68), wood_mat)
			_add_box(sroot, Vector3(cx, 1.08, 0.35), Vector3(0.62, 0.14, 0.58), goods_mats[(i + ci) % goods_mats.size()] as Material)


## 2. Animated Flock of 8 Sheep crossing BR-01 Stone Bridge & grazing along the river lane
static func _build_sheep_mesh(wool_mat: Material, dark_mat: Material) -> Node3D:
	var sheep := Node3D.new()
	# Fluffy wool body
	_add_box(sheep, Vector3(0.0, 0.56, 0.0), Vector3(0.46, 0.42, 0.78), wool_mat)
	# Head & ears
	_add_box(sheep, Vector3(0.0, 0.68, 0.46), Vector3(0.24, 0.24, 0.30), dark_mat)
	# 4 Legs
	for lx in [-0.14, 0.14]:
		for lz in [-0.26, 0.26]:
			_add_box(sheep, Vector3(lx, 0.20, lz), Vector3(0.08, 0.40, 0.08), dark_mat)
	return sheep


static func _build_bridge_sheep_flock(parent: Node3D) -> void:
	var wool_white := _mat(Color(0.94, 0.91, 0.84), 0.94)
	var wool_cream := _mat(Color(0.86, 0.81, 0.72), 0.94)
	var dark_mat := _mat(Color(0.20, 0.18, 0.16), 0.90)

	# Patrol path across BR-01 (Main Stone Bridge) between West Bank & Bazaar approach
	var path_pts: Array = [
		Vector2(38.0, 92.0),
		Vector2(50.0, 89.0),
		Vector2(60.0, 88.0), # Center of BR-01 Stone Bridge
		Vector2(72.0, 89.0),
		Vector2(84.0, 90.0),
		Vector2(72.0, 89.0),
		Vector2(60.0, 88.0),
		Vector2(50.0, 89.0),
	]

	for i in range(8):
		var sh := _build_sheep_mesh(wool_white if (i % 2 == 0) else wool_cream, dark_mat)
		sh.name = "FlockSheep_%d" % i
		var t_start: float = fmod(float(i) * 0.09, 1.0)
		var lateral_off: float = (float(i % 3) - 1.0) * 0.85
		parent.add_child(sh)
		_flock_sheep.append({
			"node": sh,
			"path": path_pts,
			"t": t_start,
			"speed": 0.022,
			"lat_off": lateral_off,
			"phase": float(i) * 1.3,
		})


## 3. Swimming River Geese & Ducks near the Bridges & Watermill (EL-0)
static func _build_river_ducks(parent: Node3D) -> void:
	var white_mat := _mat(Color(0.96, 0.95, 0.92), 0.82)
	var green_head := _mat(Color(0.16, 0.42, 0.24), 0.74)
	var brown_body := _mat(Color(0.50, 0.38, 0.26), 0.86)
	var beak_mat := _mat(Color(0.92, 0.58, 0.12), 0.72)

	var duck_centers: Array = [
		Vector2(60.0, 96.0),
		Vector2(58.0, 74.0),
		Vector2(64.0, 44.0),
		Vector2(63.0, 112.0),
	]
	for i in range(6):
		var dnode := Node3D.new()
		dnode.name = "RiverDuck_%d" % i
		var is_goose: bool = (i % 2 == 0)
		var b_mat: Material = white_mat if is_goose else brown_body
		var h_mat: Material = white_mat if is_goose else green_head
		var sc: float = 1.15 if is_goose else 0.88
		_add_box(dnode, Vector3(0.0, 0.10, 0.0), Vector3(0.24, 0.16, 0.42) * sc, b_mat)
		_add_box(dnode, Vector3(0.0, 0.26, 0.18 * sc), Vector3(0.12, 0.22, 0.14) * sc, h_mat)
		_add_box(dnode, Vector3(0.0, 0.26, 0.29 * sc), Vector3(0.08, 0.06, 0.12) * sc, beak_mat)
		parent.add_child(dnode)

		var c_pt: Vector2 = duck_centers[i % duck_centers.size()] as Vector2
		var cw := _plan_to_world(c_pt.x, c_pt.y, 0.0)
		_river_ducks.append({
			"node": dnode,
			"center": Vector3(cw.x, 0.30, cw.z),
			"radius": 2.2 + float(i % 3) * 0.7,
			"speed": 0.35 + float(i % 3) * 0.12,
			"phase": float(i) * 1.7,
		})


## 4. Moving Royal Road Pack Donkey carrying produce baskets between Caravanserai (C02) & Maidan (C01)
static func _build_pack_donkey(parent: Node3D) -> void:
	var grey_mat := _mat(Color(0.48, 0.45, 0.42), 0.90)
	var dark_mat := _mat(Color(0.22, 0.20, 0.18), 0.90)
	var basket_mat := _mat(Color(0.72, 0.56, 0.34), 0.88)
	var produce_mat := _mat(Color(0.84, 0.22, 0.16), 0.76)

	var droot := Node3D.new()
	droot.name = "RoyalRoadPackDonkey"
	# Body, neck, head, long ears, 4 legs
	_add_box(droot, Vector3(0.0, 0.88, 0.0), Vector3(0.52, 0.50, 1.18), grey_mat)
	_add_box(droot, Vector3(0.0, 1.18, 0.58), Vector3(0.24, 0.42, 0.28), grey_mat, 0.0, 22.0)
	_add_box(droot, Vector3(0.0, 1.32, 0.76), Vector3(0.24, 0.24, 0.42), grey_mat)
	for ex in [-0.08, 0.08]:
		_add_box(droot, Vector3(ex, 1.54, 0.64), Vector3(0.06, 0.26, 0.06), dark_mat)
	for lx in [-0.18, 0.18]:
		for lz in [-0.42, 0.42]:
			_add_box(droot, Vector3(lx, 0.34, lz), Vector3(0.11, 0.68, 0.11), dark_mat)
	# Twin woven produce pannier baskets on both flanks
	for sx in [-0.42, 0.42]:
		_add_box(droot, Vector3(sx, 0.90, 0.0), Vector3(0.32, 0.42, 0.54), basket_mat)
		_add_box(droot, Vector3(sx, 1.14, 0.0), Vector3(0.26, 0.12, 0.46), produce_mat)
	parent.add_child(droot)

	var road_pts: Array = [
		Vector2(174.0, 88.0),
		Vector2(150.0, 90.0),
		Vector2(126.0, 90.0),
		Vector2(118.0, 86.0),
		Vector2(126.0, 90.0),
		Vector2(150.0, 90.0),
	]
	_pack_donkeys.append({"node": droot, "path": road_pts, "t": 0.0, "speed": 0.018})


static func _sample_closed_path(path_pts: Array, t_norm: float) -> Array:
	var n: int = path_pts.size()
	var f_idx: float = fmod(t_norm, 1.0) * float(n)
	var i0: int = int(floor(f_idx)) % n
	var i1: int = (i0 + 1) % n
	var frac: float = f_idx - floor(f_idx)
	var p0: Vector2 = path_pts[i0] as Vector2
	var p1: Vector2 = path_pts[i1] as Vector2
	var cur: Vector2 = p0.lerp(p1, frac)
	var dir: Vector2 = (p1 - p0).normalized()
	return [cur, dir]


static func build_village_life(world_root: Node3D) -> Node3D:
	_flock_sheep.clear()
	_river_ducks.clear()
	_pack_donkeys.clear()
	var container := Node3D.new()
	container.name = "ZagrosVillageLife3D"
	world_root.add_child(container)

	_build_bazaar_stalls(container)
	_build_bridge_sheep_flock(container)
	_build_river_ducks(container)
	_build_pack_donkey(container)
	return container


static func update(delta: float) -> void:
	_sim_t += delta

	# 1. Update Sheep Flock crossing BR-01
	for sh_var in _flock_sheep:
		var sd: Dictionary = sh_var as Dictionary
		var nd: Node3D = sd["node"] as Node3D
		if nd == null or not is_instance_valid(nd):
			continue
		var t: float = fmod(float(sd["t"]) + delta * float(sd["speed"]), 1.0)
		sd["t"] = t
		var res: Array = _sample_closed_path(sd["path"] as Array, t)
		var pt: Vector2 = res[0] as Vector2
		var dir: Vector2 = res[1] as Vector2
		var perp := Vector2(-dir.y, dir.x) * float(sd["lat_off"])
		var px: float = pt.x + perp.x
		var py: float = pt.y + perp.y
		var wx: float = px - PLAN_CENTER_X
		var wz: float = -(py - PLAN_CENTER_Y)
		var wy: float = TERRACE_TERRAIN.get_height(wx, wz)
		# Lift sheep smoothly onto BR-01 stone bridge deck when crossing river (px ~ 52..68)
		if px > 51.0 and px < 69.0 and absf(py - 88.5) < 5.0:
			var b_t: float = 1.0 - clampf(absf(px - 60.0) / 9.0, 0.0, 1.0)
			wy = maxf(wy, TERRACE_TERRAIN.get_height(60.0 - PLAN_CENTER_X, -(88.0 - PLAN_CENTER_Y)) + 1.15 * b_t)
		var bob: float = absf(sin(_sim_t * 6.5 + float(sd["phase"]))) * 0.05
		nd.position = Vector3(wx, wy + bob, wz)
		nd.rotation.y = atan2(dir.x, -dir.y)

	# 2. Update Swimming River Ducks & Geese
	for dk_var in _river_ducks:
		var dd: Dictionary = dk_var as Dictionary
		var nd: Node3D = dd["node"] as Node3D
		if nd == null or not is_instance_valid(nd):
			continue
		var ang: float = _sim_t * float(dd["speed"]) + float(dd["phase"])
		var ctr: Vector3 = dd["center"] as Vector3
		var r: float = float(dd["radius"])
		nd.position = Vector3(ctr.x + cos(ang) * r, ctr.y + sin(_sim_t * 2.4 + float(dd["phase"])) * 0.025, ctr.z + sin(ang) * r * 1.4)
		nd.rotation.y = atan2(-sin(ang), cos(ang) * 1.4)

	# 3. Update Royal Road Pack Donkey
	for pk_var in _pack_donkeys:
		var pd: Dictionary = pk_var as Dictionary
		var nd: Node3D = pd["node"] as Node3D
		if nd == null or not is_instance_valid(nd):
			continue
		var t: float = fmod(float(pd["t"]) + delta * float(pd["speed"]), 1.0)
		pd["t"] = t
		var res: Array = _sample_closed_path(pd["path"] as Array, t)
		var pt: Vector2 = res[0] as Vector2
		var dir: Vector2 = res[1] as Vector2
		var wx: float = pt.x - PLAN_CENTER_X
		var wz: float = -(pt.y - PLAN_CENTER_Y)
		var wy: float = TERRACE_TERRAIN.get_height(wx, wz)
		nd.position = Vector3(wx, wy + absf(sin(_sim_t * 5.2)) * 0.04, wz)
		nd.rotation.y = atan2(dir.x, -dir.y)
