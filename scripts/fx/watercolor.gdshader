shader_type canvas_item;
// Full-screen watercolor / painted look (post-process on everything drawn below it):
// paper grain, slightly wobbly pigment edges, darker pigment pooling at colour edges,
// soft blotchy colour variation and a touch of granulation. Cheap: 5 screen taps + value noise.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float intensity : hint_range(0.0, 1.0) = 1.0;
uniform vec2 view_size = vec2(1920.0, 1080.0);
// Canvas transform of the level camera, so pigment blotches stick to the world.
uniform vec2 world_origin = vec2(0.0);
uniform float world_scale = 1.0;
uniform vec3 paper_color : source_color = vec3(0.98, 0.95, 0.88);
uniform float wobble_px = 2.2;
uniform float edge_darkening = 0.2;
uniform float blotch_strength = 0.16;
uniform float grain_strength = 0.10;
uniform float paper_mix = 0.10;
// Keep colours vivid for kids: paper and pooling slightly dull them.
uniform float saturation = 1.12;
// Light (per world mood, see watercolor.gd): soft bloom around bright parts, slanting
// light shafts from the top, a gentle vignette and a colour grade.
uniform float bloom = 0.3;
uniform float bloom_threshold = 0.6;
uniform float shafts = 0.0;
uniform vec3 shaft_color : source_color = vec3(1.0, 0.95, 0.75);
uniform float vignette = 0.2;
uniform vec3 grade : source_color = vec3(1.0, 1.0, 1.0);
// Touch screens (phones): a lighter pass (no wobble, no pigment pools, no bloom) so the frame fits.
uniform bool lite = false;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 4; k++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(17.1, 9.7);
		a *= 0.5;
	}
	return v;
}

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec2 px = SCREEN_UV * view_size;
	vec2 world = (px - world_origin) / max(world_scale, 0.001);

	// Wobbly pigment: warp the lookup a little with world-space noise.
	vec2 uv = SCREEN_UV;
	if (!lite) {
		vec2 warp = vec2(fbm(world * 0.03), fbm(world * 0.03 + vec2(31.0, 7.0))) - 0.5;
		uv += warp * 2.0 * wobble_px * intensity / view_size;
	}
	vec3 col = textureLod(screen_tex, uv, 0.0).rgb;

	// Pigment pools at the borders of colour areas: darken where colour changes.
	if (!lite) {
		vec2 d = 2.0 / view_size;
		vec3 cx = textureLod(screen_tex, uv + vec2(d.x, 0.0), 0.0).rgb - textureLod(screen_tex, uv - vec2(d.x, 0.0), 0.0).rgb;
		vec3 cy = textureLod(screen_tex, uv + vec2(0.0, d.y), 0.0).rgb - textureLod(screen_tex, uv - vec2(0.0, d.y), 0.0).rgb;
		float edge = clamp(length(cx) + length(cy), 0.0, 1.0);
		// Leave the existing dark ink outlines alone, pool only on mid/light colours.
		edge *= smoothstep(0.12, 0.35, luma(col));
		col *= 1.0 - edge * edge_darkening * intensity;
	}

	// Uneven wash: large soft blotches (world space) + granulation.
	float blotch = (lite ? vnoise(world * 0.006 * 4.0) : fbm(world * 0.006)) - 0.5;
	float gran = (lite ? 0.0 : vnoise(world * 0.35) - 0.5);
	col *= 1.0 + (blotch * 2.0 * blotch_strength + gran * 0.05) * intensity;

	// Paper: fibres + grain in screen space (the paper does not move).
	float fibres = (lite ? vnoise(px * vec2(0.9, 0.25)) : fbm(px * vec2(0.9, 0.25))) - 0.5;
	float grain = hash(floor(px)) - 0.5;
	float paper = fibres * 0.6 + grain * 0.4;
	col *= 1.0 + paper * 2.0 * grain_strength * intensity;
	col = mix(col, col * paper_color + (1.0 - col) * paper_color * 0.15, paper_mix * intensity);

	// Bloom: the blurred bright parts glow back over the picture ("screen" blend keeps colours).
	// Soft wide blur with plain linear taps (no mipmaps: regenerating the screen mipmaps
	// every frame cost ~30 % of the frame). 2 rings of 4 taps, turned per pixel by a hash so
	// the paper grain hides the ghosting.
	if (!lite) {
	float rot = hash(FRAGCOORD.xy * 0.37) * 6.2831853;
	vec2 c1 = vec2(cos(rot), sin(rot));
	vec2 c2 = vec2(cos(rot + 0.7853982), sin(rot + 0.7853982));
	vec2 px_size = SCREEN_PIXEL_SIZE;
	vec3 blur = vec3(0.0);
	blur += texture(screen_tex, SCREEN_UV + c1 * 34.0 * px_size).rgb;
	blur += texture(screen_tex, SCREEN_UV - c1 * 34.0 * px_size).rgb;
	blur += texture(screen_tex, SCREEN_UV + vec2(-c1.y, c1.x) * 34.0 * px_size).rgb;
	blur += texture(screen_tex, SCREEN_UV - vec2(-c1.y, c1.x) * 34.0 * px_size).rgb;
	blur *= 0.1;
	vec3 wide = vec3(0.0);
	wide += texture(screen_tex, SCREEN_UV + c2 * 110.0 * px_size).rgb;
	wide += texture(screen_tex, SCREEN_UV - c2 * 110.0 * px_size).rgb;
	wide += texture(screen_tex, SCREEN_UV + vec2(-c2.y, c2.x) * 110.0 * px_size).rgb;
	wide += texture(screen_tex, SCREEN_UV - vec2(-c2.y, c2.x) * 110.0 * px_size).rgb;
	blur += wide * 0.15;
	vec3 glow = max(blur - vec3(bloom_threshold), vec3(0.0)) * (bloom * 2.6);
	col = 1.0 - (1.0 - col) * (1.0 - clamp(glow, 0.0, 0.85));
	}

	// Light shafts: slow slanting beams, strongest at the top of the screen.
	if (shafts > 0.0) {
		float r = SCREEN_UV.x + SCREEN_UV.y * 0.5;
		float beams = (0.5 + 0.5 * sin(r * 9.0 + TIME * 0.2)) * (0.5 + 0.5 * sin(r * 23.0 - TIME * 0.13 + 1.7));
		float fade = pow(clamp(1.0 - SCREEN_UV.y, 0.0, 1.0), 1.4);
		col += shaft_color * beams * beams * fade * shafts * 0.55;
	}

	// Vignette and colour grade.
	float edge_dist = length((SCREEN_UV - 0.5) * vec2(1.15, 1.0));
	col *= 1.0 - smoothstep(0.38, 1.0, edge_dist) * vignette;
	col *= mix(vec3(1.0), grade, intensity);

	col = mix(vec3(luma(col)), col, mix(1.0, saturation, intensity));
	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
