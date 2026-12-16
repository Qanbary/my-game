extends RefCounted
class_name SSNEZagrosTerraceMasonryKit
## Book I — بسته اصلاحی دوم: دیوارهای حائل با شیدر سنگ‌چین زاگرسی، پشت‌بندهای سنگی، راه‌پله‌ها و رمپ اتصال پل‌ها
## OpenGL ES 3.0 Mobile Safe

const TERRACE_TERRAIN = preload("res://scripts/world/ssne_zagros_terrace_terrain.gd")
const PLAN_CENTER_X: float = 110.0
const PLAN_CENTER_Y: float = 90.0

static var _stone_mats: Array = []
static var _shader_mats: Array = []
static var _current_day: int = 196
static var _current_weather: String = "clear"


## Procedural Zagros Dry-Stone Masonry Shader (ES 3.0 Safe, warm limestone courses + dark mortar + base moss)
static func _make_dry_stone_shader(base_tint: Color, course_scale: float = 2.2) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 stone_a : source_color = vec3(0.62, 0.56, 0.47);
uniform vec3 stone_b : source_color = vec3(0.48, 0.43, 0.36);
uniform vec3 mortar_col : source_color = vec3(0.24, 0.21, 0.17);
uniform vec3 moss_col : source_color = vec3(0.28, 0.38, 0.20);
uniform float course_freq = 2.2;
uniform float wetness = 0.0;

varying vec3 v_wpos;
varying vec3 v_wnorm;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// Tri-planar-like world projection for seamless masonry on any wall orientation
	vec2 uv_wall = (abs(v_wnorm.x) > 0.65) ? v_wpos.zy : v_wpos.xy;
	if (v_wnorm.y > 0.72) {
		uv_wall = v_wpos.xz;
	}

	float row_id = floor(uv_wall.y * course_freq);
	float row_f = fract(uv_wall.y * course_freq);
	float stagger = mod(row_id, 2.0) * 0.48 + hash21(vec2(row_id, 3.1)) * 0.25;
	float col_freq = course_freq * (0.48 + hash21(vec2(row_id, 7.7)) * 0.28);
	float col_id = floor(uv_wall.x * col_freq + stagger);
	float col_f = fract(uv_wall.x * col_freq + stagger);

	float stone_rnd = hash21(vec2(col_id, row_id));
	float jx = smoothstep(0.03, 0.11, col_f) * smoothstep(0.03, 0.11, 1.0 - col_f);
	float jy = smoothstep(0.05, 0.16, row_f) * smoothstep(0.05, 0.16, 1.0 - row_f);
	float stone_mask = jx * jy;

	vec3 scol = mix(stone_b, stone_a, stone_rnd);
	scol *= (0.90 + 0.20 * hash21(vec2(col_id * 3.1, row_id * 1.7)));
	// Subtle vertical shadow under upper courses
	scol *= mix(0.84, 1.06, row_f);

	vec3 col = mix(mortar_col, scol, stone_mask);

	// Mossy patina along lower damp courses and crevices
	float moss_n = hash21(floor(v_wpos.xz * 1.4));
	float moss_m = (1.0 - stone_mask) * 0.35 * step(0.45, moss_n);
	col = mix(col, moss_col, moss_m);

	// Wet darkening in rain
	col *= mix(1.0, 0.62, wetness);

	ALBEDO = col;
	ROUGHNESS = mix(0.92, 0.38, wetness);
	SPECULAR = mix(0.28, 0.65, wetness);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("stone_a", base_tint)
	m.set_shader_parameter("stone_b", base_tint * 0.76)
	m.set_shader_parameter("course_freq", course_scale)
	_shader_mats.append(m)
	return m


static func _make_stone_mat(col: Color, rough: float = 0.88) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	_stone_mats.append(m)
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


static func _plan_x_to_wx(px: float) -> float:
	return px - PLAN_CENTER_X


static func _plan_y_to_wz(py: float) -> float:
	return -(py - PLAN_CENTER_Y)


