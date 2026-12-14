shader_type canvas_item;

// Seven Seals — Phase 2: Diablo IV-Inspired Multi-Light Dark Isometric Ground & Relief Shader
// Godot 4.7.2-stable (gl_compatibility / Android OpenGL ES 3.0)
// Features:
// - 8 real-time GPU point lights (Player Lantern + 6 World Fire Sources + Dynamic Combat Flash)
// - Procedural normal-mapped stone/earth micro-relief + specular firelight glints
// - Architectural zone blending (Zagros Soil, Settlement Courtyard, Dressed Limestone Plaza, Qanat Water, Royal Road)
// - Curated Diablo IV Filmic Tonemapping (deep cool shadows + warm red-shifted firelight)

uniform float time_sec = 0.0;
uniform float night_factor = 0.72; // Diablo dark default: moody twilight/dusk-to-night
uniform vec3 ambient_color = vec3(0.08, 0.095, 0.14);
uniform vec3 sun_dir = vec3(-0.45, -0.55, 0.70);
uniform vec3 sun_color = vec3(0.42, 0.34, 0.28);

// 8 Real-time Point Lights: pos_rad = (world_x, world_y, radius, intensity)
// col_spec = (r, g, b, flicker_or_spec)
uniform vec4 light_0 = vec4(960.0, 860.0, 290.0, 1.15);
uniform vec4 light_col_0 = vec4(1.00, 0.68, 0.34, 1.0);

uniform vec4 light_1 = vec4(882.0, 558.0, 320.0, 1.35);
uniform vec4 light_col_1 = vec4(1.00, 0.46, 0.14, 1.0);

uniform vec4 light_2 = vec4(1038.0, 558.0, 320.0, 1.35);
uniform vec4 light_col_2 = vec4(1.00, 0.46, 0.14, 1.0);

uniform vec4 light_3 = vec4(585.0, 565.0, 290.0, 1.25);
uniform vec4 light_col_3 = vec4(1.00, 0.36, 0.10, 1.0);

uniform vec4 light_4 = vec4(1265.0, 845.0, 250.0, 1.05);
uniform vec4 light_col_4 = vec4(1.00, 0.56, 0.22, 1.0);

uniform vec4 light_5 = vec4(1510.0, 790.0, 300.0, 1.25);
uniform vec4 light_col_5 = vec4(1.00, 0.44, 0.14, 1.0);

uniform vec4 light_6 = vec4(1510.0, 930.0, 300.0, 1.25);
uniform vec4 light_col_6 = vec4(1.00, 0.44, 0.14, 1.0);

uniform vec4 light_7 = vec4(960.0, 860.0, 220.0, 0.0);
uniform vec4 light_col_7 = vec4(1.00, 0.72, 0.32, 1.0);

varying vec2 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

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

float fbm3(vec2 p) {
	float v = 0.0;
	float a = 0.52;
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p = p * 2.07 + vec2(13.7, 9.2);
		a *= 0.48;
	}
	return v;
}

float rect_mask(vec2 p, vec2 rmin, vec2 rmax, float feather) {
	vec2 d1 = smoothstep(rmin - vec2(feather), rmin + vec2(feather), p);
	vec2 d2 = 1.0 - smoothstep(rmax - vec2(feather), rmax + vec2(feather), p);
	return d1.x * d1.y * d2.x * d2.y;
}

