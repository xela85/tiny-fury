shader_type canvas_item;
// Ground decorations (ground_dressing.gd): grass blades sway gently in the wind.
// Only vertices with UV.y > 0 (blade tips) move.

void vertex() {
	vec2 wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	VERTEX.x += UV.y * (sin(TIME * 1.7 + wp.x * 0.021) * 2.2 + sin(TIME * 3.1 + wp.x * 0.05) * 0.8);
}
