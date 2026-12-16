#!/usr/bin/env python3
"""One-off applier, stage 1 visual fixes: qanat reroute + terrain-following ribbons, label declutter,
striped awnings + stall colliders, roof beam plates, single pool ripple."""
import hashlib
import json

F_WORLD = "SevenSeals/scripts/world/chenar_village_world.gd"
F_MASONRY = "SevenSeals/scripts/world/ssne_zagros_terrace_masonry_kit.gd"
F_DENSITY = "SevenSeals/scripts/world/ssne_zagros_village_density_kit.gd"
F_BASE = "SevenSeals/scripts/world/ssne_3d_region_base.gd"
F_ARCH = "SevenSeals/scripts/world/chenar_3d_arch_builder.gd"
F_FX = "SevenSeals/scripts/world/chenar_visual_fx_kit.gd"
F_LIFE = "SevenSeals/scripts/world/ssne_zagros_village_life_kit.gd"
F_PLAN = "SevenSeals/data/book1/chenar_village/chenar_village_master_plan_v2.json"

EXPECT = {
    F_WORLD: "d2d08c5946f7d5522e75310408f7304aac5c632c33a4d963918a02327459e503",
    F_MASONRY: "bb24b5f6bea233390c4b82ea48d4c51ccdfb0f108adaff4634ce816c08ac8083",
    F_DENSITY: "e449545dc973dbb9c91806a45509938bcfcb2a40d784337341edffde246051d4",
    F_BASE: "1e7e8b6ef32fd326d26142fdb5c5816d2e7667942e3320838ea8a9c009a24307",
    F_ARCH: "d9056071ac290d134c7be31766e5a43ccb7ff0b4024c1cbc1d4e330fac33260d",
    F_FX: "5b49e09205e3a09c459d5622cb35093d9e80e57de8f28985c6e10b79aff1eb41",
    F_LIFE: "6cf6b364180a90f89f7a73f03ac59140316e74dc395948c44206cb8e841c99b4",
    F_PLAN: "fb912d403ce3a92b98e00f6cc41ced4c85604f1d5f478d12f921413497ee28ef",
}


def rep(text, old, new, count=1):
    n = text.count(old)
    if n != count:
        raise SystemExit("anchor count %d (want %d) for: %r" % (n, count, old[:80]))
    return text.replace(old, new)


def load(p):
    return open(p, encoding="utf-8").read()


def save(p, t):
    open(p, "w", encoding="utf-8", newline="\n").write(t)


RIBBON_OLD = '''func _add_ribbon_path(points: Array, width_m: float, mat: Material, y_layer: float, add_stone_banks: bool = false, is_water_subdiv: bool = false) -> void:
	if points.size() < 2:
		return
	for i in range(points.size() - 1):
		var p0: Array = points[i]
		var p1: Array = points[i + 1]
		var a := _plan_to_world(float(p0[0]), float(p0[1]), 0.0)
		var b := _plan_to_world(float(p1[0]), float(p1[1]), 0.0)
		var diff := b - a
		var seg_len: float = diff.length()
		if seg_len < 0.2:
			continue
		var mid := (a + b) * 0.5
		var yaw: float = rad_to_deg(atan2(diff.x, diff.z))
		var w_world: float = width_m * SCALE_XY
		var sub := Vector2i(4, maxi(4, int(seg_len * 0.7))) if is_water_subdiv else Vector2i.ZERO
		_add_textured_plane(mid, Vector2(w_world, seg_len + w_world * 0.35), mat, mid.y + y_layer, yaw, sub)
		if add_stone_banks:
			var perp := Vector3(-diff.z, 0.0, diff.x).normalized() * (w_world * 0.54)
			SSNE3DArchKit.add_box(_world_root, mid + perp + Vector3(0.0, 0.14, 0.0), Vector3(0.30, 0.28, seg_len), "carved_limestone", false, yaw)
			SSNE3DArchKit.add_box(_world_root, mid - perp + Vector3(0.0, 0.14, 0.0), Vector3(0.30, 0.28, seg_len), "carved_limestone", false, yaw)'''

