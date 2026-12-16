class_name ChenarVisualFXKit
extends RefCounted
## Seven Seals — Modern Godot 4.7.2 (gl_compatibility / Android ES 3.0) Visual FX & Shader Kit
## Built from verified Godot 4.x mobile & spatial shader techniques:
## 1. Stylized Zagros Water Spatial Shader (dual crossing scrolling ripples, edge/radial foam, Fresnel sky sheen)
## 2. MultiMeshInstance3D Traveling-Gust Grass & Golden Wheat Fields (1 draw call per field, root-locked vertex bend)
## 3. Height-Masked Wind-Swaying Tree Canopy Shader (world-space phase offset + sunlit leaf rim translucency)
## 4. CPUParticles3D Mobile-Safe Atmospheric VFX (smoke plumes, forge sparks, drifting Chenar leaves, footstep dust)
## 5. HD-2D Character Contact Shadow & Dynamic Zagros Valley Atmosphere (4-phase fog, ambient, water reflection sync)

static var _cached_water_shader: Shader = null
static var _cached_grass_shader: Shader = null
static var _cached_foliage_shader: Shader = null
static var _cached_arch_shader: Shader = null
static var _cached_terrain_shader: Shader = null
static var _cached_sunbeam_shader: Shader = null
static var _cached_hd2d_char_shader: Shader = null
static var _cached_cloth_shader: Shader = null
static var _cached_chenar_leaf_tex: ImageTexture = null
static var _cached_ancient_chenar_shader: Shader = null
static var _cached_mist_shader: Shader = null
static var _cached_wet_stone_mat: StandardMaterial3D = null
static var _cached_ripple_tex: ImageTexture = null
static var _cached_shadow_tex: ImageTexture = null
static var _cached_soft_circle_tex: ImageTexture = null
static var _cached_night_window_mat: StandardMaterial3D = null
static var _cached_halo_mat: StandardMaterial3D = null
static var _cached_pool_mat: StandardMaterial3D = null


# ==============================================================================
# 1. STYLIZED ZAGROS WATER SPATIAL SHADER (100% gl_compatibility / ES 3.0 SAFE)
# ==============================================================================
static func _get_water_shader() -> Shader:
	if _cached_water_shader != null:
		return _cached_water_shader
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.08, 0.34, 0.44, 0.92);
uniform vec4 shallow_color : source_color = vec4(0.18, 0.56, 0.62, 0.88);
uniform vec4 foam_color : source_color = vec4(0.90, 0.96, 0.98, 0.94);
uniform vec4 sky_sheen_color : source_color = vec4(0.76, 0.88, 0.96, 1.0);
uniform vec2 flow_dir = vec2(0.0, 1.0);
uniform float flow_speed = 0.42;
uniform float wave_amp = 0.028;
uniform float foam_width = 0.14;
uniform float is_radial_pool = 0.0;
uniform float roughness_val = 0.12;
uniform float fresnel_mix = 0.48;
uniform float foam_mix = 0.82;

varying vec3 v_world_pos;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w1 = sin(wp.x * 1.45 + wp.z * 0.95 + TIME * 2.1);
	float w2 = cos(wp.x * 0.85 - wp.z * 1.65 + TIME * 1.7);
	VERTEX.y += (w1 + w2) * 0.5 * wave_amp;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world_pos.xz * 0.48;
	vec2 t1 = flow_dir * TIME * flow_speed;
	vec2 t2 = vec2(-flow_dir.y, flow_dir.x) * TIME * (flow_speed * 0.55);

	float r1 = sin(p.x * 3.4 + p.y * 2.1 + t1.y * 5.0 + sin(p.y * 2.0 + t1.y * 2.5));
	float r2 = sin(p.x * 2.3 - p.y * 3.8 - t1.y * 3.8 + cos(p.x * 2.6 + t2.x * 3.0));
	float ripples = clamp((r1 + r2) * 0.25 + 0.5, 0.0, 1.0);
	float caustics = smoothstep(0.68, 0.94, ripples);

	float edge_dist = 1.0;
	if (is_radial_pool > 0.5) {
		float dist_c = length(UV - vec2(0.5)) * 2.0;
		edge_dist = clamp(1.0 - dist_c, 0.0, 1.0);
	} else {
		edge_dist = min(UV.x, 1.0 - UV.x);
	}

	float bank_wave = edge_dist + (ripples - 0.5) * 0.055;
	float foam_mask = 1.0 - smoothstep(foam_width * 0.35, foam_width, bank_wave);
	float shallow_mask = 1.0 - smoothstep(0.05, 0.38, edge_dist);

	vec3 base_col = mix(deep_color.rgb, shallow_color.rgb, clamp(shallow_mask * 0.72 + ripples * 0.28, 0.0, 1.0));
	base_col += vec3(0.14, 0.20, 0.22) * caustics;

	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	vec3 water_col = mix(base_col, sky_sheen_color.rgb, fresnel * fresnel_mix);
	water_col = mix(water_col, foam_color.rgb, foam_mask * foam_mix);

	ALBEDO = water_col;
	ALPHA = clamp(mix(deep_color.a, foam_color.a, foam_mask), 0.78, 0.98);
	ROUGHNESS = mix(roughness_val, 0.55, foam_mask);
	METALLIC = 0.06;
	SPECULAR = 0.68;
}
"""
	_cached_water_shader = sh
	return sh


static func make_stylized_water_material(is_radial_pool: bool = false, flow_speed: float = 0.44) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _get_water_shader()
	mat.set_shader_parameter("is_radial_pool", 1.0 if is_radial_pool else 0.0)
	mat.set_shader_parameter("flow_speed", flow_speed)
	mat.set_shader_parameter("foam_width", 0.16 if is_radial_pool else 0.13)
	mat.set_shader_parameter("wave_amp", 0.015 if is_radial_pool else 0.032)
	return mat


# ==============================================================================
# 2. MULTIMESH TRAVELING-GUST GRASS & GOLDEN WHEAT SHADER (1 DRAW CALL/FIELD)
# ==============================================================================
static func _get_grass_shader() -> Shader:
	if _cached_grass_shader != null:
		return _cached_grass_shader
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 root_color : source_color = vec4(0.24, 0.33, 0.14, 1.0);
uniform vec4 tip_color : source_color = vec4(0.56, 0.62, 0.26, 1.0);
uniform vec4 gust_tint : source_color = vec4(0.84, 0.78, 0.44, 1.0);
uniform vec2 wind_dir = vec2(0.86, 0.51);
uniform float wind_strength = 0.24;
uniform float gust_speed = 1.65;
uniform vec3 player_world_pos = vec3(999.0, 0.0, 999.0);
uniform float interact_radius = 2.3;

varying float v_tip;
varying float v_gust;
varying vec3 v_inst_col;

void vertex() {
	float tip = clamp(1.0 - UV.y, 0.0, 1.0);
	v_tip = tip;
	v_inst_col = COLOR.rgb;

	// Taper quad smoothly into a sharp grass/wheat blade without alpha-test cost
	VERTEX.x *= mix(1.0, 0.14, tip * tip);

	vec3 world_origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float gust_phase = dot(world_origin.xz, wind_dir) * 0.19 - TIME * gust_speed;
	float gust = sin(gust_phase) * 0.5 + 0.5;
	float flutter = sin(TIME * 4.2 + world_origin.x * 1.9 + world_origin.z * 2.3) * 0.28;
	v_gust = gust;

	float bend = (gust * 0.82 + 0.18 + flutter * 0.35) * wind_strength * (tip * tip);
	vec2 push_v = world_origin.xz - player_world_pos.xz;
	float p_dist = length(push_v);
	vec2 push_dir = (p_dist > 0.001) ? (push_v / p_dist) : vec2(1.0, 0.0);
	float p_mask = clamp(1.0 - p_dist / interact_radius, 0.0, 1.0);
	float push_amt = p_mask * p_mask * 0.78 * (tip * tip);

	VERTEX.x += wind_dir.x * bend + push_dir.x * push_amt;
	VERTEX.z += wind_dir.y * bend + push_dir.y * push_amt;
	VERTEX.y -= (abs(bend) * 0.22 + push_amt * 0.45) * tip;

	// Stylized upward-biased normal so blades catch soft golden Zagros light evenly
	NORMAL = normalize(vec3(0.0, 1.0, 0.0));
}

void fragment() {
	vec3 grad = mix(root_color.rgb, tip_color.rgb, pow(v_tip, 0.85));
	grad *= mix(vec3(0.88), vec3(1.14), v_inst_col);
	grad = mix(grad, gust_tint.rgb, v_gust * v_tip * 0.32);
	ALBEDO = grad;
	ROUGHNESS = 0.86;
	SPECULAR = 0.15;
}
"""
	_cached_grass_shader = sh
	return sh


static func build_grass_multimesh_field(
	parent: Node3D,
	positions: Array,
	is_wheat: bool,
	rng: RandomNumberGenerator
) -> MultiMeshInstance3D:
	if positions.is_empty():
		return null

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "ZagrosWheatMultiMesh" if is_wheat else "ZagrosGrassMultiMesh"
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.extra_cull_margin = 2.5

	var quad := QuadMesh.new()
	quad.size = Vector2(0.18, 1.05) if is_wheat else Vector2(0.16, 0.64)
	quad.subdivide_width = 0
	quad.subdivide_depth = 3
	quad.center_offset = Vector3(0.0, quad.size.y * 0.5, 0.0)

	var mat := ShaderMaterial.new()
	mat.shader = _get_grass_shader()
	if is_wheat:
		mat.set_shader_parameter("root_color", Color(0.50, 0.40, 0.16))
		mat.set_shader_parameter("tip_color", Color(0.88, 0.74, 0.34))
		mat.set_shader_parameter("gust_tint", Color(1.0, 0.90, 0.56))
		mat.set_shader_parameter("wind_strength", 0.34)
		mat.set_shader_parameter("gust_speed", 1.85)
	else:
		mat.set_shader_parameter("root_color", Color(0.22, 0.32, 0.14))
		mat.set_shader_parameter("tip_color", Color(0.50, 0.58, 0.24))
		mat.set_shader_parameter("gust_tint", Color(0.72, 0.76, 0.38))
		mat.set_shader_parameter("wind_strength", 0.22)
		mat.set_shader_parameter("gust_speed", 1.55)
	quad.material = mat

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = positions.size()

	for i in range(positions.size()):
		var p: Vector3 = positions[i] as Vector3
		var yaw: float = rng.randf_range(0.0, TAU)
		var sc_y: float = rng.randf_range(0.78, 1.28)
		var sc_x: float = rng.randf_range(0.85, 1.25)
		var basis := Basis(Vector3.UP, yaw).scaled(Vector3(sc_x, sc_y, sc_x))
		mm.set_instance_transform(i, Transform3D(basis, p))
		var tint_v: float = rng.randf_range(0.45, 0.95)
		mm.set_instance_color(i, Color(tint_v, rng.randf_range(0.5, 0.95), tint_v, 1.0))

	mmi.multimesh = mm
	parent.add_child(mmi)
	return mmi


