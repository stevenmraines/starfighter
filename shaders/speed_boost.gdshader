shader_type canvas_item;

uniform bool animate = true;
uniform vec2 center = vec2(0.5, 0.5);
uniform sampler2D noise;
uniform float sample_radius_speed_modifier: hint_range(0.0, 50.0) = 10.0;
uniform float sample_radius_amplitude_modifier: hint_range(-1.0, 1.0) = -0.1;
uniform vec4 line_color: source_color = vec4(1.0);
uniform float center_radius: hint_range(0.0, 1.0) = 0.5;

const float pi = 3.14159265359;

void fragment() {
	float time_modifier = animate ? TIME : 1.0;
	float sample_radius = sin(time_modifier * sample_radius_speed_modifier) + sample_radius_amplitude_modifier;
	vec2 dist = UV - center;
	float angle = atan(dist.y / dist.x);
	vec2 sample = vec2(sample_radius * cos(angle), sample_radius * sin(angle));
	float noise_value = texture(noise, sample).r;
	vec4 color = mix(line_color, vec4(0.0), noise_value);
	color = mix(color, vec4(0.0), 1.0 - length(dist) - center_radius);
	COLOR = color;
}