RIBBON_NEW = '''func _add_ribbon_path(points: Array, width_m: float, mat: Material, y_layer: float, add_stone_banks: bool = false, is_water_subdiv: bool = false) -> void:
	if points.size() < 2:
		return
	var w_world: float = width_m * SCALE_XY
	var step_len: float = 2.0 if is_water_subdiv else 3.2
	# Break every segment into short pieces, so the ribbon follows the terraced terrain instead of
	# cutting straight through a slope or floating over a stair cut.
	for i in range(points.size() - 1):
		var p0: Array = points[i]
		var p1: Array = points[i + 1]
		var x0: float = float(p0[0])
		var y0: float = float(p0[1])
		var x1: float = float(p1[0])
		var y1: float = float(p1[1])
		var span: float = Vector2(x1 - x0, y1 - y0).length()
		if span < 0.2:
			continue
		var pieces: int = maxi(1, int(ceil(span / step_len)))
		for k in range(pieces):
			var t0: float = float(k) / float(pieces)
			var t1: float = float(k + 1) / float(pieces)
			var a := _plan_to_world(lerpf(x0, x1, t0), lerpf(y0, y1, t0), 0.0)
			var b := _plan_to_world(lerpf(x0, x1, t1), lerpf(y0, y1, t1), 0.0)
			var mid := _plan_to_world(lerpf(x0, x1, (t0 + t1) * 0.5), lerpf(y0, y1, (t0 + t1) * 0.5), 0.0)
			var diff := b - a
			var flat_len: float = Vector2(diff.x, diff.z).length()
			if flat_len < 0.05:
				continue
			# Water runs into a terrace wall opening (culvert) instead of stretching over the drop.
			if is_water_subdiv and absf(diff.y) > 0.55:
				continue
			var yaw: float = rad_to_deg(atan2(diff.x, diff.z))
			var sub := Vector2i(4, maxi(2, int(flat_len * 1.2))) if is_water_subdiv else Vector2i.ZERO
			_add_textured_plane(mid, Vector2(w_world, flat_len + 0.10), mat, mid.y + y_layer, yaw, sub)
			if add_stone_banks:
				var flat_dir := Vector3(diff.x, 0.0, diff.z).normalized()
				var perp := Vector3(-flat_dir.z, 0.0, flat_dir.x) * (w_world * 0.54)
				for side: float in [-1.0, 1.0]:
					SSNE3DArchKit.add_box(_world_root, mid + perp * side + Vector3(0.0, 0.14, 0.0), Vector3(0.30, 0.28, flat_len + 0.12), "carved_limestone", false, yaw)'''

QANAT_OLD = '''	var q_obj: Dictionary = ws.get("qanat_surface_channel", ws.get("qanat_channel", {}))
	if not q_obj.is_empty():
		_add_ribbon_path(q_obj.get("points", []), 1.9, water_mat, ART_BIBLE.GROUND_LAYER_MOSAIC_Y, false, true)'''

QANAT_NEW = '''	var q_obj: Dictionary = ws.get("qanat_surface_channel", ws.get("qanat_channel", {}))
	if not q_obj.is_empty():
		# The qanat feeds the raised pool of the chenar square; skip the stretch inside the pool,
		# so the ribbon never shows as a stray plane across the pool or the paving around it.
		var q_points: Array = q_obj.get("points", [])
		var q_run: Array = []
		var pool_c := Vector2(110.0, 90.0)
		for qi in range(q_points.size() - 1):
			var qa := Vector2(float(q_points[qi][0]), float(q_points[qi][1]))
			var qb := Vector2(float(q_points[qi + 1][0]), float(q_points[qi + 1][1]))
			var qab: Vector2 = qb - qa
			var qt: float = clampf((pool_c - qa).dot(qab) / maxf(0.0001, qab.length_squared()), 0.0, 1.0)
			if (qa + qab * qt).distance_to(pool_c) < 7.8:
				if q_run.size() >= 2:
					_add_ribbon_path(q_run, 1.9, water_mat, ART_BIBLE.GROUND_LAYER_MOSAIC_Y, false, true)
				q_run = []
				continue
			if q_run.is_empty():
				q_run.append([qa.x, qa.y])
			q_run.append([qb.x, qb.y])
		if q_run.size() >= 2:
			_add_ribbon_path(q_run, 1.9, water_mat, ART_BIBLE.GROUND_LAYER_MOSAIC_Y, false, true)'''