# ==============================================================================
# 3. HEIGHT-MASKED WIND-SWAYING TREE CANOPY SHADER
# ==============================================================================
static func _get_foliage_shader() -> Shader:
	if _cached_foliage_shader != null:
		return _cached_foliage_shader
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 shadow_leaf_color : source_color = vec4(0.18, 0.32, 0.15, 1.0);
uniform vec4 sunlit_leaf_color : source_color = vec4(0.42, 0.54, 0.22, 1.0);
uniform vec4 rim_leaf_color : source_color = vec4(0.76, 0.78, 0.38, 1.0);
uniform vec2 wind_dir = vec2(0.86, 0.51);
uniform float sway_amp = 0.14;
uniform float sway_speed = 1.6;

varying float v_height;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float h_mask = clamp((VERTEX.y + 1.4) * 0.36, 0.0, 1.0);
	v_height = h_mask;

	float phase = wp.x * 0.45 + wp.z * 0.38 + VERTEX.x * 1.1;
	float sway = sin(TIME * sway_speed + phase) * 0.7 + cos(TIME * (sway_speed * 1.8) + phase * 1.4) * 0.3;
	VERTEX.x += wind_dir.x * sway * sway_amp * h_mask;
	VERTEX.z += wind_dir.y * sway * sway_amp * h_mask;
	VERTEX.y += sin(TIME * (sway_speed * 1.3) + phase) * (sway_amp * 0.28) * h_mask;
}

void fragment() {
	vec3 col = mix(shadow_leaf_color.rgb, sunlit_leaf_color.rgb, clamp(v_height * 0.85 + 0.15, 0.0, 1.0));
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.6);
	col = mix(col, rim_leaf_color.rgb, rim * 0.34);
	ALBEDO = col;
	ROUGHNESS = 0.84;
	SPECULAR = 0.12;
}
"""
	_cached_foliage_shader = sh
	return sh


static func make_foliage_wind_material(variant: String = "oak") -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _get_foliage_shader()
	match variant:
		"chenar":
			mat.set_shader_parameter("shadow_leaf_color", Color(0.24, 0.38, 0.14))
			mat.set_shader_parameter("sunlit_leaf_color", Color(0.56, 0.62, 0.20))
			mat.set_shader_parameter("rim_leaf_color", Color(0.88, 0.82, 0.36))
			mat.set_shader_parameter("sway_amp", 0.18)
		"walnut":
			mat.set_shader_parameter("shadow_leaf_color", Color(0.14, 0.28, 0.14))
			mat.set_shader_parameter("sunlit_leaf_color", Color(0.30, 0.46, 0.20))
			mat.set_shader_parameter("rim_leaf_color", Color(0.60, 0.70, 0.34))
			mat.set_shader_parameter("sway_amp", 0.14)
		_:
			mat.set_shader_parameter("shadow_leaf_color", Color(0.18, 0.33, 0.15))
			mat.set_shader_parameter("sunlit_leaf_color", Color(0.42, 0.52, 0.22))
			mat.set_shader_parameter("rim_leaf_color", Color(0.76, 0.76, 0.38))
			mat.set_shader_parameter("sway_amp", 0.13)
	return mat


# ==============================================================================
# 4. CPUPARTICLES3D MOBILE-SAFE ATMOSPHERIC VFX SUITE (ZERO GPUParticles3D!)
# ==============================================================================
static func _get_soft_circle_texture() -> ImageTexture:
	if _cached_soft_circle_tex != null:
		return _cached_soft_circle_tex
	var sz: int = 32
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half: float = float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx: float = (float(x) + 0.5 - half) / half
			var dy: float = (float(y) + 0.5 - half) / half
			var d: float = sqrt(dx * dx + dy * dy)
			var a: float = clampf(1.0 - smoothstep(0.18, 1.0, d), 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a * a))
	_cached_soft_circle_tex = ImageTexture.create_from_image(img)
	return _cached_soft_circle_tex


static func _make_particle_quad_mesh(sz: Vector2, additive: bool = false) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = sz
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _get_soft_circle_texture()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	if additive:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = mat
	return q


static func add_smoke_plume(parent: Node3D, local_pos: Vector3, amount: int = 10, scale_mult: float = 1.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = local_pos
	p.mesh = _make_particle_quad_mesh(Vector2(0.85, 0.85) * scale_mult, false)
	p.amount = amount
	p.lifetime = 3.2
	p.preprocess = 1.6
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.22
	p.direction = Vector3(0.45, 1.0, 0.22)
	p.spread = 18.0
	p.gravity = Vector3(0.52, 0.45, 0.24)
	p.initial_velocity_min = 0.65
	p.initial_velocity_max = 1.10
	p.scale_amount_min = 0.55
	p.scale_amount_max = 1.45

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.22, 0.72, 1.0])
	grad.colors = PackedColorArray([
		Color(0.76, 0.70, 0.64, 0.0),
		Color(0.80, 0.75, 0.68, 0.36),
		Color(0.84, 0.80, 0.74, 0.20),
		Color(0.86, 0.82, 0.78, 0.0),
	])
	p.color_ramp = grad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	return p


static func add_forge_sparks(parent: Node3D, local_pos: Vector3, amount: int = 14) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = local_pos
	p.mesh = _make_particle_quad_mesh(Vector2(0.14, 0.14), true)
	p.amount = amount
	p.lifetime = 1.35
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.28
	p.direction = Vector3(0.2, 1.0, 0.1)
	p.spread = 32.0
	p.gravity = Vector3(0.35, 0.85, 0.15)
	p.initial_velocity_min = 1.1
	p.initial_velocity_max = 2.1
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.92, 0.52, 0.95),
		Color(1.0, 0.52, 0.12, 0.85),
		Color(0.85, 0.20, 0.04, 0.0),
	])
	p.color_ramp = grad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	return p


static func _get_chenar_leaf_texture() -> ImageTexture:
	if _cached_chenar_leaf_tex != null:
		return _cached_chenar_leaf_tex
	var sz: int = 48
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var half: float = float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var u: float = (float(x) + 0.5 - half) / half
			var v: float = (float(y) + 0.5 - half) / half
			# Almond-shaped chenar leaf with a short stem at the bottom (v = +1)
			var t: float = clampf((0.86 - v) / 1.56, 0.0, 1.0)
			var half_w: float = 0.54 * pow(sin(t * PI), 0.78) * (1.0 - 0.28 * t)
			var d: float = abs(u) - half_w
			var a: float = clampf(0.5 - d * half, 0.0, 1.0)
			if v > 0.84 and absf(u) < 0.055:
				a = maxf(a, 0.9)
			if a <= 0.0:
				continue
			var midrib: float = smoothstep(0.07, 0.0, absf(u)) * 0.35
			var vein: float = pow(absf(sin((u * 9.0 - v * 5.0))), 12.0) * 0.18
			var base_col: Color = Color(0.70, 0.42, 0.13).lerp(Color(0.95, 0.74, 0.27), t)
			var col: Color = base_col.lerp(Color(0.52, 0.34, 0.12), clampf(midrib + vein, 0.0, 1.0))
			img.set_pixel(x, y, Color(col.r, col.g, col.b, a))
	img.generate_mipmaps()
	_cached_chenar_leaf_tex = ImageTexture.create_from_image(img)
	return _cached_chenar_leaf_tex


static func add_falling_chenar_leaves(parent: Node3D, local_pos: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = local_pos
	var q := QuadMesh.new()
	q.size = Vector2(0.30, 0.34)
	var lmat := StandardMaterial3D.new()
	lmat.albedo_texture = _get_chenar_leaf_texture()
	lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	lmat.alpha_scissor_threshold = 0.45
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	lmat.vertex_color_use_as_albedo = true
	lmat.no_depth_test = false
	q.material = lmat
	p.mesh = q
	p.amount = 26
	p.lifetime = 6.2
	p.preprocess = 3.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(4.2, 0.9, 4.2)
	p.direction = Vector3(0.85, -0.55, 0.45)
	p.spread = 30.0
	p.gravity = Vector3(0.34, -0.42, 0.17)
	p.initial_velocity_min = 0.30
	p.initial_velocity_max = 0.75
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -70.0
	p.angular_velocity_max = 70.0
	p.scale_amount_min = 0.80
	p.scale_amount_max = 1.30

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.12, 0.84, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.92, 0.72, 0.0),
		Color(1.0, 0.95, 0.78, 0.96),
		Color(0.96, 0.86, 0.66, 0.90),
		Color(0.88, 0.74, 0.54, 0.0),
	])
	p.color_ramp = grad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	return p


static func create_footstep_dust_emitter(parent: Node3D, amount: int = 8) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "FootstepDustCPU"
	p.position = Vector3(0.0, 0.08, 0.0)
	p.mesh = _make_particle_quad_mesh(Vector2(0.36, 0.36), false)
	p.amount = amount
	p.lifetime = 0.58
	p.emitting = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.16
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 52.0
	p.gravity = Vector3(0.25, 0.35, 0.12)
	p.initial_velocity_min = 0.28
	p.initial_velocity_max = 0.65
	p.scale_amount_min = 0.65
	p.scale_amount_max = 1.35

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	grad.colors = PackedColorArray([
		Color(0.76, 0.64, 0.46, 0.44),
		Color(0.80, 0.70, 0.54, 0.24),
		Color(0.82, 0.74, 0.60, 0.0),
	])
	p.color_ramp = grad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	return p


# ==============================================================================
# 5. HD-2D CHARACTER CONTACT SHADOW & DYNAMIC ZAGROS ATMOSPHERE
# ==============================================================================
static func _get_contact_shadow_texture() -> ImageTexture:
	if _cached_shadow_tex != null:
		return _cached_shadow_tex
	var sz: int = 32
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half: float = float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx: float = (float(x) + 0.5 - half) / half
			var dy: float = (float(y) + 0.5 - half) / half
			var d: float = sqrt(dx * dx + dy * dy)
			var a: float = clampf(1.0 - smoothstep(0.15, 0.96, d), 0.0, 1.0)
			img.set_pixel(x, y, Color(0.05, 0.03, 0.02, a * 0.56))
	_cached_shadow_tex = ImageTexture.create_from_image(img)
	return _cached_shadow_tex


static func add_contact_shadow(parent: Node3D, radius_m: float = 0.68) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "ContactShadow"
	var pm := PlaneMesh.new()
	pm.size = Vector2(radius_m * 2.0, radius_m * 1.5)
	mi.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _get_contact_shadow_texture()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.render_priority = 1
	mi.material_override = mat
	mi.position = Vector3(0.0, 0.022, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func apply_atmosphere_phase(world_env: WorldEnvironment, water_mats: Array, phase_key: String, sky_fill: DirectionalLight3D = null) -> void:
	var sky_top := Color(0.24, 0.52, 0.82)
	var sky_hor := Color(0.80, 0.86, 0.92)
	var gnd_hor := Color(0.64, 0.54, 0.40)
	var sky_sheen := Color(0.76, 0.88, 0.96)
	var fog_col := Color(0.84, 0.80, 0.72)
	var fog_dens: float = 0.0036
	var amb_col := Color(0.92, 0.88, 0.80)
	var amb_e: float = 0.54
	var exp_val: float = 1.06
	var glow_i: float = 0.38
	var glow_b: float = 0.14
	var sat_v: float = 1.08
	var con_v: float = 1.04
	var fill_col := Color(0.70, 0.82, 0.96)
	var fill_e: float = 0.24

	match phase_key:
		"dawn":
			sky_top = Color(0.28, 0.34, 0.58)
			sky_hor = Color(0.96, 0.68, 0.52)
			gnd_hor = Color(0.56, 0.42, 0.34)
			sky_sheen = Color(0.96, 0.76, 0.62)
			fog_col = Color(0.88, 0.70, 0.58)
			fog_dens = 0.0056
			amb_col = Color(0.88, 0.74, 0.68)
			amb_e = 0.46
			exp_val = 0.88
			glow_i = 0.24
			glow_b = 0.08
			sat_v = 1.12
			con_v = 1.06
			fill_col = Color(0.64, 0.70, 0.92)
			fill_e = 0.22
		"midday":
			sky_top = Color(0.20, 0.48, 0.82)
			sky_hor = Color(0.78, 0.86, 0.92)
			gnd_hor = Color(0.68, 0.58, 0.44)
			sky_sheen = Color(0.74, 0.90, 0.98)
			fog_col = Color(0.84, 0.82, 0.76)
			fog_dens = 0.0030
			amb_col = Color(0.94, 0.92, 0.86)
			amb_e = 0.38
			exp_val = 0.84
			glow_i = 0.18
			glow_b = 0.05
			sat_v = 1.08
			con_v = 1.05
			fill_col = Color(0.72, 0.84, 0.98)
			fill_e = 0.14
		"afternoon":
			sky_top = Color(0.24, 0.34, 0.58)
			sky_hor = Color(0.98, 0.70, 0.42)
			gnd_hor = Color(0.56, 0.42, 0.32)
			sky_sheen = Color(0.98, 0.78, 0.52)
			fog_col = Color(0.92, 0.70, 0.48)
			fog_dens = 0.0042
			amb_col = Color(0.48, 0.56, 0.78)
			amb_e = 0.40
			exp_val = 0.90
			glow_i = 0.28
			glow_b = 0.09
			sat_v = 1.16
			con_v = 1.08
			fill_col = Color(0.48, 0.60, 0.88)
			fill_e = 0.16
		"night":
			sky_top = Color(0.03, 0.05, 0.12)
			sky_hor = Color(0.08, 0.13, 0.24)
			gnd_hor = Color(0.05, 0.06, 0.10)
			sky_sheen = Color(0.18, 0.30, 0.54)
			fog_col = Color(0.06, 0.09, 0.17)
			fog_dens = 0.0064
			amb_col = Color(0.20, 0.28, 0.48)
			amb_e = 0.26
			exp_val = 0.88
			glow_i = 0.45
			glow_b = 0.16
			sat_v = 1.14
			con_v = 1.10
			fill_col = Color(0.28, 0.42, 0.74)
			fill_e = 0.18

	if world_env != null and world_env.environment != null:
		var env := world_env.environment
		# Upgrade to real Physical ProceduralSkyMaterial for hemispheric sky/ground bounce!
		var psky := ProceduralSkyMaterial.new()
		psky.sky_top_color = sky_top
		psky.sky_horizon_color = sky_hor
		psky.ground_horizon_color = gnd_hor
		psky.ground_bottom_color = gnd_hor * 0.55
		psky.sun_angle_max = 28.0
		var sky := Sky.new()
		sky.sky_material = psky
		env.sky = sky
		env.background_mode = Environment.BG_SKY
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_sky_contribution = 0.72
		env.ambient_light_color = amb_col
		env.ambient_light_energy = amb_e
		env.fog_enabled = true
		env.fog_light_color = fog_col
		env.fog_density = fog_dens
		env.fog_aerial_perspective = 0.62
		env.fog_sun_scatter = 0.34 if phase_key != "night" else 0.10
		env.fog_sky_affect = 0.36
		env.tonemap_mode = Environment.TONE_MAPPER_ACES
		env.tonemap_exposure = exp_val
		env.glow_enabled = true
		env.glow_intensity = glow_i * 0.82
		env.glow_bloom = glow_b * 0.85
		env.glow_hdr_threshold = 1.08
		env.adjustment_enabled = true
		env.adjustment_brightness = 1.02
		env.adjustment_saturation = sat_v
		env.adjustment_contrast = con_v * 0.94

	if sky_fill != null and is_instance_valid(sky_fill):
		sky_fill.light_color = fill_col
		sky_fill.light_energy = fill_e

	for wm_var in water_mats:
		if wm_var is ShaderMaterial:
			(wm_var as ShaderMaterial).set_shader_parameter("sky_sheen_color", sky_sheen)


# ==============================================================================
# 6. TRIPLANAR ARCHITECTURAL WEATHERING & FAKE GROUND-CONTACT AO SHADER (ES 3.0)
# ==============================================================================
static func _get_arch_weathering_shader() -> Shader:
	if _cached_arch_shader != null:
		return _cached_arch_shader
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.76, 0.62, 0.44, 1.0);
uniform vec4 strata_color : source_color = vec4(0.58, 0.45, 0.31, 1.0);
uniform vec4 ground_ao_color : source_color = vec4(0.32, 0.24, 0.17, 1.0);
uniform float course_freq = 2.6;
uniform float grain_strength = 0.14;
uniform float ao_height = 1.15;
uniform float roughness_base = 0.88;

varying vec3 v_world_pos;
varying vec3 v_world_nrm;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(v_world_nrm);
	vec2 tri_uv = (n.x > n.z) ? v_world_pos.zy : v_world_pos.xy;
	if (n.y > 0.72) {
		tri_uv = v_world_pos.xz;
	}

	float macro_n = vnoise(tri_uv * 0.65);
	float micro_n = vnoise(tri_uv * 3.8);
	float course = smoothstep(0.82, 0.96, abs(sin(v_world_pos.y * course_freq + macro_n * 0.45)));

	vec3 col = mix(base_color.rgb, strata_color.rgb, (macro_n * 0.55 + course * 0.45) * grain_strength * 2.6);
	col *= (0.93 + micro_n * 0.14);

	// Fake Ground-Contact Ambient Occlusion & sun-bleached top parapet highlight
	float ground_ao = smoothstep(0.0, ao_height, max(0.0, v_world_pos.y));
	col = mix(ground_ao_color.rgb, col, mix(0.62, 1.0, ground_ao));
	if (n.y > 0.65) {
		col *= 1.06;
	}

	ALBEDO = col;
	ROUGHNESS = clamp(roughness_base + (micro_n - 0.5) * 0.14, 0.55, 0.98);
	SPECULAR = 0.22;
}
"""
	_cached_arch_shader = sh
	return sh


