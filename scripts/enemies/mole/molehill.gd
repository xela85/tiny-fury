extends Node2D
## Molehill of the Taupinosaure fight. When `active` he hides in it: the
## mound trembles, pebbles fly, and his star nose pokes out now and then.
## Drawn over him (z_index 1); his body is clipped at the ground line.
## Origin at the centre of the mound on the ground.

const EDGE := Color("#2b1a1a")
const SOIL := Color("#7a4a24")
const SOIL_LIGHT := Color("#a8703c")
const RADIUS := 90.0

var active := false
var time := 0.0


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


## Pure: is the heroine (feet at `feet`) touching a mound at `at`?
static func is_touch(feet: Vector2, at: Vector2) -> bool:
	return absf(feet.x - at.x) <= RADIUS + 20.0 and feet.y >= at.y - 110.0 and feet.y <= at.y + 30.0


func _draw() -> void:
	var shake := Vector2(sin(time * 38.0) * 4.0, 0) if active else Vector2.ZERO
	draw_set_transform(shake, 0.0, Vector2(1.0, 0.55))
	draw_circle(Vector2.ZERO, RADIUS + 6.0, EDGE)
	draw_circle(Vector2.ZERO, RADIUS, SOIL)
	draw_circle(Vector2(-20, -30), RADIUS * 0.45, SOIL_LIGHT)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if active:
		for i in 4:
			var t := fmod(time * 1.6 + i * 0.25, 1.0)
			var p := Vector2((i - 1.5) * 30.0 + sin(i * 7.0) * 10.0, -40.0 - 120.0 * t + 140.0 * t * t)
			draw_circle(p + shake, 8.0 - 3.0 * t, SOIL_LIGHT)
