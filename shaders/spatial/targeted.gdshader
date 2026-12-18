shader_type spatial;
render_mode unshaded, blend_mix;

uniform vec4 target_color : source_color = vec4(1.0, 0.2, 0.2, 1.0);
uniform float speed : hint_range(0.0, 20.0) = 6.0;
uniform float intensity : hint_range(0.0, 1.0) = 0.75;

void fragment() {
	float wave = 0.5 + 0.5 * sin(TIME * speed);
	ALBEDO = target_color.rgb;
	ALPHA = wave * intensity;
}