static func make_arch_weathering_material(preset: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _get_arch_weathering_shader()
	match preset:
		"mudbrick":
			mat.set_shader_parameter("base_color", Color(0.78, 0.63, 0.45))
			mat.set_shader_parameter("strata_color", Color(0.58, 0.44, 0.30))
			mat.set_shader_parameter("ground_ao_color", Color(0.38, 0.28, 0.19))
			mat.set_shader_parameter("course_freq", 3.4)
			mat.set_shader_parameter("grain_strength", 0.16)
			mat.set_shader_parameter("ao_height", 1.25)
		"weathered_mudbrick":
			mat.set_shader_parameter("base_color", Color(0.68, 0.54, 0.38))
			mat.set_shader_parameter("strata_color", Color(0.48, 0.37, 0.25))
			mat.set_shader_parameter("ground_ao_color", Color(0.32, 0.23, 0.15))
			mat.set_shader_parameter("course_freq", 3.2)
			mat.set_shader_parameter("grain_strength", 0.20)
			mat.set_shader_parameter("ao_height", 1.35)
		"limestone":
			mat.set_shader_parameter("base_color", Color(0.76, 0.72, 0.63))
			mat.set_shader_parameter("strata_color", Color(0.54, 0.50, 0.43))
			mat.set_shader_parameter("ground_ao_color", Color(0.34, 0.31, 0.26))
			mat.set_shader_parameter("course_freq", 2.4)
			mat.set_shader_parameter("grain_strength", 0.22)
			mat.set_shader_parameter("ao_height", 1.10)
			mat.set_shader_parameter("roughness_base", 0.84)
		"red_rock":
			mat.set_shader_parameter("base_color", Color(0.64, 0.42, 0.30))
			mat.set_shader_parameter("strata_color", Color(0.42, 0.26, 0.19))
			mat.set_shader_parameter("ground_ao_color", Color(0.28, 0.19, 0.14))
			mat.set_shader_parameter("course_freq", 1.35)
			mat.set_shader_parameter("grain_strength", 0.28)
			mat.set_shader_parameter("ao_height", 2.40)
			mat.set_shader_parameter("roughness_base", 0.92)
		"karst_ridge":
			mat.set_shader_parameter("base_color", Color(0.60, 0.56, 0.48))
			mat.set_shader_parameter("strata_color", Color(0.38, 0.35, 0.30))
			mat.set_shader_parameter("ground_ao_color", Color(0.28, 0.25, 0.20))
			mat.set_shader_parameter("course_freq", 1.15)
			mat.set_shader_parameter("grain_strength", 0.30)
			mat.set_shader_parameter("ao_height", 3.20)
			mat.set_shader_parameter("roughness_base", 0.94)
	return mat


# ==============================================================================
# 7. MACRO-DETILED PROCEDURAL ZAGROS TERRAIN SHADER (NO REPEATING TILE GRID)
# ==============================================================================
static func _get_terrain_shader() -> Shader:
	if _cached_terrain_shader != null:
		return _cached_terrain_shader
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 uv_tile = vec2(24.0, 20.0);
uniform vec4 warm_patch_tint : source_color = vec4(1.08, 1.02, 0.92, 1.0);
uniform vec4 cool_patch_tint : source_color = vec4(0.84, 0.80, 0.72, 1.0);
uniform float macro_variation = 0.26;
uniform float base_roughness = 0.94;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 tex_col = texture(albedo_tex, UV * uv_tile).rgb;
	float macro_n = vnoise(v_world_pos.xz * 0.055);
	float mid_n = vnoise(v_world_pos.xz * 0.24);
	float blend = clamp(macro_n * 0.65 + mid_n * 0.35, 0.0, 1.0);
	vec3 tint = mix(cool_patch_tint.rgb, warm_patch_tint.rgb, blend);
	ALBEDO = mix(tex_col, tex_col * tint, macro_variation * 2.2);
	ROUGHNESS = clamp(base_roughness + (mid_n - 0.5) * 0.10, 0.75, 0.99);
	SPECULAR = 0.14;
}
"""
	_cached_terrain_shader = sh
	return sh


static func make_zagros_terrain_material(tex: Texture2D, uv_tile: Vector2, roughness: float = 0.94) -> Material:
	if tex == null:
		var fallback := StandardMaterial3D.new()
		fallback.albedo_color = Color(0.66, 0.56, 0.42)
		fallback.roughness = roughness
		return fallback
	var mat := ShaderMaterial.new()
	mat.shader = _get_terrain_shader()
	mat.set_shader_parameter("albedo_tex", tex)
	mat.set_shader_parameter("uv_tile", uv_tile)
	mat.set_shader_parameter("base_roughness", roughness)
	return mat


# ==============================================================================
# 8. 2-SPLIT CASCADED DIRECTIONAL SHADOWS + SKY BOUNCE FILL LIGHT
# ==============================================================================
static func setup_architectural_lighting(parent: Node3D, sun: DirectionalLight3D) -> DirectionalLight3D:
	if sun != null:
		sun.shadow_enabled = true
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_split_1 = 0.22
		sun.directional_shadow_max_distance = 120.0
		sun.directional_shadow_fade_start = 0.86
		sun.shadow_bias = 0.035
		sun.shadow_normal_bias = 0.85
		sun.shadow_blur = 2.4
		sun.shadow_opacity = 0.82
		sun.light_angular_distance = 1.4
		sun.light_specular = 0.35

	var fill := parent.get_node_or_null("ZagrosSkyFillLight") as DirectionalLight3D
	if fill == null:
		fill = DirectionalLight3D.new()
		fill.name = "ZagrosSkyFillLight"
		fill.shadow_enabled = false
		fill.light_color = Color(0.74, 0.84, 0.98)
		fill.light_energy = 0.30
		fill.rotation_degrees = Vector3(-35.0, -145.0, 0.0)
		parent.add_child(fill)
	var bounce := parent.get_node_or_null("ZagrosGroundBounceLight") as DirectionalLight3D
	if bounce == null:
		bounce = DirectionalLight3D.new()
		bounce.name = "ZagrosGroundBounceLight"
		bounce.shadow_enabled = false
		bounce.light_color = Color(0.88, 0.74, 0.56)
		bounce.light_energy = 0.11
		bounce.rotation_degrees = Vector3(58.0, 24.0, 0.0)
		parent.add_child(bounce)
	return fill


# ==============================================================================
# 9. HISTORICAL ACHAEMENID NIGHT-REACTIVE LIGHTING FIXTURES (TORCHES, COPPER LAMPS, WINDOWS)
# ==============================================================================
static func get_night_window_material() -> StandardMaterial3D:
	if _cached_night_window_mat != null:
		return _cached_night_window_mat
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.11, 0.09, 0.08)
	m.roughness = 0.65
	m.emission_enabled = true
	m.emission = Color(1.0, 0.64, 0.24)
	m.emission_energy_multiplier = 0.0
	_cached_night_window_mat = m
	return m


static func update_night_window_material(night_factor: float, t_sec: float) -> void:
	var m := get_night_window_material()
	var flk: float = 0.92 + 0.08 * sin(t_sec * 5.2)
	m.emission_energy_multiplier = night_factor * 2.65 * flk
	m.albedo_color = Color(0.11, 0.09, 0.08).lerp(Color(1.0, 0.72, 0.34), clampf(night_factor, 0.0, 1.0))


static func _get_volumetric_halo_material(tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _get_soft_circle_texture()
	m.albedo_color = tint
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = false
	m.render_priority = 2
	return m


static func _make_ground_light_pool(parent: Node3D, local_pos: Vector3, radius: float, tint: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(radius * 2.0, radius * 2.0)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_texture = _get_soft_circle_texture()
	m.albedo_color = tint
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.render_priority = 1
	mi.material_override = m
	mi.position = local_pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _attach_flame_and_halo(
	parent: Node3D,
	flame_pos: Vector3,
	night_fixtures: Array,
	light_col: Color,
	base_energy: float,
	range_m: float,
	halo_size: float,
	add_omni: bool = true,
	ground_pool_y: float = -999.0
) -> void:
	# Glowing emissive flame core
	var flame := MeshInstance3D.new()
	var fmesh := SphereMesh.new()
	fmesh.radius = 0.14
	fmesh.height = 0.36
	fmesh.radial_segments = 8
	fmesh.rings = 5
	flame.mesh = fmesh
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(1.0, 0.88, 0.48)
	fmat.emission_enabled = true
	fmat.emission = light_col
	fmat.emission_energy_multiplier = 3.6
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.material_override = fmat
	flame.position = flame_pos
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(flame)

	# Fake Volumetric Additive Glow Halo (AAA HD-2D atmosphere at 0 ES3.0 cost!)
	var halo := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(halo_size, halo_size)
	halo.mesh = qm
	var hmat := _get_volumetric_halo_material(Color(light_col.r, light_col.g, light_col.b, 0.42))
	halo.material_override = hmat
	halo.position = flame_pos
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(halo)

	var pool_mi: MeshInstance3D = null
	if ground_pool_y > -500.0:
		pool_mi = _make_ground_light_pool(parent, Vector3(flame_pos.x, ground_pool_y, flame_pos.z), halo_size * 1.45, Color(light_col.r, light_col.g, light_col.b, 0.26))

	var omni: OmniLight3D = null
	if add_omni:
		omni = OmniLight3D.new()
		omni.light_color = light_col
		omni.light_energy = 0.0
		omni.omni_range = range_m
		omni.omni_attenuation = 1.75
		omni.shadow_enabled = false
		omni.position = flame_pos + Vector3(0.0, 0.12, 0.18)
		parent.add_child(omni)

	night_fixtures.append({
		"anchor": flame,
		"flame": flame,
		"halo": halo,
		"halo_mat": hmat,
		"pool": pool_mi,
		"light": omni,
		"base_e": base_energy,
		"phase": randf() * TAU,
	})


static func add_wall_torch_sconce(parent: Node3D, local_pos: Vector3, night_fixtures: Array, rot_y: float = 0.0, add_omni: bool = true) -> void:
	# Ancient Persian wrought-bronze wall torch sconce mounted beside doorways & walls
	var sc := Node3D.new()
	sc.position = local_pos
	sc.rotation_degrees.y = rot_y
	parent.add_child(sc)
	SSNE3DArchKit.add_box(sc, Vector3(0.0, 0.0, 0.05), Vector3(0.14, 0.34, 0.10), "dark_basalt")
	SSNE3DArchKit.add_box(sc, Vector3(0.0, 0.06, 0.22), Vector3(0.08, 0.08, 0.34), "aged_copper")
	SSNE3DArchKit.add_cylinder(sc, Vector3(0.0, 0.24, 0.34), 0.11, 0.06, 0.42, "cedar_timber", false, 8)
	_attach_flame_and_halo(sc, Vector3(0.0, 0.52, 0.34), night_fixtures, Color(1.0, 0.58, 0.20), 2.1, 9.5, 1.55, add_omni)


static func add_copper_oil_lamp(parent: Node3D, local_pos: Vector3, night_fixtures: Array, hanging: bool = true, add_omni: bool = true) -> void:
	# Hammered Achaemenid copper oil lantern (فانوس و پیه‌سوز مسی) for Coppersmith, Bazaar & Square
	var lp := Node3D.new()
	lp.position = local_pos
	parent.add_child(lp)
	if hanging:
		SSNE3DArchKit.add_cylinder(lp, Vector3(0.0, 0.35, 0.0), 0.025, 0.025, 0.70, "aged_copper", false, 6)
	SSNE3DArchKit.add_cylinder(lp, Vector3(0.0, 0.06, 0.0), 0.20, 0.14, 0.14, "aged_copper", false, 8)
	SSNE3DArchKit.add_cylinder(lp, Vector3(0.0, -0.18, 0.0), 0.14, 0.18, 0.16, "aged_copper", false, 8)
	_attach_flame_and_halo(lp, Vector3(0.0, -0.04, 0.0), night_fixtures, Color(1.0, 0.72, 0.30), 2.3, 10.5, 1.75, add_omni)


static func add_copper_lantern_post(parent: Node3D, pos: Vector3, night_fixtures: Array) -> void:
	# Tall street timber & sculpted hammered-copper lantern post with warm ground pool & night ignition
	var p := Node3D.new()
	p.position = pos
	parent.add_child(p)
	SSNE3DArchKit.add_box(p, Vector3(0.0, 0.24, 0.0), Vector3(0.62, 0.48, 0.62), "carved_limestone")
	SSNE3DArchKit.add_box(p, Vector3(0.0, 1.95, 0.0), Vector3(0.20, 3.1, 0.20), "cedar_timber")
	var glb_lantern := instantiate_sculptural_glb("res://assets/models/sculptural_lowpoly/persian_copper_lantern.glb", false)
	if glb_lantern != null:
		glb_lantern.position = Vector3(0.32, 2.74, 0.0)
		glb_lantern.rotation_degrees.y = 90.0
		glb_lantern.scale = Vector3.ONE * 1.18
		p.add_child(glb_lantern)
		_attach_flame_and_halo(p, Vector3(0.62, 3.06, 0.0), night_fixtures, Color(1.0, 0.68, 0.26), 2.6, 12.0, 2.15, true, 0.05)
	else:
		SSNE3DArchKit.add_box(p, Vector3(0.36, 3.38, 0.0), Vector3(0.84, 0.14, 0.14), "cedar_timber")
		SSNE3DArchKit.add_cylinder(p, Vector3(0.66, 3.18, 0.0), 0.22, 0.14, 0.16, "aged_copper", false, 8)
		SSNE3DArchKit.add_cylinder(p, Vector3(0.66, 2.74, 0.0), 0.14, 0.18, 0.16, "aged_copper", false, 8)
		_attach_flame_and_halo(p, Vector3(0.66, 2.96, 0.0), night_fixtures, Color(1.0, 0.68, 0.26), 2.6, 12.0, 2.15, true, 0.05)


static func add_night_fireflies(parent: Node3D, local_pos: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "NightFirefliesCPU"
	p.position = local_pos
	p.mesh = _make_particle_quad_mesh(Vector2(0.18, 0.18), true)
	p.amount = 22
	p.lifetime = 3.8
	p.emitting = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(8.5, 1.6, 8.5)
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 180.0
	p.gravity = Vector3(0.0, 0.04, 0.0)
	p.initial_velocity_min = 0.12
	p.initial_velocity_max = 0.35
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.35, 0.70, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.90, 0.40, 0.0),
		Color(1.0, 0.92, 0.44, 0.95),
		Color(0.85, 0.96, 0.48, 0.80),
		Color(0.85, 0.96, 0.48, 0.0),
	])
	p.color_ramp = grad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	return p


# ==============================================================================
# 10. STAGE 1 PRO LIGHTING: VOLUMETRIC SUNBEAMS (GOD-RAYS), WINDOW SPILL & HERO LANTERN
# ==============================================================================
static func _get_sunbeam_shader() -> Shader:
	if _cached_sunbeam_shader != null:
		return _cached_sunbeam_shader
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec4 beam_color : source_color = vec4(1.0, 0.84, 0.52, 1.0);
uniform float beam_opacity = 0.24;

void fragment() {
	float v_fade = smoothstep(0.0, 0.24, UV.y) * smoothstep(1.0, 0.30, UV.y);
	float edge_fade = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.85);
	float shimmer = 0.78 + 0.22 * sin(UV.x * 22.0 + TIME * 0.42 + UV.y * 5.0);
	float alpha = v_fade * edge_fade * shimmer * beam_opacity;
	ALBEDO = beam_color.rgb;
	ALPHA = clamp(alpha, 0.0, 0.65);
}
"""
	_cached_sunbeam_shader = sh
	return sh


