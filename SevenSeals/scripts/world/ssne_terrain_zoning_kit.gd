extends RefCounted
class_name SSNETerrainZoningKit
## Book I — موتور زون‌بندی ۸گانه، خطوط تراز ارتفاعی و پالت رنگی گرم زاگرس (نسخه Master Plan v3 / ES 3.0 Safe)
## هماهنگ کامل با پلان بزرگ‌شده ۲۲۰×۱۸۰ (زمین ۲۶۰×۲۲۰ متر) و الهام‌گرفته از رنگ‌بندی گرم آبرنگی تصویر مصوب:
## 1. پخت خودکار Splatmap مستقیم از روی JSON پلان (رودخانه، جاده شاهی، کوچه‌ها، میدان، کاروانسرا و محله‌ها)
## 2. پالت رنگی گرم و نقاشی‌شده: سنگ‌فرش عاجی-کرم، خاک اُخرایی، باغ‌های سبز زیتونی، گندمزار طلایی و کرانه فیروزه‌ای-سنگی
## 3. نمای زون‌بندی + خطوط تراز ارتفاعی (Elevation Contours هر ۲ متر) برای بررسی دقیق کدهای ارتفاعی EL-0 تا EL-6
## 4. تغییر فصلی پیوسته ۳۶۵روزه + خیس‌شدگی باران، گودال آب و موج قطرات باران + سایه ابرهای متحرک

const PLAN_CENTER_X: float = 110.0
const PLAN_CENTER_Y: float = 90.0
const SCALE_XY: float = 1.0
const TERRAIN_W: float = 260.0
const TERRAIN_D: float = 220.0
const SPLAT_RES: int = 256

const ZONING_LEGEND_FA: Array = [
	["۱. جاده اصلی ورودی و خروجی (راه شاهی)", Color(0.88, 0.50, 0.22)],
	["۲. کوچه‌های پلکانی و دسترسی‌های محلی", Color(0.94, 0.78, 0.34)],
	["۳. میدان چنار و کاروانسرای بزرگ (سنگ‌فرش)", Color(0.86, 0.80, 0.68)],
	["۴. بافت مسکونی پلکانی و حیاط-بام‌ها", Color(0.78, 0.44, 0.30)],
	["۵. باغ‌های انار و گندمزارهای پلکانی", Color(0.28, 0.70, 0.34)],
	["۶. مراتع و دشت‌های باز زاگرس", Color(0.58, 0.68, 0.28)],
	["۷. حریم رودخانه، نهر آسیاب و قنات", Color(0.20, 0.66, 0.80)],
	["۸. تپه‌ها و دامنه‌های صخره‌ای زاگرس", Color(0.58, 0.54, 0.50)],
]

static var _terrain_mat: ShaderMaterial = null
static var _zoning_overlay: bool = false
static var _current_day: int = 196
static var _current_weather: String = "clear"


static func _plan_to_uv(px: float, py: float) -> Vector2:
	var wx: float = (px - PLAN_CENTER_X) * SCALE_XY
	var wz: float = -(py - PLAN_CENTER_Y) * SCALE_XY
	return Vector2((wx / TERRAIN_W) + 0.5, (wz / TERRAIN_D) + 0.5)


static func _world_to_uv(wpos: Vector3) -> Vector2:
	return Vector2((wpos.x / TERRAIN_W) + 0.5, (wpos.z / TERRAIN_D) + 0.5)


static func _dist_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var l2: float = ab.length_squared()
	if l2 < 0.000001:
		return p.distance_to(a)
	var t: float = clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func _hash2(x: float, y: float) -> float:
	var n: float = sin(x * 127.1 + y * 311.7) * 43758.5453
	return n - floor(n)


static func _pts_to_uvs(pts: Array) -> Array:
	var out: Array = []
	for pt_var in pts:
		var arr: Array = pt_var as Array
		if arr.size() >= 2:
			out.append(_plan_to_uv(float(arr[0]), float(arr[1])))
	return out


