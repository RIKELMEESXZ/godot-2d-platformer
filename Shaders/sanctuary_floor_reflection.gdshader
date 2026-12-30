shader_type canvas_item;

uniform vec4 left_glow : source_color = vec4(0.32, 0.82, 1.0, 1.0);
uniform vec4 center_glow : source_color = vec4(1.0, 0.84, 0.38, 1.0);
uniform vec4 right_glow : source_color = vec4(0.76, 0.44, 1.0, 1.0);
uniform float intensity : hint_range(0.0, 0.8) = 0.34;
uniform float pulse_speed : hint_range(0.2, 5.0) = 1.6;

void fragment() {
	vec2 uv = UV;
	float t = TIME * pulse_speed;

	// Vertical falloff from the polished floor edge downward
	float v_fade = smoothstep(1.0, 0.0, uv.y) * smoothstep(0.0, 0.14, uv.y);

	// Subtle horizontal stone-tile shimmer bands
	float ripple = 0.78 + 0.22 * sin(uv.x * 42.0 + sin(uv.y * 16.0 - t) * 1.5);
	float tile_break = step(0.06, fract(uv.x * 20.0));

	// Three light pools reflected on the obsidian floor: left cyan conduit, center golden altar, right violet conduit
	float left_pool = exp(-pow((uv.x - 0.13) / 0.13, 2.0)) * (0.85 + 0.15 * sin(t * 1.1));
	float center_pool = exp(-pow((uv.x - 0.50) / 0.22, 2.0)) * (0.80 + 0.20 * sin(t * 0.8 + 1.1));
	float right_pool = exp(-pow((uv.x - 0.87) / 0.13, 2.0)) * (0.85 + 0.15 * sin(t * 1.1 + 2.2));

	vec3 col = left_glow.rgb * left_pool + center_glow.rgb * (center_pool * 0.85) + right_glow.rgb * right_pool;
	float alpha = clamp((left_pool + center_pool * 0.75 + right_pool) * v_fade * ripple * tile_break * intensity, 0.0, 0.48);
	COLOR = vec4(col, alpha);
}
