#!/usr/bin/env python3
"""One-off applier: Chenar north stair axis, roof-yard houses and east-road flora fix.

Run from the repository root. Patches five files in place and checks their SHA-256.
"""
import hashlib
import json

F_TERRAIN = "SevenSeals/scripts/world/ssne_zagros_terrace_terrain.gd"
F_MASONRY = "SevenSeals/scripts/world/ssne_zagros_terrace_masonry_kit.gd"
F_WORLD = "SevenSeals/scripts/world/chenar_village_world.gd"
F_DENSITY = "SevenSeals/scripts/world/ssne_zagros_village_density_kit.gd"
F_PLAN = "SevenSeals/data/book1/chenar_village/chenar_village_master_plan_v2.json"

EXPECT = {
    F_TERRAIN: "21d88abe3c0aa1975299ce024dd1f580ebc61eca4d79d151a437aaab94a5c9f9",
    F_MASONRY: "5f61b4b6db1e8214458e344583d578528dc3f8c4f905b6af0472c9200fac95e0",
    F_WORLD: "3615e30e11ccffd0830cf9056d6602591c8cb57d36eab33cbf60c2906dc9bcf6",
    F_DENSITY: "d95fe748b3f0a9c429b0134aea70336d66198c23540d60cc4af446df04071498",
    F_PLAN: "2f5e2a8734b4115adff431c83870edc840096f4f42d297f2ae3532cfa6e46d52",
}


def rep(text, old, new):
    n = text.count(old)
    if n != 1:
        raise SystemExit("anchor count %d for: %r" % (n, old[:80]))
    return text.replace(old, new, 1)


# ------------------------------------------------------------------ terrain
TERRAIN_BLOCK = '''
## North stair axis (میدان چنار → سنگ بی‌نام): landings and flights from south to north.
## Each row: [py_start, py_end, x_start, x_end, y_start, y_end, kind, width].
## The terrain is cut to this profile, so the stone flights and landings sit flush with the ground.
const NORTH_STAIR_AXIS: Array = [
	[98.2, 102.8, 112.0, 112.0, 4.62, 4.62, "landing", 5.2],
	[102.8, 110.8, 112.0, 112.0, 4.62, 8.20, "flight", 4.2],
	[110.8, 120.8, 112.8, 112.8, 8.20, 8.20, "landing", 6.8],
	[120.8, 129.2, 113.6, 113.6, 8.20, 11.60, "flight", 4.2],
	[129.2, 137.4, 114.6, 114.6, 11.60, 11.60, "landing", 7.2],
	[137.4, 145.6, 115.6, 115.6, 11.60, 15.20, "flight", 4.2],
	[145.6, 149.2, 117.8, 117.8, 15.20, 15.20, "landing", 9.6],
	[149.2, 157.0, 120.0, 120.0, 15.20, 19.30, "flight", 4.2],
	[157.0, 159.6, 121.0, 121.0, 19.30, 19.30, "landing", 7.2],
]


## Returns (axis center x, profile y, width) of the north stair axis at plan py.
static func north_stair_axis_at(py: float) -> Vector3:
	for seg_v in NORTH_STAIR_AXIS:
		var seg: Array = seg_v as Array
		if py <= float(seg[1]):
			var py0: float = float(seg[0])
			var py1: float = float(seg[1])
			var t: float = clampf((py - py0) / maxf(0.001, py1 - py0), 0.0, 1.0)
			return Vector3(lerpf(float(seg[2]), float(seg[3]), t), lerpf(float(seg[4]), float(seg[5]), t), float(seg[7]))
	var last: Array = NORTH_STAIR_AXIS[NORTH_STAIR_AXIS.size() - 1] as Array
	return Vector3(float(last[3]), float(last[5]), float(last[7]))
'''

TERRAIN_CARVE = '''	# North stair corridor (میدان چنار → سنگ بی‌نام): cut the terrain to the stair profile,
	# so the flights and landings sit flush and no grass bump pokes through a step.
	var stair_w: float = 0.0
	if py > 96.0 and py < 162.0 and px > 102.0 and px < 132.0:
		var ax: Vector3 = north_stair_axis_at(py)
		var stair_hw: float = ax.z * 0.5
		stair_w = (1.0 - _smoothstep(stair_hw, stair_hw + 1.8, absf(px - ax.x))) * _smoothstep(96.0, 98.2, py) * (1.0 - _smoothstep(159.6, 161.6, py))
		h = lerpf(h, ax.y, stair_w)

'''

