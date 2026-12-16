class_name HeroHalo
extends Node2D
## Halo of little hearts (reward at 540 stars): a golden ring floating above
## her head with hearts orbiting around it. Drawn in code, follows the head.

const GOLD := Color("#ffd93b")
const HEART := Color("#ff5fa2")
const COUNT := 5

var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## Pure: position of heart `i` on the ring at `time` (squashed ellipse).
static func heart_pos(i: int, time: float) -> Vector2:
	var a := time * 1.6 + i * TAU / COUNT
	return Vector2(cos(a) * 46.0, -66.0 + sin(a) * 10.0)


func _draw() -> void:
	draw_arc(Vector2(0, -66), 46.0, 0.0, TAU, 32, GOLD, 5.0)
	for i in COUNT:
		var p := heart_pos(i, _time)
		draw_circle(p + Vector2(-5, -3), 6.0, HEART)
		draw_circle(p + Vector2(5, -3), 6.0, HEART)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-10, 0), p + Vector2(10, 0), p + Vector2(0, 13)]), HEART)
