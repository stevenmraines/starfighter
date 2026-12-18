shader_type spatial;
render_mode unshaded, blend_mix;

uniform vec4 target_color : source_color = vec4(1.0, 1.0, 1.0, 0.7);

void fragment() {
	ALBEDO = target_color.rgb;
}