static func add_volumetric_sunbeam(parent: Node3D, pos: Vector3, radius_top: float, radius_bot: float, height_m: float, beam_list: Array) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius_top
	cm.bottom_radius = radius_bot
	cm.height = height_m
	cm.radial_segments = 14
	cm.cap_top = false
	cm.cap_bottom = false
	mi.mesh = cm
	var mat := ShaderMaterial.new()
	mat.shader = _get_sunbeam_shader()
	mi.material_override = mat
	mi.position = pos + Vector3(0.0, height_m * 0.44, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	beam_list.append({"mesh": mi, "mat": mat})
	return mi


static func update_sunbeams_for_phase(beam_list: Array, phase_key: String) -> void:
	var col := Color(1.0, 0.88, 0.62)
	var op: float = 0.08
	var rot_deg := Vector3(14.0, 0.0, -18.0)
	match phase_key:
		"dawn":
			col = Color(1.0, 0.74, 0.48)
			op = 0.22
			rot_deg = Vector3(18.0, 0.0, -32.0)
		"midday":
			col = Color(1.0, 0.96, 0.82)
			op = 0.07
			rot_deg = Vector3(8.0, 0.0, -10.0)
		"afternoon":
			col = Color(1.0, 0.66, 0.30)
			op = 0.30
			rot_deg = Vector3(20.0, 0.0, 34.0)
		"night":
			col = Color(0.42, 0.58, 0.92)
			op = 0.13
			rot_deg = Vector3(16.0, 0.0, 22.0)
	for b_var in beam_list:
		var bd: Dictionary = b_var
		var mi: MeshInstance3D = bd["mesh"] as MeshInstance3D
		var mat: ShaderMaterial = bd["mat"] as ShaderMaterial
		if mi != null and is_instance_valid(mi):
			mi.rotation_degrees = rot_deg
		if mat != null:
			mat.set_shader_parameter("beam_color", col)
			mat.set_shader_parameter("beam_opacity", op)


static func add_window_light_spill(parent: Node3D, local_pos: Vector3, size_xz: Vector2, night_fixtures: Array) -> void:
	var mi := _make_ground_light_pool(parent, local_pos, maxf(size_xz.x, size_xz.y) * 0.5, Color(1.0, 0.68, 0.26, 0.22))
	mi.scale = Vector3(size_xz.x / maxf(0.1, maxf(size_xz.x, size_xz.y)), 1.0, size_xz.y / maxf(0.1, maxf(size_xz.x, size_xz.y)))
	mi.visible = false
	night_fixtures.append({
		"anchor": mi,
		"flame": null,
		"halo": null,
		"halo_mat": null,
		"pool": mi,
		"light": null,
		"base_e": 0.0,
		"phase": randf() * TAU,
	})


static func attach_player_night_lantern(player_node: Node3D) -> Dictionary:
	var holder := Node3D.new()
	holder.name = "HeroNightLanternFX"
	holder.position = Vector3(0.32, 1.05, 0.18)
	player_node.add_child(holder)

	var halo := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.45, 1.45)
	halo.mesh = qm
	var hmat := _get_volumetric_halo_material(Color(1.0, 0.72, 0.30, 0.34))
	halo.material_override = hmat
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(halo)

	var pool := _make_ground_light_pool(player_node, Vector3(0.0, 0.04, 0.0), 2.8, Color(1.0, 0.68, 0.28, 0.20))

	var omni := OmniLight3D.new()
	omni.light_color = Color(1.0, 0.70, 0.30)
	omni.light_energy = 0.0
	omni.omni_range = 10.5
	omni.omni_attenuation = 1.65
	omni.shadow_enabled = false
	holder.add_child(omni)

	return {"holder": holder, "halo": halo, "halo_mat": hmat, "pool": pool, "light": omni}