# ------------------------------------------------------------------ masonry
MASONRY_FN = '''## North stair axis (میدان چنار → سنگ بی‌نام): wide dressed-stone flights with cheek walls and paved landings.
## The terrain is cut to the same profile (SSNEZagrosTerraceTerrain.NORTH_STAIR_AXIS).
static func _build_north_stair_axis(parent: Node3D, wall_mat: Material, step_mat: Material, cap_mat: Material) -> void:
	var root := Node3D.new()
	root.name = "NorthStairAxis"
	parent.add_child(root)
	for seg_v in TERRACE_TERRAIN.NORTH_STAIR_AXIS:
		var seg: Array = seg_v as Array
		var py0: float = float(seg[0])
		var py1: float = float(seg[1])
		var x0: float = float(seg[2])
		var x1: float = float(seg[3])
		var y0: float = float(seg[4])
		var y1: float = float(seg[5])
		var kind: String = str(seg[6])
		var w: float = float(seg[7])
		if kind == "landing":
			var cx: float = (x0 + x1) * 0.5 - PLAN_CENTER_X
			var z_mid: float = (90.0 - py0 + 90.0 - py1) * 0.5
			# Paved landing slab, 4 cm proud of the cut corridor.
			_add_box(root, Vector3(cx, y0 - 0.11, z_mid), Vector3(w, 0.30, (py1 - py0) + 0.12), step_mat)
			# Low dressed-stone edge kerbs, so the landing reads as a paved terrace.
			for side: float in [-1.0, 1.0]:
				_add_box(root, Vector3(cx + side * (w * 0.5 - 0.16), y0 + 0.10, z_mid), Vector3(0.32, 0.14, (py1 - py0) + 0.12), cap_mat)
		else:
			var run_x: float = x1 - x0
			var run_y: float = py1 - py0
			var run: float = sqrt(run_x * run_x + run_y * run_y)
			var rise: float = y1 - y0
			if run < 0.5 or rise < 0.2:
				continue
			var steps: int = clampi(int(round(rise / 0.19)), 6, 26)
			var step_h: float = rise / float(steps)
			var step_d: float = run / float(steps)
			var a := Vector3(x0 - PLAN_CENTER_X, y0, 90.0 - py0)
			var dir := Vector3(run_x, 0.0, -run_y).normalized()
			var yaw_deg: float = rad_to_deg(atan2(dir.x, dir.z))
			for i in range(steps):
				var frac: float = (float(i) + 0.5) / float(steps)
				var c: Vector3 = a + dir * (run * frac)
				var top_y: float = y0 + float(i + 1) * step_h
				var block_h: float = step_h + 0.34
				_add_box(root, Vector3(c.x, top_y - block_h * 0.5, c.z), Vector3(w, block_h, step_d + 0.05), step_mat, yaw_deg)
			# Dressed cheek walls and flat cap stones following the slope.
			var mid := Vector3(x0 - PLAN_CENTER_X, 0.0, 90.0 - py0) + dir * (run * 0.5)
			mid.y = (y0 + y1) * 0.5
			var fl := Node3D.new()
			fl.name = "NorthStairFlight"
			fl.position = mid
			fl.rotation_degrees.y = yaw_deg
			root.add_child(fl)
			var slope_len: float = sqrt(run * run + rise * rise)
			var pitch_deg: float = -rad_to_deg(atan2(rise, run))
			for side: float in [-1.0, 1.0]:
				_add_box(fl, Vector3(side * (w * 0.5 + 0.22), 0.12, 0.0), Vector3(0.44, 1.30, slope_len + 0.55), wall_mat, 0.0, pitch_deg)
				_add_box(fl, Vector3(side * (w * 0.5 + 0.22), 0.84, 0.0), Vector3(0.54, 0.14, slope_len + 0.60), cap_mat, 0.0, pitch_deg)
			# One smooth ramp collider on the step nosings, flush with both landings.
			var sb := StaticBody3D.new()
			sb.name = "StairRamp"
			var cs := CollisionShape3D.new()
			var bx := BoxShape3D.new()
			bx.size = Vector3(w + 0.5, 0.24, slope_len + 0.30)
			cs.shape = bx
			sb.add_child(cs)
			sb.position = Vector3(0.0, 0.05 - 0.12 - 0.15 * (rise / run), -0.15)
			sb.rotation_degrees.x = pitch_deg
			fl.add_child(sb)


'''