// Procedural heightfield for stone flagstones, cracked earth & water ripples
float sample_surface_height(vec2 wp, float plaza_m, float qanat_m, float road_m) {
	float macro = fbm3(wp * 0.012);
	float micro = vnoise(wp * 0.085);
	float h_soil = macro * 0.65 + micro * 0.35;

	// Dressed Achaemenid ashlar stone grid on central plaza
	vec2 tile_uv = wp / vec2(54.0, 38.0);
	float row_idx = floor(tile_uv.y);
	tile_uv.x += mod(row_idx, 2.0) * 0.5;
	vec2 cell = fract(tile_uv);
	float edge_x = smoothstep(0.0, 0.06, cell.x) * (1.0 - smoothstep(0.94, 1.0, cell.x));
	float edge_y = smoothstep(0.0, 0.08, cell.y) * (1.0 - smoothstep(0.92, 1.0, cell.y));
	float stone_bevel = edge_x * edge_y;
	float stone_var = hash21(floor(tile_uv)) * 0.22;
	float h_plaza = stone_bevel * (0.72 + stone_var) + micro * 0.14;

	// Worn stone + rutted earth along Royal Road
	float road_rut = sin(wp.y * 0.08 + macro * 2.2) * 0.15 + 0.5;
	float h_road = mix(h_soil, road_rut * 0.65 + micro * 0.35, 0.55);

	// Animated water ripples inside Qanat channel
	float wave1 = vnoise(vec2(wp.x * 0.035 - time_sec * 1.15, wp.y * 0.095));
	float wave2 = vnoise(vec2(wp.x * 0.065 - time_sec * 0.72, wp.y * 0.14 + 4.0));
	float h_water = 0.25 + (wave1 * 0.55 + wave2 * 0.45) * 0.45;

	float h = mix(h_soil, h_road, road_m);
	h = mix(h, h_plaza, plaza_m);
	h = mix(h, h_water, qanat_m);
	return h;
}

vec3 eval_point_light(vec2 wp, vec3 N, vec4 lpos, vec4 lcol, float roughness) {
	if (lpos.w <= 0.001) {
		return vec3(0.0);
	}
	vec2 d = lpos.xy - wp;
	float dist = length(d);
	float rad = max(lpos.z, 1.0);
	if (dist >= rad) {
		return vec3(0.0);
	}
	float att = 1.0 - (dist / rad);
	// Smooth quadratic-cubic Diablo falloff (bright warm core, soft tail)
	att = att * att * (1.35 - 0.35 * att);

	vec3 L = normalize(vec3(d.x, d.y, 72.0));
	float ndl = max(dot(N, L), 0.18);

	// Blinn-Phong specular glint (catches wet Qanat stone & flagstone bevels)
	vec3 V = vec3(0.0, 0.25, 0.968);
	vec3 H = normalize(L + V);
	float spec_pow = mix(38.0, 7.0, roughness);
	float spec = pow(max(dot(N, H), 0.0), spec_pow) * (1.0 - roughness * 0.72) * 0.68;

	// Warm red-shift at outer edge of firelight (Diablo IV signature)
	vec3 shifted_col = mix(lcol.rgb * vec3(1.12, 0.66, 0.36), lcol.rgb * vec3(1.08, 1.02, 0.92), att);
	return shifted_col * (ndl + spec) * att * lpos.w;
}

// Curated Diablo IV Filmic ACES-inspired Tonemapper
vec3 diablo_tonemap(vec3 x) {
	// Lift contrast slightly and compress highlights smoothly without greying shadows
	vec3 a = x * (2.48 * x + 0.04);
	vec3 b = x * (2.38 * x + 0.56) + 0.12;
	vec3 mapped = clamp(a / b, 0.0, 1.0);
	// Subtle shadow cooling & warm highlight polish
	float lum = dot(mapped, vec3(0.299, 0.587, 0.114));
	mapped = mix(mapped * vec3(0.86, 0.90, 1.06), mapped * vec3(1.04, 0.99, 0.93), smoothstep(0.08, 0.55, lum));
	return clamp(mapped, 0.0, 1.0);
}

