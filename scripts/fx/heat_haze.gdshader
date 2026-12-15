shader_type canvas_item;
// Bends whatever is drawn behind this rect (the background), like hot air over
// lava or light under water. Put the ColorRect just after the things to bend.
// `fade_up` = strongest at the bottom, fading towards the top (heat haze);
// otherwise strongest at the top, fading down (under water).

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float strength = 4.0; // max bend, px
uniform float speed = 1.6;
uniform float scale = 0.035; // waves per px
uniform bool fade_up = true;
uniform vec4 tint : source_color = vec4(1.0, 0.55, 0.2, 0.12);

void fragment() {
	float f = fade_up ? UV.y : 1.0 - UV.y;
	f = smoothstep(0.0, 1.0, f);
	vec2 px = FRAGCOORD.xy;
	float t = TIME * speed;
	vec2 bend = vec2(
		sin(px.y * scale * 1.3 + t * 2.1) + 0.5 * sin(px.y * scale * 3.1 - t * 2.9 + px.x * 0.01),
		sin(px.x * scale + t * 1.7) * 0.6 + 0.4 * sin(px.x * scale * 2.3 + px.y * scale - t * 2.3));
	vec2 uv = SCREEN_UV + bend * strength * f * SCREEN_PIXEL_SIZE;
	vec3 col = textureLod(screen_tex, uv, 0.0).rgb;
	col = mix(col, tint.rgb, tint.a * f);
	COLOR = vec4(col, 1.0);
}
