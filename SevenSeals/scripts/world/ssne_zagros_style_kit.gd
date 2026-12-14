extends RefCounted
class_name SSNEZagrosStyleKit
## Book I — کیت استایل بصری، اتمسفر سینمایی و امضای هنری روستای چنار (OpenGL ES 3.0 Mobile Safe)
## تکنیک‌های پیاده‌سازی‌شده:
## 1. Colored Shadows & Split-Toning + Aerial Perspective Valley Fog (سایه‌های لاجوردی/بنفش گرم + مه پرسپکتیو هوایی)
## 2. Seasonal Storytelling Particles (ذرات اتمسفریک فصلی: گلبرگ بهار، قاصدک تابستان، برگ‌ریزان چنار پاییز، بلور یخ زمستان)
## 3. Architectural Grounding Contact Skirts (حاشیه نرم اتصال بناها و صخره‌ها به زمین در ۱ Draw Call)
## 4. Stylized Anime/Miniature Fresnel Rim Light (نور لبه ظریف و پویا روی کاراکترها هماهنگ با گاه‌های شبانه‌روز)

static var _rim_mat: ShaderMaterial = null
static var _season_fx: CPUParticles3D = null
static var _season_fx_mat: StandardMaterial3D = null
static var _current_day: int = 196
static var _current_phase: String = "afternoon"


static func _get_or_create_rim_material() -> ShaderMaterial:
	if _rim_mat != null:
		return _rim_mat
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, unshaded;

uniform vec3 rim_color : source_color = vec3(1.0, 0.78, 0.42);
uniform float rim_power = 3.2;
uniform float rim_intensity = 0.36;

