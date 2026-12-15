extends "res://scripts/enemies/baby/cream_puff.gd"
## Soft carrot tossed by the Taupinosaure from his molehill: same slow arc
## and landing ring as the baby's cream puffs, drawn as a carrot.


func _draw() -> void:
	if done:
		draw_set_transform(Vector2.ZERO, -rotation, Vector2(1.6, 0.5))
		draw_circle(Vector2.ZERO, 34.0, Color("#ff9f3b"))
		return
	var ring := target - position
	var pulse := 0.5 + 0.5 * sin(t * 30.0)
	draw_set_transform(ring, -rotation, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 70.0, Color(1.0, 0.6, 0.2, 0.25 + 0.2 * pulse))
	draw_arc(Vector2.ZERO, 70.0, 0, TAU, 32, Color("#ff7a1a"), 6.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var body := PackedVector2Array([Vector2(-18, -30), Vector2(18, -30), Vector2(0, 40)])
	draw_colored_polygon(body, Color("#ff8f2a"))
	body.append(body[0])
	draw_polyline(body, EDGE, 4.0, true)
	for k in 3:
		draw_line(Vector2(-6 + k * 6, -30), Vector2(-14 + k * 14, -56), Color("#4caf3a"), 7.0)