MASONRY_OLD = '''	# 1. Five Curved Dry-Stone Retaining Walls with Buttresses (EL-1 -> EL-6)
	_build_terrace_wall_plan(container, 72.5, 76.0, 174.0, [Vector2(108.0, 3.2), Vector2(154.0, 2.8)], wall_mat, cap_mat)
	_build_terrace_wall_plan(container, 107.0, 74.0, 182.0, [Vector2(112.0, 3.2), Vector2(92.0, 2.4), Vector2(138.0, 2.4), Vector2(162.0, 2.2)], wall_mat, cap_mat)
	_build_terrace_wall_plan(container, 125.5, 74.0, 178.0, [Vector2(114.0, 3.0), Vector2(90.0, 2.2), Vector2(138.0, 2.2)], wall_mat, cap_mat)
	_build_terrace_wall_plan(container, 141.5, 78.0, 174.0, [Vector2(116.0, 3.0), Vector2(94.0, 2.2), Vector2(152.0, 2.2)], wall_mat, cap_mat)
	_build_terrace_wall_plan(container, 158.0, 96.0, 154.0, [Vector2(120.0, 3.2)], wall_mat, cap_mat)

	# 2. Central & Side-Alley Stone Stairways
	_build_stone_staircase_plan(container, 108.0, 68.0, 77.5, 5.2, step_mat, wall_mat, cap_mat)
	_build_stone_staircase_plan(container, 112.0, 102.5, 111.5, 5.0, step_mat, wall_mat, cap_mat)
	_build_stone_staircase_plan(container, 114.0, 121.0, 130.0, 4.6, step_mat, wall_mat, cap_mat)
	_build_stone_staircase_plan(container, 116.0, 137.0, 146.0, 4.6, step_mat, wall_mat, cap_mat)
	_build_stone_staircase_plan(container, 120.0, 153.5, 162.5, 5.0, step_mat, wall_mat, cap_mat)

	_build_stone_staircase_plan(container, 154.0, 68.0, 77.5, 4.0, step_mat, wall_mat, cap_mat)'''

MASONRY_NEW = '''	# 1. Five Curved Dry-Stone Retaining Walls with Buttresses (EL-1 -> EL-6); openings follow the stair corridors
	_build_terrace_wall_plan(container, 72.5, 76.0, 174.0, [Vector2(108.0, 3.2), Vector2(154.0, 2.8)], wall_mat, cap_mat)
	_build_terrace_wall_plan(container, 107.0, 74.0, 182.0, [Vector2(112.0, 4.0), Vector2(92.0, 2.4), Vector2(138.0, 2.4), Vector2(162.0, 2.2)], wall_mat, cap_mat)
	_build_terrace_wall_plan(container, 125.5, 74.0, 178.0, [Vector2(113.6, 4.0), Vector2(90.0, 2.2), Vector2(138.0, 2.2)], wall_mat, cap_mat)
	_build_terrace_wall_plan(container, 141.5, 78.0, 174.0, [Vector2(115.6, 4.4), Vector2(94.0, 2.2), Vector2(152.0, 2.2)], wall_mat, cap_mat)
	_build_terrace_wall_plan(container, 158.0, 96.0, 154.0, [Vector2(120.0, 4.0)], wall_mat, cap_mat)

	# 2. North stair axis (square -> Nameless Stone) replaces the four old central flights
	_build_north_stair_axis(container, wall_mat, step_mat, cap_mat)

	# 2b. Side-Alley Stone Stairways
	_build_stone_staircase_plan(container, 108.0, 68.0, 77.5, 5.2, step_mat, wall_mat, cap_mat)

	_build_stone_staircase_plan(container, 154.0, 68.0, 77.5, 4.0, step_mat, wall_mat, cap_mat)'''

