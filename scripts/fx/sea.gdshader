shader_type canvas_item;
// Friendly cartoon sea for the beach (on the Sea ColorRect): turquoise water
// with a wavy foamy top edge and drifting light streaks.
// `rect_size` = the ColorRect size in px (set by the level builder).

uniform vec2 rect_size = vec2(10240.0, 384.0);
uniform vec4 shallow : source_color = vec4(0.5, 0.92, 0.9, 0.9);
uniform vec4 deep : source_color = vec4(0.1, 0.5, 0.8, 0.95);
uniform vec4 foam : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
	vec2 px = UV * rect_size;
	float wave = 8.0 + 5.0 * sin(px.x * 0.02 + TIME * 1.4) + 4.0 * sin(px.x * 0.05 - TIME * 2.1);
	float depth = px.y - wave;
	if (depth < 0.0) {
		discard;
	}
	vec4 col = mix(shallow, deep, clamp(depth / 200.0, 0.0, 1.0));
	float streak = smoothstep(0.92, 1.0, sin(px.x * 0.03 + px.y * 0.05 + TIME));
	col.rgb += streak * 0.15;
	col = mix(foam, col, smoothstep(0.0, 8.0, depth));
	COLOR = col;
}