static func _bake_splatmaps(plan_data: Dictionary, zone_world_pos: Dictionary) -> Array:
	var img_a := Image.create(SPLAT_RES, SPLAT_RES, false, Image.FORMAT_RGBA8)
	var img_b := Image.create(SPLAT_RES, SPLAT_RES, false, Image.FORMAT_RGBA8)

	var uv_c01: Vector2 = _plan_to_uv(110.0, 90.0)
	var uv_c02: Vector2 = _plan_to_uv(144.0, 92.0)
	var uv_orchard: Vector2 = _plan_to_uv(112.0, 52.0)
	var uv_wheat_s: Vector2 = _plan_to_uv(132.0, 24.0)
	var uv_wheat_w: Vector2 = _plan_to_uv(32.0, 34.0)

	# Extract river polyline from JSON (with safe fallback)
	var river_pts: Array = []
	var ws: Dictionary = plan_data.get("water_systems", {})
	if ws.has("mountain_river"):
		river_pts = _pts_to_uvs(ws["mountain_river"].get("points", []))
	if river_pts.size() < 2:
		river_pts = [
			_plan_to_uv(48, 178), _plan_to_uv(56, 152), _plan_to_uv(64, 126),
			_plan_to_uv(62, 100), _plan_to_uv(56, 74), _plan_to_uv(64, 48),
			_plan_to_uv(74, 24), _plan_to_uv(84, 2)
		]

	# Extract main roads and secondary alleys from JSON
	var main_road_polylines: Array = []
	var alley_polylines: Array = []
	var roads_arr: Array = plan_data.get("roads_and_alleys", [])
	for r_var in roads_arr:
		var r: Dictionary = r_var as Dictionary
		var rtype: String = str(r.get("type", ""))
		var uvs: Array = _pts_to_uvs(r.get("points", []))
		if uvs.size() >= 2:
			if rtype == "cobble_main":
				main_road_polylines.append(uvs)
			else:
				alley_polylines.append(uvs)
	if main_road_polylines.is_empty():
		main_road_polylines.append([_plan_to_uv(216, 86), _plan_to_uv(150, 90), _plan_to_uv(110, 90), _plan_to_uv(60, 88), _plan_to_uv(12, 98)])

	var bldg_uvs: Array = []
	for k in zone_world_pos.keys():
		var ks: String = str(k)
		if ks.begins_with("AGR-") or ks == "FOREST":
			continue
		var buv: Vector2 = _world_to_uv(zone_world_pos[k] as Vector3)
		bldg_uvs.append(buv)

	for iy in range(SPLAT_RES):
		var v: float = (float(iy) + 0.5) / float(SPLAT_RES)
		for ix in range(SPLAT_RES):
			var u: float = (float(ix) + 0.5) / float(SPLAT_RES)
			var p := Vector2(u, v)
			var jitter: float = (_hash2(float(ix) * 0.13, float(iy) * 0.13) - 0.5) * 0.010

			var w_road: float = 0.0
			var w_alley: float = 0.0
			var w_plaza: float = 0.0
			var w_res: float = 0.0
			var w_farm: float = 0.0
			var w_meadow: float = 0.35
			var w_river: float = 0.0
			var w_slope: float = 0.0

			# Outer mountain slopes & northern rocky crest
			if v < 0.20:
				w_slope = clampf((0.20 - v + jitter) / 0.12, 0.0, 1.0) * 1.4
			var edge_d: float = maxf(absf(u - 0.5) * 1.92, absf(v - 0.5) * 1.92)
			if edge_d > 0.80:
				w_slope = maxf(w_slope, clampf((edge_d - 0.80) / 0.14, 0.0, 1.0))

			# Winding Mountain River corridor
			var min_rv: float = 99.0
			for ri in range(river_pts.size() - 1):
				min_rv = minf(min_rv, _dist_to_segment(p, river_pts[ri] as Vector2, river_pts[ri + 1] as Vector2))
			if min_rv < 0.048:
				w_river = clampf((0.048 - min_rv + jitter * 0.5) / 0.022, 0.0, 1.0) * 2.1

			# Terraced Orchards & Golden Wheat Fields (South & SW valley like Image 2)
			var d_orch: float = Vector2((p.x - uv_orchard.x) * 0.80, (p.y - uv_orchard.y) * 1.25).length()
			if d_orch < 0.11:
				w_farm = maxf(w_farm, clampf((0.11 - d_orch + jitter) / 0.032, 0.0, 1.0) * 1.35)
			var d_ws: float = Vector2((p.x - uv_wheat_s.x) * 0.58, (p.y - uv_wheat_s.y) * 1.15).length()
			if d_ws < 0.13:
				w_farm = maxf(w_farm, clampf((0.13 - d_ws + jitter) / 0.036, 0.0, 1.0) * 1.40)
			var d_ww: float = Vector2((p.x - uv_wheat_w.x) * 0.85, (p.y - uv_wheat_w.y) * 1.10).length()
			if d_ww < 0.10:
				w_farm = maxf(w_farm, clampf((0.10 - d_ww + jitter) / 0.032, 0.0, 1.0) * 1.35)

			# Terraced Residential & Workshop Courtyards
			for buv_var in bldg_uvs:
				var db: float = p.distance_to(buv_var as Vector2)
				if db < 0.044:
					w_res = maxf(w_res, clampf((0.044 - db + jitter * 0.4) / 0.020, 0.0, 1.0) * 1.45)

			# Stepped Stone Alleys & Secondary Paths
			var min_al: float = 99.0
			for pl_var in alley_polylines:
				var pl: Array = pl_var as Array
				for si in range(pl.size() - 1):
					min_al = minf(min_al, _dist_to_segment(p, pl[si] as Vector2, pl[si + 1] as Vector2))
			if min_al < 0.017:
				w_alley = clampf((0.017 - min_al + jitter * 0.3) / 0.008, 0.0, 1.0) * 1.85

			# Civic Cobblestone Heart: Central Chenar Square (C01) + Grand Caravanserai (C02)
			var d_c01: float = p.distance_to(uv_c01)
			if d_c01 < 0.072:
				w_plaza = maxf(w_plaza, clampf((0.072 - d_c01 + jitter * 0.35) / 0.018, 0.0, 1.0) * 2.4)
			var d_c02: float = p.distance_to(uv_c02)
			if d_c02 < 0.068:
				w_plaza = maxf(w_plaza, clampf((0.068 - d_c02 + jitter * 0.35) / 0.018, 0.0, 1.0) * 2.3)

			# Main Royal Road & Bridge Approaches
			var min_rd: float = 99.0
			for mpl_var in main_road_polylines:
				var mpl: Array = mpl_var as Array
				for mi in range(mpl.size() - 1):
					min_rd = minf(min_rd, _dist_to_segment(p, mpl[mi] as Vector2, mpl[mi + 1] as Vector2))
			if min_rd < 0.024:
				w_road = clampf((0.024 - min_rd + jitter * 0.3) / 0.010, 0.0, 1.0) * 2.6

			var total: float = w_road + w_alley + w_plaza + w_res + w_farm + w_meadow + w_river + w_slope
			if total < 0.001:
				w_meadow = 1.0
				total = 1.0
			img_a.set_pixel(ix, iy, Color(w_road / total, w_alley / total, w_plaza / total, w_res / total))
			img_b.set_pixel(ix, iy, Color(w_farm / total, w_meadow / total, w_river / total, w_slope / total))

	var tex_a := ImageTexture.create_from_image(img_a)
	var tex_b := ImageTexture.create_from_image(img_b)
	return [tex_a, tex_b]