# ==============================================================================
# 11. STAGE 2 PRO HD-2D CHARACTER SHADER (ALPHA-SILHOUETTE RIM LIGHT + FIRE BOUNCE)
# ==============================================================================
static func _get_hd2d_character_shader() -> Shader:
	if _cached_hd2d_char_shader != null:
		return _cached_hd2d_char_shader
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D sprite_tex : source_color, filter_nearest, repeat_disable;
uniform vec2 texel_size = vec2(0.0078125, 0.0078125);
uniform vec2 rim_dir = vec2(-1.4, -1.4);
uniform vec4 rim_color : source_color = vec4(1.0, 0.88, 0.58, 1.0);
uniform float rim_strength = 0.65;
uniform vec4 warm_bounce_color : source_color = vec4(1.0, 0.58, 0.20, 1.0);
uniform float warm_bounce_strength = 0.0;
uniform float wind_flutter = 0.018;

varying vec2 v_uv;

void vertex() {
	v_uv = UV;
	// Subtle Zagros wind cloak flutter on lower/outer edges
	vec3 wp = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float cloak_mask = clamp(UV.y, 0.0, 1.0);
	VERTEX.x += sin(TIME * 3.1 + wp.x * 0.7 + wp.z * 0.5 + UV.y * 4.0) * wind_flutter * cloak_mask;

	// Y-Axis Locked Billboard (preserves Sprite3D scale & upright HD-2D silhouette)
	vec3 cam_right = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz));
	vec3 cam_fwd = normalize(cross(cam_right, vec3(0.0, 1.0, 0.0)));
	mat4 bb = mat4(
		vec4(cam_right * length(MODEL_MATRIX[0].xyz), 0.0),
		vec4(vec3(0.0, 1.0, 0.0) * length(MODEL_MATRIX[1].xyz), 0.0),
		vec4(cam_fwd * length(MODEL_MATRIX[2].xyz), 0.0),
		MODEL_MATRIX[3]
	);
	MODELVIEW_MATRIX = VIEW_MATRIX * bb;
}

void fragment() {
	vec4 base = texture(sprite_tex, v_uv);
	if (base.a < 0.45) {
		discard;
	}

	// Alpha-Silhouette Edge Detection for crisp 1.5px HD-2D Rim Lighting!
	float a_rim1 = texture(sprite_tex, v_uv + rim_dir * texel_size).a;
	float a_rim2 = texture(sprite_tex, v_uv + vec2(0.0, -1.5) * texel_size).a;
	float edge_mask = clamp((1.0 - min(a_rim1, a_rim2)) * base.a, 0.0, 1.0);

	// Subtle lower-body warm firelight bounce at dusk & night
	float lower_mask = smoothstep(0.25, 0.95, v_uv.y);
	vec3 lit_col = base.rgb;
	lit_col = mix(lit_col, lit_col * (vec3(1.0) + warm_bounce_color.rgb * 0.45), lower_mask * warm_bounce_strength);

	ALBEDO = lit_col;
	EMISSION = rim_color.rgb * (edge_mask * rim_strength) + warm_bounce_color.rgb * (lower_mask * warm_bounce_strength * 0.16);
	ALPHA = base.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ROUGHNESS = 0.88;
	SPECULAR = 0.10;
}
"""
	_cached_hd2d_char_shader = sh
	return sh


static func apply_hd2d_character_shader(spr: Sprite3D, char_mats: Array) -> ShaderMaterial:
	if spr == null or spr.texture == null:
		return null
	var tex := spr.texture
	var tw: float = maxf(1.0, float(tex.get_width()))
	var th: float = maxf(1.0, float(tex.get_height()))
	var mat := ShaderMaterial.new()
	mat.shader = _get_hd2d_character_shader()
	mat.set_shader_parameter("sprite_tex", tex)
	mat.set_shader_parameter("texel_size", Vector2(1.0 / tw, 1.0 / th))
	spr.material_override = mat
	char_mats.append(mat)
	return mat


static func update_hd2d_characters_for_phase(char_mats: Array, phase_key: String) -> void:
	var r_col := Color(1.0, 0.90, 0.64)
	var r_dir := Vector2(-1.4, -1.4)
	var r_str: float = 0.58
	var wb_str: float = 0.0
	match phase_key:
		"dawn":
			r_col = Color(1.0, 0.72, 0.46)
			r_dir = Vector2(-1.6, -1.2)
			r_str = 0.78
			wb_str = 0.25
		"midday":
			r_col = Color(1.0, 0.96, 0.78)
			r_dir = Vector2(-0.6, -1.6)
			r_str = 0.48
			wb_str = 0.0
		"afternoon":
			r_col = Color(1.0, 0.62, 0.24)
			r_dir = Vector2(1.6, -1.2)
			r_str = 0.92
			wb_str = 0.42
		"night":
			r_col = Color(0.46, 0.68, 1.0)
			r_dir = Vector2(1.2, -1.6)
			r_str = 0.74
			wb_str = 0.78
	for m_var in char_mats:
		if m_var is ShaderMaterial:
			var sm := m_var as ShaderMaterial
			sm.set_shader_parameter("rim_color", r_col)
			sm.set_shader_parameter("rim_dir", r_dir)
			sm.set_shader_parameter("rim_strength", r_str)
			sm.set_shader_parameter("warm_bounce_strength", wb_str)


# ==============================================================================
# 12. STAGE 3 PRO ARCHITECTURAL FABRIC SHADER (WIND-SWAYING KILIMS, BANNERS & AWNINGS)
# ==============================================================================
static func _get_cloth_wind_shader() -> Shader:
	if _cached_cloth_shader != null:
		return _cached_cloth_shader
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 primary_color : source_color = vec4(0.60, 0.17, 0.15, 1.0);
uniform vec4 pattern_color : source_color = vec4(0.82, 0.68, 0.36, 1.0);
uniform vec4 trim_color : source_color = vec4(0.14, 0.24, 0.44, 1.0);
uniform float sway_strength = 0.11;
uniform float wind_speed = 1.9;

varying vec2 v_uv;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	v_uv = UV;
	vec3 wp = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	// Pinned cleanly at top edge (UV.y = 0), fluttering toward bottom hem (UV.y = 1)
	float pin = pow(clamp(UV.y, 0.0, 1.0), 1.55);
	float ph = wp.x * 0.55 + wp.z * 0.45;
	float wave = sin(TIME * wind_speed + ph - UV.y * 4.2 + UV.x * 2.6);
	float bill = cos(TIME * (wind_speed * 0.62) + ph * 0.7 + UV.y * 2.1) * 0.45;
	float flutter = sin(TIME * (wind_speed * 1.9) + UV.x * 5.5 + UV.y * 7.0) * 0.18 * UV.y;
	VERTEX.z += (wave + bill + flutter) * sway_strength * pin;
	VERTEX.x += sin(TIME * (wind_speed * 0.8) + ph + UV.y * 3.0) * sway_strength * 0.22 * pin;
	VERTEX.y -= abs(wave) * sway_strength * 0.10 * pin;
}

void fragment() {
	// Matte hand-woven kilim: soft borders, muted motif and cloth grain (no gloss)
	float bx = abs(v_uv.x - 0.5) * 2.0;
	float by = abs(v_uv.y - 0.5) * 2.0;
	float border = clamp(smoothstep(0.84, 0.88, bx) + smoothstep(0.86, 0.90, by), 0.0, 1.0);
	float fade = 1.0 - smoothstep(0.80, 0.92, max(bx, by));
	vec2 rep = v_uv * vec2(3.0, 5.0);
	vec2 cell = fract(rep) - 0.5;
	float motif = (1.0 - smoothstep(0.16, 0.22, abs(cell.x) + abs(cell.y))) * fade;
	float stripe = (0.5 + 0.5 * sin(v_uv.y * 22.0)) * 0.14 * fade;
	float band = smoothstep(0.70, 0.74, bx) * (1.0 - smoothstep(0.78, 0.82, bx));
	float weave = 0.95 + 0.05 * (vnoise(v_uv * vec2(140.0, 170.0)) - 0.5) * 2.0;
	float dye = 0.95 + 0.05 * vnoise(v_uv * vec2(3.0, 5.0) + 7.0);
	vec3 col = primary_color.rgb;
	col = mix(col, pattern_color.rgb * 0.82, clamp(motif * 0.42 + stripe * 0.7, 0.0, 0.55));
	col = mix(col, pattern_color.rgb * 0.78, band * 0.35);
	col = mix(col, trim_color.rgb, border * 0.9);
	ALBEDO = col * weave * dye;
	ROUGHNESS = 0.96;
	SPECULAR = 0.03;
	BACKLIGHT = col * 0.10;
}
"""
	_cached_cloth_shader = sh
	return sh


