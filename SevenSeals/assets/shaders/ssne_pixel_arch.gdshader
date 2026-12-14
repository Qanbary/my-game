shader_type canvas_item;
// Seven Seals — Modeled Pixel-Art Architectural Material & Lighting Shader
// Supports bespoke Persian/Achaemenid materials with global pixel-grid quantization,
// directional sun shading, surface micro-detail, and live world-space torchlight reception.
// Godot 4.7.2 gl_compatibility (Android OpenGL ES 3.0) safe.

uniform float pixel_size = 3.0;
// Material IDs:
// 0 = Sun-baked Mudbrick (کاهگل و خشت پارس)
// 1 = Dressed Achaemenid Limestone (سنگ‌آهک تراش‌خورده)
// 2 = Mud-Plaster Roof / Terrace (بام کاهگلی)
// 3 = Cedar Timber & Beams (چوب سدر و تیرهای بام)
// 4 = Lapis-Lazuli Glazed Tile Frieze (کاشی لاجوردی و طلایی)
// 5 = Woven Bazaar Canopy (سایبان بافته بازار — راهراه)
// 6 = Carved Black Basalt (سنگ سیاه بازالت — محراب)
// 7 = Glowing Kiln Hearth / Window (نور گرم کوره یا پنجره)
// 8 = Persian Cypress & Pomegranate Foliage (برگ سرو و انار)
// 9 = Zagros Limestone Rock (صخره زاگرس)
uniform int material_id = 0;

// Face orientation for 2.5D orthographic directional lighting:
// 0 = Top / Roof (brightest sun)
// 1 = South Front Wall (warm sunlit)
// 2 = East / Side Shadow Wall (cooler shaded)
// 3 = Recessed Arch / Interior Shadow (deep ambient occlusion)
uniform int face_id = 1;

uniform vec4 base_tint = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec3 sun_tint = vec3(1.05, 0.99, 0.90);
uniform float night_factor = 0.0;

uniform vec4 torch_0 = vec4(882.0, 558.0, 260.0, 1.0);
uniform vec4 torch_1 = vec4(1038.0, 558.0, 260.0, 1.0);
uniform vec4 torch_2 = vec4(655.0, 535.0, 240.0, 0.95);
uniform vec4 torch_3 = vec4(1475.0, 860.0, 280.0, 0.90);

varying vec2 v_world_pos;
varying vec2 v_local_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float torch_contrib(vec2 wp, vec4 t) {
	if (t.z <= 1.0 || t.w <= 0.001) {
		return 0.0;
	}
	float d = length(wp - t.xy);
	float att = clamp(1.0 - d / t.z, 0.0, 1.0);
	att = floor(att * att * 5.0) / 5.0;
	return att * t.w;
}

