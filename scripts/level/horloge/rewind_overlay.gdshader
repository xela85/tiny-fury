shader_type canvas_item;
// Rewind look (Clock world): a violet veil, darker at the edges, with soft
// lines running UP the screen (time going backwards). No screen reading.
uniform float amount = 0.0;
uniform float t = 0.0;

void fragment() {
	vec2 uv = UV;
	float vig = smoothstep(0.3, 0.85, distance(uv, vec2(0.5)));
	float band = fract(uv.y * 18.0 + t * 1.6);
	float lines = smoothstep(0.0, 0.06, band) * (1.0 - smoothstep(0.06, 0.16, band));
	float a = amount * (0.1 + 0.42 * vig + 0.07 * lines);
	vec3 col = mix(vec3(0.42, 0.3, 0.92), vec3(0.95, 0.85, 1.0), lines * 0.6);
	COLOR = vec4(col, a);
}
