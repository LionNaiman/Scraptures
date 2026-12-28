shader_type canvas_item;
// Laid over the world: drifting cloud shadows, warm sun from the top left and a soft dark edge.
render_mode blend_premul_alpha, unshaded;

uniform float cloud_strength = 0.22;
uniform float sun_strength = 0.24;
uniform float edge_strength = 0.22;
uniform vec3 shadow_color : source_color = vec3(0.16, 0.12, 0.3);
uniform vec3 sun_color : source_color = vec3(1.0, 0.72, 0.35);
varying vec2 world;

// Without sin(): its rounding differs between neighboring cells on some graphics cards, which drew square cloud edges.
float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 p = floor(world / 2.0) * 2.0 / 170.0 - vec2(TIME * 0.055, TIME * 0.02);
	float cloud = smoothstep(0.5, 0.72, noise(p) * 0.7 + noise(p * 2.3) * 0.3) * cloud_strength;
	float edge = smoothstep(0.45, 0.95, distance(SCREEN_UV, vec2(0.5))) * edge_strength;
	float dark = 1.0 - (1.0 - cloud) * (1.0 - edge);
	float beams = 0.75 + 0.25 * sin((SCREEN_UV.x * 1.3 - SCREEN_UV.y) * 9.0 + TIME * 0.15);
	float sun = (1.0 - smoothstep(0.0, 1.1, length(SCREEN_UV))) * sun_strength * beams * (1.0 - cloud * 2.0);
	COLOR = vec4(shadow_color * dark + sun_color * sun, dark);
}
