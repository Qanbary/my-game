extends RefCounted
class_name SSNEZagrosAtmospherePolishKit
## Book I — مرحله ۴ (نسخه اصلاح‌شده): آبشارک‌های پلکانی قنات، هاله دایره‌ای نرم فانوس‌ها و دود محوشونده دودکش‌ها
## OpenGL ES 3.0 Mobile Safe

const TERRACE_TERRAIN = preload("res://scripts/world/ssne_zagros_terrace_terrain.gd")
const PLAN_CENTER_X: float = 110.0
const PLAN_CENTER_Y: float = 90.0

static var _cascade_mats: Array = []
static var _glow_halos: Array = []
static var _chimney_wisps: Array = []
static var _sim_t: float = 0.0


static func _plan_to_world(px: float, py: float, y_out: float = 0.0) -> Vector3:
	var wx: float = px - PLAN_CENTER_X
	var wz: float = -(py - PLAN_CENTER_Y)
	return Vector3(wx, TERRACE_TERRAIN.get_height(wx, wz) + y_out, wz)


static func _make_cascade_shader() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley;

uniform vec3 water_col : source_color = vec3(0.24, 0.64, 0.72);
uniform vec3 foam_col : source_color = vec3(0.92, 0.97, 1.0);
uniform float flow_speed = 2.6;

void fragment() {
	float scroll_v = UV.y * 4.0 - TIME * flow_speed;
	float streak = sin(UV.x * 22.0 + sin(scroll_v * 3.0) * 1.4) * 0.5 + 0.5;
	float foam = smoothstep(0.58, 0.92, streak) * (0.45 + 0.55 * UV.y);
	float edge_foam = smoothstep(0.35, 0.50, abs(UV.x - 0.5)) * 0.65;
	float top_bot_foam = smoothstep(0.82, 1.0, UV.y) + smoothstep(0.18, 0.0, UV.y);
	float f_mask = clamp(foam + edge_foam + top_bot_foam * 0.75, 0.0, 1.0);
	ALBEDO = mix(water_col, foam_col, f_mask);
	ALPHA = mix(0.76, 0.96, f_mask);
	ROUGHNESS = mix(0.14, 0.48, f_mask);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	_cascade_mats.append(m)
	return m


## Soft Radial Billboard Glow Shader (eliminates square quad edges completely!)
static func _make_radial_halo_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;

uniform vec3 glow_col : source_color = vec3(1.0, 0.68, 0.24);
uniform float glow_alpha = 0.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0],
		INV_VIEW_MATRIX[1],
		INV_VIEW_MATRIX[2],
		MODEL_MATRIX[3]
	);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0)
	);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r2 = dot(p, p);
	if (r2 >= 1.0) {
		discard;
	}
	float falloff = exp(-r2 * 4.8) * (1.0 - r2);
	ALBEDO = glow_col;
	ALPHA = falloff * glow_alpha;
}
"""
	return sh


## Soft Radial Smoke Puff Billboard Shader (organic fading wisps, no hard spheres!)
static func _make_soft_smoke_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;

uniform vec3 smoke_col : source_color = vec3(0.92, 0.89, 0.84);
uniform float smoke_alpha = 0.22;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0],
		INV_VIEW_MATRIX[1],
		INV_VIEW_MATRIX[2],
		MODEL_MATRIX[3]
	);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0)
	);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r2 = dot(p, p);
	if (r2 >= 1.0) {
		discard;
	}
	float puff = smoothstep(1.0, 0.08, r2);
	ALBEDO = smoke_col;
	ALPHA = puff * puff * smoke_alpha;
}
"""
	return sh


