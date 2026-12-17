shader_type canvas_item;
render_mode unshaded;
// Boss fight: the stage goes dark, a soft spotlight follows the boss and a smaller
// one follows the heroine. Pure alpha overlay (no screen read: unsafe in Compatibility).
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float darkness : hint_range(0.0, 1.0) = 0.7;
uniform vec4 tint : source_color = vec4(0.04, 0.03, 0.12, 1.0);
uniform vec2 boss_pos = vec2(960.0, 500.0);
uniform vec2 boss_radius = vec2(620.0, 560.0);
uniform vec2 hero_pos = vec2(300.0, 700.0);
uniform vec2 hero_radius = vec2(300.0, 300.0);
uniform float shimmer = 0.0;

float spot(vec2 p, vec2 c, vec2 r) {
	float d = length((p - c) / r);
	return 1.0 - smoothstep(0.15, 1.0, d);
}

void fragment() {
	vec2 p = FRAGCOORD.xy;
	float lit = max(spot(p, boss_pos, boss_radius * (1.0 + shimmer)), spot(p, hero_pos, hero_radius));
	lit = clamp(lit, 0.0, 1.0);
	COLOR = vec4(tint.rgb, darkness * amount * (1.0 - lit));
}
