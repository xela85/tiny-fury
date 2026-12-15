shader_type canvas_item;
// Friendly cartoon sea for the beach (on the Sea / WaterFront ColorRects):
// turquoise water with a pale back wave and a foamy front wave, dancing
// caustic light, slanted sun rays, twinkling glints on the surface, and
// everything seen through the water gently wobbling (refraction).
// `rect_size` = the ColorRect size in px (set by the level builder).

uniform vec2 rect_size = vec2(10240.0, 384.0);
uniform vec4 shallow : source_color = vec4(0.5, 0.92, 0.9, 0.9);
uniform vec4 deep : source_color = vec4(0.1, 0.5, 0.8, 0.95);
uniform vec4 foam : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
// Bend of what is behind (px). 0 = plain see-through water: use 0 on water
// drawn IN FRONT of the heroine (WaterFront), which must not read the screen.
uniform float refraction = 5.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

// Caustic network: bright where two Voronoi cells meet.
float caustic(vec2 p, float t) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = 0.5 + 0.45 * sin(t + 6.2831 * hash2(i + g));
			float d = length(g + o - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return 1.0 - smoothstep(0.0, 0.07, d2 - d1);
}

float surface(float x, float t) {
	return 8.0 + 5.0 * sin(x * 0.02 + t * 1.4) + 4.0 * sin(x * 0.05 - t * 2.1) + 1.2 * sin(x * 0.13 + t * 3.3);
}

void fragment() {
	vec2 px = UV * rect_size;
	float t = TIME;
	float wave = surface(px.x, t);
	float back = 3.0 + 3.0 * sin(px.x * 0.031 - t * 1.1 + 1.7) + 2.0 * sin(px.x * 0.07 + t * 1.7);
	float depth = px.y - wave;
	if (depth < 0.0) {
		// Pale back wave peeking over the front one.
		if (px.y < back) {
			discard;
		}
		COLOR = vec4(mix(shallow.rgb, foam.rgb, 0.45), shallow.a * 0.7);
	} else {
		// What is behind the water, wobbling.
		float k = clamp(depth / 220.0, 0.0, 1.0);
		vec4 water = mix(shallow, deep, k);
		vec3 col = water.rgb;
		float alpha = water.a;
		if (refraction > 0.0) {
			vec2 bend = vec2(sin(px.y * 0.06 + t * 2.4 + px.x * 0.01), sin(px.x * 0.045 + t * 1.9)) * refraction;
			vec3 behind = textureLod(screen_tex, SCREEN_UV + bend * SCREEN_PIXEL_SIZE, 0.0).rgb;
			col = mix(behind, water.rgb, water.a);
			alpha = 1.0;
		}
		// Caustics, strongest near the surface.
		vec2 cw = vec2(sin(px.y * 0.05 + t * 0.8), sin(px.x * 0.04 - t * 0.7)) * 0.25;
		vec2 cp = px * vec2(0.016, 0.024) + cw;
		float c = caustic(cp, t * 0.8) * 0.6 + caustic(cp * 1.7 + 4.3, -t * 0.6) * 0.4;
		col += vec3(0.8, 1.0, 1.0) * c * 0.3 * (1.0 - smoothstep(6.0, 200.0, depth));
		// Slanted sun rays drifting slowly.
		float ray = sin((px.x + px.y * 0.45) * 0.012 + t * 0.35) * sin((px.x + px.y * 0.45) * 0.0047 - t * 0.2);
		col += vec3(0.9, 1.0, 1.0) * smoothstep(0.55, 1.0, ray) * 0.12 * (1.0 - smoothstep(20.0, 260.0, depth));
		// Foamy crest with a lacy, bubbly lower edge.
		float lace = 6.0 + 3.0 * sin(px.x * 0.21 + t * 2.0) + 2.0 * sin(px.x * 0.47 - t * 3.0);
		col = mix(foam.rgb, col, smoothstep(lace - 2.0, lace + 1.5, depth));
		vec2 bc = vec2(floor(px.x / 14.0), 0.0);
		vec2 bubble_at = vec2((bc.x + 0.5) * 14.0, wave + lace + 4.0 + 6.0 * hash(bc));
		float br = 1.5 + 2.0 * hash(bc + 7.0);
		col = mix(col, foam.rgb, (1.0 - smoothstep(br - 1.0, br, length(px - bubble_at))) * 0.8);
		// Twinkling glints just under the crest.
		vec2 gc = floor(px / vec2(36.0, 18.0));
		float gh = hash(gc + 31.0);
		float tw = pow(max(sin(t * (2.0 + 3.0 * gh) + gh * 30.0), 0.0), 12.0);
		vec2 gp = (gc + 0.5 + 0.3 * (hash2(gc) - 0.5)) * vec2(36.0, 18.0);
		vec2 gd = abs(px - gp);
		float star = max(1.0 - smoothstep(0.0, 1.2, gd.y) - gd.x / 6.0, 1.0 - smoothstep(0.0, 1.2, gd.x) - gd.y / 6.0);
		col += vec3(1.0) * clamp(star, 0.0, 1.0) * tw * (1.0 - smoothstep(12.0, 70.0, depth));
		COLOR = vec4(col, max(alpha, smoothstep(lace + 1.5, lace - 2.0, depth)));
	}
}
