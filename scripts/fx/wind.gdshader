shader_type canvas_item;
// Wind you can see: whatever is behind the rect ripples in the wind's
// direction and soft pale ribbons flow through. `power` (0..1) is set by the
// zone's script (gust.gd blowing / resting, updraft.gd always on).
// `dir` = the wind direction, e.g. (1, 0) right, (0, -1) up.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec2 rect_size = vec2(384.0, 192.0);
uniform vec2 dir = vec2(1.0, 0.0);
uniform float power = 1.0;
uniform vec4 ribbon : source_color = vec4(1.0, 1.0, 1.0, 0.35);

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
	vec2 d = normalize(dir);
	vec2 side = vec2(-d.y, d.x);
	float along = dot(px, d);
	float across = dot(px, side);
	float t = TIME;
	// Soft edges so the zone has no hard border.
	vec2 e = min(px, rect_size - px);
	float mask = smoothstep(0.0, 40.0, min(e.x, e.y)) * power;
	// Ripples travelling with the wind.
	float w = sin(along * 0.05 - t * 9.0 + noise(vec2(across * 0.03, t)) * 4.0);
	vec2 bend = (d * w * 3.0 + side * sin(along * 0.03 - t * 6.0) * 2.5) * mask;
	vec3 col = textureLod(screen_tex, SCREEN_UV + bend * SCREEN_PIXEL_SIZE, 0.0).rgb;
	// Ribbons: long stretched noise streaks rushing along the wind.
	float s = noise(vec2(along * 0.012 - t * 3.2, across * 0.09));
	s *= noise(vec2(along * 0.006 - t * 1.4 + 9.0, across * 0.05 + 3.0));
	float rib = smoothstep(0.22, 0.42, s);
	col = mix(col, ribbon.rgb, rib * ribbon.a * mask);
	COLOR = vec4(col, 1.0);
}