void fragment() {
	vec2 wp = v_world_pos;

	// Architectural Zone Masks (matching Persis Masterplan)
	float settle_m = rect_mask(wp, vec2(150.0, 265.0), vec2(1580.0, 1265.0), 46.0);
	float plaza_m  = rect_mask(wp, vec2(740.0, 520.0), vec2(1180.0, 960.0), 18.0);
	float qanat_m  = rect_mask(wp, vec2(140.0, 418.0), vec2(1560.0, 474.0), 8.0);
	float qanat_bank = rect_mask(wp, vec2(132.0, 404.0), vec2(1568.0, 488.0), 10.0) * (1.0 - qanat_m);
	float road_m   = rect_mask(wp, vec2(1180.0, 795.0), vec2(2260.0, 925.0), 34.0);

	// Procedural Albedo Palette (Diablo IV Oxidized Earth, Aged Limestone, Dark Basalt & Deep Qanat)
	float n_macro = fbm3(wp * 0.0085);
	float n_detail = fbm3(wp * 0.042);

	vec3 col_zagros = mix(vec3(0.14, 0.115, 0.095), vec3(0.22, 0.175, 0.135), n_macro);
	vec3 col_terrace = mix(vec3(0.21, 0.165, 0.125), vec3(0.28, 0.22, 0.165), n_detail);
	vec3 col_road = mix(vec3(0.23, 0.175, 0.125), vec3(0.16, 0.125, 0.095), n_detail);

	// Ashlar limestone variation per flagstone
	vec2 tile_id = floor(vec2(wp.x / 54.0 + mod(floor(wp.y / 38.0), 2.0) * 0.5, wp.y / 38.0));
	float tile_tint = hash21(tile_id);
	vec3 col_plaza = mix(vec3(0.24, 0.21, 0.175), vec3(0.34, 0.29, 0.235), tile_tint * 0.65 + n_detail * 0.35);

	// Grout darkening in plaza flagstones
	vec2 t_uv = fract(vec2(wp.x / 54.0 + mod(floor(wp.y / 38.0), 2.0) * 0.5, wp.y / 38.0));
	float grout = smoothstep(0.0, 0.055, t_uv.x) * (1.0 - smoothstep(0.945, 1.0, t_uv.x))
	            * smoothstep(0.0, 0.075, t_uv.y) * (1.0 - smoothstep(0.925, 1.0, t_uv.y));
	col_plaza = mix(vec3(0.06, 0.05, 0.045), col_plaza, grout);

	// Wet dark limestone along Qanat banks + deep reflective turquoise-obsidian Qanat water
	vec3 col_bank = vec3(0.15, 0.14, 0.135);
	float water_depth = sin(clamp((wp.y - 418.0) / 56.0, 0.0, 1.0) * 3.14159);
	float caustic = vnoise(vec2(wp.x * 0.05 - time_sec * 1.1, wp.y * 0.12));
	vec3 col_water = mix(vec3(0.04, 0.11, 0.13), vec3(0.09, 0.24, 0.26), water_depth * 0.7 + caustic * 0.3);

	vec3 albedo = mix(col_zagros, col_terrace, settle_m);
	albedo = mix(albedo, col_road, road_m);
	albedo = mix(albedo, col_plaza, plaza_m);
	albedo = mix(albedo, col_bank, qanat_bank * 0.85);
	albedo = mix(albedo, col_water, qanat_m);

	// Roughness map (water & wet stone catch sharp firelight reflections!)
	float roughness = 0.88;
	roughness = mix(roughness, 0.66, plaza_m);
	roughness = mix(roughness, 0.42, qanat_bank);
	roughness = mix(roughness, 0.18, qanat_m);

	// Finite-difference Normal Map from procedural heightfield
	float eps = 2.5;
	float hC = sample_surface_height(wp, plaza_m, qanat_m, road_m);
	float hX = sample_surface_height(wp + vec2(eps, 0.0), plaza_m, qanat_m, road_m);
	float hY = sample_surface_height(wp + vec2(0.0, eps), plaza_m, qanat_m, road_m);
	float bump_strength = mix(2.2, 3.4, plaza_m);
	vec3 N = normalize(vec3((hC - hX) * bump_strength, (hC - hY) * bump_strength, 1.0));

	// Directional Moonlight / Low Sun + Deep Ambient
	vec3 L_sun = normalize(sun_dir);
	float sun_ndl = max(dot(N, L_sun), 0.0);
	vec3 total_light = ambient_color + sun_color * sun_ndl * mix(1.0, 0.28, night_factor);

	// Accumulate all 8 Dynamic GPU Point Lights
	total_light += eval_point_light(wp, N, light_0, light_col_0, roughness);
	total_light += eval_point_light(wp, N, light_1, light_col_1, roughness);
	total_light += eval_point_light(wp, N, light_2, light_col_2, roughness);
	total_light += eval_point_light(wp, N, light_3, light_col_3, roughness);
	total_light += eval_point_light(wp, N, light_4, light_col_4, roughness);
	total_light += eval_point_light(wp, N, light_5, light_col_5, roughness);
	total_light += eval_point_light(wp, N, light_6, light_col_6, roughness);
	total_light += eval_point_light(wp, N, light_7, light_col_7, roughness);

	vec3 lit = albedo * total_light;
	vec3 final_col = diablo_tonemap(lit);
	COLOR = vec4(final_col, 1.0);
}
