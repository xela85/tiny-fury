shader_type canvas_item;
// Blows a painted picture up like a balloon: everything is pushed out towards
// a circle around the belly. puff = 0: the plain picture, 1: a round ball.
uniform float puff : hint_range(0.0, 1.0) = 0.0;
/// Middle of the ball (uv) and its radius (in picture heights).
uniform vec2 middle = vec2(0.45, 0.54);
uniform float radius = 0.62;
/// The drawn quad is this much bigger than the picture, to have room to grow.
const float ROOM = 1.7;

varying float aspect;
varying vec4 tint;

void vertex() {
	tint = COLOR; // (in fragment(), COLOR already holds the picture)
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	aspect = size.x / size.y;
	// (works flipped too: VERTEX is already around the centre of the picture)
	VERTEX *= ROOM;
	UV = (UV - 0.5) * ROOM + 0.5;
}

void fragment() {
	vec2 p = (UV - middle) * vec2(aspect, 1.0) / radius;
	float r = length(p);
	float k = r < 1.0 ? mix(1.0, pow(max(r, 0.001), 1.25), puff) : 1.0;
	vec2 uv = middle + p * k * radius / vec2(aspect, 1.0);
	vec4 c = texture(TEXTURE, uv);
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		c.a = 0.0;
	}
	// Tight rubber: a soft shine at the top left, darker at the rim.
	float shine = smoothstep(0.35, 0.0, length(p - vec2(-0.3, -0.12))) * 0.22;
	float rim = smoothstep(0.45, 0.95, r) * 0.16;
	c.rgb = mix(c.rgb, vec3(1.0), shine * puff) * (1.0 - rim * puff);
	COLOR = c * tint;
}
