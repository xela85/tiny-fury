shader_type canvas_item;
// Painted ground, in world space so the 64px tiles never look repeated.
// - every tile: large soft pigment blotches;
// - soil tiles (soil_top >= 0): one look per world (`style`), soft depth shading,
//   wavy strata, shading near exposed sides and rounded outer corners.
// The neighbourhood comes from `cell_map` (see scripts/fx/ground_dressing.gd):
// R = solid cells above this one (0 = surface), G = flags (1 left open, 2 right open,
// 4 top open, 8 bottom open, 16 soil cell). Without a map the soil still gets its
// world details, only the depth / edge effects are skipped.
// soil_top: local y (0..64 in the tile) where soil starts; < 0 = not soil (stone, bridge...).
// Styles: 0 jungle, 1 garden, 2 volcano, 3 ice, 4 beach, 5 candy, 6 moon, 7 clouds, 8 piano (music world), 9 riding-school sand (pony world), 10 circus ring, 11 clock (honey wood planks, brass trim), 12 flat (one painted floor per room).

uniform float blotch_strength = 0.16;
uniform float blotch_size = 260.0;
uniform float soil_top = -1.0;
uniform float pebble_density = 0.22; // kept for older tilesets, unused
uniform int style = 0;
uniform sampler2D cell_map : filter_nearest, repeat_disable;
uniform bool has_map = false;
uniform vec2 map_origin = vec2(0.0);
uniform vec2 map_cells = vec2(1.0);
// Painted ground textures (clock world): wood boards, and the rail on top.
uniform bool textured = false;
uniform sampler2D floor_tex : repeat_enable, filter_linear;
uniform sampler2D trim_tex : repeat_enable, filter_linear;
// Several floors in one level (flat): both textures hold `floor_rows` bands, one per
// room; `room_edges` = world x of the walls between them.
uniform float floor_rows = 1.0;
uniform vec3 room_edges = vec3(1e9);

const vec3 DEEP[13] = {
	vec3(0.25, 0.14, 0.08), vec3(0.22, 0.12, 0.07), vec3(0.08, 0.03, 0.04), vec3(0.16, 0.27, 0.5),
	vec3(0.62, 0.42, 0.24), vec3(0.45, 0.22, 0.13), vec3(0.2, 0.15, 0.38), vec3(0.6, 0.55, 0.82),
	vec3(0.36, 0.24, 0.55), vec3(0.62, 0.42, 0.22), vec3(0.42, 0.18, 0.2), vec3(0.22, 0.12, 0.07),
	vec3(0.36, 0.22, 0.26)
};
const float DEEP_AMOUNT[13] = {0.5, 0.5, 0.55, 0.45, 0.5, 0.45, 0.5, 0.35, 0.55, 0.4, 0.45, 0.45, 0.35};
const vec3 STRATA[13] = {
	vec3(0.85, 0.62, 0.38), vec3(0.8, 0.55, 0.34), vec3(0.55, 0.22, 0.16), vec3(0.85, 0.94, 1.0),
	vec3(1.0, 0.9, 0.7), vec3(1.0, 0.85, 0.9), vec3(0.75, 0.7, 0.95), vec3(1.0, 1.0, 1.0),
	vec3(0.7, 0.55, 0.95), vec3(1.0, 0.85, 0.55), vec3(1.0, 0.88, 0.6), vec3(1.0, 0.82, 0.45),
	vec3(1.0, 0.95, 0.85)
};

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

// Distance to the nearest crack (cell border of a jittered grid), in grid units.
float crack_dist(vec2 p) {
	vec2 cell = floor(p);
	float f1 = 9.0;
	float f2 = 9.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 id = cell + vec2(float(i), float(j));
			float d = length(p - id - hash2(id));
			if (d < f1) { f2 = f1; f1 = d; } else if (d < f2) { f2 = d; }
		}
	}
	return f2 - f1;
}

// Lit stone (pebble, basalt, chocolate chip), lit from the top-left.
vec3 stone(vec2 d, float r, vec3 dark, vec3 light) {
	float l = clamp(0.6 - dot(d, vec2(0.5, 0.7)) * 0.6, 0.0, 1.0);
	vec3 s = mix(dark, light, l);
	return mix(s, dark * 0.55, smoothstep(0.75, 0.98, r));
}