static func _build_stone_staircase_plan(parent: Node3D, px: float, py_bot: float, py_top: float, width: float, step_mat: Material, wall_mat: Material, cap_mat: Material) -> void:
	var wx: float = _plan_x_to_wx(px)
	var z_bot: float = _plan_y_to_wz(py_bot)
	var z_top: float = _plan_y_to_wz(py_top)
	var h_bot: float = TERRACE_TERRAIN.get_height(wx, z_bot)
	var h_top: float = TERRACE_TERRAIN.get_height(wx, z_top)
	var rise: float = h_top - h_bot
	if rise < 0.45:
		return

	var run: float = absf(z_bot - z_top)
	var steps: int = clampi(int(round(rise / 0.28)), 6, 18)
	var step_h: float = rise / float(steps)
	var step_d: float = run / float(steps)

	var root := Node3D.new()
	root.name = "TerraceStair_%.0f_%.0f" % [px, py_bot]
	parent.add_child(root)

	for i in range(steps):
		var frac: float = (float(i) + 0.5) / float(steps)
		var sz_pos: float = lerpf(z_bot, z_top, frac)
		var top_y: float = h_bot + float(i + 1) * step_h
		var block_h: float = step_h + 0.42
		_add_box(root, Vector3(wx, top_y - block_h * 0.5, sz_pos), Vector3(width, block_h, step_d + 0.08), step_mat)

	var mid_z: float = (z_bot + z_top) * 0.5
	var mid_y: float = (h_bot + h_top) * 0.5
	var slope_len: float = sqrt(run * run + rise * rise)
	var pitch_deg: float = rad_to_deg(atan2(rise, run))

	for side: float in [-1.0, 1.0]:
		var sx: float = wx + side * (width * 0.5 + 0.24)
		_add_box(root, Vector3(sx, mid_y + 0.25, mid_z), Vector3(0.48, 1.02, slope_len + 0.45), wall_mat, 0.0, pitch_deg)
		_add_box(root, Vector3(sx, mid_y + 0.78, mid_z), Vector3(0.56, 0.14, slope_len + 0.50), cap_mat, 0.0, pitch_deg)

	var ramp_sb := StaticBody3D.new()
	var ramp_cs := CollisionShape3D.new()
	var ramp_box := BoxShape3D.new()
	ramp_box.size = Vector3(width + 0.12, 0.25, slope_len + 0.35)
	ramp_cs.shape = ramp_box
	ramp_sb.position = Vector3(wx, mid_y - 0.10, mid_z)
	ramp_sb.rotation_degrees = Vector3(pitch_deg, 0.0, 0.0)
	ramp_sb.add_child(ramp_cs)
	root.add_child(ramp_sb)


## Curved Zagros Dry-Stone Retaining Wall with rhythmic stone buttresses
static func _build_terrace_wall_plan(parent: Node3D, py_base: float, px_min: float, px_max: float, stair_openings: Array, wall_mat: Material, cap_mat: Material) -> void:
	var seg_len: float = 4.5
	var px: float = px_min
	var seg_i: int = 0
	while px < px_max:
		var px_mid: float = minf(px + seg_len * 0.5, px_max)
		var cur_len: float = minf(seg_len, px_max - px)
		if cur_len < 1.2:
			break

		var in_opening: bool = false
		for op_var in stair_openings:
			var op: Vector2 = op_var as Vector2
			if absf(px_mid - op.x) < op.y + 0.9:
				in_opening = true
				break

		if not in_opening:
			var py_curve: float = py_base - ((px_mid - 118.0) * (px_mid - 118.0)) * 0.0018
			var py_next: float = py_base - (((px_mid + 1.0) - 118.0) * ((px_mid + 1.0) - 118.0)) * 0.0018
			var wx: float = _plan_x_to_wx(px_mid)
			var wz: float = _plan_y_to_wz(py_curve)
			var wz_next: float = _plan_y_to_wz(py_next)
			var yaw_deg: float = -rad_to_deg(atan2(wz_next - wz, 1.0))

			var h_low: float = TERRACE_TERRAIN.get_height(wx, wz + 3.2)
			var h_high: float = TERRACE_TERRAIN.get_height(wx, wz - 3.2)
			if h_high - h_low > 0.70:
				var wall_h: float = maxf(1.4, (h_high - h_low) + 0.75)
				var base_y: float = h_low - 0.50
				# Slightly battered stone wall + dressed coping cap
				_add_box(parent, Vector3(wx, base_y + wall_h * 0.5, wz), Vector3(cur_len + 0.24, wall_h, 0.92), wall_mat, yaw_deg)
				_add_box(parent, Vector3(wx, base_y + wall_h + 0.09, wz), Vector3(cur_len + 0.30, 0.18, 1.08), cap_mat, yaw_deg)
				# Rhythmic dry-stone buttress pilaster every 2nd segment (breaks boxy silhouette!)
				if seg_i % 2 == 0:
					_add_box(parent, Vector3(wx, base_y + wall_h * 0.45, wz + 0.48), Vector3(0.76, wall_h * 0.92, 0.52), wall_mat, yaw_deg)
					_add_box(parent, Vector3(wx, base_y + wall_h * 0.92 + 0.06, wz + 0.48), Vector3(0.84, 0.14, 0.58), cap_mat, yaw_deg)
		px += seg_len
		seg_i += 1


