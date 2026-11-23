shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float glitch_time = 0.0;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void fragment() {
	vec2 uv = SCREEN_UV;

	// Horizontal glitch-tear bands (King Crimson spatial skip)
	float band_id = floor(uv.y * 28.0 + glitch_time * 9.0);
	float band_rng = hash11(band_id + floor(glitch_time * 18.0) * 1.37);
	float tear_mask = step(0.52, band_rng) * intensity;
	float shift_x = (band_rng - 0.5) * 0.14 * tear_mask;

	// Diagonal spatial fracture lines
	float diag1 = abs(fract((uv.x * 1.35 - uv.y) * 3.5 + glitch_time * 0.8) - 0.5);
	float diag2 = abs(fract((uv.x * 0.85 + uv.y * 1.2) * 4.0 - glitch_time * 0.6) - 0.5);
	float crack = (1.0 - smoothstep(0.0, 0.025, min(diag1, diag2))) * intensity;

	vec2 uv_r = clamp(uv + vec2(shift_x + 0.018 * intensity, 0.0), vec2(0.001), vec2(0.999));
	vec2 uv_g = clamp(uv + vec2(shift_x * 0.35, 0.0), vec2(0.001), vec2(0.999));
	vec2 uv_b = clamp(uv + vec2(-shift_x - 0.014 * intensity, 0.0), vec2(0.001), vec2(0.999));

	float r = texture(screen_tex, uv_r).r;
	float g = texture(screen_tex, uv_g).g;
	float b = texture(screen_tex, uv_b).b;
	vec3 col = vec3(r, g, b);

	// Deep crimson-red & pitch-black void contrast palette
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	vec3 crimson_void = mix(vec3(0.04, 0.01, 0.02), vec3(0.86, 0.10, 0.18), smoothstep(0.15, 0.82, luma));
	col = mix(col, crimson_void, intensity * 0.78);

	// Bright crimson-white fracture seam flash
	col = mix(col, vec3(1.0, 0.25, 0.32), crack * 0.9);
	COLOR = vec4(col, clamp(intensity * 0.96, 0.0, 1.0));
}