static func make_cloth_wind_material(variant: String = "crimson") -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _get_cloth_wind_shader()
	match variant:
		"lapis":
			mat.set_shader_parameter("primary_color", Color(0.16, 0.28, 0.50))
			mat.set_shader_parameter("pattern_color", Color(0.84, 0.72, 0.38))
			mat.set_shader_parameter("trim_color", Color(0.68, 0.24, 0.17))
			mat.set_shader_parameter("sway_strength", 0.12)
		"ivory":
			mat.set_shader_parameter("primary_color", Color(0.80, 0.75, 0.63))
			mat.set_shader_parameter("pattern_color", Color(0.58, 0.26, 0.17))
			mat.set_shader_parameter("trim_color", Color(0.24, 0.36, 0.52))
			mat.set_shader_parameter("sway_strength", 0.09)
		_:
			mat.set_shader_parameter("primary_color", Color(0.60, 0.17, 0.15))
			mat.set_shader_parameter("pattern_color", Color(0.84, 0.69, 0.36))
			mat.set_shader_parameter("trim_color", Color(0.14, 0.24, 0.44))
			mat.set_shader_parameter("sway_strength", 0.11)
	return mat


static func _get_ancient_chenar_shader() -> Shader:
	if _cached_ancient_chenar_shader != null:
		return _cached_ancient_chenar_shader
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 leaf_shadow_color : source_color = vec4(0.20, 0.31, 0.12, 1.0);
uniform vec4 leaf_sun_color : source_color = vec4(0.52, 0.58, 0.19, 1.0);
uniform vec4 leaf_gold_color : source_color = vec4(0.80, 0.60, 0.18, 1.0);
uniform vec4 bark_light_color : source_color = vec4(0.70, 0.66, 0.56, 1.0);
uniform vec4 bark_dark_color : source_color = vec4(0.40, 0.36, 0.30, 1.0);
uniform vec2 wind_dir = vec2(0.86, 0.51);
uniform float sway_amp = 0.17;
uniform float sway_speed = 1.25;

varying vec3 v_wpos;
varying vec3 v_vcol;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_vcol = COLOR.rgb;
	float green_ratio = COLOR.g / max(COLOR.r, 0.001);
	float leaf = smoothstep(0.78, 1.02, green_ratio) * smoothstep(2.4, 4.2, VERTEX.y);
	float ph = v_wpos.x * 0.38 + v_wpos.z * 0.34 + VERTEX.y * 0.6;
	float sway = sin(TIME * sway_speed + ph) * 0.7 + cos(TIME * (sway_speed * 1.7) + ph * 1.3) * 0.3;
	VERTEX.x += wind_dir.x * sway * sway_amp * leaf;
	VERTEX.z += wind_dir.y * sway * sway_amp * leaf;
	VERTEX.y += sin(TIME * (sway_speed * 1.4) + ph * 1.2) * sway_amp * 0.32 * leaf;
}

void fragment() {
	float green_ratio = v_vcol.g / max(v_vcol.r, 0.001);
	float leaf = smoothstep(0.78, 1.02, green_ratio) * smoothstep(0.02, 0.05, v_vcol.g);
	float macro_n = vnoise(vec2(v_wpos.x + v_wpos.z, v_wpos.y) * 0.55);
	float micro_n = vnoise(v_wpos.xz * 2.2 + vec2(v_wpos.y * 1.1, 0.0));
	float n = macro_n * 0.6 + micro_n * 0.4;
	float h_t = smoothstep(3.0, 11.5, v_wpos.y);
	vec3 leaf_col = mix(leaf_shadow_color.rgb, leaf_sun_color.rgb, clamp(h_t * 0.72 + n * 0.42, 0.0, 1.0));
	leaf_col = mix(leaf_col, leaf_gold_color.rgb, smoothstep(0.56, 0.92, n) * 0.42);
	leaf_col *= 0.90 + 0.18 * micro_n;
	vec3 bark_col = mix(bark_dark_color.rgb, bark_light_color.rgb, smoothstep(0.24, 0.76, n));
	bark_col = mix(bark_col, bark_light_color.rgb * 1.06, smoothstep(0.62, 0.86, macro_n) * 0.45);
	vec3 col = mix(bark_col, leaf_col, leaf);
	ALBEDO = col;
	ROUGHNESS = mix(0.86, 0.95, leaf);
	SPECULAR = 0.06;
	BACKLIGHT = leaf_col * 0.20 * leaf;
}
"""
	_cached_ancient_chenar_shader = sh
	return sh


## Lighter, wind-swaying material for the ancient Chenar mesh (replaces its dark baked vertex colors).
static func make_ancient_chenar_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _get_ancient_chenar_shader()
	return mat


## Opaque woven stripe cloth for market awnings (no vertex sway, so it never warps a box mesh).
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


# ==============================================================================
# 13. STAGE 4 PRO HYDRO-ARCHITECTURE: WATERWHEEL SPLASH, WET STONES & RIPPLE RINGS
# ==============================================================================
static func get_wet_stone_material() -> StandardMaterial3D:
	if _cached_wet_stone_mat != null:
		return _cached_wet_stone_mat
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.36, 0.34, 0.31)
	m.roughness = 0.24
	m.metallic = 0.05
	m.specular = 0.68
	_cached_wet_stone_mat = m
	return m


static func _get_ripple_ring_texture() -> ImageTexture:
	if _cached_ripple_tex != null:
		return _cached_ripple_tex
	var sz: int = 48
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half: float = float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx: float = (float(x) + 0.5 - half) / half
			var dy: float = (float(y) + 0.5 - half) / half
			var d: float = sqrt(dx * dx + dy * dy)
			var ring1: float = exp(-pow((d - 0.72) * 11.0, 2.0))
			var ring2: float = exp(-pow((d - 0.42) * 13.0, 2.0)) * 0.55
			var a: float = clampf(ring1 + ring2, 0.0, 1.0)
			img.set_pixel(x, y, Color(0.90, 0.97, 1.0, a * 0.72))
	_cached_ripple_tex = ImageTexture.create_from_image(img)
	return _cached_ripple_tex


static func add_waterwheel_splash(parent: Node3D, local_pos: Vector3, amount: int = 18) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = local_pos
	p.mesh = _make_particle_quad_mesh(Vector2(0.28, 0.28), false)
	p.amount = amount
	p.lifetime = 0.95
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.45, 0.18, 0.85)
	p.direction = Vector3(0.25, 1.0, 0.55)
	p.spread = 38.0
	p.gravity = Vector3(0.0, -5.8, 0.0)
	p.initial_velocity_min = 1.4
	p.initial_velocity_max = 2.6
	p.scale_amount_min = 0.55
	p.scale_amount_max = 1.35

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.25, 0.80, 1.0])
	grad.colors = PackedColorArray([
		Color(0.88, 0.96, 1.0, 0.0),
		Color(0.92, 0.98, 1.0, 0.72),
		Color(0.76, 0.90, 0.96, 0.40),
		Color(0.76, 0.90, 0.96, 0.0),
	])
	p.color_ramp = grad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	return p


static func add_water_ripple_ring(parent: Node3D, local_pos: Vector3, max_radius: float, ripple_list: Array) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(max_radius * 2.0, max_radius * 2.0)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_texture = _get_ripple_ring_texture()
	m.albedo_color = Color(0.90, 0.97, 1.0, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.render_priority = 2
	mi.material_override = m
	mi.position = local_pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	ripple_list.append({"mesh": mi, "mat": m, "phase": randf(), "speed": 0.32 + randf() * 0.10})
	return mi


# ==============================================================================
# 14. STAGE 5 PRO ATMOSPHERE: VALLEY MIST SHADER, NIGHT STARFIELD & SUNLIT MOTES
# ==============================================================================
static func _get_valley_mist_shader() -> Shader:
	if _cached_mist_shader != null:
		return _cached_mist_shader
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec4 mist_color : source_color = vec4(0.88, 0.80, 0.70, 1.0);
uniform float mist_opacity = 0.22;
uniform float drift_speed = 0.045;

void fragment() {
	vec2 uv1 = UV * vec2(2.6, 1.4) + vec2(TIME * drift_speed, 0.0);
	vec2 uv2 = UV * vec2(4.2, 2.2) - vec2(TIME * drift_speed * 0.65, 0.0);
	float w1 = sin(uv1.x * 6.283 + sin(uv1.y * 5.0)) * 0.5 + 0.5;
	float w2 = cos(uv2.x * 6.283 - cos(uv2.y * 4.5)) * 0.5 + 0.5;
	float cloud = clamp(w1 * 0.62 + w2 * 0.38, 0.0, 1.0);
	float edge_x = smoothstep(0.0, 0.22, UV.x) * smoothstep(1.0, 0.78, UV.x);
	float edge_y = smoothstep(0.0, 0.28, UV.y) * smoothstep(1.0, 0.65, UV.y);
	ALBEDO = mist_color.rgb;
	ALPHA = clamp(cloud * edge_x * edge_y * mist_opacity, 0.0, 0.55);
}
"""
	_cached_mist_shader = sh
	return sh


static func add_valley_mist_layers(parent: Node3D, mist_mats: Array) -> void:
	var specs: Array = [
		[Vector3(-12.0, 5.2, -62.0), Vector2(135.0, 16.0), 0.042],
		[Vector3(8.0, 9.4, -74.0), Vector2(160.0, 22.0), 0.028],
		[Vector3(-42.0, 3.6, -18.0), Vector2(65.0, 11.0), 0.055],
	]
	for sp in specs:
		var mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = sp[1] as Vector2
		mi.mesh = qm
		var mat := ShaderMaterial.new()
		mat.shader = _get_valley_mist_shader()
		mat.set_shader_parameter("drift_speed", float(sp[2]))
		mi.material_override = mat
		mi.position = sp[0] as Vector3
		mi.rotation_degrees = Vector3(-18.0, 14.0, 0.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		mist_mats.append(mat)


static func update_valley_mist_for_phase(mist_mats: Array, phase_key: String) -> void:
	var col := Color(0.86, 0.84, 0.78)
	var op: float = 0.09
	match phase_key:
		"dawn":
			col = Color(0.94, 0.76, 0.66)
			op = 0.28
		"midday":
			col = Color(0.88, 0.90, 0.92)
			op = 0.08
		"afternoon":
			col = Color(0.96, 0.72, 0.46)
			op = 0.23
		"night":
			col = Color(0.24, 0.34, 0.56)
			op = 0.26
	for m_var in mist_mats:
		if m_var is ShaderMaterial:
			(m_var as ShaderMaterial).set_shader_parameter("mist_color", col)
			(m_var as ShaderMaterial).set_shader_parameter("mist_opacity", op)


static func add_night_starfield(parent: Node3D, rng: RandomNumberGenerator) -> MultiMeshInstance3D:
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "ZagrosNightStarfield"
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visible = false
	var qm := QuadMesh.new()
	qm.size = Vector2(0.42, 0.42)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _get_soft_circle_texture()
	mat.albedo_color = Color(0.90, 0.94, 1.0, 0.92)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	qm.material = mat

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = qm
	mm.instance_count = 160
	for i in range(160):
		var pos := Vector3(rng.randf_range(-115.0, 115.0), rng.randf_range(26.0, 62.0), rng.randf_range(-98.0, -72.0))
		var sc: float = rng.randf_range(0.55, 1.65)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sc), pos))
		var warm: float = rng.randf_range(0.75, 1.0)
		mm.set_instance_color(i, Color(warm, rng.randf_range(0.82, 1.0), 1.0, 1.0))
	mmi.multimesh = mm
	parent.add_child(mmi)
	return mmi


