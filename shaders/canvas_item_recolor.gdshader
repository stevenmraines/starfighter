shader_type canvas_item;

uniform vec3 color : source_color = vec3(255,255,255);

void fragment() {
	COLOR.rgb = color;
}