FX_AWNING = '''## Opaque woven stripe cloth for market awnings (no vertex sway, so it never warps a box mesh).
static func make_striped_awning_material(primary: Color, stripe: Color, trim: Color) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 primary_color : source_color = vec4(0.68, 0.18, 0.16, 1.0);
uniform vec4 stripe_color : source_color = vec4(0.92, 0.86, 0.70, 1.0);
uniform vec4 trim_color : source_color = vec4(0.24, 0.18, 0.12, 1.0);

void fragment() {
	float band = step(0.5, fract(UV.x * 6.0));
	vec3 col = mix(primary_color.rgb, stripe_color.rgb, band);
	float border = step(0.90, abs(UV.x - 0.5) * 2.0) + step(0.84, abs(UV.y - 0.5) * 2.0);
	col = mix(col, trim_color.rgb, clamp(border, 0.0, 1.0));
	col *= 0.92 + 0.08 * sin(UV.x * 70.0);
	ALBEDO = col;
	ROUGHNESS = 0.90;
	SPECULAR = 0.08;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("primary_color", primary)
	mat.set_shader_parameter("stripe_color", stripe)
	mat.set_shader_parameter("trim_color", trim)
	return mat


'''

LIFE_OLD1 = '''	var wood_mat := _mat(Color(0.42, 0.28, 0.17), 0.90)
	var awning_mats: Array = [
		_mat(Color(0.68, 0.20, 0.16), 0.86), # Crimson
		_mat(Color(0.18, 0.34, 0.56), 0.86), # Lapis
		_mat(Color(0.86, 0.62, 0.18), 0.86), # Saffron
		_mat(Color(0.82, 0.75, 0.60), 0.88), # Cream linen
	]'''

LIFE_NEW1 = '''	var wood_mat := _mat(Color(0.42, 0.28, 0.17), 0.90)
	# Woven striped awnings instead of flat bright boxes
	var awning_mats: Array = [
		FX_KIT.make_striped_awning_material(Color(0.62, 0.17, 0.14), Color(0.90, 0.80, 0.56), Color(0.20, 0.14, 0.12)), # Crimson
		FX_KIT.make_striped_awning_material(Color(0.16, 0.30, 0.54), Color(0.88, 0.82, 0.62), Color(0.62, 0.20, 0.14)), # Lapis
		FX_KIT.make_striped_awning_material(Color(0.82, 0.56, 0.16), Color(0.93, 0.86, 0.68), Color(0.42, 0.20, 0.12)), # Saffron
		FX_KIT.make_striped_awning_material(Color(0.84, 0.78, 0.64), Color(0.24, 0.40, 0.50), Color(0.62, 0.22, 0.16)), # Cream linen
	]'''

LIFE_OLD2 = '''		[100.0, 96.0, -16.0, 0],
		[104.0, 82.0, 14.0, 1],
		[118.0, 97.0, 22.0, 2],
		[122.0, 84.0, -18.0, 3],'''

LIFE_NEW2 = '''		[100.0, 96.0, -16.0, 0],
		[104.0, 82.0, 14.0, 1],
		[126.5, 93.0, 22.0, 2],
		[114.5, 77.5, -18.0, 3],'''

LIFE_OLD3 = '''		# Sloped colorful fabric awning
		_add_box(sroot, Vector3(0.0, 2.32, 0.0), Vector3(3.25, 0.08, 2.35), awning_mats[a_idx % awning_mats.size()] as Material, 0.0, 9.0)'''

LIFE_NEW3 = '''		# Sloped woven fabric awning with a short hanging front valance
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
		sroot.add_child(sb)'''

