shader_type canvas_item;
// Shows the previous picture and removes it in diagonal bands of large pixels.
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 cell = floor(UV * vec2(48.0, 27.0)) / vec2(48.0, 27.0);
	float order = (cell.x + (1.0 - cell.y)) * 0.5;
	order = order * 0.75 + 0.25 * fract(sin(dot(cell, vec2(12.9, 78.2))) * 43758.5);
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0, 0.95, 0.8), flash);
	COLOR.a *= step(progress, order + 0.001) * step(progress, 0.999);
}
