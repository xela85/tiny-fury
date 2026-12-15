shader_type canvas_item;
// Friendly cartoon lava for the volcano (on the Lava ColorRect): a wavy glowing
// top edge, slow rolling currents (domain-warped noise), drifting dark crust
// plates with glowing cracks, a breathing glow and little popping bubbles.
// `rect_size` = the ColorRect size in px (set by the level builder).
// `falling` = a lavafall: the currents pour down instead of rolling sideways.

uniform vec2 rect_size = vec2(10240.0, 384.0);
uniform vec4 hot : source_color = vec4(1.0, 0.86, 0.35, 1.0);
uniform vec4 mid : source_color = vec4(1.0, 0.45, 0.12, 1.0);
uniform vec4 deep : source_color = vec4(0.72, 0.13, 0.12, 1.0);
uniform vec4 crust : source_color = vec4(0.42, 0.08, 0.1, 1.0);
uniform bool falling = false;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	return 0.55 * noise(p) + 0.3 * noise(p * 2.1 + 3.7) + 0.15 * noise(p * 4.3 - 1.3);
}

// Distance to the nearest crack between cells (F2 - F1 of a Voronoi).
float cracks(vec2 p, float t) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = hash2(i + g);
			o = 0.5 + 0.4 * sin(t * 0.6 + 6.2831 * o);
			float d = length(g + o - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return d2 - d1;
}

void fragment() {
	vec2 px = UV * rect_size;
	float t = TIME;
	vec2 flow = falling ? vec2(0.0, -t * 160.0) : vec2(-t * 14.0, 0.0);
	// Wavy surface 0..18 px below the top (none on a lavafall).
	float wave = falling ? 0.0 : 9.0 + 5.0 * sin(px.x * 0.02 + t * 1.6) + 4.0 * sin(px.x * 0.047 - t * 2.3)
			+ 1.5 * sin(px.x * 0.11 + t * 3.1);
	float depth = px.y - wave;
	if (depth < 0.0) {
		discard;
	}
	vec2 p = px + flow;
	// Rolling currents: noise warped by noise.
	vec2 warp = vec2(fbm(p * 0.008 + vec2(0.0, t * 0.15)), fbm(p * 0.008 + vec2(5.2, -t * 0.12)));
	float n = fbm(p * 0.012 + warp * 2.2);
	float shade = clamp((falling ? 0.35 : depth / 170.0) + (n - 0.5) * 0.7, 0.0, 1.0);
	vec3 col = mix(mid.rgb, deep.rgb, shade);
	// Bright veins where the currents meet.
	float vein = 1.0 - smoothstep(0.0, 0.06, abs(n - 0.52));
	col = mix(col, hot.rgb, vein * 0.55);
	// Crust plates: dark rafts with glowing cracks, only on calmer patches.
	vec2 cp = p * vec2(0.022, 0.034) + warp * 0.6;
	float edge = cracks(cp, t);
	float plates = smoothstep(0.45, 0.62, fbm(p * 0.004 + 11.0)) * (falling ? 0.0 : 1.0);
	float plate = smoothstep(0.06, 0.16, edge) * plates;
	col = mix(col, mix(crust.rgb, deep.rgb, 0.35), plate * 0.75);
	col += hot.rgb * (1.0 - smoothstep(0.0, 0.07, edge)) * plates * 0.45;
	// Breathing glow.
	col *= 1.0 + 0.08 * sin(t * 2.0 + px.x * 0.004);
	if (!falling) {
		// Bright glowing rim at the surface, with a thin dark crust line on top.
		col = mix(hot.rgb, col, smoothstep(0.0, 24.0, depth));
		col = mix(crust.rgb, col, smoothstep(0.0, 3.5, depth));
		// Bubbles: one per 90 px cell, rising, swelling and popping.
		vec2 cell = vec2(floor(px.x / 90.0), 0.0);
		float r = hash(cell);
		float phase = fract(t * (0.25 + r * 0.3) + r);
		vec2 centre = vec2((cell.x + 0.2 + 0.6 * hash(cell + 3.0)) * 90.0, wave + 26.0 - phase * 22.0);
		float radius = 5.0 + 6.0 * phase;
		float d = length(px - centre);
		float alive = step(phase, 0.9);
		float bubble = (1.0 - smoothstep(radius - 1.5, radius, d)) * alive;
		float ring = (1.0 - smoothstep(0.0, 1.6, abs(d - radius))) * alive;
		col = mix(col, hot.rgb, bubble * 0.8);
		col = mix(col, vec3(1.0, 0.97, 0.8), ring * 0.7);
	} else {
		// Lavafall: bright streaks pouring down and glowing edges.
		float streak = noise(vec2(px.x * 0.15, p.y * 0.01));
		col = mix(col, hot.rgb, smoothstep(0.6, 0.85, streak) * 0.6);
		float side = min(px.x, rect_size.x - px.x);
		col = mix(hot.rgb, col, smoothstep(0.0, 8.0, side));
	}
	COLOR = vec4(col, 1.0);
}