static func _build_qanat_cascades(parent: Node3D) -> void:
	var cascade_mat := _make_cascade_shader()
	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.46, 0.44, 0.40)
	stone_mat.roughness = 0.72

	var drops: Array = [
		[121.0, 158.0, 1.7],
		[118.0, 141.5, 1.6],
		[115.0, 125.5, 1.6],
		[113.0, 107.0, 1.8],
		[109.0, 72.5, 1.8],
	]
	for idx in range(drops.size()):
		var d: Array = drops[idx] as Array
		var px: float = float(d[0])
		var py: float = float(d[1])
		var w: float = float(d[2])
		var wx: float = px - PLAN_CENTER_X
		var wz: float = -(py - PLAN_CENTER_Y)
		var h_top: float = TERRACE_TERRAIN.get_height(wx, wz - 3.5)
		var h_bot: float = TERRACE_TERRAIN.get_height(wx, wz + 3.5)
		var drop_h: float = maxf(1.2, h_top - h_bot)

		var croot := Node3D.new()
		croot.name = "QanatCascade_%d" % idx
		croot.position = Vector3(wx, h_bot + drop_h * 0.5, wz)
		parent.add_child(croot)

		var sheet := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(w, drop_h * 1.18)
		sheet.mesh = pm
		sheet.material_override = cascade_mat
		sheet.rotation_degrees = Vector3(68.0, 0.0, 0.0)
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		croot.add_child(sheet)

		for side in [-1.0, 1.0]:
			var curb := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.32, drop_h * 1.05, 0.55)
			curb.mesh = bm
			curb.material_override = stone_mat
			curb.position = Vector3(side * (w * 0.5 + 0.16), 0.0, 0.0)
			curb.rotation_degrees = Vector3(-22.0, 0.0, 0.0)
			croot.add_child(curb)


static func _build_terraced_night_lanterns(parent: Node3D) -> void:
	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = Color(0.28, 0.20, 0.14)
	post_mat.roughness = 0.90

	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.albedo_color = Color(1.0, 0.84, 0.42)
	bulb_mat.emission_enabled = true
	bulb_mat.emission = Color(1.0, 0.68, 0.22)
	bulb_mat.emission_energy_multiplier = 2.6

	var pts: Array = [
		Vector2(105.0, 72.5), Vector2(111.0, 72.5),
		Vector2(109.0, 107.0), Vector2(115.0, 107.0),
		Vector2(111.0, 125.5), Vector2(117.0, 125.5),
		Vector2(113.0, 141.5), Vector2(119.0, 141.5),
		Vector2(117.0, 158.0), Vector2(123.0, 158.0),
		Vector2(55.0, 88.0), Vector2(65.0, 88.0),
		Vector2(59.0, 118.0), Vector2(69.0, 118.0),
		Vector2(57.0, 52.0), Vector2(67.0, 52.0),
		Vector2(132.0, 92.0), Vector2(156.0, 92.0),
	]

	var halo_mesh := QuadMesh.new()
	halo_mesh.size = Vector2(3.2, 3.2)
	var halo_shader := _make_radial_halo_shader()
	var post_mesh := CylinderMesh.new()
	post_mesh.top_radius = 0.055
	post_mesh.bottom_radius = 0.08
	post_mesh.height = 2.6
	post_mesh.radial_segments = 6
	var bulb_mesh := SphereMesh.new()
	bulb_mesh.radius = 0.13
	bulb_mesh.height = 0.26
	bulb_mesh.radial_segments = 6
	bulb_mesh.rings = 4

	for i in range(pts.size()):
		var pt: Vector2 = pts[i] as Vector2
		var wpos := _plan_to_world(pt.x, pt.y, 0.0)
		var lroot := Node3D.new()
		lroot.position = wpos
		parent.add_child(lroot)

		var post := MeshInstance3D.new()
		post.mesh = post_mesh
		post.material_override = post_mat
		post.position = Vector3(0.0, 1.3, 0.0)
		lroot.add_child(post)

		var bulb := MeshInstance3D.new()
		bulb.mesh = bulb_mesh
		bulb.material_override = bulb_mat
		bulb.position = Vector3(0.0, 2.65, 0.0)
		bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lroot.add_child(bulb)

		var hmat := ShaderMaterial.new()
		hmat.shader = halo_shader
		hmat.set_shader_parameter("glow_alpha", 0.0)
		var halo := MeshInstance3D.new()
		halo.mesh = halo_mesh
		halo.material_override = hmat
		halo.position = Vector3(0.0, 2.65, 0.0)
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halo.visible = false
		lroot.add_child(halo)

		_glow_halos.append({"halo": halo, "bulb": bulb, "mat": hmat, "phase": float(i) * 0.85})