// One scattered detail per grid cell (3x3 neighbourhood), shape picked by the world style.
vec3 details(vec3 col, vec2 wp, float depth) {
	float grid = style == 5 ? 30.0 : (style == 6 ? 70.0 : 46.0);
	vec2 g = wp / grid;
	vec2 cell = floor(g);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 id = cell + vec2(float(i), float(j));
			vec2 h = hash2(id + float(style) * 17.0);
			vec2 h2 = hash2(id + 7.0);
			vec2 centre = (id + 0.2 + 0.6 * h2) * grid;
			vec2 rel = wp - centre;
			if (style <= 1) {
				// pebbles of many sizes, warm or grey, rarer near the surface
				if (h.x > 0.26 || (depth < 30.0 && h.x > 0.1)) continue;
				float big = h.y * h.y;
				vec2 rad = vec2(4.0 + 12.0 * big, 3.0 + 8.0 * big);
				vec2 d = rel / rad;
				float r = length(d);
				float sh = 1.0 - smoothstep(0.7, 1.3, length((rel - vec2(2.0, 3.5)) / rad));
				col *= 1.0 - sh * 0.3 * step(1.0, r);
				vec3 light = mix(vec3(0.86, 0.8, 0.7), vec3(0.95, 0.75, 0.55), h2.x);
				col = mix(col, stone(d, r, light * 0.48, light), 1.0 - smoothstep(0.88, 1.0, r));
			} else if (style == 2) {
				// dark basalt lumps with a warm rim
				if (h.x > 0.2) continue;
				vec2 rad = vec2(7.0 + 10.0 * h.y, 5.0 + 6.0 * h.y);
				vec2 d = rel / rad;
				float r = length(d);
				col = mix(col, stone(d, r, vec3(0.1, 0.07, 0.08), vec3(0.42, 0.33, 0.33)), 1.0 - smoothstep(0.88, 1.0, r));
			} else if (style == 3) {
				// frozen air bubbles: light rings with a glint
				if (h.x > 0.3) continue;
				float rad = 3.0 + 7.0 * h.y;
				float r = length(rel) / rad;
				float ring = smoothstep(0.65, 0.85, r) * (1.0 - smoothstep(0.85, 1.05, r));
				col = mix(col, vec3(0.92, 0.97, 1.0), ring * 0.7);
				col = mix(col, vec3(1.0), (1.0 - smoothstep(0.0, 0.3, length(rel / rad + vec2(0.35, 0.35)))) * 0.9);
				col = mix(col, col * 1.08 + 0.04, (1.0 - smoothstep(0.6, 0.7, r)) * 0.6);
			} else if (style == 4) {
				// sea shells: little fans with ridges, rotated a bit
				if (h.x > 0.22) continue;
				float a = (h.y - 0.5) * 1.6;
				vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * rel;
				float rad = 7.0 + 6.0 * h2.y;
				float r = length(q) / rad;
				float fan = (1.0 - smoothstep(0.9, 1.0, r)) * step(q.y, rad * 0.25);
				float ang = atan(q.x, -q.y + rad * 0.25);
				float ridge = 0.5 + 0.5 * cos(ang * 9.0);
				vec3 shell = mix(vec3(1.0, 0.86, 0.8), vec3(0.98, 0.66, 0.6), h2.x);
				shell *= 0.82 + 0.18 * ridge;
				col *= 1.0 - 0.25 * (1.0 - smoothstep(0.8, 1.3, length((q - vec2(1.5, 2.5)) / rad))) * (1.0 - fan);
				col = mix(col, shell, fan);
			} else if (style == 5) {
				// sprinkles (rotated capsules) and chocolate chips
				if (h.x > 0.42) continue;
				if (h.x < 0.08) {
					vec2 d = rel / vec2(6.0, 5.0);
					float r = length(d);
					col = mix(col, stone(d, r, vec3(0.24, 0.12, 0.07), vec3(0.55, 0.32, 0.2)), 1.0 - smoothstep(0.85, 1.0, r));
					continue;
				}
				float a = h.y * 6.283;
				vec2 dir = vec2(cos(a), sin(a));
				float t = clamp(dot(rel, dir), -4.5, 4.5);
				float dist = length(rel - dir * t);
				int k = int(h2.x * 5.0);
				vec3 c5 = k == 0 ? vec3(1.0, 0.45, 0.6) : (k == 1 ? vec3(0.5, 0.82, 1.0) : (k == 2 ? vec3(1.0, 0.9, 0.4) : (k == 3 ? vec3(0.6, 0.9, 0.55) : vec3(1.0, 1.0, 1.0))));
				col = mix(col, c5, 1.0 - smoothstep(1.6, 2.4, dist));
			} else if (style == 6) {
				// craters: shaded bowl with a lit lower rim
				if (h.x > 0.3) continue;
				float rad = 6.0 + 16.0 * h.y * h.y;
				vec2 d = rel / vec2(rad, rad * 0.8);
				float r = length(d);
				float inside = 1.0 - smoothstep(0.85, 1.0, r);
				float shade = clamp(dot(d, vec2(-0.5, -0.8)), -1.0, 1.0);
				col = mix(col, col * (0.82 + 0.18 * -shade), inside);
				float rim = smoothstep(0.85, 1.0, r) * (1.0 - smoothstep(1.0, 1.25, r));
				col = mix(col, col * 1.25 + 0.05, rim * clamp(d.y + 0.3, 0.0, 1.0));
				col = mix(col, col * 0.8, rim * clamp(-d.y + 0.3, 0.0, 1.0));
			} else if (style == 8) {
				continue; // the piano keys are drawn in fragment()
			} else if (style == 9) {
				// straw: short pale dashes and a few darker wood chips
				if (h.x > 0.5) continue;
				float a = h.y * 3.1416;
				vec2 dir = vec2(cos(a), sin(a));
				float t = clamp(dot(rel, dir), -7.0, 7.0);
				float dist = length(rel - dir * t);
				vec3 sc = h2.x < 0.25 ? vec3(0.55, 0.36, 0.18) : vec3(1.0, 0.9, 0.52);
				col = mix(col, sc, 1.0 - smoothstep(0.9, 1.7, dist));
			} else if (style == 11) {
				// clock: tiny brass screw heads here and there
				if (h.x > 0.2) continue;
				float r = length(rel);
				vec3 brass = mix(vec3(0.55, 0.38, 0.14), vec3(1.0, 0.85, 0.45), clamp(0.5 - rel.y * 0.15, 0.0, 1.0));
				col = mix(col, brass, 1.0 - smoothstep(3.0, 4.2, r));
				col = mix(col, vec3(0.3, 0.2, 0.08), (1.0 - smoothstep(0.6, 1.4, abs(rel.x - rel.y * 0.3))) * (1.0 - smoothstep(2.4, 3.2, r)));
			} else if (style == 10) {
				// circus sawdust: little confetti squares in party colours
				if (h.x > 0.45) continue;
				vec2 q = abs(rel) - vec2(2.6);
				float sq = length(max(q, 0.0));
				vec3 cc = h2.x < 0.25 ? vec3(1.0, 0.43, 0.57) : (h2.x < 0.5 ? vec3(1.0, 0.82, 0.29) : (h2.x < 0.75 ? vec3(0.44, 0.82, 1.0) : vec3(0.61, 0.88, 0.42)));
				col = mix(col, cc, (1.0 - smoothstep(0.0, 1.2, sq)) * 0.85);
			} else {
				// clouds: soft lighter puffs and a few twinkles
				if (h.x > 0.35) continue;
				float rad = 10.0 + 14.0 * h.y;
				float r = length(rel) / rad;
				col = mix(col, mix(col * 0.86, vec3(1.0), smoothstep(0.2, -0.6, rel.y / rad)), (1.0 - smoothstep(0.55, 1.0, r)) * 0.75);
				if (h.x < 0.1) {
					float tw = 0.6 + 0.4 * sin(TIME * 2.5 + h2.x * 20.0);
					float star = max(1.0 - smoothstep(0.0, 1.2, abs(rel.x)) , 1.0 - smoothstep(0.0, 1.2, abs(rel.y)));
					star *= 1.0 - smoothstep(1.0, 6.0, length(rel));
					col = mix(col, vec3(1.0, 0.98, 0.85), star * tw);
				}
			}
		}
	}
	return col;
}

