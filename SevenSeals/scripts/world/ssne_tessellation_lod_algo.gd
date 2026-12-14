extends RefCounted
class_name SSNETessellationLOD
## ==============================================================================
## SEVEN SEALS — CONSTANT-SILHOUETTE VERTEX-TESSELLATION LOD ALGORITHM (ES 3.0)
## ==============================================================================
## الگوریتم یکپارچه حفظ استایل، تناسبات و فرم ظاهری در تمام فواصل:
## 1. Circumscribed Radius Compensation (جبران شعاع محیطی):
##    وقتی اضلاع تنه یا شاخه از ۸ضلعی به ۵ یا ۳ضلعی کم می‌شود، شعاع آن با ضریب
##    ریاضی جبران می‌شود تا ضخامت و تناسبات بصری از دور باریک‌تر نشود.
## 2. Analytical Canonical Normals (نرمال‌های تحلیلی یکسان در همه LODها):
##    نورپردازی و سایه‌زنی روی مش ۳ضلعی (LOD2) دقیقاً هم‌ارز مش ۸ضلعی (LOD0)
##    محاسبه می‌شود تا هنگام تغییر LOD هیچ پرش نوری یا تغییر استایل دیده نشود.
## 3. Uniform Arc-Length Path Resampling (بازنمونه‌برداری یکنواخت قوس):
##    قوس تنه و شاخه‌ها در هر تعداد سگمنت (5 -> 3 -> 2) با حفظ تناسبات دقیق حفظ می‌شود.
## 4. Canonical Dome Normals for Foliage Cards (نرمال گنبدی ثابت برای برگ‌ها):
##    حتی در LOD2 که کارت برگ به ۲ مثلث ساده کاهش می‌یابد، نرمال گنبدی LOD0 حفظ می‌شود
##    تا بافت انیمه‌ای/نقاشی‌شده و نورگیری تاج درخت تغییر نکند.
## ==============================================================================


## Returns the compensated radius so a low-sided polygon (e.g., 3 or 5 sides)
## maintains the exact same perceived visual width/silhouette as an 8-sided tube.
static func get_silhouette_radius(base_radius: float, sides: int) -> float:
	if sides >= 8:
		return base_radius
	var s: float = maxf(3.0, float(sides))
	# Blend between inscribed and circumscribed radius for exact average perceived width
	var comp: float = 0.5 * (1.0 + 1.0 / cos(PI / s))
	return base_radius * minf(comp, 1.24)


## Resamples a 3D polyline & radius array to target_segments while preserving
## exact start, end, and curvature proportions.
static func resample_path(pts: Array[Vector3], rads: Array[float], target_segments: int) -> Dictionary:
	var n: int = pts.size()
	if n <= 2 or target_segments >= n - 1:
		return {"pts": pts, "rads": rads}

	var cum_len: Array[float] = [0.0]
	var total_len: float = 0.0
	for i in range(1, n):
		total_len += pts[i].distance_to(pts[i - 1])
		cum_len.append(total_len)

	if total_len < 0.0001:
		return {"pts": [pts[0], pts[n - 1]], "rads": [rads[0], rads[rads.size() - 1]]}

	var out_pts: Array[Vector3] = []
	var out_rads: Array[float] = []
	for s in range(target_segments + 1):
		var target_d: float = total_len * (float(s) / float(target_segments))
		var seg_i: int = 0
		while seg_i < n - 2 and cum_len[seg_i + 1] < target_d:
			seg_i += 1
		var d0: float = cum_len[seg_i]
		var d1: float = cum_len[seg_i + 1]
		var frac: float = clampf((target_d - d0) / maxf(0.0001, d1 - d0), 0.0, 1.0)
		out_pts.append(pts[seg_i].lerp(pts[seg_i + 1], frac))
		var r0: float = rads[mini(seg_i, rads.size() - 1)]
		var r1: float = rads[mini(seg_i + 1, rads.size() - 1)]
		out_rads.append(lerpf(r0, r1, frac))
	return {"pts": out_pts, "rads": out_rads}