# ------------------------------------------------------------------ world
WORLD_DECOR = '''## North stair axis dressing: copper lanterns on each landing, banners at the stair foot, clay jars on the way.
func _build_north_stair_decor() -> void:
	for lp in [
		Vector2(109.0, 99.4), Vector2(115.0, 99.4),
		Vector2(109.0, 119.6), Vector2(116.6, 119.8),
		Vector2(110.6, 130.2), Vector2(117.9, 131.4),
		Vector2(112.6, 146.4), Vector2(123.0, 146.6),
		Vector2(117.0, 158.8), Vector2(125.0, 158.8),
	]:
		ARCH3D.build_street_lantern(_world_root, _plan_to_world(lp.x, lp.y), _night_fixtures)
	ARCH3D.build_royal_banner_post(_world_root, _plan_to_world(108.0, 103.6), true)
	ARCH3D.build_royal_banner_post(_world_root, _plan_to_world(116.0, 103.6), false)
	ARCH3D.build_amphora_cluster(_world_root, _plan_to_world(115.4, 112.4), 24.0, 1.05)
	ARCH3D.build_amphora_cluster(_world_root, _plan_to_world(111.6, 135.6), -32.0, 1.0)
	ARCH3D.build_amphora_cluster(_world_root, _plan_to_world(121.7, 148.0), 12.0, 1.05)


## True when a plan point is within `margin` of a road from the master plan (e.g. the east approach road).
func _is_near_plan_road(px: float, py: float, road_id: String, margin: float) -> bool:
	for r_var in _plan_data.get("roads_and_alleys", []):
		var r: Dictionary = r_var as Dictionary
		if str(r.get("id", "")) != road_id:
			continue
		var pts: Array = r.get("points", [])
		var half: float = float(r.get("width_m", 3.0)) * 0.5 + margin
		var p := Vector2(px, py)
		for i in range(pts.size() - 1):
			var a := Vector2(float(pts[i][0]), float(pts[i][1]))
			var b := Vector2(float(pts[i + 1][0]), float(pts[i + 1][1]))
			var ab: Vector2 = b - a
			var t: float = clampf((p - a).dot(ab) / maxf(0.0001, ab.length_squared()), 0.0, 1.0)
			if p.distance_to(a + ab * t) < half:
				return true
	return false


## True when a plan point lies on or beside the north stair corridor (walkable, kept free of trees).
func _on_north_stair_corridor(px: float, py: float, margin: float = 2.0) -> bool:
	if py < 95.5 or py > 162.5:
		return false
	var ax: Vector3 = TERRACE_TERRAIN.north_stair_axis_at(py)
	return absf(px - ax.x) < ax.z * 0.5 + margin


'''

WORLD_FLORA_ADD = '''	# Keep the east approach road (gate -> square) and the north stair axis clear of trees, shrubs and rocks
	if _is_near_plan_road(px, py, "RD-01", 1.6):
		return false
	if _on_north_stair_corridor(px, py, 2.2):
		return false
	if px > 130.4 and px < 138.0 and py > 128.6 and py < 152.6:
		return false
	if px > 168.8 and px < 177.2 and py > 123.6 and py < 147.6:
		return false
'''