static func _build_chimney_smoke_wisps(parent: Node3D, zone_world_pos: Dictionary) -> void:
	var smoke_shader := _make_soft_smoke_shader()
	var puff_mesh := QuadMesh.new()
	puff_mesh.size = Vector2(1.4, 1.4)

	var chimney_houses: Array = ["H01", "H02", "H04", "H08", "H11", "H13", "H14", "W03"]
	for hi in range(chimney_houses.size()):
		var hid: String = str(chimney_houses[hi])
		if not zone_world_pos.has(hid):
			continue
		var base_p: Vector3 = (zone_world_pos[hid] as Vector3) + Vector3(1.2, 4.1, -1.0)
		for p_idx in range(4):
			var smat := ShaderMaterial.new()
			smat.shader = smoke_shader
			smat.set_shader_parameter("smoke_alpha", 0.22)
			var mi := MeshInstance3D.new()
			mi.mesh = puff_mesh
			mi.material_override = smat
			mi.position = base_p
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(mi)
			_chimney_wisps.append({
				"mesh": mi,
				"mat": smat,
				"origin": base_p,
				"phase": fmod(float(hi) * 0.37 + float(p_idx) * 0.25, 1.0),
				"speed": 0.13 + float(hi % 3) * 0.02,
			})


static func build_atmosphere_polish(world_root: Node3D, zone_world_pos: Dictionary) -> Node3D:
	_cascade_mats.clear()
	_glow_halos.clear()
	_chimney_wisps.clear()
	var container := Node3D.new()
	container.name = "ZagrosAtmospherePolish3D"
	world_root.add_child(container)

	_build_qanat_cascades(container)
	_build_terraced_night_lanterns(container)
	_build_chimney_smoke_wisps(container, zone_world_pos)
	return container


static func update(delta: float, night_factor: float) -> void:
	_sim_t += delta
	var show_glow: bool = night_factor > 0.06

	for gh_var in _glow_halos:
		var gh: Dictionary = gh_var as Dictionary
		var halo: MeshInstance3D = gh["halo"] as MeshInstance3D
		var bulb: MeshInstance3D = gh["bulb"] as MeshInstance3D
		var mat: ShaderMaterial = gh["mat"] as ShaderMaterial
		if halo != null and is_instance_valid(halo):
			halo.visible = show_glow
			if show_glow:
				var ph: float = float(gh["phase"])
				var flk: float = 0.88 + 0.12 * sin(_sim_t * 5.6 + ph)
				mat.set_shader_parameter("glow_alpha", clampf(0.75 * night_factor * flk, 0.0, 0.88))
				var sc: float = 0.85 + 0.32 * night_factor * flk
				halo.scale = Vector3(sc, sc, sc)
		if bulb != null and is_instance_valid(bulb):
			bulb.visible = show_glow

	for cw_var in _chimney_wisps:
		var cw: Dictionary = cw_var as Dictionary
		var ph: float = float(cw["phase"]) + delta * float(cw["speed"])
		if ph > 1.0:
			ph -= 1.0
		cw["phase"] = ph
		var mi: MeshInstance3D = cw["mesh"] as MeshInstance3D
		var smat: ShaderMaterial = cw["mat"] as ShaderMaterial
		if mi != null and is_instance_valid(mi):
			var orig: Vector3 = cw["origin"] as Vector3
			mi.position = orig + Vector3(ph * 2.6 + sin(_sim_t * 1.4 + ph * 5.0) * 0.35, ph * 4.5, ph * 0.9)
			var sc: float = 0.55 + ph * 1.75
			mi.scale = Vector3(sc, sc, sc)
		if smat != null:
			smat.set_shader_parameter("smoke_alpha", sin(ph * PI) * 0.24)
