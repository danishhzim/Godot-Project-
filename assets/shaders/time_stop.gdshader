shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec2 center_uv = vec2(0.28, 0.42);
uniform float shock_radius : hint_range(0.0, 2.0) = 0.0;
uniform float shock_width : hint_range(0.01, 0.4) = 0.14;
uniform float shock_strength : hint_range(0.0, 0.15) = 0.045;
uniform float invert_amount : hint_range(0.0, 1.0) = 0.0;
uniform float freeze_amount : hint_range(0.0, 1.0) = 0.0;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.55;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 aspect = vec2(1.0, SCREEN_PIXEL_SIZE.x / max(SCREEN_PIXEL_SIZE.y, 0.0001));
	vec2 delta = (uv - center_uv) * aspect;
	float dist = length(delta);
	vec2 dir = dist > 0.0001 ? normalize(uv - center_uv) : vec2(0.0);

	// Expanding radial ripple ring with chromatic aberration
	float ring = 1.0 - smoothstep(0.0, shock_width, abs(dist - shock_radius));
	float wave = sin((dist - shock_radius) * 42.0) * ring * shock_strength;
	vec2 warp_uv = clamp(uv + dir * wave, vec2(0.001), vec2(0.999));

	float ca_shift = ring * shock_strength * 0.45 + freeze_amount * 0.0025;
	float r = texture(screen_tex, clamp(warp_uv + dir * ca_shift, vec2(0.001), vec2(0.999))).r;
	float g = texture(screen_tex, warp_uv).g;
	float b = texture(screen_tex, clamp(warp_uv - dir * ca_shift, vec2(0.001), vec2(0.999))).b;
	vec3 col = vec3(r, g, b);

	// Brief JoJo negative-color inversion flash on initial drop
	vec3 inverted = vec3(1.0) - col;
	inverted = vec3(inverted.r * 0.95, inverted.g * 0.82, min(1.0, inverted.b * 1.15));
	col = mix(col, inverted, invert_amount);

	// High-contrast monochrome slate-purple / golden highlights during frozen time
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	float hi_contrast = smoothstep(0.08, 0.92, luma);
	vec3 shadow_tint = vec3(0.16, 0.14, 0.28);
	vec3 mid_tint = vec3(0.46, 0.44, 0.58);
	vec3 highlight_tint = vec3(0.92, 0.86, 0.68);
	vec3 mono = mix(shadow_tint, mid_tint, smoothstep(0.0, 0.55, hi_contrast));
	mono = mix(mono, highlight_tint, smoothstep(0.55, 1.0, hi_contrast));
	col = mix(col, mono, freeze_amount * 0.85);

	// Glowing golden-violet edge on the expanding shockwave ring
	vec3 ring_glow = mix(vec3(0.65, 0.42, 1.0), vec3(1.0, 0.88, 0.38), clamp((dist - shock_radius) / max(shock_width, 0.01) + 0.5, 0.0, 1.0));
	col += ring_glow * ring * clamp(shock_strength * 14.0, 0.0, 0.65);

	// Heavy dark atmospheric vignette
	float v_dist = length((uv - vec2(0.5)) * vec2(1.15, 1.0));
	float vig = smoothstep(0.32, 0.88, v_dist);
	col = mix(col, vec3(0.05, 0.04, 0.10), vig * vignette_strength * max(freeze_amount, invert_amount));

	float alpha = clamp(max(max(freeze_amount, invert_amount), ring * 0.9), 0.0, 1.0);
	COLOR = vec4(col, alpha);
}
