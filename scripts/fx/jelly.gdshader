shader_type canvas_item;
// Gummy candy look (Pays des Bonbons): the sprite is recoloured (hue
// rotation), made a little see-through, gets a glossy highlight and wobbles
// like jelly. Same reference image as the plain enemy: only the material
// changes, so every pose stays the same character.

uniform float shift = 0.0;
uniform float alpha = 0.82;
uniform float wobble = 0.012;
uniform float speed = 7.0;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

void fragment() {
	vec2 uv = UV;
	uv.x += sin(uv.y * 18.0 + TIME * speed) * wobble;
	vec4 c = texture(TEXTURE, uv) * COLOR;
	vec3 hsv = rgb2hsv(c.rgb);
	hsv.x = fract(hsv.x + shift);
	hsv.y = clamp(hsv.y * 1.25, 0.0, 1.0);
	hsv.z = clamp(hsv.z * 1.1 + 0.05, 0.0, 1.0);
	vec3 col = hsv2rgb(hsv);
	// glossy streak from the top-left
	float gloss = smoothstep(0.06, 0.0, abs(uv.x + uv.y * 0.6 - 0.55)) * 0.35;
	col = mix(col, vec3(1.0), gloss);
	COLOR = vec4(col, c.a * alpha);
}