# ------------------------------------------------------------------ density
DENSITY_FN = '''## 2b. Roof-yard house (بامِ خانه پایین = حیاطِ خانه بالا)
## The lower house is tall enough that its flat roof reaches the upper terrace level, so the roof itself
## is the yard of the upper house. Both face one stone-paved yard with a clay oven, jars and a hung kilim.
static func _add_box_collider(parent: Node3D, pos: Vector3, sz: Vector3) -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = sz
	cs.shape = bx
	sb.position = pos
	sb.add_child(cs)
	parent.add_child(sb)


static func _add_roof_parapet(parent: Node3D, base: Vector3, size_xz: Vector2, mat: Material) -> void:
	var ph: float = 0.42
	var pt: float = 0.26
	_add_box(parent, Vector3(base.x, base.y + ph * 0.5, base.z - size_xz.y * 0.5 + pt * 0.5), Vector3(size_xz.x, ph, pt), mat)
	_add_box(parent, Vector3(base.x, base.y + ph * 0.5, base.z + size_xz.y * 0.5 - pt * 0.5), Vector3(size_xz.x, ph, pt), mat)
	_add_box(parent, Vector3(base.x - size_xz.x * 0.5 + pt * 0.5, base.y + ph * 0.5, base.z), Vector3(pt, ph, size_xz.y), mat)
	_add_box(parent, Vector3(base.x + size_xz.x * 0.5 - pt * 0.5, base.y + ph * 0.5, base.z), Vector3(pt, ph, size_xz.y), mat)


static func _build_roof_yard_house(parent: Node3D, px: float, low_s: float, low_e: float, up_s: float, up_e: float, w: float, mud_low: Material, mud_up: Material, stone_mat: Material, wood_mat: Material, win_mat: Material, rug_mat: Material, pot_mat: Material) -> Node3D:
	var xw: float = px - PLAN_CENTER_X
	var g: float = TERRACE_TERRAIN.get_height(xw, -(low_s + 0.9 - PLAN_CENTER_Y))
	var y_roof: float = 0.0
	for sx: float in [-0.5, 0.0, 0.5]:
		for dy: float in [0.2, 1.1]:
			y_roof = maxf(y_roof, TERRACE_TERRAIN.get_height(xw + sx * w, -(up_s + dy - PLAN_CENTER_Y)))
	y_roof += 0.04
	var h_low: float = y_roof - g
	if h_low < 2.4 or h_low > 4.6:
		return null
	var d_low: float = low_e - low_s
	var d_yard: float = up_s - low_e
	var d_up: float = up_e - up_s
	var root := Node3D.new()
	root.name = "RoofYardHouse"
	parent.add_child(root)

	# Lower house: stone plinth + mudbrick body that reaches the upper terrace level.
	var z_low: float = PLAN_CENTER_Y - (low_s + low_e) * 0.5
	_add_box(root, Vector3(xw, g + 0.40, z_low), Vector3(w + 0.36, 0.9, d_low + 0.36), stone_mat)
	_add_box(root, Vector3(xw, g + h_low * 0.5, z_low), Vector3(w, h_low, d_low), mud_low)
	var hc_low: float = h_low + 1.0
	_add_box_collider(root, Vector3(xw, y_roof - hc_low * 0.5, z_low), Vector3(w, hc_low, d_low))
	# Corner stones dress the tall lower facade.
	for qx: float in [-1.0, 1.0]:
		for qz: float in [-1.0, 1.0]:
			_add_box(root, Vector3(xw + qx * (w * 0.5 - 0.16), g + h_low * 0.5, z_low + qz * (d_low * 0.5 - 0.16)), Vector3(0.36, h_low + 0.04, 0.36), stone_mat)

	# One paved slab carries the lower roof and the open yard in front of the upper house.
	var z_roof: float = PLAN_CENTER_Y - (low_s + up_s) * 0.5
	_add_box(root, Vector3(xw, y_roof - 0.08, z_roof), Vector3(w, 0.20, d_low + d_yard), stone_mat)
	var z_yard: float = PLAN_CENTER_Y - (low_e + up_s) * 0.5
	_add_box_collider(root, Vector3(xw, y_roof - 0.8, z_yard), Vector3(w, 1.6, d_yard))
	# Oak beam ends under the roof edge.
	var z_south: float = PLAN_CENTER_Y - low_s
	for bi in range(6):
		var bx: float = lerpf(-w * 0.42, w * 0.42, float(bi) / 5.0)
		_add_box(root, Vector3(xw + bx, y_roof - 0.32, z_south + 0.20), Vector3(0.14, 0.16, 0.48), wood_mat)

	# Yard parapet: full on the south edge, and on both sides up to 1.8 m before the upper house,
	# so the yard can be entered from the upper terrace lane beside the house.
	var par_h: float = 0.95
	var par_top: float = y_roof + 0.02 + par_h
	_add_box(root, Vector3(xw, par_top - par_h * 0.5, z_south - 0.17), Vector3(w, par_h, 0.34), mud_low)
	_add_box_collider(root, Vector3(xw, par_top - par_h * 0.5, z_south - 0.17), Vector3(w, par_h, 0.34))
	_add_box(root, Vector3(xw, par_top + 0.05, z_south - 0.17), Vector3(w + 0.08, 0.10, 0.46), stone_mat)
	var side_end: float = up_s - 1.8
	var side_len: float = side_end - low_s
	var z_side: float = PLAN_CENTER_Y - (low_s + side_end) * 0.5
	for side: float in [-1.0, 1.0]:
		var sx: float = xw + side * (w * 0.5 - 0.17)
		_add_box(root, Vector3(sx, par_top - par_h * 0.5, z_side), Vector3(0.34, par_h, side_len), mud_low)
		_add_box_collider(root, Vector3(sx, par_top - par_h * 0.5, z_side), Vector3(0.34, par_h, side_len))
		_add_box(root, Vector3(sx, par_top + 0.05, z_side), Vector3(0.46, 0.10, side_len + 0.08), stone_mat)

	# Upper house on the next terrace: its front door and window open straight onto the roof-yard.
	var up_h: float = 3.05
	var z_up: float = PLAN_CENTER_Y - (up_s + up_e) * 0.5
	_add_box(root, Vector3(xw, y_roof + 0.15, z_up), Vector3(w + 0.34, 1.40, d_up + 0.34), stone_mat)
	_add_box(root, Vector3(xw, y_roof + up_h * 0.5, z_up), Vector3(w, up_h, d_up), mud_up)
	var hc_up: float = up_h + 1.6
	_add_box_collider(root, Vector3(xw, y_roof + up_h - hc_up * 0.5, z_up), Vector3(w, hc_up, d_up))
	_add_box(root, Vector3(xw, y_roof + up_h + 0.09, z_up), Vector3(w + 0.28, 0.18, d_up + 0.28), stone_mat)
	_add_roof_parapet(root, Vector3(xw, y_roof + up_h + 0.18, z_up), Vector2(w + 0.28, d_up + 0.28), mud_up)
	var z_front: float = PLAN_CENTER_Y - up_s
	for bi in range(6):
		var bx2: float = lerpf(-w * 0.42, w * 0.42, float(bi) / 5.0)
		_add_box(root, Vector3(xw + bx2, y_roof + up_h - 0.17, z_front + 0.21), Vector3(0.15, 0.15, 0.44), wood_mat)
	for fx: float in [-w * 0.30, w * 0.30]:
		_add_box(root, Vector3(xw + fx, y_roof + up_h + 0.14, z_front + 0.48), Vector3(0.15, 0.12, 0.86), wood_mat)
	var door_x: float = xw - w * 0.16
	_add_box(root, Vector3(door_x, y_roof + 1.06, z_front + 0.055), Vector3(1.12, 2.06, 0.13), wood_mat)
	_add_box(root, Vector3(door_x, y_roof + 2.22, z_front + 0.09), Vector3(1.62, 0.20, 0.34), wood_mat)
	_add_box(root, Vector3(door_x, y_roof + 0.10, z_front + 0.44), Vector3(1.74, 0.16, 0.78), stone_mat)
	var win_x: float = xw + w * 0.27
	_add_box(root, Vector3(win_x, y_roof + 1.86, z_front + 0.05), Vector3(0.98, 1.06, 0.10), wood_mat)
	_add_box(root, Vector3(win_x, y_roof + 1.86, z_front + 0.085), Vector3(0.76, 0.86, 0.07), win_mat)
	_add_box(root, Vector3(win_x, y_roof + 2.45, z_front + 0.08), Vector3(1.24, 0.14, 0.28), wood_mat)

	# Yard life: clay oven (tanoor), storage jars and a kilim hung over the roof edge.
	var z_oven: float = PLAN_CENTER_Y - (up_s + 1.1)
	_add_cyl(root, Vector3(xw + w * 0.30, y_roof + 0.47, z_oven), 0.42, 0.56, 0.90, pot_mat, 8)
	_add_cyl(root, Vector3(xw + w * 0.30, y_roof + 0.94, z_oven), 0.30, 0.42, 0.14, pot_mat, 8)
	var z_jars: float = PLAN_CENTER_Y - (low_e + 0.55)
	_add_cyl(root, Vector3(xw - w * 0.36, y_roof + 0.30, z_jars), 0.24, 0.32, 0.62, pot_mat, 7)
	_add_cyl(root, Vector3(xw - w * 0.24, y_roof + 0.24, z_jars + 0.35), 0.19, 0.26, 0.50, pot_mat, 7)
	_add_box(root, Vector3(xw + w * 0.18, par_top - 0.56, z_south + 0.035), Vector3(1.55, 1.02, 0.06), rug_mat)
	_add_box(root, Vector3(xw - w * 0.5 - 0.035, y_roof + 0.42, z_low + 0.4), Vector3(0.06, 0.92, 1.25), rug_mat)
	return root


'''

