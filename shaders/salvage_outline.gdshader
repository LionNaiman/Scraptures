shader_type canvas_item;
// Draws only a pulsing edge around the picture, not the picture itself.
render_mode unshaded;

uniform vec4 glow_color : source_color = vec4(1.0, 0.78, 0.32, 1.0);
uniform float pulse_speed = 3.0;
const float MARGIN = 3.0;
const float WIDTH = 2.0;

// The picture is cut to the drawing, so make room around it for the edge.
void vertex() {
	vec2 side = UV * 2.0 - 1.0;
	VERTEX += side * MARGIN;
	UV += side * MARGIN * TEXTURE_PIXEL_SIZE;
}

float inside_picture(vec2 uv) {
	return step(0.0, uv.x) * step(0.0, uv.y) * step(uv.x, 1.0) * step(uv.y, 1.0);
}

void fragment() {
	float near = 0.0;
	float far = 0.0;
	for (int i = 0; i < 8; i++) {
		float angle = float(i) * 0.785398;
		vec2 offset = round(vec2(cos(angle), sin(angle)) * 1.2) * TEXTURE_PIXEL_SIZE;
		near = max(near, step(0.5, texture(TEXTURE, UV + offset).a) * inside_picture(UV + offset));
		far = max(far, step(0.5, texture(TEXTURE, UV + offset * WIDTH).a) * inside_picture(UV + offset * WIDTH));
	}
	float pulse = 0.5 + 0.5 * sin(TIME * pulse_speed);
	float inside = step(0.5, texture(TEXTURE, UV).a) * inside_picture(UV);
	float edge = max(near, far * 0.45) * (1.0 - inside);
	// A faint warm sheen over the drawing itself, only at the bright part of the pulse.
	COLOR = vec4(glow_color.rgb, max(edge * (0.45 + 0.55 * pulse), inside * 0.16 * pulse) * glow_color.a);
}
