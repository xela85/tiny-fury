extends Node2D
## Molehill of the Taupinosaure fight. When `active` he hides in it: the
## mound trembles, pebbles fly, and his star nose pokes out now and then.
## Drawn over him (z_index 1); his body is clipped at the ground line.
## Origin at the centre of the mound on the ground.

const Cull := preload("res://scripts/fx/cull.gd")
const SOIL := Color("#7a4a24")
const PICTURE := preload("res://assets/ai/objets/molehill.png")
const CLOD := preload("res://assets/ai/objets/clod.png")
const RADIUS := 90.0

var active := false
var time := 0.0


func _process(delta: float) -> void:
	time += delta
	if Cull.on_screen(self, 600.0):
		queue_redraw()


## Pure: is the heroine (feet at `feet`) touching a mound at `at`?
static func is_touch(feet: Vector2, at: Vector2) -> bool:
	return absf(feet.x - at.x) <= RADIUS + 20.0 and feet.y >= at.y - 110.0 and feet.y <= at.y + 30.0


func _draw() -> void:
	var shake := Vector2(sin(time * 38.0) * 4.0, 0) if active else Vector2.ZERO
	draw_texture_rect(PICTURE, Rect2(shake + Vector2(-RADIUS - 8.0, -60.0), Vector2(2.0 * RADIUS + 16.0, 88.0)), false)
	if active:
		for i in 4:
			var t := fmod(time * 1.6 + i * 0.25, 1.0)
			var p := Vector2((i - 1.5) * 30.0 + sin(i * 7.0) * 10.0, -40.0 - 120.0 * t + 140.0 * t * t)
			var r := 10.0 - 3.0 * t
			draw_texture_rect(CLOD, Rect2(p + shake - Vector2(r, r), Vector2(r, r) * 2.0), false)