DENSITY_YARDS = '''	# 2b. Two roof-yard houses (بامِ خانه پایین = حیاطِ خانه بالا): one west of the north stair, one on the east slope
	var pot_mat := _mat(Color(0.64, 0.37, 0.24), 0.86)
	var yard_specs: Array = [
		# [center_px, low_s, low_e, up_s, up_e, width]
		[134.2, 129.4, 136.8, 146.4, 151.8, 6.0],
		[173.0, 124.4, 131.8, 141.4, 146.8, 6.8],
	]
	for yi in range(yard_specs.size()):
		var ys: Array = yard_specs[yi] as Array
		_build_roof_yard_house(
			container, float(ys[0]), float(ys[1]), float(ys[2]), float(ys[3]), float(ys[4]), float(ys[5]),
			mud_mats[yi % mud_mats.size()] as Material, mud_mats[(yi + 1) % mud_mats.size()] as Material,
			stone_mat, wood_mat, win_mat, rug_mats[yi % rug_mats.size()] as Material, pot_mat
		)

'''

RD03_POINTS = [[110.0, 90.0], [110.0, 96.0], [111.0, 99.0], [112.0, 102.8], [112.0, 110.8], [112.8, 115.8], [112.8, 120.8], [113.6, 125.0], [113.6, 129.2], [114.6, 133.3], [114.6, 137.4], [115.6, 141.5], [115.6, 145.6], [117.8, 147.4], [117.8, 149.2], [120.0, 153.5], [120.0, 157.0], [121.0, 159.4], [122.0, 164.0]]


