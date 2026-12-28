shader_type canvas_item;
// Lights the whole creature up for a moment when it is hit.
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec3 flash_color : source_color = vec3(1.0);

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, flash_color, flash);
}