## Seamless Stone Approach Ramps & Parapets connecting East & West roads cleanly onto BR-01, BR-02, BR-03
static func _build_bridge_approaches(parent: Node3D, wall_mat: Material, step_mat: Material, cap_mat: Material) -> void:
	# Format: [px, py, yaw_deg, width, deck_height_offset]
	# Wooden bridge (BR-03) sits much lower than the arched stone bridges (BR-01, BR-02)!
	var bridges: Array = [
		[60.0, 88.0, 8.0, 4.4, 0.92],    # BR-01 Main Bazaar Stone Bridge
		[64.0, 118.0, -12.0, 3.8, 0.88], # BR-02 Upper Watermill Stone Bridge
		[62.0, 52.0, -18.0, 3.4, 0.34],  # BR-03 Southern Timber Bridge (low deck)
	]
	for bi in range(bridges.size()):
		var b: Array = bridges[bi] as Array
		var bpx: float = float(b[0])
		var bpy: float = float(b[1])
		var yaw_deg: float = float(b[2])
		var w: float = float(b[3])
		var deck_off: float = float(b[4])
		var bwx: float = _plan_x_to_wx(bpx)
		var bwz: float = _plan_y_to_wz(bpy)
		var bridge_y: float = TERRACE_TERRAIN.get_height(bwx, bwz) + deck_off
		var rad: float = deg_to_rad(yaw_deg)
		var dir_x := Vector3(cos(rad), 0.0, -sin(rad)).normalized()

		var broot := Node3D.new()
		broot.name = "BridgeApproach_%d" % bi
		parent.add_child(broot)

		for side_v in [-1.0, 1.0]:
			var side: float = float(side_v)
			var p_bridge: Vector3 = Vector3(bwx, bridge_y, bwz) + dir_x * (side * 4.6)
			var p_bank_xz: Vector3 = Vector3(bwx, 0.0, bwz) + dir_x * (side * 11.4)
			var bank_y: float = TERRACE_TERRAIN.get_height(p_bank_xz.x, p_bank_xz.z)
			var p_bank: Vector3 = Vector3(p_bank_xz.x, bank_y, p_bank_xz.z)

			var diff: Vector3 = p_bridge - p_bank
			var horiz_len: float = Vector2(diff.x, diff.z).length()
			var rise: float = p_bridge.y - p_bank.y
			var ramp_len: float = sqrt(horiz_len * horiz_len + rise * rise)
			var mid: Vector3 = (p_bridge + p_bank) * 0.5
			var ramp_yaw: float = rad_to_deg(atan2(diff.x, diff.z))
			var pitch_deg: float = -rad_to_deg(atan2(rise, horiz_len))

			# Solid stone causeway ramp body + paved surface
			var rnode := Node3D.new()
			rnode.position = mid
			rnode.rotation_degrees = Vector3(0.0, ramp_yaw, 0.0)
			broot.add_child(rnode)

			_add_box(rnode, Vector3(0.0, -0.75, 0.0), Vector3(w, 1.50, ramp_len + 0.6), wall_mat, 0.0, pitch_deg)
			_add_box(rnode, Vector3(0.0, 0.02, 0.0), Vector3(w - 0.15, 0.14, ramp_len + 0.5), step_mat, 0.0, pitch_deg)
			# Low flanking stone parapets
			for ps: float in [-1.0, 1.0]:
				_add_box(rnode, Vector3(ps * (w * 0.5 + 0.18), 0.36, 0.0), Vector3(0.38, 0.72, ramp_len + 0.4), wall_mat, 0.0, pitch_deg)
				_add_box(rnode, Vector3(ps * (w * 0.5 + 0.18), 0.74, 0.0), Vector3(0.44, 0.10, ramp_len + 0.45), cap_mat, 0.0, pitch_deg)

			# Walkable ramp collider
			var sb := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			var bx := BoxShape3D.new()
			bx.size = Vector3(w, 0.24, ramp_len + 0.6)
			cs.shape = bx
			sb.position = Vector3(0.0, -0.06, 0.0)
			sb.rotation_degrees = Vector3(pitch_deg, 0.0, 0.0)
			sb.add_child(cs)
			rnode.add_child(sb)


