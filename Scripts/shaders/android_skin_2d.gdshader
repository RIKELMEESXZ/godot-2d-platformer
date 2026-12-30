shader_type canvas_item;

uniform vec4 body_main : source_color = vec4(0.239, 0.863, 0.518, 1.0);
uniform vec4 body_light : source_color = vec4(0.494, 0.976, 0.706, 1.0);
uniform vec4 body_dark : source_color = vec4(0.118, 0.639, 0.353, 1.0);

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.05) {
		discard;
	}
	// Preserva contorno preto, olhos brancos e detalhes; remapeia somente os tons verdes chapados do corpo 2D
	bool is_green_body = (tex.g > tex.r + 0.06) && (tex.g > tex.b + 0.01);
	if (is_green_body) {
		vec3 target_rgb = body_main.rgb;
		if (tex.g > 0.80 && tex.r > 0.35) {
			target_rgb = body_light.rgb;
		} else if (tex.g < 0.60) {
			target_rgb = body_dark.rgb;
		}
		COLOR = vec4(target_rgb, tex.a) * v_modulate;
	} else {
		COLOR = tex * v_modulate;
	}
}
