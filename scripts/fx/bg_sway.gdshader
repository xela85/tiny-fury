shader_type canvas_item;
// Background layers breathe in the wind: the picture bends sideways, more and
// more towards the top (plants are rooted at the bottom), in slow gusts.
// Set by level.gd on the Sprite2D of each Background/Parallax2D layer.

uniform float amount = 4.0; // max bend at the top, px of the texture
uniform float speed = 1.0;
// The top of the picture melts into the sky colour over this many texture px
// (no hard line when the camera goes higher than the picture).
uniform float top_fade = 0.0;
// Music world: the picture glows a little on each beat (0 = off, 1 = on the beat).
uniform float pulse = 0.0;

void fragment() {
	float t = TIME * speed;
	float up = pow(1.0 - UV.y, 1.5);
	// A slow gust envelope, then quick flutter that travels along the picture.
	float gust = 0.6 + 0.4 * sin(t * 0.7 + UV.x * 3.0) * sin(t * 0.31 + 1.3);
	float flutter = sin(t * 1.9 + UV.x * 40.0 + UV.y * 6.0) + 0.5 * sin(t * 3.3 - UV.x * 85.0);
	float dx = amount * up * gust * (0.8 + 0.3 * flutter);
	float dy = 0.25 * amount * up * sin(t * 2.3 + UV.x * 55.0);
	COLOR = texture(TEXTURE, UV - vec2(dx, dy) * TEXTURE_PIXEL_SIZE);
	COLOR.rgb *= 1.0 + 0.10 * pulse;
	COLOR.rgb += vec3(0.05, 0.02, 0.06) * pulse;
	if (top_fade > 0.0) {
		COLOR.a *= smoothstep(0.0, top_fade, UV.y / TEXTURE_PIXEL_SIZE.y);
	}
}
