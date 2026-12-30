shader_type canvas_item;

uniform vec4 ray_color : source_color = vec4(0.32, 0.72, 1.0, 0.10);
uniform vec4 mist_color : source_color = vec4(0.10, 0.24, 0.45, 0.18);
uniform float ray_strength : hint_range(0.0, 0.4) = 0.10;
uniform float mist_strength : hint_range(0.0, 0.5) = 0.18;
uniform float ray_speed : hint_range(0.0, 2.0) = 0.22;
uniform float mist_speed : hint_range(0.0, 2.0) = 0.16;
uniform float heat_wave : hint_range(0.0, 1.0) = 0.0;
uniform float scroll_offset = 0.0;

void fragment() {
	vec2 uv = UV;
	float t = TIME;

	// Subtle diagonal volumetric light shafts descending from cavern ceiling fissures
	float diag = uv.x * 5.2 - uv.y * 1.45 + scroll_offset * 0.0004;
	float wave_a = sin(diag * 6.28318 + t * ray_speed) * 0.5 + 0.5;
	float wave_b = sin(diag * 11.4 - t * (ray_speed * 0.7) + 1.7) * 0.5 + 0.5;
	float shafts = pow(wave_a * 0.65 + wave_b * 0.35, 3.2);
	float top_fade = smoothstep(0.95, 0.05, uv.y) * smoothstep(0.0, 0.12, uv.y);
	float ray_alpha = shafts * top_fade * ray_strength;

	// Subtle undulating subterranean depth mist along the lower third
	float mist_drift = sin(uv.x * 7.5 + t * mist_speed + scroll_offset * 0.0007) * 0.04
		+ cos(uv.x * 13.0 - t * (mist_speed * 1.3)) * 0.025;
	float mist_band = smoothstep(0.56 + mist_drift, 1.0, uv.y);
	float mist_ripple = 0.80 + 0.20 * sin(uv.x * 10.0 - t * mist_speed * 1.5);
	float mist_alpha = mist_band * mist_ripple * mist_strength;

	// Optional warm subterranean heat shimmer band (Stage 2 Crimson)
	float heat_alpha = 0.0;
	if (heat_wave > 0.01) {
		float hband = smoothstep(0.42, 0.98, uv.y);
		float shimmer = sin(uv.y * 38.0 - t * 3.8 + sin(uv.x * 14.0 + t * 1.6)) * 0.5 + 0.5;
		heat_alpha = hband * pow(shimmer, 2.5) * 0.08 * heat_wave;
	}

	vec3 col = ray_color.rgb * ray_alpha + mist_color.rgb * (mist_alpha + heat_alpha);
	float total_a = clamp(ray_alpha + mist_alpha + heat_alpha, 0.0, 0.32);
	COLOR = vec4(col / max(total_a, 0.001), total_a);
}
