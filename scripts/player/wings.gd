class_name HeroWings
extends Node2D
## Fairy wings (reward at 150 stars). Drawn in code, child of the player's
## Visual (behind her). They flutter faster when she is in the air.

const BODY := Color(0.82, 0.93, 1.0, 0.75)
const INNER := Color(1.0, 0.8, 0.95, 0.7)
const OUTLINE := Color("#6a5acd")

var airborne := false
var _time := 0.0


func _process(delta: float) -> void:
	_time += delta * (14.0 if airborne else 4.0)
	queue_redraw()


## Pure: one wing polygon (upper wing if `lower` is false), `beat` in -1..1.
static func wing(lower: bool, beat: float) -> PackedVector2Array:
	var spread := 1.0 + beat * 0.18
	if lower:
		return PackedVector2Array([Vector2(0, 0), Vector2(-26, 8) * spread, Vector2(-44, 40) * spread,
			Vector2(-30, 56) * spread, Vector2(-8, 30)])
	return PackedVector2Array([Vector2(0, 0), Vector2(-22, -24) * spread, Vector2(-54, -44) * spread,
		Vector2(-62, -12) * spread, Vector2(-34, 12) * spread])


func _draw() -> void:
	var beat := sin(_time)
	for lower in [false, true]:
		var pts := wing(lower, beat)
		draw_colored_polygon(pts, INNER if lower else BODY)
		var closed := pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, OUTLINE, 3.0)
