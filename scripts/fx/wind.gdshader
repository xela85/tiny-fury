shader_type canvas_item;
// Wind you can see: a soft glow and pale ribbons rushing in the wind's
// direction, fading out towards every edge so the zone has no border.
// Pure overlay (does not read the screen). `power` (0..1) is set by the
// zone's script (gust.gd blowing / resting, updraft.gd always on).
// `dir` = the wind direction, e.g. (1, 0) right, (0, -1) up.

uniform vec2 rect_size = vec2(384.0, 192.0);
uniform vec2 dir = vec2(1.0, 0.0);
uniform float power = 1.0;
uniform vec4 ribbon : source_color = vec4(1.0, 1.0, 1.0, 0.45);
uniform vec4 glow : source_color = vec4(0.87, 0.95, 1.0, 0.22);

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
	// Soft, wobbly edges: fade over a third of the zone on each side.
	vec2 c = abs(UV - 0.5) * 2.0;
	float wob = 0.08 * sin(px.x * 0.03 + px.y * 0.02 + t * 1.5);
	float mask = (1.0 - smoothstep(0.3, 1.0, c.x + wob)) * (1.0 - smoothstep(0.45, 1.0, c.y - wob));
	mask *= power;
	// Ribbons: long stretched noise streaks rushing along the wind.
	float s = noise(vec2(along * 0.012 - t * 3.2, across * 0.09));
	s *= noise(vec2(along * 0.006 - t * 1.4 + 9.0, across * 0.05 + 3.0));
	float rib = smoothstep(0.2, 0.42, s);
	// Breathing glow, brighter where the wind comes from.
	float g = glow.a * (0.75 + 0.25 * sin(along * 0.02 - t * 4.0));
	vec3 col = mix(glow.rgb, ribbon.rgb, rib);
	float a = max(g, rib * ribbon.a) * mask;
	COLOR = vec4(col, a);
}
