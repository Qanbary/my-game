extends RefCounted
class_name SSNEZagrosLandmarksStoryKit
## Book I — مرحله ۶: داستان‌گویی محیطی، اتراقگاه کاروان راه شاهی، تاکستان‌های داربستی و سکوی چشم‌انداز دره چنار
## OpenGL ES 3.0 Mobile Safe — Low-Poly Sculptural Style
## شامل:
## 1. اتراقگاه کاروان راه شاهی بیرون کاروانسرا (چادرهای راه‌راه ایرانی، عدل‌های ادویه و ابریشم، آتشکده کمپ)
## 2. تاکستان‌های داربستی (داربست چوبی سایه‌بان با خوشه‌های انگور روی کوچه‌ها و باغستان)
## 3. فرسنگ‌شمارهای سنگی هخامنشی و تابلوهای چوبی راهنمای محله‌ها در چهارراه‌ها
## 4. سکوی چشم‌انداز پانوراما در بلندای شمالی (EL-6) + تابلوی اعلانات میدان چنار (C01)

const TERRACE_TERRAIN = preload("res://scripts/world/ssne_zagros_terrace_terrain.gd")
const PLAN_CENTER_X: float = 110.0
const PLAN_CENTER_Y: float = 90.0

static var _camp_flames: Array = []
static var _sim_t: float = 0.0


static func _plan_to_world(px: float, py: float, y_out: float = 0.0) -> Vector3:
	var wx: float = px - PLAN_CENTER_X
	var wz: float = -(py - PLAN_CENTER_Y)
	return Vector3(wx, TERRACE_TERRAIN.get_height(wx, wz) + y_out, wz)