static func add_sunlit_dust_motes(parent: Node3D, pos: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "SunlitDustMotesCPU"
	p.position = pos
	p.mesh = _make_particle_quad_mesh(Vector2(0.14, 0.14), true)
	p.amount = 28
	p.lifetime = 5.2
	p.preprocess = 2.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(14.0, 3.6, 14.0)
	p.direction = Vector3(0.7, 0.25, 0.35)
	p.spread = 45.0
	p.gravity = Vector3(0.06, 0.03, 0.03)
	p.initial_velocity_min = 0.08
	p.initial_velocity_max = 0.24
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.3, 0.75, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.90, 0.56, 0.0),
		Color(1.0, 0.90, 0.56, 0.52),
		Color(1.0, 0.84, 0.48, 0.42),
		Color(1.0, 0.84, 0.48, 0.0),
	])
	p.color_ramp = grad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	return p


# ==============================================================================
# 15. STAGE 6 LIVING SOCIAL AI: VILLAGER HAND-CARRIED COPPER NIGHT LANTERN
# ==============================================================================
static func attach_villager_hand_lantern(holder_node: Node3D) -> Dictionary:
	var root := Node3D.new()
	root.name = "VillagerHandLantern"
	root.position = Vector3(0.42, 0.92, 0.14)
	root.visible = false
	holder_node.add_child(root)

	SSNE3DArchKit.add_cylinder(root, Vector3(0.0, 0.0, 0.0), 0.10, 0.08, 0.20, "aged_copper", false, 6)
	var halo := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.95, 0.95)
	halo.mesh = qm
	var hmat := _get_volumetric_halo_material(Color(1.0, 0.70, 0.28, 0.42))
	halo.material_override = hmat
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(halo)
	return {"root": root, "halo_mat": hmat}


# ==============================================================================
# 16. STAGE 7 TACTILE INTERACTION BURSTS (ONE-SHOT CPUPARTICLES3D FEEDBACK)
# ==============================================================================
static func spawn_interact_burst(parent: Node3D, world_pos: Vector3, preset: String) -> void:
	var p := CPUParticles3D.new()
	p.position = world_pos + Vector3(0.0, 1.15, 0.0)
	var col_a := Color(1.0, 0.86, 0.42, 0.95)
	var col_b := Color(1.0, 0.56, 0.16, 0.0)
	var grav := Vector3(0.0, -3.2, 0.0)
	var additive: bool = true
	var qsz := Vector2(0.24, 0.24)
	var vel_max: float = 3.2

	match preset:
		"sparks":
			col_a = Color(1.0, 0.88, 0.42, 1.0)
			col_b = Color(1.0, 0.36, 0.08, 0.0)
			grav = Vector3(0.0, -5.2, 0.0)
			vel_max = 4.2
		"steam":
			col_a = Color(1.0, 0.96, 0.86, 0.65)
			col_b = Color(0.95, 0.92, 0.86, 0.0)
			grav = Vector3(0.2, 1.6, 0.1)
			additive = false
			qsz = Vector2(0.55, 0.55)
			vel_max = 1.6
		"water":
			col_a = Color(0.76, 0.96, 1.0, 0.90)
			col_b = Color(0.32, 0.72, 0.88, 0.0)
			grav = Vector3(0.0, -6.0, 0.0)
			additive = false
			qsz = Vector2(0.26, 0.26)
			vel_max = 3.6
		"herbs":
			col_a = Color(0.68, 0.94, 0.44, 0.95)
			col_b = Color(0.96, 0.82, 0.32, 0.0)
			grav = Vector3(0.25, 0.8, 0.15)
			vel_max = 2.2
		"lapis":
			col_a = Color(0.42, 0.78, 1.0, 1.0)
			col_b = Color(0.18, 0.40, 0.95, 0.0)
			grav = Vector3(0.0, 1.4, 0.0)
			qsz = Vector2(0.30, 0.30)
			vel_max = 2.8

	p.mesh = _make_particle_quad_mesh(qsz, additive)
	p.amount = 22
	p.one_shot = true
	p.explosiveness = 0.88
	p.lifetime = 1.05
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.45
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 62.0
	p.gravity = grav
	p.initial_velocity_min = vel_max * 0.45
	p.initial_velocity_max = vel_max
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	grad.colors = PackedColorArray([col_a, col_a, col_b])
	p.color_ramp = grad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.emitting = true
	var tree := parent.get_tree()
	if tree != null:
		tree.create_timer(1.45).timeout.connect(func() -> void:
			if is_instance_valid(p):
				p.queue_free()
		)


# ==============================================================================
# 17. STAGE 8 INTERACTIVE ZAGROS NATURE: MULTIMESH WILDFLOWERS (1 DRAW CALL)
# ==============================================================================
static func build_wildflowers_multimesh(parent: Node3D, positions: Array, rng: RandomNumberGenerator) -> MultiMeshInstance3D:
	if positions.is_empty():
		return null
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "ZagrosWildflowersMultiMesh"
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.extra_cull_margin = 2.0

	var sm := SphereMesh.new()
	sm.radius = 0.13
	sm.height = 0.20
	sm.radial_segments = 6
	sm.rings = 4
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.75
	sm.material = mat

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = sm
	mm.instance_count = positions.size()

	var palette: Array = [
		Color(0.86, 0.18, 0.14), # Zagros red poppy (شقایق)
		Color(0.96, 0.78, 0.20), # Mountain chamomile (بابونه زرد)
		Color(0.94, 0.90, 0.80), # White yarrow
		Color(0.56, 0.34, 0.78), # Wild Zagros sage
	]
	for i in range(positions.size()):
		var p: Vector3 = (positions[i] as Vector3) + Vector3(0.0, rng.randf_range(0.18, 0.34), 0.0)
		var sc: float = rng.randf_range(0.75, 1.35)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(sc, sc * 0.72, sc)), p))
		mm.set_instance_color(i, palette[rng.randi() % palette.size()] as Color)

	mmi.multimesh = mm
	parent.add_child(mmi)
	return mmi


# ==============================================================================
# 18. STAGE 9 CINEMATIC CAMERA DIRECTION: TIME-OF-DAY RADIAL VIGNETTE OVERLAY
# ==============================================================================
static func build_cinematic_vignette_overlay(parent: Node) -> ShaderMaterial:
	var layer := CanvasLayer.new()
	layer.name = "CinematicVignetteLayer"
	layer.layer = 18
	parent.add_child(layer)

	var rect := ColorRect.new()
	rect.name = "VignetteRect"
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color(1.0, 1.0, 1.0, 1.0)

	var sh := Shader.new()
	sh.code = """shader_type canvas_item;

uniform vec4 vignette_color : source_color = vec4(0.10, 0.08, 0.05, 1.0);
uniform float vignette_strength : hint_range(0.0, 0.85) = 0.18;
uniform float vignette_softness : hint_range(0.15, 0.90) = 0.52;
uniform float focus_boost : hint_range(0.0, 0.45) = 0.0;

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * vec2(1.18, 1.05);
	float dist = length(centered);
	float inner_r = max(0.22, 0.56 - focus_boost * 0.35);
	float edge = smoothstep(inner_r, inner_r + vignette_softness, dist);
	float alpha = clamp(edge * (vignette_strength + focus_boost * 0.55), 0.0, 0.78);
	COLOR = vec4(vignette_color.rgb, alpha);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	rect.material = mat
	layer.add_child(rect)
	return mat


static func update_vignette_for_phase(vmat: ShaderMaterial, phase_key: String) -> void:
	if vmat == null:
		return
	match phase_key:
		"dawn":
			vmat.set_shader_parameter("vignette_color", Color(0.15, 0.08, 0.10, 1.0))
			vmat.set_shader_parameter("vignette_strength", 0.26)
			vmat.set_shader_parameter("vignette_softness", 0.54)
		"midday":
			vmat.set_shader_parameter("vignette_color", Color(0.10, 0.08, 0.05, 1.0))
			vmat.set_shader_parameter("vignette_strength", 0.15)
			vmat.set_shader_parameter("vignette_softness", 0.58)
		"afternoon":
			vmat.set_shader_parameter("vignette_color", Color(0.18, 0.09, 0.04, 1.0))
			vmat.set_shader_parameter("vignette_strength", 0.32)
			vmat.set_shader_parameter("vignette_softness", 0.50)
		"night":
			vmat.set_shader_parameter("vignette_color", Color(0.03, 0.05, 0.13, 1.0))
			vmat.set_shader_parameter("vignette_strength", 0.48)
			vmat.set_shader_parameter("vignette_softness", 0.46)


# ==============================================================================
# 19. STAGE 10 ANDROID 60 FPS OPTIMIZATION: VISIBILITY-RANGE LOD & CULLING PASS
# ==============================================================================
static func apply_android_lod_and_culling_pass(world_root: Node3D) -> Array:
	var cullable_particles: Array = []
	if world_root == null:
		return cullable_particles

	var stack: Array = [world_root]
	while not stack.is_empty():
		var node: Node = stack.pop_back() as Node
		if node == null:
			continue
		for child in node.get_children():
			stack.append(child)

		if node is MultiMeshInstance3D:
			var mmi: MultiMeshInstance3D = node as MultiMeshInstance3D
			var nlow: String = mmi.name.to_lower()
			if nlow.contains("wildflower"):
				mmi.visibility_range_end = 44.0
				mmi.visibility_range_end_margin = 4.0
				mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			elif nlow.contains("grass") or nlow.contains("wheat"):
				mmi.visibility_range_end = 58.0
				mmi.visibility_range_end_margin = 5.0
				mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		elif node is MeshInstance3D:
			var mi: MeshInstance3D = node as MeshInstance3D
			var nlow_m: String = mi.name.to_lower()
			if nlow_m.contains("flame") or nlow_m.contains("halo") or nlow_m.contains("pool") or nlow_m.contains("sunbeam") or nlow_m.contains("mist"):
				continue
			if mi.mesh != null:
				var aabb: AABB = mi.mesh.get_aabb()
				var max_dim: float = maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
				if max_dim > 0.01 and max_dim <= 1.15:
					mi.visibility_range_end = 46.0
					mi.visibility_range_end_margin = 4.0
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif node is CPUParticles3D:
			var cp: CPUParticles3D = node as CPUParticles3D
			var nlow_p: String = cp.name.to_lower()
			if not cp.one_shot and not nlow_p.contains("firefl") and not nlow_p.contains("dust") and not nlow_p.contains("footstep"):
				cullable_particles.append(cp)

	return cullable_particles


# ==============================================================================
# 20. SCULPTURAL PERSIAN LOW-POLY WORLD ART DIRECTION PASS (CALIBRATED /PI PBR + NO WHITE BLOWOUT)
# ==============================================================================
static var _sculptural_world_shader: Shader = null
static var _sculptural_foliage_shader: Shader = null

static func _get_sculptural_world_shader() -> Shader:
	if _sculptural_world_shader != null:
		return _sculptural_world_shader
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_back;

uniform vec4 base_color : source_color = vec4(0.68, 0.48, 0.34, 1.0);
uniform vec3 ledge_tint : source_color = vec3(0.80, 0.65, 0.46);
uniform float roughness_val : hint_range(0.45, 1.0) = 0.92;
uniform float facet_contrast : hint_range(0.0, 0.30) = 0.13;
uniform float ground_ao_height : hint_range(0.1, 2.5) = 0.90;
uniform vec3 warm_rim : source_color = vec3(0.95, 0.72, 0.40);
uniform float rim_power : hint_range(0.0, 0.35) = 0.12;

varying vec3 v_world_pos;
varying vec3 v_world_n;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 flat_n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (length(flat_n) > 0.01) {
		NORMAL = flat_n;
	}
	float m1 = sin(v_world_pos.x * 0.42 + v_world_pos.y * 0.24) * cos(v_world_pos.z * 0.38) * 0.5 + 0.5;
	float m2 = sin(v_world_pos.x * 1.65 - v_world_pos.z * 1.45) * 0.5 + 0.5;
	float macro_v = m1 * 0.72 + m2 * 0.28;

	vec3 col = mix(base_color.rgb * (1.0 - facet_contrast * 0.55), base_color.rgb * (1.0 + facet_contrast * 0.40), macro_v);
	float up_mask = smoothstep(0.50, 0.92, v_world_n.y);
	col = mix(col, mix(col, ledge_tint, 0.24), up_mask);
	float g_ao = mix(0.74, 1.0, smoothstep(0.0, ground_ao_height, max(0.0, v_world_pos.y)));
	col *= g_ao;

	ALBEDO = col;
	ROUGHNESS = roughness_val;
	METALLIC = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit_band = smoothstep(-0.04, 0.26, ndl) * ATTENUATION;
	float term = smoothstep(-0.02, 0.14, ndl) * (1.0 - smoothstep(0.14, 0.34, ndl)) * ATTENUATION;
	// Strictly / PI (0.31831) normalized so daylight never clips to white!
	vec3 sun_term = LIGHT_COLOR * 0.31831 * (lit_band * 0.92 + term * vec3(1.0, 0.56, 0.22) * 0.20);
	DIFFUSE_LIGHT += ALBEDO * sun_term;

	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - ndv, 3.4) * smoothstep(0.08, 0.55, ndl) * ATTENUATION * rim_power;
	SPECULAR_LIGHT += warm_rim * rim * 0.31831;
}
"""
	_sculptural_world_shader = sh
	return sh