static func build_masterplan_terrain_material(plan_data: Dictionary, zone_world_pos: Dictionary) -> ShaderMaterial:
	var splats: Array = _bake_splatmaps(plan_data, zone_world_pos)
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D splat_a : filter_linear, repeat_disable;
uniform sampler2D splat_b : filter_linear, repeat_disable;
uniform float zoning_overlay = 0.0;
uniform vec3 meadow_season_col : source_color = vec3(0.62, 0.56, 0.28);
uniform vec3 farm_season_col : source_color = vec3(0.56, 0.52, 0.24);
uniform float wetness = 0.0;
uniform float puddle_level = 0.0;
uniform float rain_ripples = 0.0;
uniform float snow_amount = 0.0;
uniform float cloud_shadow_strength = 0.20;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p *= 2.04;
		a *= 0.5;
	}
	return v;
}

float compute_rain_ripples(vec2 wp, float t) {
	vec2 cell = floor(wp * 0.85);
	vec2 f = fract(wp * 0.85) - 0.5;
	float rnd = hash21(cell);
	float phase = fract(t * 1.15 + rnd);
	vec2 center = (vec2(hash21(cell + 1.7), hash21(cell + 9.2)) - 0.5) * 0.45;
	float d = length(f - center);
	float ring = sin((d - phase * 0.48) * 38.0) * exp(-d * 7.0) * (1.0 - phase);
	return ring * smoothstep(0.02, 0.12, phase);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv_map = vec2((v_world_pos.x / 260.0) + 0.5, (v_world_pos.z / 220.0) + 0.5);
	vec4 sa = texture(splat_a, uv_map);
	vec4 sb = texture(splat_b, uv_map);

	float w_road   = sa.r;
	float w_alley  = sa.g;
	float w_plaza  = sa.b;
	float w_res    = sa.a;
	float w_farm   = sb.r;
	float w_meadow = sb.g;
	float w_river  = sb.b;
	float w_slope  = sb.a;

	if (zoning_overlay > 0.5) {
		vec3 zcol =
			w_road   * vec3(0.88, 0.50, 0.22) +
			w_alley  * vec3(0.94, 0.78, 0.34) +
			w_plaza  * vec3(0.86, 0.80, 0.68) +
			w_res    * vec3(0.78, 0.44, 0.30) +
			w_farm   * vec3(0.28, 0.70, 0.34) +
			w_meadow * vec3(0.58, 0.68, 0.28) +
			w_river  * vec3(0.20, 0.66, 0.80) +
			w_slope  * vec3(0.58, 0.54, 0.50);
		// Crisp Elevation Contour Lines every 2.0m (visualizes EL-0 .. EL-6!)
		float contour = smoothstep(0.92, 0.98, fract(v_world_pos.y * 0.5));
		float grid = step(0.97, fract(v_world_pos.x * 0.20)) + step(0.97, fract(v_world_pos.z * 0.20));
		zcol = mix(zcol, vec3(1.0, 0.96, 0.86), clamp(grid * 0.18 + contour * 0.65, 0.0, 0.85));
		ALBEDO = zcol;
		ROUGHNESS = 0.88;
	} else {
		vec2 wp = v_world_pos.xz;
		float n_macro = fbm(wp * 0.065);
		float n_detail = vnoise(wp * 0.92);
		float n_micro = vnoise(wp * 3.6);

		// 1. Main Royal Road (warm ochre compacted gravel + cart tracks)
		float rut = sin(wp.y * 1.45 + n_macro * 2.2) * 0.5 + 0.5;
		vec3 c_road = mix(vec3(0.64, 0.52, 0.36), vec3(0.78, 0.65, 0.46), n_detail) * mix(0.88, 1.05, rut);

		// 2. Stepped Alleys & Paths (warm packed clay & stone treads)
		vec3 c_alley = mix(vec3(0.66, 0.55, 0.39), vec3(0.79, 0.68, 0.50), n_micro);

		// 3. Cobblestone Plazas — Warm Ivory-Limestone Paving (Image 2 style)
		vec2 slab_uv = wp * 0.68;
		vec2 slab_f = fract(slab_uv);
		float joint = smoothstep(0.04, 0.11, slab_f.x) * smoothstep(0.04, 0.11, slab_f.y)
			* smoothstep(0.04, 0.11, 1.0 - slab_f.x) * smoothstep(0.04, 0.11, 1.0 - slab_f.y);
		float slab_var = hash21(floor(slab_uv));
		vec3 c_plaza = mix(vec3(0.42, 0.36, 0.28), mix(vec3(0.74, 0.68, 0.56), vec3(0.85, 0.79, 0.66), slab_var), joint);

		// 4. Terraced Residential Courtyards
		vec3 c_res = mix(vec3(0.68, 0.56, 0.40), vec3(0.78, 0.66, 0.48), n_detail);

		// 5. Terraced Orchards & Golden Wheat Patchwork (Image 2 terraced fields)
		float strip_id = floor((wp.x * 0.075 + wp.y * 0.035));
		float strip_var = hash21(vec2(strip_id, 4.2));
		float furrow = sin(wp.x * 1.75 + n_macro * 1.4) * 0.5 + 0.5;
		vec3 field_tint = mix(farm_season_col, vec3(0.82, 0.68, 0.32), strip_var * 0.55);
		vec3 c_farm = field_tint * mix(0.86, 1.10, furrow);

		// 6. Open Zagros Foothill Meadows (warm olive-gold watercolor blend)
		vec3 c_meadow = meadow_season_col * mix(0.84, 1.14, n_macro) * mix(0.95, 1.05, n_micro);

		// 7. Riverbanks (wet mossy pebbles & cool slate silt)
		vec3 c_river = mix(vec3(0.28, 0.36, 0.28), vec3(0.48, 0.46, 0.39), n_micro);

		// 8. Mountain Slopes (warm stratified Zagros karst limestone)
		float strata = sin(v_world_pos.y * 0.75 + n_macro * 3.5) * 0.5 + 0.5;
		vec3 c_slope = mix(vec3(0.54, 0.48, 0.40), vec3(0.74, 0.66, 0.54), mix(n_detail, strata, 0.50));

		vec3 base_albedo =
			w_road * c_road + w_alley * c_alley + w_plaza * c_plaza + w_res * c_res +
			w_farm * c_farm + w_meadow * c_meadow + w_river * c_river + w_slope * c_slope;

		float base_rough =
			w_road * 0.88 + w_alley * 0.90 + w_plaza * 0.76 + w_res * 0.90 +
			w_farm * 0.94 + w_meadow * 0.92 + w_river * 0.54 + w_slope * 0.90;

		float h_val =
			w_plaza * (joint * 0.55 + n_micro * 0.15) +
			w_road * (rut * 0.35 + n_micro * 0.25) +
			w_farm * (furrow * 0.40 + n_detail * 0.20) +
			w_slope * (strata * 0.45 + n_detail * 0.30) +
			(w_alley + w_res + w_meadow + w_river) * (n_detail * 0.22 + n_micro * 0.18);

		// Wetness & Puddle Pooling
		float path_mask = clamp(w_road * 1.15 + w_alley * 1.05 + w_plaza * 0.95 + w_res * 0.45, 0.0, 1.0);
		float effective_wet = clamp(wetness * mix(0.65, 1.25, path_mask), 0.0, 1.0);
		vec3 wet_albedo = base_albedo * mix(1.0, 0.54, effective_wet);
		float wet_rough = mix(base_rough, mix(0.30, 0.13, path_mask), effective_wet);

		float puddle_noise = fbm(wp * 0.15 + vec2(3.7, 1.9)) * 0.72 + vnoise(wp * 0.40) * 0.28;
		float rut_bias = w_road * (1.0 - rut) * 0.16 + w_plaza * (1.0 - joint) * 0.14;
		float puddle_height = puddle_noise - rut_bias;

		float puddle_thresh = mix(0.18, 0.58, clamp(puddle_level * path_mask, 0.0, 1.0));
		float puddle_mask = smoothstep(puddle_thresh + 0.04, puddle_thresh - 0.06, puddle_height) * step(0.05, puddle_level) * path_mask;
		float puddle_rim = smoothstep(puddle_thresh + 0.12, puddle_thresh + 0.01, puddle_height) * (1.0 - puddle_mask) * step(0.05, puddle_level) * path_mask;

		wet_albedo = mix(wet_albedo, wet_albedo * 0.72, puddle_rim * 0.65);
		wet_rough = mix(wet_rough, 0.15, puddle_rim * 0.75);

		vec3 sky_refl = mix(vec3(0.48, 0.58, 0.66), vec3(0.30, 0.36, 0.44), rain_ripples);
		float ripples = 0.0;
		if (puddle_mask > 0.05 && rain_ripples > 0.05) {
			ripples = compute_rain_ripples(wp, TIME) * rain_ripples;
		}
		vec3 puddle_col = mix(wet_albedo * 0.60, sky_refl, 0.48 + ripples * 0.18);

		vec3 final_col = mix(wet_albedo, puddle_col, puddle_mask);
		float final_rough = mix(wet_rough, 0.03 + abs(ripples) * 0.06, puddle_mask);
		float final_spec = mix(mix(0.35, 0.74, effective_wet), 0.96, puddle_mask);
		float final_metal = mix(0.0, 0.16, puddle_mask);

		// Snow accumulation
		float snow_cov = snow_amount * mix(1.0, 0.48, w_road * 0.8 + w_plaza * 0.5);
		float snow_mask = smoothstep(0.25, 0.75, snow_cov + (n_macro - 0.5) * 0.28);
		final_col = mix(final_col, vec3(0.92, 0.94, 0.98), snow_mask * 0.92);
		final_rough = mix(final_rough, 0.86, snow_mask);
		final_metal = mix(final_metal, 0.0, snow_mask);

		// Scrolling Cloud Shadows across the Zagros Valley
		vec2 cloud_uv = wp * 0.012 + vec2(TIME * 0.012, TIME * 0.007);
		float cloud_n = fbm(cloud_uv);
		float cloud_sh = smoothstep(0.46, 0.72, cloud_n) * cloud_shadow_strength;
		final_col *= (1.0 - cloud_sh);

		// ES 3.0 safe micro-relief contrast (no dFdx/dFdy)
		final_col *= mix(0.92, 1.08, clamp(h_val, 0.0, 1.0));

		ALBEDO = final_col;
		ROUGHNESS = clamp(final_rough, 0.03, 0.98);
		SPECULAR = final_spec;
		METALLIC = final_metal;
	}
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("splat_a", splats[0])
	mat.set_shader_parameter("splat_b", splats[1])
	_terrain_mat = mat
	apply_day_of_year(_current_day)
	set_weather_mode(_current_weather)
	return mat


static func is_zoning_overlay() -> bool:
	return _zoning_overlay


static func set_zoning_overlay(enabled: bool) -> void:
	_zoning_overlay = enabled
	if _terrain_mat != null:
		_terrain_mat.set_shader_parameter("zoning_overlay", 1.0 if enabled else 0.0)


static func _season_terrain_colors(s_idx: int) -> Dictionary:
	match s_idx:
		0: return {"meadow": Color(0.36, 0.56, 0.24), "farm": Color(0.38, 0.52, 0.22)}
		1: return {"meadow": Color(0.62, 0.58, 0.28), "farm": Color(0.54, 0.52, 0.24)}
		2: return {"meadow": Color(0.66, 0.52, 0.28), "farm": Color(0.56, 0.44, 0.22)}
		_: return {"meadow": Color(0.50, 0.47, 0.40), "farm": Color(0.40, 0.36, 0.28)}


static func _update_wetness_and_puddles() -> void:
	if _terrain_mat == null:
		return

	var seasonal_wet: float = 0.0
	var seasonal_puddle: float = 0.0
	var cloud_str: float = 0.20
	if _current_day <= 90:
		seasonal_wet = 0.45
		seasonal_puddle = 0.38
		cloud_str = 0.26
	elif _current_day >= 210 and _current_day <= 270:
		seasonal_wet = 0.52
		seasonal_puddle = 0.45
		cloud_str = 0.28

	var wet: float = seasonal_wet
	var puddle: float = seasonal_puddle
	var ripples: float = 0.0
	var snow: float = 0.78 if _current_day > 270 else 0.0

	if _current_weather == "rain":
		wet = 1.0
		puddle = 0.95
		ripples = 1.0
		snow = 0.0
		cloud_str = 0.36
	elif _current_weather == "snow":
		wet = 0.25
		puddle = 0.0
		ripples = 0.0
		snow = 0.95
		cloud_str = 0.30

	_terrain_mat.set_shader_parameter("wetness", wet)
	_terrain_mat.set_shader_parameter("puddle_level", puddle)
	_terrain_mat.set_shader_parameter("rain_ripples", ripples)
	_terrain_mat.set_shader_parameter("snow_amount", snow)
	_terrain_mat.set_shader_parameter("cloud_shadow_strength", cloud_str)


static func apply_day_of_year(day_of_year: int) -> void:
	_current_day = clampi(day_of_year, 1, 365)
	if _terrain_mat == null:
		return
	var s_idx: int = 0
	var local_t: float = 0.0
	if _current_day <= 90:
		s_idx = 0
		local_t = float(_current_day - 1) / 90.0
	elif _current_day <= 180:
		s_idx = 1
		local_t = float(_current_day - 91) / 90.0
	elif _current_day <= 270:
		s_idx = 2
		local_t = float(_current_day - 181) / 90.0
	else:
		s_idx = 3
		local_t = float(_current_day - 271) / 95.0

	var p0: Dictionary = _season_terrain_colors(s_idx)
	var p1: Dictionary = _season_terrain_colors((s_idx + 1) % 4)
	var blend: float = clampf((local_t - 0.66) / 0.34, 0.0, 1.0)

	_terrain_mat.set_shader_parameter("meadow_season_col", (p0["meadow"] as Color).lerp(p1["meadow"] as Color, blend))
	_terrain_mat.set_shader_parameter("farm_season_col", (p0["farm"] as Color).lerp(p1["farm"] as Color, blend))
	_update_wetness_and_puddles()


static func set_weather_mode(mode: String) -> void:
	_current_weather = mode
	_update_wetness_and_puddles()
