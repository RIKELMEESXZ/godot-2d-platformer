shader_type canvas_item;

uniform vec4 glow_tint : source_color = vec4(0.55, 0.85, 1.0, 1.0);
uniform float pulse_speed : hint_range(0.2, 6.0) = 2.0;
uniform float pulse_strength : hint_range(0.0, 0.6) = 0.22;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	float bright_mask = smoothstep(0.42, 0.88, lum);
	float pulse = 0.5 + 0.5 * sin(TIME * pulse_speed + UV.y * 6.0);
	vec3 out_rgb = tex.rgb + glow_tint.rgb * bright_mask * pulse * pulse_strength;
	COLOR = vec4(out_rgb, tex.a) * COLOR;
}
