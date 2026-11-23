shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float rewind_time = 0.0;

void fragment() {
	vec2 uv = UV;

	// Horizontal VCR / Mandom clock-rewind scanlines
	float scan = sin(uv.y * 110.0 + rewind_time * 38.0) * 0.5 + 0.5;
	float tracking_bar = smoothstep(0.14, 0.0, abs(fract(uv.y - rewind_time * 1.8) - 0.5));
	float tear = sin(uv.y * 24.0 + rewind_time * 22.0) * tracking_bar;

	// Chromatic cyan / amber-gold rewind shimmer localized strictly to the PowerUpTray rect
	vec3 cyan_glow = vec3(0.32, 0.92, 0.96);
	vec3 gold_glow = vec3(0.98, 0.80, 0.32);
	vec3 base_col = mix(cyan_glow, gold_glow, 0.5 + 0.5 * sin(uv.x * 10.0 - rewind_time * 16.0 + tear * 3.0));

	// Sweeping horizontal rewind wave from right to left
	float sweep_pos = 1.0 - fract(rewind_time * 1.45);
	float sweep_beam = smoothstep(0.18, 0.0, abs(uv.x - sweep_pos));

	// Subtle border highlight around the tray
	float edge_x = min(uv.x, 1.0 - uv.x);
	float edge_y = min(uv.y, 1.0 - uv.y);
	float border = 1.0 - smoothstep(0.0, 0.06, min(edge_x * 4.0, edge_y));

	vec3 final_col = base_col * (0.45 + 0.35 * scan + 0.55 * tracking_bar) + vec3(1.0, 0.96, 0.82) * sweep_beam * 0.65;
	float alpha = intensity * clamp(0.28 + 0.32 * tracking_bar + 0.45 * sweep_beam + 0.35 * border, 0.0, 0.88);
	COLOR = vec4(final_col, alpha);
}