void vertex() {
	v_local_pos = VERTEX;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 wp = floor(v_world_pos / pixel_size) * pixel_size;
	vec2 lp = floor(v_local_pos / pixel_size) * pixel_size;
	vec2 cell = floor(v_world_pos / pixel_size);
	float g = hash21(cell);

	vec3 col = base_tint.rgb;
	float emissive = 0.0;

	if (material_id == 0) {
		// Sun-baked Persian Mudbrick (staggered brick courses + warm straw plaster)
		float row = floor(lp.y / 12.0);
		float bx = mod(lp.x + mod(row, 2.0) * 12.0, 24.0);
		float by = mod(lp.y, 12.0);
		vec3 plaster = vec3(0.82, 0.67, 0.48);
		vec3 brick_dark = vec3(0.71, 0.56, 0.39);
		col = mix(plaster, brick_dark, step(0.62, hash21(vec2(floor((lp.x + mod(row, 2.0) * 12.0) / 24.0), row))));
		if (by < pixel_size || bx < pixel_size) {
			col *= 0.84;
		}
		if (g > 0.91) {
			col *= 0.90;
		}
	} else if (material_id == 1) {
		// Dressed Achaemenid Limestone Ashlar
		float row = floor(lp.y / 15.0);
		float bx = mod(lp.x + mod(row, 2.0) * 15.0, 30.0);
		float by = mod(lp.y, 15.0);
		float sv = hash21(vec2(floor((lp.x + mod(row, 2.0) * 15.0) / 30.0), row));
		col = mix(vec3(0.84, 0.78, 0.66), vec3(0.91, 0.85, 0.73), sv);
		if (by < pixel_size || bx < pixel_size) {
			col *= 0.76;
		} else if (by < pixel_size * 2.0) {
			col *= 1.05;
		}
	} else if (material_id == 2) {
		// Flat Mud-Plaster Roof with subtle straw texture
		col = vec3(0.74, 0.59, 0.42);
		if (g > 0.85) {
			col *= 0.92;
		} else if (g < 0.12) {
			col *= 1.05;
		}
	} else if (material_id == 3) {
		// Cedar Timber & Carved Doors (horizontal wood grain)
		float plank = mod(lp.y, 9.0);
		col = vec3(0.45, 0.28, 0.16);
		if (plank < pixel_size) {
			col *= 0.72;
		} else if (g > 0.75) {
			col *= 1.08;
		}
	} else if (material_id == 4) {
		// Royal Lapis-Lazuli & Gold Glazed Achaemenid Frieze
		float tile = mod(lp.x, 12.0);
		col = vec3(0.14, 0.30, 0.58);
		if (mod(lp.y, 12.0) < pixel_size * 1.2) {
			col = vec3(0.90, 0.74, 0.30);
		} else if (tile < pixel_size) {
			col *= 0.76;
		} else if (g > 0.86) {
			col = vec3(0.24, 0.46, 0.76);
		}
	} else if (material_id == 5) {
		// Striped Woven Bazaar Canopy (saffron/crimson or lapis/ivory via base_tint)
		float stripe = step(0.5, fract(lp.x / 18.0));
		vec3 c_a = base_tint.rgb;
		vec3 c_b = mix(base_tint.rgb, vec3(0.95, 0.86, 0.64), 0.72);
		col = mix(c_a, c_b, stripe);
		if (mod(lp.y, 9.0) < pixel_size) {
			col *= 0.90;
		}
	} else if (material_id == 6) {
		// Carved Black Basalt (Black Stone of Persis with faint ancient chisel lines)
		col = vec3(0.17, 0.19, 0.23);
		if (g > 0.88) {
			col = vec3(0.26, 0.29, 0.34);
		}
		// Subtle horizontal ancient inscription bands
		if (mod(lp.y, 9.0) < pixel_size && abs(lp.x) < 12.0) {
			col = vec3(0.42, 0.46, 0.52);
		}
	} else if (material_id == 7) {
		// Warm Glowing Kiln Hearth / Lantern / Window Glow
		col = base_tint.rgb;
		emissive = mix(0.65, 1.0, night_factor);
	} else if (material_id == 8) {
		// Persian Cypress & Pomegranate Foliage (layered pixel leaf clusters)
		float leaf = hash21(floor(lp / 6.0));
		col = base_tint.rgb * mix(0.76, 1.16, step(0.45, leaf));
		if (g > 0.92) {
			col *= 1.15;
		}
	} else {
		// Zagros Limestone Rock
		float facet = hash21(floor(lp / 9.0));
		col = base_tint.rgb * mix(0.80, 1.12, step(0.5, facet));
		if (g > 0.88) {
			col *= 0.86;
		}
	}

	if (material_id != 5 && material_id != 7 && material_id != 8 && material_id != 9) {
		col *= base_tint.rgb;
	}

	// Directional 2.5D orthographic face shading
	float face_shade = 1.0;
	vec3 face_tint = vec3(1.0);
	if (face_id == 0) {
		face_shade = 1.08;
		face_tint = vec3(1.03, 1.01, 0.96);
	} else if (face_id == 1) {
		face_shade = 0.94;
		face_tint = vec3(1.0, 0.98, 0.94);
	} else if (face_id == 2) {
		face_shade = 0.72;
		face_tint = vec3(0.86, 0.90, 1.02);
	} else if (face_id == 3) {
		face_shade = 0.42;
		face_tint = vec3(0.74, 0.78, 0.90);
	}

	vec3 day_col = col * face_shade * face_tint * sun_tint;
	vec3 night_col = col * face_shade * vec3(0.44, 0.50, 0.68);
	vec3 final_col = mix(day_col, night_col, night_factor);

	// Live world-space firelight reception from nearby braziers & kiln
	float t_sum = torch_contrib(wp, torch_0) + torch_contrib(wp, torch_1) + torch_contrib(wp, torch_2) + torch_contrib(wp, torch_3);
	t_sum = clamp(t_sum, 0.0, 1.35);
	float fire_strength = mix(0.24, 0.85, night_factor);
	final_col += col * vec3(1.0, 0.62, 0.24) * t_sum * fire_strength;

	// Emissive override for hearths & lit windows
	final_col = mix(final_col, col * 1.25, emissive);

	COLOR = vec4(final_col, base_tint.a);
}
