shader_type canvas_item;
// One room of the flat (Menage world): the painted wall (or its furniture) is only
// drawn between the two walls of its room (`room`, world x), so the parallax of a
// room never spills into the next one. `clean` 0..1: from grey and dusty to bright;
// the dust goes away spot by spot. `shimmer` 0..1: a band of light when it is spotless.

uniform vec2 room = vec2(-1e9, 1e9);
uniform float clean = 1.0;
uniform float shimmer = 0.0;
uniform float dust_amount = 1.0;
uniform sampler2D dust : filter_linear, repeat_enable;

varying float world_x;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5);
}

float blotch(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world_x = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).x;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	c.a *= step(room.x, world_x) * step(world_x, room.y);
	if (clean < 0.999) {
		float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
		vec3 dirty = mix(vec3(lum), c.rgb, 0.5) * vec3(0.74, 0.7, 0.62);
		vec4 d = texture(dust, UV);
		dirty = mix(dirty, d.rgb, d.a * dust_amount);
		// each spot has its own moment to go
		float when = 0.15 + 0.7 * blotch(UV * vec2(11.0, 8.0));
		float soft = clean * 0.75 + 0.25 * smoothstep(when - 0.15, when + 0.15, clean);
		c.rgb = mix(dirty, c.rgb, soft);
	}
	if (shimmer > 0.0 && shimmer < 1.0) {
		float band = (UV.x + UV.y * 0.35) - shimmer * 1.6 + 0.1;
		c.rgb += (1.0 - smoothstep(0.0, 0.12, abs(band))) * 0.35;
	}
	COLOR = c;
}
