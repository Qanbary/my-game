extends RefCounted
class_name SSNEZagrosArchPresentationKit
## Book I — مرحله ۷ (ارتقای معماری به استایل خالص و آماده ارائه):
## OpenGL ES 3.0 Mobile Safe — Pure Painterly-Sculptural Persian Vernacular Style
## شامل:
## 1. شیدر خالص کاهگل زاگرسی (دانه کاه، تغییر رنگ دست‌ساز، سایه پای دیوار AO و نور لبه گرم)
## 2. شیدر چوب بلوط تراش‌خورده (رگه‌های چوب گرم برای ایوان‌ها، ناودان‌ها، تیرچه‌ها و درها)
## 3. شیدر پنجره‌های مشبک/ارسی (در روز قاب چوبی با بازتاب ملایم، در غروب و شب نور گرم شمعی از پشت مشبک)
## 4. جزئیات معماری بومی روی تمام بناها: ناودان‌های چوبی بام، دودکش‌های سفالی-کاهگلی، کنسول‌های چوبی و سردرهای طاق‌دار

const TERRACE_TERRAIN = preload("res://scripts/world/ssne_zagros_terrace_terrain.gd")

static var _window_mats: Array = []
static var _kahgel_mats: Array = []
static var _sim_t: float = 0.0


## 1. Pure-Style Kahgel (کاهگل دست‌ساز ایرانی) Shader — ES 3.0 Safe
static func make_kahgel_shader(base_col: Color = Color(0.83, 0.70, 0.50), sun_warmth: float = 0.14) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 kahgel_base : source_color = vec3(0.83, 0.70, 0.50);
uniform vec3 kahgel_shadow : source_color = vec3(0.56, 0.43, 0.30);
uniform vec3 straw_col : source_color = vec3(0.94, 0.85, 0.62);
uniform float sun_warmth = 0.14;
uniform float wetness = 0.0;

varying vec3 v_wpos;
varying vec3 v_lpos;
varying vec3 v_wnorm;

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
	v_lpos = VERTEX;
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv_p = (abs(v_wnorm.x) > 0.65) ? v_wpos.zy : v_wpos.xy;
	if (v_wnorm.y > 0.72) {
		uv_p = v_wpos.xz;
	}

	// Broad hand-plastered plaster tonal undulation
	float plaster = vnoise(uv_p * 0.55) * 0.65 + vnoise(uv_p * 1.8) * 0.35;
	// Fine golden straw flecks embedded in mudbrick
	float straw = step(0.88, hash21(floor(uv_p * 16.0)));

	// Soft vertical grounding AO (richer/darker near ground, sun-kissed at parapet)
	float h_grad = clamp((v_lpos.y + 1.8) * 0.28, 0.0, 1.0);
	vec3 col = mix(kahgel_shadow, kahgel_base, 0.38 + 0.62 * h_grad);
	col *= (0.91 + 0.17 * plaster);
	col = mix(col, straw_col, straw * 0.28);

	// Warm sunlit top-face boost for clean architectural readability
	if (v_wnorm.y > 0.55) {
		col = mix(col, straw_col, sun_warmth);
	}

	col *= mix(1.0, 0.66, wetness);

	ALBEDO = col;
	ROUGHNESS = mix(0.93, 0.45, wetness);
	SPECULAR = mix(0.18, 0.52, wetness);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("kahgel_base", base_col)
	m.set_shader_parameter("kahgel_shadow", base_col * Color(0.68, 0.62, 0.58))
	m.set_shader_parameter("sun_warmth", sun_warmth)
	_kahgel_mats.append(m)
	return m


## 2. Hand-Hewn Zagros Oak Timber Shader (چوب بلوط تراش‌خورده) — ES 3.0 Safe
static func make_timber_shader(base_col: Color = Color(0.38, 0.25, 0.15)) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 wood_a : source_color = vec3(0.38, 0.25, 0.15);
uniform vec3 wood_b : source_color = vec3(0.24, 0.15, 0.09);

