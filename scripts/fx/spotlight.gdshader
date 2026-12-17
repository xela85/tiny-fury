shader_type canvas_item;
render_mode unshaded;
// Boss fight, like a stage show: the room is almost black and a real cone of light falls
// from above onto the boss, with a bright pool on the floor. A small dim glow keeps the
// heroine visible. Pure alpha overlay (no screen read: unsafe in Compatibility).
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float darkness : hint_range(0.0, 1.0) = 0.94;
uniform vec4 tint : source_color = vec4(0.01, 0.01, 0.04, 1.0);
uniform vec4 beam_color : source_color = vec4(1.0, 0.94, 0.75, 1.0);
// Boss feet in viewport pixels; the cone starts above the top of the screen.
uniform vec2 boss_pos = vec2(960.0, 900.0);
uniform float cone_radius = 360.0;
uniform float apex_y = -400.0;
uniform vec2 hero_pos = vec2(300.0, 800.0);
uniform vec2 hero_radius = vec2(230.0, 230.0);
uniform float hero_light : hint_range(0.0, 1.0) = 0.7;
uniform float shimmer = 0.0;

void fragment() {
	vec2 p = FRAGCOORD.xy;
	float h = boss_pos.y - apex_y;
	float t = (p.y - apex_y) / h;
	// Cone: half-width grows linearly from the apex to the floor, soft edges.
	float hw = max(cone_radius * (1.0 + shimmer) * t, 1.0);
	float across = 1.0 - smoothstep(0.55 * hw, hw, abs(p.x - boss_pos.x));
	float top = smoothstep(0.0, 0.25, t);                 // beam fades in near its source
	float below = 1.0 - smoothstep(0.0, 0.18, (p.y - boss_pos.y) / h); // ends just under his feet
	float cone = across * top * below * (0.75 + 0.25 * t);
	// Bright pool of light on the floor.
	vec2 q = (p - boss_pos - vec2(0.0, -10.0)) / vec2(cone_radius * 1.05, cone_radius * 0.22);
	float pool = 1.0 - smoothstep(0.35, 1.0, length(q));
	float boss_lit = clamp(max(cone, pool), 0.0, 1.0);
	float hero = (1.0 - smoothstep(0.15, 1.0, length((p - hero_pos) / hero_radius))) * hero_light;
	float lit = clamp(max(boss_lit, hero), 0.0, 1.0);
	float a = mix(0.07 * boss_lit, darkness, 1.0 - lit);
	vec3 col = mix(beam_color.rgb, tint.rgb, 1.0 - lit);
	COLOR = vec4(col, a * amount);
}
