shader_type canvas_item;
// Seven Seals — Modeled Pixel-Art Continuous Terrain & Qanat Water Shader (Persis ~500 BCE)
// Godot 4.7.2 gl_compatibility (Android OpenGL ES 3.0) safe.

uniform float pixel_size = 3.0;
uniform float time_sec = 0.0;
uniform vec3 sun_tint = vec3(1.04, 0.99, 0.90);
uniform vec3 ambient_tint = vec3(0.95, 0.92, 0.86);
uniform float night_factor = 0.0;

// Up to 4 live world-space fire braziers / kiln hearths (xy = world pos, z = radius, w = intensity)
uniform vec4 torch_0 = vec4(882.0, 558.0, 260.0, 1.0);
uniform vec4 torch_1 = vec4(1038.0, 558.0, 260.0, 1.0);
uniform vec4 torch_2 = vec4(655.0, 535.0, 240.0, 0.95);
uniform vec4 torch_3 = vec4(1475.0, 860.0, 280.0, 0.90);

varying vec2 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float sd_rounded_box(vec2 p, vec2 center, vec2 half_size, float r) {
	vec2 q = abs(p - center) - half_size + vec2(r);
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

float torch_contrib(vec2 wp, vec4 t) {
	if (t.z <= 1.0 || t.w <= 0.001) {
		return 0.0;
	}
	float d = length(wp - t.xy);
	float att = clamp(1.0 - d / t.z, 0.0, 1.0);
	// Quantized pixel-art light banding for authentic retro-craft look
	att = floor(att * att * 6.0) / 6.0;
	return att * t.w;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	// Snap world coordinates to global pixel-art grid
	vec2 wp = floor(v_world_pos / pixel_size) * pixel_size;
	vec2 cell = floor(v_world_pos / pixel_size);

	// Organic edge distortion so terrain zones blend naturally (no harsh 90-degree wallpaper seams)
	float edge_warp = (value_noise(wp * 0.012) - 0.5) * 44.0 + (value_noise(wp * 0.035) - 0.5) * 16.0;

	// 1. Base Zagros Foothill Soil (ochre earth, scattered pebbles, dry grass tufts)
	float n_macro = value_noise(wp * 0.008);
	float n_med = value_noise(wp * 0.032);
	float n_grain = hash21(cell);

	vec3 soil_dark = vec3(0.51, 0.40, 0.27);
	vec3 soil_mid  = vec3(0.62, 0.49, 0.34);
	vec3 soil_warm = vec3(0.70, 0.56, 0.38);
	vec3 col = mix(soil_dark, soil_mid, step(0.35, n_macro));
	col = mix(col, soil_warm, step(0.68, n_med));
	// Crisp pixel pebbles & dry Zagros scrub specks
	if (n_grain > 0.945) {
		col = vec3(0.42, 0.34, 0.24);
	} else if (n_grain < 0.035 && n_macro > 0.55) {
		col = vec3(0.46, 0.47, 0.28);
	}

	// 2. Compacted Sun-Baked Settlement Terrace & Royal Road (soft organic border)
	float d_settle = sd_rounded_box(wp, vec2(880.0, 790.0), vec2(660.0, 480.0), 95.0) + edge_warp * 0.85;
	float d_road = sd_rounded_box(wp, vec2(1740.0, 855.0), vec2(520.0, 78.0), 32.0) + edge_warp * 0.55;
	float d_earth = min(d_settle, d_road);

	if (d_earth < 0.0) {
		vec3 lane_a = vec3(0.69, 0.56, 0.40);
		vec3 lane_b = vec3(0.74, 0.61, 0.44);
		vec3 lane_c = vec3(0.63, 0.50, 0.35);
		vec3 earth_col = mix(lane_a, lane_b, step(0.48, n_med));
		if (n_grain > 0.92) {
			earth_col = lane_c;
		}
		// Subtle compacted edge curb shadow
		if (d_earth > -10.0) {
			earth_col *= 0.91;
		}
		col = earth_col;
	}

	// 3. Workshop Terracotta-Ash Yard (northwest around Smithy & Kiln)
	float d_work = sd_rounded_box(wp, vec2(615.0, 570.0), vec2(165.0, 105.0), 36.0) + edge_warp * 0.45;
	if (d_work < 0.0) {
		vec3 ash_a = vec3(0.57, 0.44, 0.33);
		vec3 ash_b = vec3(0.48, 0.37, 0.29);
		col = mix(ash_a, ash_b, step(0.55, n_med));
		if (n_grain > 0.93) {
			col *= 0.85;
		}
	}

	// 4. Dressed Achaemenid Limestone Central Plaza & Archive Terrace (real ashlar stone courses!)
	float d_plaza = sd_rounded_box(wp, vec2(970.0, 745.0), vec2(215.0, 235.0), 26.0);
	float d_archive_pad = sd_rounded_box(wp, vec2(1285.0, 610.0), vec2(125.0, 82.0), 18.0);
	float d_stone = min(d_plaza, d_archive_pad);

	if (d_stone < 6.0) {
		if (d_stone >= 0.0) {
			// Carved sandstone curb border around the plaza
			col = vec3(0.54, 0.44, 0.30);
		} else {
			// Ashlar limestone flagstones with staggered courses
			float row = floor(wp.y / 36.0);
			float x_off = mod(row, 2.0) * 24.0;
			vec2 stone_uv = vec2(mod(wp.x + x_off, 48.0), mod(wp.y, 36.0));
			vec2 stone_id = vec2(floor((wp.x + x_off) / 48.0), row);
			float stone_var = hash21(stone_id);

			vec3 lime_base = mix(vec3(0.79, 0.71, 0.56), vec3(0.85, 0.78, 0.63), stone_var);
			// Top-left sunlit bevel & bottom-right recessed mortar joint
			if (stone_uv.x < pixel_size || stone_uv.y < pixel_size) {
				lime_base *= 0.78;
			} else if (stone_uv.x < pixel_size * 2.0 || stone_uv.y < pixel_size * 2.0) {
				lime_base *= 1.05;
			}
			// Subtle pixel wear on flagstones
			if (n_grain > 0.94) {
				lime_base *= 0.92;
			}
			col = lime_base;
		}
	}

	// 5. Modeled Stone-Lined Qanat Water Canal (y = 416..478, x = 180..1460)
	float d_qanat = sd_rounded_box(wp, vec2(820.0, 446.0), vec2(640.0, 34.0), 8.0);
	if (d_qanat < 10.0) {
		if (d_qanat >= 0.0) {
			// Dressed dovetail limestone canal curb
			float block_x = mod(wp.x, 32.0);
			vec3 curb = vec3(0.75, 0.68, 0.55);
			if (block_x < pixel_size) {
				curb *= 0.74;
			}
			if (wp.y > 466.0) {
				curb *= 0.86;
			}
			col = curb;
		} else {
			// Animated flowing turquoise spring water with pixel-art ripples
			float flow = wp.x * 0.045 - floor(time_sec * 6.0) * 0.35;
			float wave = sin(flow + sin(wp.y * 0.18) * 1.4);
			float ripple = value_noise(vec2(wp.x * 0.06 - time_sec * 1.8, wp.y * 0.14));
			vec3 water_deep = vec3(0.14, 0.42, 0.45);
			vec3 water_mid  = vec3(0.20, 0.55, 0.57);
			vec3 water_foam = vec3(0.62, 0.86, 0.84);
			vec3 wcol = mix(water_deep, water_mid, step(-0.15, wave));
			if (ripple > 0.78 && wave > 0.35) {
				wcol = water_foam;
			}
			// Inner stone wall shadow along north bank of canal
			if (wp.y < 424.0) {
				wcol *= 0.68;
			}
			col = wcol;
		}
	}

	// 6. Dynamic Time-of-Day + Live Torchlight Illumination
	vec3 day_lit = col * mix(sun_tint, ambient_tint, 0.35);
	vec3 night_lit = col * vec3(0.46, 0.52, 0.68);
	vec3 final_col = mix(day_lit, night_lit, night_factor);

	float t_sum = torch_contrib(wp, torch_0) + torch_contrib(wp, torch_1) + torch_contrib(wp, torch_2) + torch_contrib(wp, torch_3);
	t_sum = clamp(t_sum, 0.0, 1.35);
	vec3 fire_col = vec3(1.0, 0.62, 0.24);
	// Warm firelight pops strongly at dusk/night and gives subtle amber warmth during day
	float fire_strength = mix(0.22, 0.72, night_factor);
	final_col += col * fire_col * t_sum * fire_strength;

	COLOR = vec4(final_col, 1.0);
}
