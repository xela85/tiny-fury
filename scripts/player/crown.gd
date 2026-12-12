class_name HeroCrown
extends Node2D
## Golden crown (reward at 120 stars), replaces the party hat. Drawn in code.

const GOLD := Color("#ffc928")
const OUTLINE := Color("#8a5a00")
const GEMS: Array[Color] = [Color("#ff3b5c"), Color("#3bb0ff"), Color("#5be37a")]

var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	rotation = sin(_time * 5.0) * 0.05
	queue_redraw()


func _draw() -> void:
	var pts := PackedVector2Array([
		Vector2(-30, 0), Vector2(-34, -40), Vector2(-16, -18), Vector2(0, -50),
		Vector2(16, -18), Vector2(34, -40), Vector2(30, 0)])
	draw_colored_polygon(pts, GOLD)
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, OUTLINE, 4.0)
	for i in GEMS.size():
		var pos := Vector2(-16 + i * 16, -9)
		draw_circle(pos, 6.0, GEMS[i])
		draw_arc(pos, 6.0, 0.0, TAU, 12, OUTLINE, 2.0)
	# A twinkle on the middle point.
	var s := 0.6 + 0.4 * sin(_time * 6.0)
	draw_circle(Vector2(0, -50), 5.0 * s + 2.0, Color(1, 1, 0.8))