## North stair axis (میدان چنار → سنگ بی‌نام): wide dressed-stone flights with cheek walls and paved landings.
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


static func build_terrace_masonry(world_root: Node3D) -> Node3D:
	_stone_mats.clear()
	_shader_mats.clear()
	var container := Node3D.new()
	container.name = "ZagrosTerraceMasonry3D"
	world_root.add_child(container)

	var wall_mat := _make_dry_stone_shader(Color(0.64, 0.57, 0.47), 2.3)
	var step_mat := _make_dry_stone_shader(Color(0.75, 0.69, 0.58), 2.8)
	var cap_mat := _make_stone_mat(Color(0.80, 0.74, 0.62), 0.84)

	# 1. Five Curved Dry-Stone Retaining Walls with Buttresses (EL-1 -> EL-6); openings follow the stair corridors
	_build_terrace_wall_plan(container, 72.5, 76.0, 174.0, [Vector2(108.0, 3.2), Vector2(154.0, 2.8)], wall_mat, cap_mat)
	_build_terrace_wall_plan(container, 107.0, 74.0, 182.0, [Vector2(112.0, 4.0), Vector2(120.9, 1.7), Vector2(92.0, 2.4), Vector2(138.0, 2.4), Vector2(162.0, 2.2)], wall_mat, cap_mat)
	_build_terrace_wall_plan(container, 125.5, 74.0, 178.0, [Vector2(113.6, 4.0), Vector2(121.3, 1.7), Vector2(90.0, 2.2), Vector2(138.0, 2.2)], wall_mat, cap_mat)
	_build_terrace_wall_plan(container, 141.5, 78.0, 174.0, [Vector2(115.6, 4.4), Vector2(123.8, 1.7), Vector2(94.0, 2.2), Vector2(152.0, 2.2)], wall_mat, cap_mat)
	_build_terrace_wall_plan(container, 158.0, 96.0, 154.0, [Vector2(120.0, 4.6)], wall_mat, cap_mat)

	# 2. North stair axis (square -> Nameless Stone) replaces the four old central flights
	_build_north_stair_axis(container, wall_mat, step_mat, cap_mat)

	# 2b. Side-Alley Stone Stairways
	_build_stone_staircase_plan(container, 108.0, 68.0, 77.5, 5.2, step_mat, wall_mat, cap_mat)

	_build_stone_staircase_plan(container, 154.0, 68.0, 77.5, 4.0, step_mat, wall_mat, cap_mat)
	_build_stone_staircase_plan(container, 92.0, 102.5, 111.5, 3.4, step_mat, wall_mat, cap_mat)
	_build_stone_staircase_plan(container, 138.0, 102.5, 111.5, 3.4, step_mat, wall_mat, cap_mat)
	_build_stone_staircase_plan(container, 162.0, 102.5, 111.5, 3.2, step_mat, wall_mat, cap_mat)
	_build_stone_staircase_plan(container, 90.0, 121.0, 130.0, 3.2, step_mat, wall_mat, cap_mat)
	_build_stone_staircase_plan(container, 138.0, 121.0, 130.0, 3.2, step_mat, wall_mat, cap_mat)
	_build_stone_staircase_plan(container, 94.0, 137.0, 146.0, 3.2, step_mat, wall_mat, cap_mat)
	_build_stone_staircase_plan(container, 152.0, 137.0, 146.0, 3.2, step_mat, wall_mat, cap_mat)

	# 3. Seamless Stone Approach Ramps for all 3 Bridges
	_build_bridge_approaches(container, wall_mat, step_mat, cap_mat)

	apply_day_of_year(_current_day)
	set_weather_mode(_current_weather)
	return container


static func apply_day_of_year(day_of_year: int) -> void:
	_current_day = clampi(day_of_year, 1, 365)


static func set_weather_mode(mode: String) -> void:
	_current_weather = mode
	var r: float = 0.42 if mode == "rain" else 0.88
	var w: float = 0.85 if mode == "rain" else 0.0
	for m in _stone_mats:
		if m is StandardMaterial3D:
			(m as StandardMaterial3D).roughness = r
	for sm in _shader_mats:
		if sm is ShaderMaterial:
			(sm as ShaderMaterial).set_shader_parameter("wetness", w)