varying vec3 v_wpos;

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float grain = sin((v_wpos.x * 9.0 + v_wpos.z * 9.0) + sin(v_wpos.y * 4.0) * 1.6) * 0.5 + 0.5;
	float plank = sin(v_wpos.y * 14.0) * 0.5 + 0.5;
	vec3 col = mix(wood_b, wood_a, grain * 0.72 + plank * 0.28);
	ALBEDO = col;
	ROUGHNESS = 0.84;
	SPECULAR = 0.28;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("wood_a", base_col)
	m.set_shader_parameter("wood_b", base_col * 0.62)
	return m


## 3. Traditional Persian Latticed Orosi Window Shader (پنجره مشبک با نور گرم شبانه) — ES 3.0 Safe
static func make_orosi_window_shader() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 frame_col : source_color = vec3(0.26, 0.17, 0.11);
uniform vec3 glass_day : source_color = vec3(0.16, 0.22, 0.26);
uniform vec3 glass_night : source_color = vec3(1.0, 0.72, 0.30);
uniform float night_glow = 0.0;

void fragment() {
	// Traditional 2x3 wooden mullion lattice grid
	vec2 g = fract(UV * vec2(2.0, 3.0));
	float bar_x = step(g.x, 0.14) + step(0.86, g.x);
	float bar_y = step(g.y, 0.12) + step(0.88, g.y);
	float lattice = clamp(bar_x + bar_y, 0.0, 1.0);

	vec3 pane_col = mix(glass_day, glass_night, night_glow * 0.85);
	ALBEDO = mix(pane_col, frame_col, lattice);
	ROUGHNESS = mix(0.24, 0.88, lattice);
	EMISSION = glass_night * (1.0 - lattice) * night_glow * 1.9;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("night_glow", 0.0)
	_window_mats.append(m)
	return m


## 4. Dry-Stone Plinth Shader for Building Foundations — ES 3.0 Safe
static func make_stone_plinth_shader() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 stone_a : source_color = vec3(0.58, 0.52, 0.43);
uniform vec3 stone_b : source_color = vec3(0.42, 0.37, 0.31);
uniform vec3 mortar : source_color = vec3(0.22, 0.19, 0.15);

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
	vec2 uv = (abs(v_wnorm.x) > 0.65) ? v_wpos.zy : v_wpos.xy;
	float row = floor(uv.y * 2.5);
	float rf = fract(uv.y * 2.5);
	float col_id = floor(uv.x * 1.3 + mod(row, 2.0) * 0.5);
	float cf = fract(uv.x * 1.3 + mod(row, 2.0) * 0.5);
	float mask = smoothstep(0.04, 0.12, cf) * smoothstep(0.04, 0.12, 1.0 - cf) * smoothstep(0.06, 0.16, rf) * smoothstep(0.06, 0.16, 1.0 - rf);
	vec3 sc = mix(stone_b, stone_a, hash21(vec2(col_id, row)));
	ALBEDO = mix(mortar, sc, mask);
	ROUGHNESS = 0.92;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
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


## 5. Presentation-Grade Vernacular Detailing Pass on Main Buildings
## Adds: Wooden Rain-Spouts (ناودان), Terracotta-Capped Chimneys, Stepped Arched Portals & Cozy Orosi Windows
static func build_presentation_arch_details(world_root: Node3D, zone_world_pos: Dictionary, building_info: Dictionary) -> Node3D:
	var container := Node3D.new()
	container.name = "ZagrosArchPresentationDetails3D"
	world_root.add_child(container)

	var kahgel_m := make_kahgel_shader(Color(0.84, 0.71, 0.51), 0.16)
	var kahgel_trim := make_kahgel_shader(Color(0.88, 0.78, 0.58), 0.20)
	var timber_m := make_timber_shader(Color(0.36, 0.24, 0.14))
	var clay_m := make_kahgel_shader(Color(0.74, 0.42, 0.26), 0.08)
	var orosi_m := make_orosi_window_shader()

	for bid_var in zone_world_pos.keys():
		var bid: String = str(bid_var)
		if bid.begins_with("AGR-") or bid == "FOREST" or bid == "C01" or bid == "L01":
			continue
		var wpos: Vector3 = zone_world_pos[bid] as Vector3
		var binfo: Dictionary = building_info.get(bid, {}) as Dictionary
		var bw: float = clampf(float(binfo.get("w", 9.0)), 6.5, 18.0)
		var bd: float = clampf(float(binfo.get("h", 8.0)), 6.0, 14.0)
		var roof_h: float = 4.2 if (bid in ["H02", "H03", "H12", "C02"]) else 3.65

		var broot := Node3D.new()
		broot.name = "ArchPolish_" + bid
		broot.position = wpos
		container.add_child(broot)

		# A) Iconic Iranian Wooden Rain-Spouts (ناودان چوبی) projecting from southern & eastern roof parapets
		for nx in [-bw * 0.30, bw * 0.30]:
			_add_box(broot, Vector3(nx, roof_h - 0.10, bd * 0.5 + 0.42), Vector3(0.18, 0.14, 0.95), timber_m, 0.0, 8.0)

		# B) Sculpted Mudbrick Chimney Stack with Terracotta Flue Pot on Residential & Bakery Roofs
		if bid.begins_with("H") or bid in ["W03", "W04", "W05", "C02"]:
			var ch_pos := Vector3(bw * 0.24, roof_h + 0.55, -bd * 0.22)
			_add_box(broot, ch_pos, Vector3(0.72, 1.15, 0.72), kahgel_m)
			_add_box(broot, ch_pos + Vector3(0.0, 0.62, 0.0), Vector3(0.84, 0.14, 0.84), kahgel_trim)
			_add_cyl(broot, ch_pos + Vector3(0.0, 0.84, 0.0), 0.18, 0.22, 0.36, clay_m, 7)

		# C) Stepped Persian Entrance Portal (سردر خشتی برجسته) & Warm Orosi Windows on Key Landmarks
		if bid in ["C02", "H01", "H02", "H03", "H12", "W03", "W11"]:
			var pz: float = bd * 0.5 + 0.18
			# Flanking stepped mudbrick portal pilasters + lintel crown
			_add_box(broot, Vector3(-1.35, 1.55, pz), Vector3(0.46, 3.1, 0.42), kahgel_trim)
			_add_box(broot, Vector3(1.35, 1.55, pz), Vector3(0.46, 3.1, 0.42), kahgel_trim)
			_add_box(broot, Vector3(0.0, 3.15, pz), Vector3(3.25, 0.52, 0.48), kahgel_trim)
			# Carved oak lintel beam & decorative wooden corbels
			_add_box(broot, Vector3(0.0, 2.75, pz + 0.14), Vector3(2.85, 0.18, 0.24), timber_m)
			for cx in [-1.05, 1.05]:
				_add_box(broot, Vector3(cx, 2.52, pz + 0.16), Vector3(0.18, 0.34, 0.26), timber_m, 0.0, -25.0)
			# Twin glowing Orosi lattice windows flanking the portal
			for wx in [-bw * 0.32, bw * 0.32]:
				_add_box(broot, Vector3(wx, 2.15, bd * 0.5 + 0.06), Vector3(1.12, 1.32, 0.12), timber_m)
				_add_box(broot, Vector3(wx, 2.15, bd * 0.5 + 0.12), Vector3(0.92, 1.12, 0.05), orosi_m)

	return container


static func update_night(night_factor: float, sim_t: float) -> void:
	_sim_t = sim_t
	var flk: float = 0.92 + 0.08 * sin(sim_t * 4.2)
	var glow: float = clampf(night_factor * flk, 0.0, 1.0)
	for wm in _window_mats:
		if wm is ShaderMaterial:
			(wm as ShaderMaterial).set_shader_parameter("night_glow", glow)


static func set_weather_mode(mode: String) -> void:
	var w: float = 0.78 if mode == "rain" else 0.0
	for km in _kahgel_mats:
		if km is ShaderMaterial:
			(km as ShaderMaterial).set_shader_parameter("wetness", w)