float room_at(float x) {
	return step(room_edges.x, x) + step(room_edges.y, x) + step(room_edges.z, x);
}

vec3 floor_paint(vec2 uv) {
	if (floor_rows < 1.5) return texture(floor_tex, uv).rgb;
	return textureLod(floor_tex, vec2(uv.x, (room_at(world_pos.x) + clamp(fract(uv.y), 0.006, 0.994)) / floor_rows), 0.0).rgb;
}

vec3 trim_paint(vec2 uv) {
	if (floor_rows < 1.5) return texture(trim_tex, uv).rgb;
	return textureLod(trim_tex, vec2(uv.x, (room_at(world_pos.x) + clamp(uv.y, 0.03, 0.97)) / floor_rows), 0.0).rgb;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	vec2 p = world_pos / blotch_size;
	float n = vnoise(p) * 0.6 + vnoise(p * 2.7 + 13.0) * 0.3 + vnoise(p * 7.1 + 5.0) * 0.1;
	c.rgb *= 1.0 + (n - 0.5) * 2.0 * blotch_strength;
	if (style == 8 && c.g > c.r * 1.05 && c.g > c.b * 1.05) {
		// the music meadow is cotton-candy pink, not green
		c.rgb = vec3(c.g * 1.0, c.g * 0.42 + c.r * 0.15, c.g * 0.85 + c.b * 0.2);
	}

	if (soil_top >= 0.0) {
		vec2 local = mod(world_pos, 64.0);
		float above = 0.0;
		int flags = 0;
		if (has_map) {
			vec2 cell = floor((world_pos - map_origin) / 64.0);
			if (cell.x >= 0.0 && cell.y >= 0.0 && cell.x < map_cells.x && cell.y < map_cells.y) {
				vec4 m = texelFetch(cell_map, ivec2(cell), 0);
				flags = int(m.g * 255.0 + 0.5);
				above = (flags & 16) != 0 ? floor(m.r * 255.0 + 0.5) : 0.0;
				if ((flags & 16) == 0) flags = 0;
			}
		}
		float surface = soil_top > 0.0 ? soil_top : 0.0;
		float depth = above * 64.0 + local.y - surface;
		bool in_soil = c.a > 0.99 && (soil_top <= 0.0 || local.y > soil_top + 5.0 || above > 0.0);
		if (in_soil) {
			float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
			if (style == 8) {
				// a giant piano: cream white keys, dark gaps, black keys from the top
				c.rgb = vec3(0.97, 0.94, 0.86) * (0.9 + 0.1 * n);
				float kx = world_pos.x / 48.0;
				float k = floor(kx + 0.5);
				float db = abs(world_pos.x - k * 48.0);
				c.rgb *= 1.0 - (1.0 - smoothstep(0.5, 2.2, db)) * 0.55 * step(5.0, depth);
				float gap = mod(k, 7.0);
				bool black = gap != 3.0 && gap != 0.0;
				if (black && db < 13.0 && depth > 8.0 && depth < 104.0) {
					c.rgb = mix(vec3(0.07, 0.05, 0.13), vec3(0.28, 0.24, 0.4), smoothstep(8.0, 12.0, db) * 0.6);
				}
			} else if (style == 9) {
				// riding-school sand: warm beige, lighter in the sun
				c.rgb = vec3(0.93, 0.76, 0.5) * (0.55 + 0.9 * lum) * (0.92 + 0.16 * n);
			} else if (style >= 11 && textured) {
				// clock: painted honey boards (depth shading below)
				c.rgb = floor_paint(vec2(world_pos.x / 512.0, depth / 128.0)) * (0.95 + 0.1 * n);
			} else if (style == 11) {
				// clock: honey wood planks (staggered joints, grain) under a brass trim with rivets
				float row = floor(depth / 32.0);
				float px = world_pos.x + row * 83.0;
				float joint = abs(fract(px / 192.0) - 0.5) * 192.0;
				float grain = vnoise(vec2(world_pos.x / 70.0, depth / 6.0 + row * 7.0));
				c.rgb = vec3(0.78, 0.5, 0.27) * (0.55 + 0.9 * lum) * (0.86 + 0.22 * grain);
				c.rgb *= 1.0 - (1.0 - smoothstep(0.5, 2.0, fract(depth / 32.0) * 32.0)) * 0.3 * step(20.0, depth);
				c.rgb *= 1.0 - (1.0 - smoothstep(0.0, 1.8, 96.0 - joint)) * 0.35 * step(20.0, depth);
				if (depth > 4.0 && depth < 20.0) {
					vec3 brass = mix(vec3(0.62, 0.44, 0.16), vec3(1.0, 0.86, 0.48), 1.0 - smoothstep(4.0, 18.0, depth));
					c.rgb = mix(c.rgb, brass * (0.92 + 0.12 * n), smoothstep(4.0, 6.0, depth) * (1.0 - smoothstep(18.0, 20.0, depth)));
					float rv = length(vec2(mod(world_pos.x, 48.0) - 24.0, depth - 12.0));
					c.rgb = mix(c.rgb, vec3(1.0, 0.95, 0.7), 1.0 - smoothstep(2.5, 3.6, rv));
				}
			} else if (style == 10) {
				// circus ring: warm sawdust under a red and cream striped ring curb
				c.rgb = vec3(0.9, 0.68, 0.45) * (0.55 + 0.9 * lum) * (0.92 + 0.16 * n);
				// watercolour wash: warm rose / golden patches instead of one flat tone
				float wash = vnoise(world_pos / 150.0 + vec2(3.0, 7.0));
				c.rgb = mix(c.rgb, c.rgb * vec3(1.18, 0.72, 0.74), smoothstep(0.4, 0.75, wash) * 0.9);
				c.rgb = mix(c.rgb, c.rgb * vec3(1.08, 1.1, 0.7), smoothstep(0.5, 0.2, wash) * 0.7);
				// raked arcs (the ring is combed) and fine sawdust speckle
				float rake = sin((world_pos.x + 40.0 * sin(depth / 38.0)) / 26.0 + depth / 14.0);
				c.rgb *= 1.0 - 0.13 * smoothstep(0.5, 1.0, rake) * step(14.0, depth);
				float grain = hash2(floor(world_pos / 3.0)).x;
				c.rgb *= 0.93 + 0.14 * grain;
				// plum shadow under the curb, like the painted ring wall
				c.rgb = mix(c.rgb, vec3(0.45, 0.22, 0.3), (1.0 - smoothstep(40.0, 140.0, depth)) * step(40.0, depth) * 0.3);
				if (depth > 6.0 && depth < 40.0) {
					float st = step(0.5, fract((world_pos.x + depth) / 56.0));
					vec3 curb = mix(vec3(0.86, 0.2, 0.28), vec3(1.0, 0.93, 0.82), st);
					c.rgb = mix(c.rgb, curb * (0.9 + 0.1 * n), smoothstep(6.0, 9.0, depth) * (1.0 - smoothstep(37.0, 40.0, depth)));
				}
			}
			// soft darkening with depth, and gentle wavy strata
			float dd = clamp(depth / 360.0, 0.0, 1.0);
			c.rgb = mix(c.rgb, DEEP[style], dd * dd * (3.0 - 2.0 * dd) * DEEP_AMOUNT[style]);
			float wave = depth + 22.0 * vnoise(vec2(world_pos.x / 120.0, above));
			float band = abs(fract(wave / 58.0) - 0.5) * 2.0;
			c.rgb = mix(c.rgb, STRATA[style] * (0.6 + 0.4 * n), (1.0 - smoothstep(0.0, 0.14, band)) * 0.13 * step(14.0, depth) * (textured ? 0.0 : 1.0));
			// cracks (volcano glows, ice and moon only lines)
			if (style == 2 || style == 3 || style == 6) {
				float cd = crack_dist(world_pos / (style == 6 ? 120.0 : 85.0)) * 85.0;
				float broken = step(0.42, vnoise(world_pos / 70.0));
				float line = (1.0 - smoothstep(0.6, 2.2, cd)) * broken * step(10.0, depth);
				if (style == 2) {
					float pulse = 0.65 + 0.35 * sin(TIME * 1.8 + vnoise(world_pos / 90.0) * 9.0);
					vec3 glow = mix(vec3(1.0, 0.35, 0.05), vec3(1.0, 0.82, 0.3), 1.0 - smoothstep(0.0, 1.2, cd));
					float halo = (1.0 - smoothstep(1.0, 7.0, cd)) * broken * step(10.0, depth) * 0.35;
					c.rgb = mix(c.rgb, vec3(1.0, 0.4, 0.1), halo * pulse);
					c.rgb = mix(c.rgb, glow, line * pulse);
				} else if (style == 3) {
					c.rgb = mix(c.rgb, vec3(0.93, 0.98, 1.0), line * 0.55);
				} else {
					c.rgb = mix(c.rgb, c.rgb * 0.7, line * 0.6);
				}
			}
			if (style == 3) {
				// diagonal glints in the ice
				float s = abs(fract((world_pos.x + world_pos.y * 0.6) / 260.0) - 0.5);
				c.rgb += (1.0 - smoothstep(0.0, 0.035, s)) * 0.1;
			}
			if (style == 4) {
				// sand ripples near the surface
				float rip = abs(fract((depth + 5.0 * sin(world_pos.x / 31.0)) / 15.0) - 0.5);
				c.rgb *= 1.0 - (1.0 - smoothstep(0.0, 0.12, rip)) * 0.12 * (1.0 - smoothstep(40.0, 160.0, depth));
			}
			if (style <= 1 && depth > 6.0 && depth < 70.0) {
				// roots just under the grass
				float ry = 30.0 + 14.0 * vnoise(vec2(world_pos.x / 55.0, 3.0)) + 6.0 * sin(world_pos.x / 17.0);
				float on = step(0.55, vnoise(vec2(world_pos.x / 90.0, 9.0)));
				float rl = 1.0 - smoothstep(1.2, 2.6, abs(depth - ry));
				c.rgb = mix(c.rgb, vec3(0.3, 0.17, 0.09), rl * on * 0.75);
			}
			if (style == 0 && depth > 50.0) {
				// rare little dino bones in the jungle soil
				vec2 fc = floor(world_pos / 230.0);
				vec2 fh = hash2(fc + 31.0);
				if (fh.x < 0.3) {
					vec2 centre = (fc + 0.25 + 0.5 * hash2(fc + 3.0)) * 230.0;
					float a = fh.y * 3.1;
					vec2 dir = vec2(cos(a), sin(a));
					vec2 rel = world_pos - centre;
					float t = clamp(dot(rel, dir), -11.0, 11.0);
					float bone = length(rel - dir * t) - 2.6;
					vec2 side = vec2(-dir.y, dir.x) * 2.6;
					bone = min(bone, length(rel - dir * 11.0 - side) - 3.0);
					bone = min(bone, length(rel - dir * 11.0 + side) - 3.0);
					bone = min(bone, length(rel + dir * 11.0 - side) - 3.0);
					bone = min(bone, length(rel + dir * 11.0 + side) - 3.0);
					c.rgb = mix(c.rgb, c.rgb * 0.6, 1.0 - smoothstep(0.0, 2.5, bone - 1.0));
					c.rgb = mix(c.rgb, vec3(0.96, 0.9, 0.76), 1.0 - smoothstep(-0.5, 0.5, bone));
				}
			}
			if (!textured) {
				c.rgb = details(c.rgb, world_pos, depth);
			}
		}
		// painted rail along the top of the grass tiles (feet stand on it)
		if (textured && soil_top > 0.0 && above < 0.5) {
			if (local.y >= 6.0 && local.y < 24.0) {
				c = vec4(trim_paint(vec2(world_pos.x / float(textureSize(trim_tex, 0).x), (local.y - 6.0) / 18.0)), 1.0);
			} else if (local.y < 6.0) {
				c.a = 0.0;
			} else if (local.y < soil_top + 5.0) {
				c = vec4(floor_paint(vec2(world_pos.x / 512.0, (local.y - soil_top) / 128.0)) * 0.7, 1.0);
			}
		}
		if (flags != 0) {
			// shade near exposed sides and bottom, for volume
			float e = 999.0;
			if ((flags & 1) != 0) e = min(e, local.x);
			if ((flags & 2) != 0) e = min(e, 64.0 - local.x);
			if ((flags & 8) != 0) e = min(e, 64.0 - local.y);
			c.rgb *= 1.0 - 0.22 * (1.0 - smoothstep(0.0, 26.0, e));
			// hand-painted, slightly ragged outline instead of a ruler-straight one
			float ragged = 1.0 + 4.0 * vnoise(world_pos / 9.0) + 2.0 * vnoise(world_pos / 31.0);
			c.a *= smoothstep(ragged - 1.0, ragged + 0.6, e);
			c.rgb *= 1.0 - 0.3 * (1.0 - smoothstep(ragged, ragged + 4.0, e));
			// rounded outer corners (bottom ones, and top ones of grassless soil)
			float rad = 18.0;
			vec2 q = vec2(-1.0);
			if ((flags & 9) == 9) q = vec2(rad - local.x, local.y - (64.0 - rad));
			if ((flags & 10) == 10) q = vec2(local.x - (64.0 - rad), local.y - (64.0 - rad));
			if (soil_top == 0.0 && (flags & 5) == 5) q = vec2(rad - local.x, rad - local.y);
			if (soil_top == 0.0 && (flags & 6) == 6) q = vec2(local.x - (64.0 - rad), rad - local.y);
			if (q.x > 0.0 && q.y > 0.0) {
				float d = length(q);
				c.rgb *= 1.0 - 0.35 * smoothstep(rad - 6.0, rad - 1.0, d);
				c.a *= 1.0 - smoothstep(rad - 1.0, rad + 0.5, d);
			}
		}
	}
	COLOR = c;
}