QANAT_PTS = [[122.0, 162.0], [124.0, 156.0], [124.5, 146.0], [123.0, 136.0], [121.5, 128.0], [121.0, 120.0], [121.0, 116.0], [121.0, 108.0], [120.5, 103.0], [119.5, 99.5], [117.5, 95.5], [112.0, 84.0], [107.0, 80.0], [108.0, 68.0], [116.0, 42.0], [126.0, 16.0]]


def main():
    t = load(F_WORLD)
    t = rep(t, RIBBON_OLD, RIBBON_NEW)
    t = rep(t, QANAT_OLD, QANAT_NEW)
    t = rep(t, '\tFX_KIT.add_water_ripple_ring(_world_root, _plan_to_world(110.0, 90.0, 1.18), 3.3, _water_ripples)\n\tFX_KIT.add_water_ripple_ring(_world_root, _plan_to_world(110.0, 90.0, 1.18), 3.3, _water_ripples)',
            '\tFX_KIT.add_water_ripple_ring(_world_root, _plan_to_world(110.0, 90.0, 1.18), 3.3, _water_ripples)')
    t = rep(t, '\tbark.billboard = BaseMaterial3D.BILLBOARD_ENABLED\n\tbark.no_depth_test = true\n\tbark.render_priority = 5',
            '\tbark.billboard = BaseMaterial3D.BILLBOARD_ENABLED\n\tbark.no_depth_test = false\n\tbark.render_priority = 2\n\tbark.visibility_range_end = 14.0\n\tbark.visibility_range_end_margin = 3.0\n\tbark.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF')
    save(F_WORLD, t)

    t = load(F_MASONRY)
    t = rep(t,
            '\t_build_terrace_wall_plan(container, 107.0, 74.0, 182.0, [Vector2(112.0, 4.0), Vector2(92.0, 2.4), Vector2(138.0, 2.4), Vector2(162.0, 2.2)], wall_mat, cap_mat)\n'
            '\t_build_terrace_wall_plan(container, 125.5, 74.0, 178.0, [Vector2(113.6, 4.0), Vector2(90.0, 2.2), Vector2(138.0, 2.2)], wall_mat, cap_mat)\n'
            '\t_build_terrace_wall_plan(container, 141.5, 78.0, 174.0, [Vector2(115.6, 4.4), Vector2(94.0, 2.2), Vector2(152.0, 2.2)], wall_mat, cap_mat)\n'
            '\t_build_terrace_wall_plan(container, 158.0, 96.0, 154.0, [Vector2(120.0, 4.0)], wall_mat, cap_mat)',
            '\t_build_terrace_wall_plan(container, 107.0, 74.0, 182.0, [Vector2(112.0, 4.0), Vector2(120.9, 1.7), Vector2(92.0, 2.4), Vector2(138.0, 2.4), Vector2(162.0, 2.2)], wall_mat, cap_mat)\n'
            '\t_build_terrace_wall_plan(container, 125.5, 74.0, 178.0, [Vector2(113.6, 4.0), Vector2(121.3, 1.7), Vector2(90.0, 2.2), Vector2(138.0, 2.2)], wall_mat, cap_mat)\n'
            '\t_build_terrace_wall_plan(container, 141.5, 78.0, 174.0, [Vector2(115.6, 4.4), Vector2(123.8, 1.7), Vector2(94.0, 2.2), Vector2(152.0, 2.2)], wall_mat, cap_mat)\n'
            '\t_build_terrace_wall_plan(container, 158.0, 96.0, 154.0, [Vector2(120.0, 4.6)], wall_mat, cap_mat)')
    save(F_MASONRY, t)

    t = load(F_DENSITY)
    t = rep(t,
            '\tfor bi in range(beam_count):\n\t\tvar bx: float = lerpf(-w * 0.42, w * 0.42, float(bi) / float(maxi(1, beam_count - 1)))\n\t\t_add_box(hroot, Vector3(bx, h - 0.16, d * 0.5 + 0.22), Vector3(0.14, 0.14, 0.48), wood_mat)',
            '\tfor bi in range(beam_count):\n\t\tvar bx: float = lerpf(-w * 0.42, w * 0.42, float(bi) / float(maxi(1, beam_count - 1)))\n\t\t_add_box(hroot, Vector3(bx, h - 0.16, d * 0.5 + 0.22), Vector3(0.14, 0.14, 0.48), wood_mat)\n\t# Continuous oak eave plate ties the projecting rafters to the wall, so they never read as floating blocks.\n\t_add_box(hroot, Vector3(0.0, h - 0.16, d * 0.5 + 0.05), Vector3(w + 0.16, 0.15, 0.14), wood_mat)')
    t = rep(t,
            '\tfor bi in range(6):\n\t\tvar bx: float = lerpf(-w * 0.42, w * 0.42, float(bi) / 5.0)\n\t\t_add_box(root, Vector3(xw + bx, y_roof - 0.32, z_south + 0.20), Vector3(0.14, 0.16, 0.48), wood_mat)',
            '\tfor bi in range(6):\n\t\tvar bx: float = lerpf(-w * 0.42, w * 0.42, float(bi) / 5.0)\n\t\t_add_box(root, Vector3(xw + bx, y_roof - 0.32, z_south + 0.20), Vector3(0.14, 0.16, 0.48), wood_mat)\n\t_add_box(root, Vector3(xw, y_roof - 0.32, z_south + 0.07), Vector3(w + 0.1, 0.16, 0.12), wood_mat)')
    save(F_DENSITY, t)

    t = load(F_BASE)
    t = rep(t,
            '\tlbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED\n\tlbl.no_depth_test = true\n\tlbl.render_priority = 4\n\tlbl.font_size = 24',
            '\tlbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED\n\tlbl.no_depth_test = false\n\tlbl.render_priority = 1\n\tlbl.visibility_range_end = 15.0\n\tlbl.visibility_range_end_margin = 3.0\n\tlbl.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF\n\tlbl.font_size = 24',
            count=2)
    save(F_BASE, t)

    t = load(F_ARCH)
    t = rep(t,
            '\tlbl.no_depth_test = true\n\tlbl.render_priority = 4\n\tlbl.modulate = Color(0.98, 0.94, 0.80, 0.96)',
            '\tlbl.no_depth_test = false\n\tlbl.render_priority = 1\n\tlbl.visibility_range_end = 34.0\n\tlbl.visibility_range_end_margin = 6.0\n\tlbl.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF\n\tlbl.modulate = Color(0.98, 0.94, 0.80, 0.96)')
    save(F_ARCH, t)

    t = load(F_FX)
    anchor = '# ==============================================================================\n# 13. STAGE 4 PRO HYDRO-ARCHITECTURE: WATERWHEEL SPLASH, WET STONES & RIPPLE RINGS\n# =============================================================================='
    t = rep(t, anchor, FX_AWNING + anchor)
    save(F_FX, t)

    t = load(F_LIFE)
    t = rep(t, 'const TERRACE_TERRAIN = preload("res://scripts/world/ssne_zagros_terrace_terrain.gd")\nconst PLAN_CENTER_X: float = 110.0',
            'const TERRACE_TERRAIN = preload("res://scripts/world/ssne_zagros_terrace_terrain.gd")\nconst FX_KIT = preload("res://scripts/world/chenar_visual_fx_kit.gd")\nconst PLAN_CENTER_X: float = 110.0')
    t = rep(t, LIFE_OLD1, LIFE_NEW1)
    t = rep(t, LIFE_OLD2, LIFE_NEW2)
    t = rep(t, LIFE_OLD3, LIFE_NEW3)
    save(F_LIFE, t)

    d = json.load(open(F_PLAN, encoding="utf-8"))
    for k, v in d["water_systems"].items():
        if k == "qanat_surface_channel":
            v["points"] = QANAT_PTS
    open(F_PLAN, "w", encoding="utf-8").write(json.dumps(d, ensure_ascii=False, indent=2))

    bad = []
    for path, h in EXPECT.items():
        got = hashlib.sha256(open(path, "rb").read()).hexdigest()
        print("%s  %s" % ("OK " if got == h else "BAD", path))
        if got != h:
            bad.append(path)
    if bad:
        raise SystemExit("SHA-256 mismatch: " + ", ".join(bad))


if __name__ == "__main__":
    main()
