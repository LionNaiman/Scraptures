shader_type canvas_item;
// A golden hour horizon with heaps of scrap. A stand-in until there is a painted background.
const vec2 SIZE = vec2(480.0, 270.0);
const float HORIZON = 128.0;

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

// Uneven blocks on top of soft hills.
float heap(float x, float scale, float seed) {
	float block = floor(x / scale);
	return sin(x * 0.013 + seed) * 12.0 + sin(x * 0.031 + seed * 2.0) * 7.0 + hash(block + seed) * scale * 0.7;
}

float platform(vec2 p, vec2 center, vec2 radius) {
	return length((p - center) / radius);
}

void fragment() {
	vec2 p = floor(UV * SIZE);
	float bands = floor(p.y / HORIZON * 9.0) / 9.0;
	vec3 color = mix(vec3(0.42, 0.33, 0.52), vec3(0.98, 0.72, 0.42), clamp(bands, 0.0, 1.0));
	float sun = distance(p, vec2(150.0, 92.0));
	color = mix(color, vec3(1.0, 0.86, 0.56), step(sun, 38.0) * 0.45);
	color = mix(color, vec3(1.0, 0.94, 0.74), step(sun, 26.0));
	float cloud = sin((p.x + TIME * 2.5) * 0.03 + floor(p.y / 5.0) * 1.9) + sin(p.x * 0.011 + p.y * 0.2);
	color = mix(color, vec3(1.0, 0.8, 0.6), step(1.25, cloud) * step(p.y, 80.0) * 0.4);
	color = mix(color, vec3(0.62, 0.42, 0.44), step(HORIZON - 22.0 - heap(p.x, 13.0, 3.0), p.y));
	color = mix(color, vec3(0.4, 0.28, 0.34), step(HORIZON - 4.0 - heap(p.x + 90.0, 9.0, 8.0), p.y));
	if (p.y > HORIZON) {
		float depth = (p.y - HORIZON) / (SIZE.y - HORIZON);
		color = mix(vec3(0.7, 0.47, 0.32), vec3(0.5, 0.34, 0.28), floor(depth * 6.0) / 6.0);
		float speck = hash(p.x + p.y * 57.0);
		color *= 1.0 - 0.13 * step(0.965, speck) + 0.12 * step(speck, 0.02);
		float near_side = platform(p, vec2(88.0, 206.0), vec2(82.0, 17.0));
		float far_side = platform(p, vec2(395.0, 134.0), vec2(74.0, 14.0));
		float spot = min(near_side, far_side);
		color = mix(color, vec3(0.83, 0.62, 0.4), step(spot, 1.0));
		color = mix(color, vec3(0.45, 0.3, 0.27), step(spot, 0.72) * 0.45);
	}
	COLOR = vec4(color, 1.0);
}
