// Shared wind, so a gust reaches the grass and the trees at the same moment.
global uniform float wind_strength;

// 0 to 1. Wide bands that travel slowly to the right across the world.
float gust(vec2 world, float time) {
	float wave = sin(world.x * 0.009 + world.y * 0.004 - time * 0.9);
	wave += 0.5 * sin(world.x * 0.004 - time * 0.37);
	return smoothstep(0.55, 1.4, wave);
}
