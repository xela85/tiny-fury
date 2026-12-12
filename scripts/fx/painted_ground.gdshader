shader_type canvas_item;
// Painted ground, in world space so the 64px tiles never look repeated:
// large soft pigment blotches on every tile, plus lit pebbles scattered in the soil.
// soil_top: local y (0..64 in the tile) where soil starts; < 0 disables pebbles.

uniform float blotch_strength = 0.16;
uniform float blotch_size = 260.0;
uniform float soil_top = -1.0;
uniform float pebble_density = 0.22;

varying vec2 world_pos;

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i).x, hash2(i + vec2(1.0, 0.0)).x, u.x),
			mix(hash2(i + vec2(0.0, 1.0)).x, hash2(i + vec2(1.0, 1.0)).x, u.x), u.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	vec2 p = world_pos / blotch_size;
	float n = vnoise(p) * 0.6 + vnoise(p * 2.7 + 13.0) * 0.3 + vnoise(p * 7.1 + 5.0) * 0.1;
	c.rgb *= 1.0 + (n - 0.5) * 2.0 * blotch_strength;

	float local_y = mod(world_pos.y, 64.0);
	if (soil_top >= 0.0 && local_y > soil_top + (soil_top > 0.0 ? 6.0 : -1.0) && c.a > 0.99) {
		// pebbles: one candidate per 44px cell, lit from the top-left
		vec2 g = world_pos / 44.0;
		vec2 cell = floor(g);
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 id = cell + vec2(float(i), float(j));
				vec2 h = hash2(id);
				if (h.x > pebble_density) continue;
				vec2 centre = (id + 0.2 + 0.6 * hash2(id + 7.0)) * 44.0;
				vec2 radius = vec2(7.0 + 7.0 * h.y, 5.0 + 4.0 * h.y);
				vec2 d = (world_pos - centre) / radius;
				float r = length(d);
				vec2 ds = (world_pos - centre - vec2(2.0, 4.0)) / radius;
				float shadow = 1.0 - smoothstep(0.7, 1.3, length(ds));
				c.rgb *= 1.0 - shadow * 0.35 * step(1.0, r);
				float inside = 1.0 - smoothstep(0.9, 1.0, r);
				float light = clamp(0.6 - dot(d, vec2(0.5, 0.7)) * 0.6, 0.0, 1.0);
				vec3 stone = mix(vec3(0.42, 0.37, 0.33), vec3(0.86, 0.8, 0.7), light);
				stone = mix(stone, vec3(0.23, 0.15, 0.1), smoothstep(0.78, 0.95, r));
				c.rgb = mix(c.rgb, stone, inside);
			}
		}
	}
	COLOR = c;
}