void fragment() {
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, rim_power);
	// Bias rim slightly upward so it catches sky/sun light naturally
	float up_bias = clamp(NORMAL.y * 0.5 + 0.65, 0.2, 1.0);
	float a = fresnel * up_bias * rim_intensity;
	ALBEDO = rim_color * a;
	ALPHA = clamp(a, 0.0, 0.75);
}
"""
	_rim_mat = ShaderMaterial.new()
	_rim_mat.shader = sh
	return _rim_mat


## 1. Apply Stylized Fresnel Rim Light to Hero & Living Villagers (Clean anime silhouette separation)
static func apply_character_rim_style(root_node: Node) -> void:
	if root_node == null or not is_instance_valid(root_node):
		return
	var rim := _get_or_create_rim_material()
	var stack: Array = [root_node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back() as Node
		if cur is MeshInstance3D:
			var mi: MeshInstance3D = cur as MeshInstance3D
			var mat: Material = mi.material_override
			if mat == null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
				mat = mi.get_active_material(0)
			if mat is StandardMaterial3D:
				var sm: StandardMaterial3D = mat as StandardMaterial3D
				if sm.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
					if sm.next_pass == null:
						sm.next_pass = rim
		for ch in cur.get_children():
			stack.append(ch)


## 2. Architectural Grounding Contact Skirts (1 Draw Call MultiMesh softening building-to-ground seams)
static func build_architectural_grounding(world_root: Node3D, zone_world_pos: Dictionary) -> void:
	var xforms: Array = []
	for k in zone_world_pos.keys():
		var ks: String = str(k)
		if ks.begins_with("AGR-") or ks == "FOREST" or ks == "C01" or ks == "C02":
			continue
		var bp: Vector3 = zone_world_pos[k] as Vector3
		var rad: float = 4.8 if ks.begins_with("W") else 4.2
		if ks == "L01":
			rad = 3.6
		var xf := Transform3D(Basis().scaled(Vector3(rad, 1.0, rad)), Vector3(bp.x, 0.018, bp.z))
		xforms.append(xf)

	if xforms.is_empty():
		return

	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float alpha = smoothstep(1.0, 0.25, r) * 0.34;
	ALBEDO = vec3(0.08, 0.07, 0.05);
	ALPHA = alpha;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh

	var pm := PlaneMesh.new()
	pm.size = Vector2(2.0, 2.0)

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "ArchitecturalGroundingSkirts"
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = xforms.size()
	mm.mesh = pm
	for i in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i] as Transform3D)
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(mmi)


## 3. Seasonal Storytelling Particles (Ghost of Tsushima style, follows player smoothly)
static func setup_seasonal_particles(player_node: Node3D, day_of_year: int) -> void:
	if player_node == null or not is_instance_valid(player_node):
		return
	if _season_fx != null and is_instance_valid(_season_fx):
		_season_fx.queue_free()
		_season_fx = null

	var cp := CPUParticles3D.new()
	cp.name = "SeasonalStorytellingFX"
	cp.amount = 48
	cp.lifetime = 5.5
	cp.preprocess = 2.0
	cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	cp.emission_box_extents = Vector3(16.0, 4.5, 16.0)
	cp.direction = Vector3(0.85, -0.35, 0.45).normalized()
	cp.spread = 28.0
	cp.gravity = Vector3(0.35, -0.45, 0.18)
	cp.initial_velocity_min = 0.7
	cp.initial_velocity_max = 1.6
	cp.angular_velocity_min = -95.0
	cp.angular_velocity_max = 95.0
	cp.scale_amount_min = 0.65
	cp.scale_amount_max = 1.35

	var pm := QuadMesh.new()
	pm.size = Vector2(0.16, 0.11)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.95, 0.56, 0.18, 0.88)
	pm.material = mat
	cp.mesh = pm
	cp.position = Vector3(0.0, 5.2, 0.0)
	cp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	player_node.add_child(cp)
	_season_fx = cp
	_season_fx_mat = mat
	apply_day_of_year(day_of_year)


static func apply_day_of_year(day_of_year: int) -> void:
	_current_day = clampi(day_of_year, 1, 365)
	if _season_fx == null or not is_instance_valid(_season_fx) or _season_fx_mat == null:
		return

	if _current_day <= 90:
		# بهار: گلبرگ‌های صورتی و سفید انار و نسترن
		_season_fx_mat.albedo_color = Color(0.98, 0.76, 0.82, 0.86)
		_season_fx.gravity = Vector3(0.38, -0.32, 0.22)
		_season_fx.amount = 48
	elif _current_day <= 180:
		# تابستان: قاصدک و ذرات طلایی معلق در آفتاب
		_season_fx_mat.albedo_color = Color(1.0, 0.94, 0.68, 0.68)
		_season_fx.gravity = Vector3(0.22, 0.04, 0.14)
		_season_fx.amount = 36
	elif _current_day <= 270:
		# پاییز: برگ‌ریزان نارنجی و طلایی درخت چنار
		_season_fx_mat.albedo_color = Color(0.92, 0.48, 0.14, 0.90)
		_season_fx.gravity = Vector3(0.45, -0.58, 0.25)
		_season_fx.amount = 54
	else:
		# زمستان: بلورهای ریز یخ و مه سرد کوهستان
		_season_fx_mat.albedo_color = Color(0.88, 0.94, 1.0, 0.72)
		_season_fx.gravity = Vector3(0.30, -0.40, 0.16)
		_season_fx.amount = 42


## 4. Colored Shadows (Split-Toning) + Aerial Perspective Fog + Rim Light Sync per Time Phase
static func apply_time_phase(world_env: WorldEnvironment, phase_key: String) -> void:
	_current_phase = phase_key
	var rim := _get_or_create_rim_material()

	var amb_col := Color(0.30, 0.36, 0.52)
	var fog_col := Color(0.76, 0.66, 0.54)
	var fog_dens: float = 0.0042
	var rim_col := Color(1.0, 0.76, 0.40)
	var rim_int: float = 0.38

	match phase_key:
		"dawn":
			amb_col = Color(0.26, 0.34, 0.52) # Lapis-turquoise morning shadows
			fog_col = Color(0.78, 0.68, 0.62)
			fog_dens = 0.0052
			rim_col = Color(1.0, 0.80, 0.56)
			rim_int = 0.42
		"midday":
			amb_col = Color(0.32, 0.40, 0.56) # Crisp sky-blue shadows
			fog_col = Color(0.76, 0.80, 0.82)
			fog_dens = 0.0032
			rim_col = Color(1.0, 0.96, 0.84)
			rim_int = 0.28
		"afternoon":
			amb_col = Color(0.36, 0.26, 0.44) # Warm Persian plum-lapis shadows vs saffron sun
			fog_col = Color(0.84, 0.64, 0.44)
			fog_dens = 0.0046
			rim_col = Color(1.0, 0.70, 0.32)
			rim_int = 0.48
		"night":
			amb_col = Color(0.10, 0.15, 0.28) # Deep Persian midnight lapis
			fog_col = Color(0.08, 0.11, 0.20)
			fog_dens = 0.0058
			rim_col = Color(0.46, 0.64, 0.98) # Cool moonlight rim
			rim_int = 0.40

	rim.set_shader_parameter("rim_color", rim_col)
	rim.set_shader_parameter("rim_intensity", rim_int)

	if world_env != null and is_instance_valid(world_env) and world_env.environment != null:
		var env: Environment = world_env.environment
		env.ambient_light_color = amb_col
		env.ambient_light_sky_contribution = 0.38
		env.fog_enabled = true
		env.fog_light_color = fog_col
		env.fog_density = fog_dens
		env.fog_sky_affect = 0.35