static func _mat(col: Color, rough: float = 0.88, emit: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	if emit:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 2.4
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


static func _add_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, yaw_deg: float = 0.0, pitch_deg: float = 0.0, roll_deg: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = Vector3(pitch_deg, yaw_deg, roll_deg)
	parent.add_child(mi)
	return mi


static func _add_cyl(parent: Node3D, pos: Vector3, r_top: float, r_bot: float, h: float, mat: Material, segs: int = 7) -> MeshInstance3D:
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


## 1. Royal Road Merchant Caravan Camp outside Caravanserai (C02)
static func _build_caravan_camp(parent: Node3D) -> void:
	# Dark goat-hair canvas, the real material of a Zagros caravan camp.
	var tent_cream := _mat(Color(0.30, 0.26, 0.22), 0.97)
	var tent_crimson := _mat(Color(0.40, 0.18, 0.14), 0.94)
	var tent_lapis := _mat(Color(0.18, 0.24, 0.32), 0.94)
	var rope_mat := _mat(Color(0.36, 0.30, 0.22), 0.96)
	var wood_mat := _mat(Color(0.40, 0.27, 0.16), 0.90)
	var sack_mat := _mat(Color(0.74, 0.62, 0.42), 0.94)
	var stone_mat := _mat(Color(0.44, 0.41, 0.37), 0.92)
	var flame_mat := _mat(Color(1.0, 0.54, 0.14), 0.4, true)

	var camp_center := _plan_to_world(172.0, 82.0, 0.0)
	var croot := Node3D.new()
	croot.name = "RoyalRoadCaravanCamp3D"
	croot.position = camp_center
	parent.add_child(croot)

	# 3 Sculpted Persian Pavilion Tents arranged around a central firepit
	var tent_specs: Array = [
		[Vector3(-4.6, 0.0, -3.2), 28.0, tent_crimson],
		[Vector3(4.8, 0.0, -2.6), -34.0, tent_lapis],
		[Vector3(0.4, 0.0, -6.2), 4.0, tent_crimson],
	]
	for ts in tent_specs:
		var tpos: Vector3 = ts[0] as Vector3
		var tyaw: float = float(ts[1])
		var trim_m: Material = ts[2] as Material
		var tnode := Node3D.new()
		tnode.position = tpos
		tnode.rotation_degrees.y = tyaw
		croot.add_child(tnode)

		# Center wooden pole + low conical canopy + muted valance
		_add_cyl(tnode, Vector3(0.0, 1.70, 0.0), 0.06, 0.08, 3.40, wood_mat, 6)
		_add_cyl(tnode, Vector3(0.0, 2.45, 0.0), 0.10, 2.15, 1.25, tent_cream, 8)
		_add_cyl(tnode, Vector3(0.0, 1.78, 0.0), 2.15, 2.18, 0.26, trim_m, 8)
		# Back canvas drape and dark door slit
		_add_box(tnode, Vector3(0.0, 0.85, -1.62), Vector3(2.9, 1.70, 0.10), tent_cream)
		_add_box(tnode, Vector3(0.0, 0.72, 1.55), Vector3(0.62, 1.44, 0.08), rope_mat)
		# Ground rug inside tent
		_add_box(tnode, Vector3(0.0, 0.04, 0.0), Vector3(2.2, 0.06, 1.9), trim_m)
		# Guy ropes and wooden pegs
		for gi in range(4):
			var ga: float = float(gi) * (TAU / 4.0) + 0.6
			var top_p := Vector3(cos(ga) * 2.02, 2.02, sin(ga) * 2.02)
			var bot_p := Vector3(cos(ga) * 2.95, 0.05, sin(ga) * 2.95)
			var rope_d: Vector3 = bot_p - top_p
			var rope_yaw: float = rad_to_deg(atan2(rope_d.x, rope_d.z))
			var rope_pitch: float = -rad_to_deg(atan2(rope_d.y, Vector2(rope_d.x, rope_d.z).length()))
			_add_box(tnode, (top_p + bot_p) * 0.5, Vector3(0.035, 0.035, rope_d.length()), rope_mat, rope_yaw, rope_pitch)
			_add_box(tnode, bot_p + Vector3(0.0, 0.06, 0.0), Vector3(0.10, 0.22, 0.10), wood_mat)

	# Stacked Silk & Spice Trade Bales
	for b_off in [Vector3(-1.8, 0.0, 2.2), Vector3(-0.9, 0.0, 2.5), Vector3(2.4, 0.0, 1.8)]:
		_add_box(croot, (b_off as Vector3) + Vector3(0.0, 0.38, 0.0), Vector3(0.95, 0.72, 0.68), sack_mat, 16.0)
		_add_box(croot, (b_off as Vector3) + Vector3(0.05, 0.92, 0.0), Vector3(0.76, 0.42, 0.56), tent_lapis, -12.0)

	# Central Caravan Campfire Ring
	for si in range(7):
		var ang: float = float(si) * (TAU / 7.0)
		_add_box(croot, Vector3(cos(ang) * 0.65, 0.12, sin(ang) * 0.65), Vector3(0.32, 0.24, 0.28), stone_mat, rad_to_deg(ang))
	var flame := _add_cyl(croot, Vector3(0.0, 0.42, 0.0), 0.04, 0.28, 0.75, flame_mat, 6)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_camp_flames.append(flame)


static func _add_leaf_pad(parent: Node3D, pos: Vector3, radius: float, mat: Material, flat: float = 0.55) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 10
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	mi.scale = Vector3(1.0, flat, 0.85)
	parent.add_child(mi)
	return mi


## 2. Shaded Zagros Grapevine Pergolas (تاکستان‌های داربستی) over Alleyways & Southern Orchards
static func _build_grapevine_pergolas(parent: Node3D) -> void:
	var wood_mat := _mat(Color(0.42, 0.29, 0.18), 0.90)
	var leaf_mats: Array = [
		_mat(Color(0.22, 0.36, 0.16), 0.90),
		_mat(Color(0.28, 0.42, 0.18), 0.90),
		_mat(Color(0.18, 0.30, 0.14), 0.90),
	]
	var grape_purple := _mat(Color(0.38, 0.14, 0.42), 0.68)
	var grape_gold := _mat(Color(0.78, 0.72, 0.24), 0.68)

	var pergolas: Array = [
		[112.0, 62.0, 0.0, 6.2, 3.6],   # Southern Orchard Entry
		[104.0, 52.0, 12.0, 5.6, 3.4],  # Pomegranate & Grape Garden
		[120.0, 54.0, -10.0, 5.6, 3.4], # East Orchard Arbor
		[100.0, 114.0, 4.0, 5.2, 3.2],  # Mid-Terrace Shaded Alley
		[126.0, 114.0, -4.0, 5.2, 3.2], # East Mid-Terrace Arbor
	]

	for pi in range(pergolas.size()):
		var p: Array = pergolas[pi] as Array
		var wpos := _plan_to_world(float(p[0]), float(p[1]), 0.0)
		var yaw: float = float(p[2])
		var pw: float = float(p[3])
		var pd: float = float(p[4])

		var proot := Node3D.new()
		proot.name = "GrapevinePergola_%d" % pi
		proot.position = wpos
		proot.rotation_degrees.y = yaw
		parent.add_child(proot)

		# 4 Corner posts + deep grounding
		for sx in [-pw * 0.46, pw * 0.46]:
			for sz in [-pd * 0.46, pd * 0.46]:
				_add_cyl(proot, Vector3(sx, 1.35, sz), 0.08, 0.10, 3.1, wood_mat, 6)
		# Overhead wooden lattice rafters
		for rz in [-pd * 0.42, 0.0, pd * 0.42]:
			_add_box(proot, Vector3(0.0, 2.86, rz), Vector3(pw + 0.35, 0.12, 0.12), wood_mat)
		for rx in [-pw * 0.35, 0.0, pw * 0.35]:
			_add_box(proot, Vector3(rx, 2.94, 0.0), Vector3(0.10, 0.10, pd + 0.35), wood_mat)
		# Lush grapevine canopy: overlapping leaf pads on the rafters (never one flat green slab)
		var pad_spots: Array = [
			[-0.34, -0.24, 0.78], [0.02, -0.26, 0.86], [0.34, -0.22, 0.74],
			[-0.36, 0.02, 0.82], [-0.02, 0.04, 0.92], [0.34, 0.02, 0.80],
			[-0.30, 0.26, 0.74], [0.04, 0.27, 0.84], [0.33, 0.25, 0.72],
		]
		for pi2 in range(pad_spots.size()):
			var ps: Array = pad_spots[pi2] as Array
			var pad_pos := Vector3(float(ps[0]) * pw, 3.08 + 0.05 * float(pi2 % 3), float(ps[1]) * pd)
			_add_leaf_pad(proot, pad_pos, float(ps[2]), leaf_mats[pi2 % leaf_mats.size()] as Material)
		# Hanging vine runners along the two long edges
		for vi in range(6):
			var vx: float = lerpf(-pw * 0.42, pw * 0.42, float(vi) / 5.0)
			var vz: float = (pd * 0.44) * (1.0 if (vi % 2 == 0) else -1.0)
			_add_leaf_pad(proot, Vector3(vx, 2.72, vz), 0.30, leaf_mats[(vi + 1) % leaf_mats.size()] as Material, 1.15)
		# Hanging grape clusters under the rafters
		for gi in range(4):
			var gx: float = lerpf(-pw * 0.34, pw * 0.34, float(gi) / 3.0)
			var gz: float = -0.55 if (gi % 2 == 0) else 0.55
			var gmat: Material = grape_purple if ((pi + gi) % 2 == 0) else grape_gold
			_add_cyl(proot, Vector3(gx, 2.66, gz), 0.12, 0.04, 0.34, gmat, 6)


## 3. Achaemenid Royal Road Milestones (فرسنگ‌شمار) & Wooden Directional Signposts
static func _build_wayfinding_markers(parent: Node3D) -> void:
	var stone_mat := _mat(Color(0.76, 0.70, 0.58), 0.86)
	var gold_trim := _mat(Color(0.86, 0.68, 0.28), 0.42)
	var wood_mat := _mat(Color(0.42, 0.28, 0.17), 0.90)

	# 3 Carved Limestone Royal Road Milestones
	for mp in [Vector2(184.0, 86.0), Vector2(128.0, 88.0), Vector2(46.0, 92.0)]:
		var wpos := _plan_to_world(mp.x, mp.y, 0.0)
		var mroot := Node3D.new()
		mroot.position = wpos
		parent.add_child(mroot)
		_add_box(mroot, Vector3(0.0, 0.22, 0.0), Vector3(0.76, 0.55, 0.76), stone_mat)
		_add_box(mroot, Vector3(0.0, 1.05, 0.0), Vector3(0.44, 1.35, 0.32), stone_mat)
		_add_box(mroot, Vector3(0.0, 1.48, 0.0), Vector3(0.48, 0.12, 0.36), gold_trim)

	# 4 Wooden Village Junction Signposts
	for sp in [
		[Vector2(106.0, 98.0), 18.0],
		[Vector2(70.0, 92.0), -12.0],
		[Vector2(114.0, 110.0), 0.0],
		[Vector2(110.0, 74.0), 10.0],
	]:
		var pt: Vector2 = sp[0] as Vector2
		var wpos := _plan_to_world(pt.x, pt.y, 0.0)
		var sroot := Node3D.new()
		sroot.position = wpos
		sroot.rotation_degrees.y = float(sp[1])
		parent.add_child(sroot)
		_add_cyl(sroot, Vector3(0.0, 1.15, 0.0), 0.06, 0.08, 2.35, wood_mat, 6)
		_add_box(sroot, Vector3(0.32, 2.02, 0.0), Vector3(0.86, 0.22, 0.06), wood_mat, 14.0)
		_add_box(sroot, Vector3(-0.28, 1.72, 0.0), Vector3(0.82, 0.22, 0.06), wood_mat, -22.0)


## 4. Scenic Overlook Platform (EL-6) & Village Noticeboard (C01)
static func _build_interactive_story_landmarks(parent: Node3D) -> Dictionary:
	var stone_mat := _mat(Color(0.68, 0.62, 0.52), 0.88)
	var wood_mat := _mat(Color(0.44, 0.30, 0.18), 0.88)
	var board_mat := _mat(Color(0.84, 0.77, 0.62), 0.90)
	var roof_mat := _mat(Color(0.56, 0.24, 0.18), 0.88)

	# A) Scenic Overlook Terrace near L01 (EL-6) overlooking the entire terraced valley
	var ov_pos := _plan_to_world(106.0, 160.0, 0.0)
	var ov_root := Node3D.new()
	ov_root.name = "ScenicOverlookEL6"
	ov_root.position = ov_pos
	parent.add_child(ov_root)
	_add_box(ov_root, Vector3(0.0, -1.2, 0.0), Vector3(4.6, 2.6, 3.4), stone_mat)
	# Wooden overlook bench facing South over Chenar Village
	_add_box(ov_root, Vector3(0.0, 0.45, -0.4), Vector3(2.2, 0.10, 0.58), wood_mat)
	_add_box(ov_root, Vector3(-0.9, 0.22, -0.4), Vector3(0.14, 0.44, 0.50), wood_mat)
	_add_box(ov_root, Vector3(0.9, 0.22, -0.4), Vector3(0.14, 0.44, 0.50), wood_mat)

	# B) Shaded Village Noticeboard in Central Maidan (C01)
	var nb_pos := _plan_to_world(115.0, 94.0, 0.0)
	var nb_root := Node3D.new()
	nb_root.name = "VillageNoticeboardC01"
	nb_root.position = nb_pos
	nb_root.rotation_degrees.y = -24.0
	parent.add_child(nb_root)
	for lx in [-0.95, 0.95]:
		_add_cyl(nb_root, Vector3(lx, 1.25, 0.0), 0.07, 0.09, 2.55, wood_mat, 6)
	_add_box(nb_root, Vector3(0.0, 1.52, 0.0), Vector3(1.85, 1.15, 0.10), wood_mat)
	_add_box(nb_root, Vector3(0.0, 1.52, 0.06), Vector3(1.62, 0.92, 0.04), board_mat)
	# Small gabled wooden canopy over noticeboard
	_add_box(nb_root, Vector3(0.0, 2.48, 0.22), Vector3(2.25, 0.08, 0.72), roof_mat, 0.0, 24.0)
	_add_box(nb_root, Vector3(0.0, 2.48, -0.22), Vector3(2.25, 0.08, 0.72), roof_mat, 0.0, -24.0)

	return {"overlook_pos": ov_pos, "noticeboard_pos": nb_pos}


static func build_landmarks_and_story(world_root: Node3D) -> Dictionary:
	_camp_flames.clear()
	var container := Node3D.new()
	container.name = "ZagrosLandmarksStory3D"
	world_root.add_child(container)

	_build_caravan_camp(container)
	_build_grapevine_pergolas(container)
	_build_wayfinding_markers(container)
	return _build_interactive_story_landmarks(container)


static func update(delta: float) -> void:
	_sim_t += delta
	for i in range(_camp_flames.size()):
		var fl: MeshInstance3D = _camp_flames[i] as MeshInstance3D
		if fl != null and is_instance_valid(fl):
			var sc: float = 0.88 + 0.18 * sin(_sim_t * 8.4 + float(i))
			fl.scale = Vector3(sc, sc * 1.15, sc)