static func _get_sculptural_foliage_shader() -> Shader:
	if _sculptural_foliage_shader != null:
		return _sculptural_foliage_shader
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled;

uniform vec4 crown_color : source_color = vec4(0.74, 0.50, 0.18, 1.0);
uniform vec4 shade_color : source_color = vec4(0.24, 0.30, 0.14, 1.0);
uniform vec3 backlit_color : source_color = vec3(0.95, 0.66, 0.22);
uniform float wind_strength : hint_range(0.0, 0.25) = 0.07;

varying vec3 v_world_pos;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = sin(TIME * 1.85 + wp.x * 0.45 + wp.z * 0.35) * cos(TIME * 1.2 + wp.y * 0.5);
	VERTEX.x += gust * wind_strength;
	VERTEX.z += gust * wind_strength * 0.65;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	vec3 flat_n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (length(flat_n) > 0.01) {
		NORMAL = flat_n;
	}
	float crown_t = clamp((v_world_pos.y - 2.2) * 0.14, 0.0, 1.0);
	float leaf_v = sin(v_world_pos.x * 2.1 + v_world_pos.y * 1.7) * cos(v_world_pos.z * 1.9) * 0.5 + 0.5;
	ALBEDO = mix(shade_color.rgb, crown_color.rgb, clamp(crown_t * 0.72 + leaf_v * 0.32, 0.0, 1.0));
	ROUGHNESS = 0.90;
	METALLIC = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit_band = smoothstep(-0.14, 0.32, ndl) * ATTENUATION;
	float sss = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 3.2) * ATTENUATION * 0.24;
	DIFFUSE_LIGHT += ALBEDO * (LIGHT_COLOR * 0.31831 * lit_band * 0.92) + backlit_color * sss * 0.31831;
}
"""
	_sculptural_foliage_shader = sh
	return sh


static func apply_sculptural_lowpoly_world_style(world_root: Node3D) -> void:
	if world_root == null:
		return
	var mat_cache: Dictionary = {}
	var sh := _get_sculptural_world_shader()
	var fol_sh := _get_sculptural_foliage_shader()

	var stack: Array = [world_root]
	while not stack.is_empty():
		var node: Node = stack.pop_back() as Node
		if node == null:
			continue
		if node.has_meta("sculptural_glb"):
			continue
		for ch in node.get_children():
			stack.append(ch)
		if not (node is MeshInstance3D):
			continue
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.get_parent() != null and mi.get_parent().name.begins_with("Joint_"):
			continue
		var nlow: String = mi.name.to_lower()
		# Preserve special FX meshes
		if nlow.contains("flame") or nlow.contains("halo") or nlow.contains("pool") or nlow.contains("sunbeam") or nlow.contains("mist") or nlow.contains("ripple") or nlow.contains("window") or nlow.contains("kilim") or nlow.contains("banner") or nlow.contains("shadow"):
			continue

		# Convert faceted foliage clusters (even if they had an older foliage shader) to our golden-autumn backlit shader!
		if nlow.contains("facetedfoliage") or nlow.contains("canopy") or nlow.contains("foliage") or nlow.contains("crown"):
			var fmat: ShaderMaterial = mat_cache.get("fol_gold", null) as ShaderMaterial
			if fmat == null:
				fmat = ShaderMaterial.new()
				fmat.shader = fol_sh
				mat_cache["fol_gold"] = fmat
			mi.material_override = fmat
			continue

		if mi.material_override is ShaderMaterial:
			continue

		var src_mat: StandardMaterial3D = mi.material_override as StandardMaterial3D
		if src_mat == null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
			src_mat = mi.mesh.surface_get_material(0) as StandardMaterial3D
		if src_mat == null:
			continue
		if src_mat.emission_enabled or src_mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue

		# CRITICAL: NEVER strip albedo_texture from textured materials whose albedo_color is Color.WHITE!
		# Keep textured ground/cobble/mudbrick intact (just tone down albedo_color slightly so it never blows out).
		if src_mat.albedo_texture != null:
			src_mat.albedo_color = src_mat.albedo_color * Color(0.84, 0.78, 0.70, 1.0)
			src_mat.roughness = maxf(src_mat.roughness, 0.88)
			continue

		var c: Color = src_mat.albedo_color
		# Guard against any bright/white untextured primitive turning snow-white!
		var lum: float = c.r * 0.299 + c.g * 0.587 + c.b * 0.114
		if lum > 0.78:
			c = Color(0.72, 0.54, 0.38)

		var is_foliage: bool = (c.g > c.r * 1.05 and c.g > c.b * 1.15)
		if is_foliage:
			var f_key: String = "fol_%d" % int(c.g * 10.0)
			var fmat2: ShaderMaterial = mat_cache.get(f_key, null) as ShaderMaterial
			if fmat2 == null:
				fmat2 = ShaderMaterial.new()
				fmat2.shader = fol_sh
				fmat2.set_shader_parameter("crown_color", Color(0.76, 0.52, 0.18, 1.0).lerp(c, 0.20))
				fmat2.set_shader_parameter("shade_color", Color(0.24, 0.30, 0.14, 1.0).lerp(c.darkened(0.35), 0.30))
				mat_cache[f_key] = fmat2
			mi.material_override = fmat2
			continue

		var key_col: Color = c
		var r_val: float = clampf(src_mat.roughness, 0.80, 0.95)
		if c.r > 0.45 and c.g > 0.35 and c.b < 0.55 and (c.r - c.b) > 0.08:
			key_col = c.lerp(Color(0.72, 0.50, 0.34), 0.42)
		elif absf(c.r - c.g) < 0.08 and absf(c.g - c.b) < 0.08 and c.r > 0.35:
			key_col = c.lerp(Color(0.68, 0.58, 0.46), 0.40)

		var cache_key: String = "%d_%d_%d_%d" % [int(key_col.r * 24.0), int(key_col.g * 24.0), int(key_col.b * 24.0), int(r_val * 10.0)]
		var smat: ShaderMaterial = mat_cache.get(cache_key, null) as ShaderMaterial
		if smat == null:
			smat = ShaderMaterial.new()
			smat.shader = sh
			smat.set_shader_parameter("base_color", key_col)
			smat.set_shader_parameter("roughness_val", r_val)
			smat.set_shader_parameter("facet_contrast", 0.13)
			smat.set_shader_parameter("rim_power", 0.12)
			mat_cache[cache_key] = smat
		mi.material_override = smat


# ==============================================================================
# STAGE 2: BULLETPROOF CACHED SCULPTURAL LOW-POLY .GLB LOADER (ANDROID ES 3.0)
# ==============================================================================
static var _glb_packed_cache: Dictionary = {}
static var _glb_failed_paths: Dictionary = {}

static func _set_owner_recursive(node: Node, owner_root: Node) -> void:
	for ch in node.get_children():
		ch.owner = owner_root
		_set_owner_recursive(ch, owner_root)


static func _prepare_sculptural_glb_subtree(root: Node, cast_shadows: bool) -> void:
	root.set_meta("sculptural_glb", true)
	var st: Array = [root]
	while not st.is_empty():
		var n: Node = st.pop_back() as Node
		if n == null:
			continue
		n.set_meta("sculptural_glb", true)
		for ch in n.get_children():
			st.append(ch)
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if mi.mesh != null:
				for s_i in range(mi.mesh.get_surface_count()):
					var sm := mi.mesh.surface_get_material(s_i)
					if sm is StandardMaterial3D:
						var std := sm as StandardMaterial3D
						std.vertex_color_use_as_albedo = true
						std.roughness = maxf(std.roughness, 0.86)
						std.metallic = 0.0
						std.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL


static func instantiate_sculptural_glb(res_path: String, cast_shadows: bool = true) -> Node3D:
	if _glb_failed_paths.has(res_path):
		return null
	var packed: PackedScene = _glb_packed_cache.get(res_path, null) as PackedScene
	if packed == null:
		# Path A: Native Godot imported PackedScene (fastest after editor/APK import)
		if ResourceLoader.exists(res_path):
			var loaded := ResourceLoader.load(res_path)
			if loaded is PackedScene:
				packed = loaded as PackedScene
		# Path B: Runtime GLTFDocument.append_from_buffer fallback (works immediately after FolderSync!)
		if packed == null and FileAccess.file_exists(res_path):
			var bytes: PackedByteArray = FileAccess.get_file_as_bytes(res_path)
			if bytes.size() > 20:
				var doc := GLTFDocument.new()
				var state := GLTFState.new()
				var err: int = doc.append_from_buffer(bytes, "", state)
				if err == OK:
					var gen: Node = doc.generate_scene(state)
					if gen != null:
						_set_owner_recursive(gen, gen)
						var ps := PackedScene.new()
						if ps.pack(gen) == OK:
							packed = ps
						gen.free()
		if packed != null:
			_glb_packed_cache[res_path] = packed
		else:
			_glb_failed_paths[res_path] = true
			return null
	var inst: Node = packed.instantiate()
	if inst is Node3D:
		var n3 := inst as Node3D
		_prepare_sculptural_glb_subtree(n3, cast_shadows)
		return n3
	if inst != null:
		inst.free()
	return null
