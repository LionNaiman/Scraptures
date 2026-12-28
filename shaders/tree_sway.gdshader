shader_type canvas_item;
// Leans the tree from its trunk and rustles the leaves. The trunk's foot never moves.
#include "res://shaders/wind.gdshaderinc"

uniform float lean_pixels = 1.6;
varying flat vec2 tree;
varying vec4 tint;

void vertex() {
	tint = COLOR;
	tree = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	float height = 1.0 - UV.y;
	float breeze = 0.5 * sin(TIME * 1.3 + tree.x * 0.05 + tree.y * 0.03);
	VERTEX.x += (breeze + 2.0 * gust(tree, TIME)) * lean_pixels * height * wind_strength;
}

void fragment() {
	// Whole-pixel steps keep the leaves crisp.
	vec2 pixel = floor(UV / TEXTURE_PIXEL_SIZE);
	float leaves = 1.0 - smoothstep(0.55, 0.75, UV.y);
	float rustle = sin(TIME * 2.6 + pixel.y * 0.35 + floor(pixel.x / 9.0) * 1.7 + tree.x);
	float shift = step(0.75 - 0.35 * gust(tree, TIME), rustle) * leaves * step(0.01, wind_strength);
	vec2 uv = UV - vec2(0.0, shift * TEXTURE_PIXEL_SIZE.y);
	COLOR = texture(TEXTURE, max(uv, vec2(0.0))) * tint;
}
