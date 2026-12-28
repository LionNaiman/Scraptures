shader_type canvas_item;
// Grass, paths and water share one tile layer, so water and grass are recognized by their colors.
#include "res://shaders/wind.gdshaderinc"

uniform float water_motion = 1.0;
uniform float grass_green = 1.2; // How much greener than red a grass pixel is at least.
uniform vec3 glint_color : source_color = vec3(1.0, 0.93, 0.7);
varying vec2 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 base = COLOR; // Already contains the texture.
	vec2 pixel = floor(world);
	bool is_water = base.g > base.r * 1.8 && base.b > base.r * 1.8;
	bool is_grass = base.g > base.r * grass_green && base.g > base.b * 1.4;
	if (is_water) {
		float ripple = sin(pixel.y * 0.55 + 2.2 * sin(pixel.x * 0.07 + TIME * 0.7) + TIME * 1.1);
		ripple += 0.6 * sin(pixel.x * 0.16 - pixel.y * 0.21 - TIME * 0.9);
		float light = step(1.15, ripple) * 0.09 - step(ripple, -1.15) * 0.06;
		// Short horizontal glints that light up and fade at their own moments.
		vec2 cell = floor(pixel / vec2(5.0, 3.0));
		float twinkle = sin(TIME * (0.8 + hash(cell + 9.0)) + hash(cell) * 6.28);
		float glint = step(0.93, hash(cell + 3.0)) * smoothstep(0.75, 1.0, twinkle) * step(mod(pixel.y, 3.0), 0.5);
		base.rgb += light * water_motion;
		base.rgb = mix(base.rgb, glint_color, glint * 0.75 * water_motion);
	} else if (is_grass) {
		float blades = step(0.5, hash(floor(pixel / vec2(2.0, 3.0))));
		base.rgb *= 1.0 + gust(pixel, TIME) * (0.05 + 0.09 * blades) * wind_strength;
	}
	COLOR = base;
}
