@tool
extends Node2D
## Big landmark of the cloud world, one per act so a child knows where she is
## (docs/LEVEL_DESIGN.md): a rainbow, a hot-air balloon, the sky castle.
## Drawn in code, behind the ground. Origin at the bottom centre.

## "rainbow", "balloon" or "castle".
const Art := preload("res://scripts/fx/prop_art.gd")
@export var kind := "rainbow":
	set(v):
		kind = v
		queue_redraw()
## Height of the castle tower (px).
@export var height := 1200.0

const RAINBOW: Array[Color] = [Color("#ff6b81"), Color("#ffa94d"), Color("#ffe066"),
		Color("#8ce99a"), Color("#74c0fc"), Color("#b197fc")]

var _time := 0.0


func _process(delta: float) -> void:
	if kind == "balloon":
		_time += delta
		queue_redraw()


## Pure: vertical bob of the balloon (px) at `t` s.
static func balloon_bob(t: float) -> float:
	return 18.0 * sin(t * 1.3)


func _draw() -> void:
	match kind:
		"rainbow":
			_draw_rainbow()
		"balloon":
			_draw_balloon(Vector2(0, -620 + balloon_bob(_time)))
		"castle":
			_draw_castle()


func _draw_rainbow() -> void:
	for i in RAINBOW.size():
		var c := RAINBOW[i]
		c.a = 0.55
		draw_arc(Vector2.ZERO, 520.0 - i * 26.0, PI, TAU, 64, c, 26.0, true)
	for x: float in [-470.0, 470.0]:
		for k in 3:
			draw_circle(Vector2(x + (k - 1) * 46.0, -20.0 - 18.0 * (k % 2)), 44.0, Color(1, 1, 1, 0.9))


func _draw_balloon(c: Vector2) -> void:
	Art.fit(self, "balloon", Rect2(c + Vector2(-135, -140), Vector2(270, 390)))


func _draw_castle() -> void:
	Art.fit(self, "castle", Rect2(-310, -height - 470.0, 620, height + 470.0))
