shader_type canvas_item;
// Friendly cartoon lava for the volcano (on the Lava ColorRect): wavy glowing
// top edge, slow swirling warm colours and little popping bubbles.
// `rect_size` = the ColorRect size in px (set by the level builder).

uniform vec2 rect_size = vec2(10240.0, 384.0);
uniform vec4 hot : source_color = vec4(1.0, 0.86, 0.35, 1.0);
uniform vec4 mid : source_color = vec4(1.0, 0.45, 0.12, 1.0);
uniform vec4 deep : source_color = vec4(0.72, 0.13, 0.12, 1.0);
uniform vec4 crust : source_color = vec4(0.42, 0.08, 0.1, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 px = UV * rect_size;
	// Wavy surface 0..18 px below the top.
	float wave = 9.0 + 5.0 * sin(px.x * 0.02 + TIME * 1.6) + 4.0 * sin(px.x * 0.047 - TIME * 2.3);
	float depth = px.y - wave;
	if (depth < 0.0) {
		discard;
	}
	// Swirls.
	float n = noise(px * 0.012 + vec2(TIME * 0.25, TIME * 0.1));
	n += 0.5 * noise(px * 0.03 - vec2(TIME * 0.4, 0.0));
	float t = clamp(depth / 160.0 + (n - 0.75) * 0.35, 0.0, 1.0);
	vec3 col = mix(mid.rgb, deep.rgb, t);
	// Bright glowing rim at the surface, with a thin dark crust line on top.
	col = mix(hot.rgb, col, smoothstep(0.0, 22.0, depth));
	col = mix(crust.rgb, col, smoothstep(0.0, 3.5, depth));
	// Bubbles: one per 90 px cell, popping on a loop.
	vec2 cell = vec2(floor(px.x / 90.0), 0.0);
	float r = hash(cell);
	float phase = fract(TIME * (0.25 + r * 0.3) + r);
	vec2 centre = vec2((cell.x + 0.2 + 0.6 * hash(cell + 3.0)) * 90.0, wave + 26.0 - phase * 22.0);
	float radius = 5.0 + 6.0 * phase;
	float d = length(px - centre);
	float bubble = (1.0 - smoothstep(radius - 1.5, radius, d)) * step(phase, 0.9);
	col = mix(col, hot.rgb, bubble * 0.85);
	COLOR = vec4(col, 1.0);
}
