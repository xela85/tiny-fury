shader_type canvas_item;
// Souffle qui déforme l'écran : une vague part du centre, pousse l'image vers
// l'extérieur (avec un léger décalage des couleurs) puis s'éteint.
// Une seule lecture d'écran, courte (le calque vit moins d'une seconde).

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform vec2 center = vec2(640.0, 360.0); // px écran
uniform float radius = 0.0;   // rayon du front, px
uniform float width = 70.0;   // épaisseur du front, px
uniform float strength = 30.0; // poussée max, px
uniform float fade = 1.0;     // 1 → 0

void fragment() {
	vec2 px = FRAGCOORD.xy;
	vec2 d = px - center;
	float dist = length(d);
	vec2 dir = d / max(dist, 0.001);
	float front = exp(-pow((dist - radius) / width, 2.0));
	// À l'intérieur : l'image est un peu étirée (lentille), à l'avant : poussée forte.
	float inside = smoothstep(radius, radius * 0.2, dist) * 0.25;
	float push = (front + inside * front) * strength * fade;
	vec2 off = -dir * push * SCREEN_PIXEL_SIZE;
	vec2 ab = dir * front * 5.0 * fade * SCREEN_PIXEL_SIZE;
	float r = textureLod(screen_tex, SCREEN_UV + off + ab, 0.0).r;
	float g = textureLod(screen_tex, SCREEN_UV + off, 0.0).g;
	float b = textureLod(screen_tex, SCREEN_UV + off - ab, 0.0).b;
	vec3 col = vec3(r, g, b);
	col += vec3(1.0, 0.9, 0.7) * front * 0.18 * fade; // liseré de lumière
	COLOR = vec4(col, 1.0);
}