## Builds a tapered 3D tube (trunk, branch, root, stem) with:
## - Silhouette-compensated radius (constant visual thickness at 8, 5, or 3 sides)
## - Analytical radial normals (zero shading pop when switching LODs)
static func add_constant_silhouette_tube(st: SurfaceTool, pts: Array[Vector3], rads: Array[float], sides: int, target_segs: int, col_bot: Color, col_top: Color) -> void:
	if pts.size() < 2:
		return
	var res: Dictionary = resample_path(pts, rads, target_segs)
	var r_pts: Array[Vector3] = res["pts"] as Array[Vector3]
	var r_rads: Array[float] = res["rads"] as Array[float]

	var rings_p: Array = []
	var rings_n: Array = []
	var v_coords: Array[float] = [0.0]
	var v_accum: float = 0.0
	for i in range(1, r_pts.size()):
		v_accum += r_pts[i].distance_to(r_pts[i - 1]) * 0.65
		v_coords.append(v_accum)

	for i in range(r_pts.size()):
		var p: Vector3 = r_pts[i]
		var r: float = get_silhouette_radius(r_rads[mini(i, r_rads.size() - 1)], sides)
		var dir: Vector3
		if i == 0:
			dir = (r_pts[1] - r_pts[0]).normalized()
		elif i == r_pts.size() - 1:
			dir = (r_pts[i] - r_pts[i - 1]).normalized()
		else:
			dir = (r_pts[i + 1] - r_pts[i - 1]).normalized()
		if dir.length_squared() < 0.0001:
			dir = Vector3.UP

		var ref_up := Vector3.FORWARD if absf(dir.dot(Vector3.UP)) > 0.92 else Vector3.UP
		var right := dir.cross(ref_up).normalized()
		var fwd := right.cross(dir).normalized()
		var ring_p: Array[Vector3] = []
		var ring_n: Array[Vector3] = []
		for s in range(sides + 1):
			var a: float = TAU * float(s) / float(sides)
			var radial_dir: Vector3 = (right * cos(a) + fwd * sin(a)).normalized()
			ring_p.append(p + radial_dir * r)
			# Analytical smooth cylinder normal (identical shading at 8, 5, and 3 sides!)
			ring_n.append(radial_dir)
		rings_p.append(ring_p)
		rings_n.append(ring_n)

	var denom: float = maxf(1.0, float(r_pts.size() - 1))
	for i in range(r_pts.size() - 1):
		var rp0: Array = rings_p[i]
		var rp1: Array = rings_p[i + 1]
		var rn0: Array = rings_n[i]
		var rn1: Array = rings_n[i + 1]
		var c0: Color = col_bot.lerp(col_top, float(i) / denom)
		var c1: Color = col_bot.lerp(col_top, float(i + 1) / denom)
		var v0: float = v_coords[i]
		var v1: float = v_coords[i + 1]
		for s in range(sides):
			var u0: float = float(s) / float(sides)
			var u1: float = float(s + 1) / float(sides)
			st.set_normal(rn0[s]); st.set_color(c0); st.set_uv(Vector2(u0, v0)); st.add_vertex(rp0[s])
			st.set_normal(rn1[s + 1]); st.set_color(c1); st.set_uv(Vector2(u1, v1)); st.add_vertex(rp1[s + 1])
			st.set_normal(rn0[s + 1]); st.set_color(c0); st.set_uv(Vector2(u1, v0)); st.add_vertex(rp0[s + 1])

			st.set_normal(rn0[s]); st.set_color(c0); st.set_uv(Vector2(u0, v0)); st.add_vertex(rp0[s])
			st.set_normal(rn1[s]); st.set_color(c1); st.set_uv(Vector2(u0, v1)); st.add_vertex(rp1[s])
			st.set_normal(rn1[s + 1]); st.set_color(c1); st.set_uv(Vector2(u1, v1)); st.add_vertex(rp1[s + 1])


## Builds a foliage card with IDENTICAL outer silhouette, UV bounds, AND canonical
## canopy-sphere normals across LOD0 (2x2 dome), LOD1 (1x2 bow), and LOD2 (1x1 quad).
static func add_constant_silhouette_foliage_card(st: SurfaceTool, center: Vector3, canopy_origin: Vector3, w: float, h: float, yaw: float, tilt: float, col_bot: Color, col_top: Color, lod: int) -> void:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt)
	var nx: int = 2 if lod == 0 else 1
	var ny: int = 2 if lod <= 1 else 1
	var bulge: float = (minf(w, h) * 0.11) if lod == 0 else ((minf(w, h) * 0.06) if lod == 1 else 0.0)

	var grid: Array = []
	for iy in range(ny + 1):
		var ty: float = float(iy) / float(ny)
		var y_loc: float = (ty - 0.5) * h
		var row: Array = []
		for ix in range(nx + 1):
			var tx: float = float(ix) / float(nx)
			var x_loc: float = (tx - 0.5) * w
			var z_loc: float = sin(tx * PI) * sin(ty * PI) * bulge
			var wp: Vector3 = center + b * Vector3(x_loc, y_loc, z_loc)
			# Analytical canopy-dome normal (guarantees identical anime/painterly shading on LOD0, LOD1 & LOD2!)
			var out_n: Vector3 = (wp - canopy_origin).normalized()
			if out_n.length_squared() < 0.01:
				out_n = Vector3.UP
			var canon_n: Vector3 = out_n.lerp(Vector3.UP, 0.42).normalized()
			var col: Color = col_bot.lerp(col_top, ty)
			col.a = lerpf(0.20, 1.0, ty)
			row.append([wp, Vector2(tx, 1.0 - ty), col, canon_n])
		grid.append(row)

	for iy in range(ny):
		for ix in range(nx):
			var v00: Array = grid[iy][ix]
			var v10: Array = grid[iy][ix + 1]
			var v11: Array = grid[iy + 1][ix + 1]
			var v01: Array = grid[iy + 1][ix]

			st.set_normal(v00[3]); st.set_color(v00[2]); st.set_uv(v00[1]); st.add_vertex(v00[0])
			st.set_normal(v11[3]); st.set_color(v11[2]); st.set_uv(v11[1]); st.add_vertex(v11[0])
			st.set_normal(v10[3]); st.set_color(v10[2]); st.set_uv(v10[1]); st.add_vertex(v10[0])

			st.set_normal(v00[3]); st.set_color(v00[2]); st.set_uv(v00[1]); st.add_vertex(v00[0])
			st.set_normal(v01[3]); st.set_color(v01[2]); st.set_uv(v01[1]); st.add_vertex(v01[0])
			st.set_normal(v11[3]); st.set_color(v11[2]); st.set_uv(v11[1]); st.add_vertex(v11[0])


## Standardized LOD tier attachment with smooth cross-fade hysteresis margins
static func attach_lod_instance(parent: Node3D, node_name: String, mesh: Mesh, r_begin: float, r_end: float, margin: float, cast_shadows: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.visibility_range_begin = r_begin
	mi.visibility_range_end = r_end
	mi.visibility_range_begin_margin = margin if r_begin > 0.0 else 0.0
	mi.visibility_range_end_margin = margin
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