def patch_terrain():
    t = open(F_TERRAIN, encoding="utf-8").read()
    t = rep(t, 'static var _current_weather: String = "clear"\n\n\nstatic func _smoothstep',
            'static var _current_weather: String = "clear"\n' + TERRAIN_BLOCK + '\n\nstatic func _smoothstep')
    t = rep(t, '\t# Natural Foothill Rise beyond the playable northern & outer mountain perimeter\n\tif py > 170.0:',
            TERRAIN_CARVE + '\t# Natural Foothill Rise beyond the playable northern & outer mountain perimeter\n\tif py > 170.0:')
    t = rep(t, '\tvar micro_mask: float = clampf(1.0 - maxf(flat_c01, maxf(flat_c02, maxf(flat_l01, river_carve))), 0.0, 1.0)\n',
            '\tvar micro_mask: float = clampf(1.0 - maxf(flat_c01, maxf(flat_c02, maxf(flat_l01, river_carve))), 0.0, 1.0) * (1.0 - stair_w)\n')
    open(F_TERRAIN, "w", encoding="utf-8", newline="\n").write(t)


def patch_masonry():
    t = open(F_MASONRY, encoding="utf-8").read()
    t = rep(t, 'static func build_terrace_masonry(world_root: Node3D) -> Node3D:',
            MASONRY_FN + 'static func build_terrace_masonry(world_root: Node3D) -> Node3D:')
    t = rep(t, MASONRY_OLD, MASONRY_NEW)
    open(F_MASONRY, "w", encoding="utf-8", newline="\n").write(t)


