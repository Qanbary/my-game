shader_type canvas_item;

// Seven Seals — Phase 2: Diablo IV-Inspired Atmospheric Fog, Drifting Desert Mist & Vignette Overlay
// Lightweight gl_compatibility overlay (zero screen-texture framebuffer copy -> 60 FPS on Galaxy S20 FE).

uniform float time_sec = 0.0;
uniform vec2 camera_world_pos = vec2(960.0, 860.0);
uniform vec3 fog_color = vec3(0.11, 0.095, 0.13);
uniform float fog_density = 0.24;
uniform float vignette_strength = 0.62;
uniform vec3 vignette_color = vec3(0.02, 0.015, 0.025);

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.53);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.55;
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(19.1, 7.4);
		a *= 0.47;
	}
	return v;
}

void fragment() {
	vec2 uv = UV;
	// World-locked drifting ground mist & Kehjistan/Zagros dust wisps
	vec2 world_uv = (uv - vec2(0.5)) * vec2(3.2, 5.4) + camera_world_pos * 0.0022;
	float drift1 = fbm(world_uv + vec2(time_sec * 0.045, time_sec * 0.018));
	float drift2 = fbm(world_uv * 1.85 - vec2(time_sec * 0.028, -time_sec * 0.022));
	float mist = smoothstep(0.32, 0.82, drift1 * 0.62 + drift2 * 0.38);

	// Keep center around player clearer so combat & hero stay razor-sharp (Diablo IV silhouette rule)
	vec2 centered = (uv - vec2(0.5, 0.48)) * vec2(1.0, 1.15);
	float dist = length(centered);
	float center_clear = smoothstep(0.16, 0.62, dist);

	float fog_alpha = mist * fog_density * mix(0.35, 1.0, center_clear);
	float vig_alpha = smoothstep(0.36, 0.96, dist) * vignette_strength;

	vec3 col = mix(fog_color, vignette_color, clamp(vig_alpha / max(fog_alpha + vig_alpha, 0.001), 0.0, 1.0));
	float final_alpha = clamp(fog_alpha + vig_alpha * (1.0 - fog_alpha), 0.0, 0.82);

	COLOR = vec4(col, final_alpha);
}
