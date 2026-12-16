extends Node2D
## Decor of the Circus world (world 11), painted pictures (the light beam is drawn in code): a striped big top
## entrance, star drums (pedestals), bunches of balloons, a popcorn cart,
## giant hoops (stars float through them) and spotlights sweeping the air.
## Nothing to touch: pure decor. Origin at the foot of the prop (centre of a
## hoop). `size` scales it.

@export var kind := "drum"
@export var size := 1.0

const Cull := preload("res://scripts/fx/cull.gd")
const Art := preload("res://scripts/fx/prop_art.gd")
const GOLD := Color("#ffd24a")
const PURPLE := Color("#7a4fd6")

var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	if kind in ["balloons", "hoop", "spotlight"] and Cull.on_screen(self, 500.0 * size):
		queue_redraw()


func _draw() -> void:
	match kind:
		"tent":
			_tent(size)
		"drum":
			_drum(size)
		"balloons":
			_balloons(size)
		"popcorn":
			_popcorn(size)
		"hoop":
			_hoop(size)
		"spotlight":
			_spotlight(size)


func _tent(s: float) -> void:
	Art.fit(self, "tent", Rect2(-330.0 * s, -530.0 * s, 660.0 * s, 532.0 * s))


func _drum(s: float) -> void:
	Art.fit(self, "drum", Rect2(-60.0 * s, -102.0 * s, 120.0 * s, 104.0 * s))


func _balloons(s: float) -> void:
	Art.stand(self, "bunch", 300.0 * s, 1.0, Vector2.ZERO, Vector2(0.5, 1.0), 0.04 * sin(_time * 1.7))


func _popcorn(s: float) -> void:
	Art.fit(self, "popcorn", Rect2(-90.0 * s, -215.0 * s, 180.0 * s, 217.0 * s))


func _hoop(s: float) -> void:
	# A giant golden hoop with ribbons (stars float through it).
	var r := 118.0 * s
	draw_line(Vector2(0, r - 8.0), Vector2(0, r + 392.0), Color(1, 1, 1, 0.35), 3.0, true)
	draw_set_transform(Vector2.ZERO, 0.15 * sin(_time * 0.8), Vector2.ONE)
	Art.fit(self, "hoop", Rect2(-r, -r, 2.0 * r, 2.0 * r))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _spotlight(s: float) -> void:
	# A soft beam of light sweeping the air from the ground.
	var a := -PI / 2.0 + 0.35 * sin(_time * 0.7 + position.x * 0.01)
	var l := 900.0 * s
	var d := Vector2.RIGHT.rotated(a)
	var n := d.orthogonal()
	draw_colored_polygon(PackedVector2Array([Vector2(0, -10) + n * 12.0, Vector2(0, -10) + d * l + n * 140.0 * s,
			Vector2(0, -10) + d * l - n * 140.0 * s, Vector2(0, -10) - n * 12.0]), Color(1.0, 0.95, 0.7, 0.13))
	draw_rect(Rect2(-22, -34, 44, 34), PURPLE)
	draw_circle(Vector2(0, -34), 16.0, GOLD)
