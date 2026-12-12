class_name HeroCape
extends Node2D
## Red super-heroine cape (reward at 35 stars). Drawn in code; child of the
## player's Visual (behind her) so it flips and squashes with her. It flaps
## faster the faster she runs (`speed_ratio` 0..1 set by the player).

const BODY := Color("#e8264f")
const INNER := Color("#ff6f8f")
const OUTLINE := Color("#6b1230")

var speed_ratio := 0.0
var _time := 0.0


func _process(delta: float) -> void:
	_time += delta * (4.0 + speed_ratio * 10.0)
	queue_redraw()


## Pure: the cape polygon (local space, she looks towards +x, cape trails to -x).
static func shape(time: float, flap: float) -> PackedVector2Array:
	var w := sin(time) * (6.0 + flap * 14.0)
	var w2 := sin(time + 1.4) * (8.0 + flap * 16.0)
	return PackedVector2Array([
		Vector2(-6, 0), Vector2(-30 - flap * 14.0, 14 + w), Vector2(-46 - flap * 24.0, 44 + w2),
		Vector2(-30 - flap * 10.0, 62 - w), Vector2(-4, 58), Vector2(6, 6),
	])


func _draw() -> void:
	var pts := shape(_time, clampf(speed_ratio, 0.0, 1.0))
	draw_colored_polygon(pts, BODY)
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, OUTLINE, 4.0)
	draw_line(pts[0].lerp(pts[5], 0.5), pts[3].lerp(pts[4], 0.5), INNER, 4.0)