def patch_world():
    t = open(F_WORLD, encoding="utf-8").read()
    t = rep(t, '\t# 6b. East gate, paved approach road and the arrival steps onto the chenar square\n\t_build_east_gate_and_approach()\n',
            '\t# 6b. East gate, paved approach road and the arrival steps onto the chenar square\n\t_build_east_gate_and_approach()\n\n\t# 6c. North stair axis dressing (lanterns, banners, jars on the new landings)\n\t_build_north_stair_decor()\n')
    t = rep(t, 'Vector2(110, 76), Vector2(112, 116)]:', 'Vector2(110, 76), Vector2(109.0, 115.0)]:')
    t = rep(t, '## Inclined collider that lets a CharacterBody3D walk up a stair flight.\nfunc _add_stair_ramp(bottom: Vector3, top: Vector3, width: float) -> void:',
            WORLD_DECOR + '## Inclined collider that lets a CharacterBody3D walk up a stair flight.\nfunc _add_stair_ramp(bottom: Vector3, top: Vector3, width: float) -> void:')
    t = rep(t, '\tif Vector2(px - 144.0, py - 92.0).length() < 17.0:\n\t\treturn false\n',
            '\tif Vector2(px - 144.0, py - 92.0).length() < 17.0:\n\t\treturn false\n' + WORLD_FLORA_ADD)
    open(F_WORLD, "w", encoding="utf-8", newline="\n").write(t)


def patch_density():
    t = open(F_DENSITY, encoding="utf-8").read()
    t = rep(t, '## 3. Arched Persian Sabat (ساباط / Shaded Vaulted Alley Bridge between Terraced Houses)',
            DENSITY_FN + '## 3. Arched Persian Sabat (ساباط / Shaded Vaulted Alley Bridge between Terraced Houses)')
    t = rep(t, '\tvar infill_specs: Array = [\n\t\t# EL-3 East/North fill between main workshops & houses',
            '\t# Spots that held an infill house in the north block now belong to the north stair axis and the roof-yard houses.\n\tvar infill_specs: Array = [\n\t\t# EL-3 East/North fill between main workshops & houses')
    t = rep(t, '\t\t[112.0, 134.0, 6.8, 5.8, 3.8, 0.0, false],\n\t\t[135.0, 131.0, 7.2, 6.0, 4.1, -3.0, true],\n', '')
    t = rep(t, '\t\t[172.0, 126.0, 7.0, 5.8, 3.6, -10.0, false],\n', '')
    t = rep(t, '\t\t[130.0, 148.0, 7.4, 6.0, 4.2, -3.0, false],\n', '')
    t = rep(t, '\t# 3. Three Iconic Persian Sabats (ساباط) spanning over narrow terraced alleys\n\tvar sabat_specs: Array = [\n\t\t[96.0, 127.0, 3.6, 4.2, 90.0],\n\t\t[138.0, 125.0, 3.6, 4.2, 90.0],\n\t\t[114.0, 144.0, 4.2, 4.4, 0.0],\n\t]',
            DENSITY_YARDS + '\t# 3. Three Iconic Persian Sabats (ساباط) spanning over narrow terraced alleys; the third covers the EL-5 stair landing\n\tvar sabat_specs: Array = [\n\t\t[96.0, 127.0, 3.6, 4.2, 90.0],\n\t\t[138.0, 125.0, 3.6, 4.2, 90.0],\n\t\t[117.8, 147.0, 5.4, 3.6, 0.0],\n\t]')
    open(F_DENSITY, "w", encoding="utf-8", newline="\n").write(t)


def patch_plan():
    d = json.load(open(F_PLAN, encoding="utf-8"))
    for r in d["roads_and_alleys"]:
        if r["id"] == "RD-03":
            r["width_m"] = 4.2
            r["name_fa"] = "محور راه‌پله شمال (میدان چنار تا سنگ بی‌نام)"
            r["points"] = RD03_POINTS
    open(F_PLAN, "w", encoding="utf-8").write(json.dumps(d, ensure_ascii=False, indent=2))


def check():
    bad = []
    for path, h in EXPECT.items():
        got = hashlib.sha256(open(path, "rb").read()).hexdigest()
        print("%s  %s" % ("OK " if got == h else "BAD", path))
        if got != h:
            bad.append(path)
    if bad:
        raise SystemExit("SHA-256 mismatch: " + ", ".join(bad))


if __name__ == "__main__":
    patch_terrain()
    patch_masonry()
    patch_world()
    patch_density()
    patch_plan()
    check()
