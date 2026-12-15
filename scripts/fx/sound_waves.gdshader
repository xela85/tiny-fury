shader_type canvas_item;
// Music world: glowing ribbons of sound float across the sky, waving in time
// with the music and swelling on each beat, and little light-notes twinkle
// on the beat. A plain alpha layer between the painted sky and the gameplay
// (no screen read). Soft everywhere: no hard edge, fades at top and bottom.
// Driven by scripts/fx/music_ambience.gd (`beat`, `clock`).

uniform vec2 size = vec2(1920.0, 1080.0);  // px of the rect (world)
uniform vec2 origin = vec2(0.0);           // world position of its top-left
uniform float beat = 0.0;                  // 1 on the beat, falls to 0
uniform float clock = 0.0;                 // music time (s)
uniform float ribbon_y = 0.0;              // world y of the middle ribbon
uniform float strength = 0.8;

vec3 rainbow(float h) {
	return clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0) * 0.6 + 0.4;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 p = origin + UV * size;
	vec3 col = vec3(0.0);
	float a = 0.0;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float y = ribbon_y + (fi - 1.0) * 170.0
			+ 70.0 * sin(p.x / 460.0 + clock * 0.9 + fi * 2.1)
			+ 26.0 * sin(p.x / 150.0 - clock * 1.7 + fi * 1.3);
		float d = abs(p.y - y);
		float w = 5.0 + 9.0 * beat;
		float core = exp(-d * d / (w * w));
		float halo = exp(-d / (35.0 + 45.0 * beat)) * 0.4;
		float k = core + halo;
		col += rainbow(p.x / 2600.0 + fi * 0.33 + clock * 0.04) * k;
		a += k * (0.45 + 0.35 * beat);
	}
	// Light-notes: one spot per cell, a few of them flash on each beat.
	vec2 cell = floor(p / 180.0);
	vec2 spot = (cell + 0.2 + 0.6 * vec2(hash(cell), hash(cell + 7.0))) * 180.0;
	float pick = hash(cell + floor(clock * 1.8));
	float r = length(p - spot);
	float star = step(0.82, pick) * beat * (exp(-r * r / 30.0) + exp(-r / 14.0) * 0.35);
	col += vec3(1.0, 0.95, 0.75) * star;
	a += star * 0.8;
	// Fade at the top and the bottom of the layer.
	float fade = smoothstep(0.0, 0.25, UV.y) * (1.0 - smoothstep(0.75, 1.0, UV.y));
	a = clamp(a, 0.0, 0.75) * fade * strength;
	vec3 c = col / max(max(col.r, max(col.g, col.b)), 0.001);
	COLOR = vec4(c, a);
}
