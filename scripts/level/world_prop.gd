extends Node2D
## Decor drawn in code for the Giant Garden and the Moon: one big prop per
## act tells the child where she is. Origin at its foot. No collision.
## Garden: sunflower, watering can, mushroom, picket fence, snail shell.
## Moon: rocket, flag, crystal, antenna, little crater.
## Underground (drawn in front of the soil of tall cliffs): buried carrot,
## worm, roots, gem.

const Art := preload("res://scripts/fx/prop_art.gd")
const Cull := preload("res://scripts/fx/cull.gd")
@export_enum("sunflower", "watering_can", "mushroom", "fence", "snail",
		"rocket", "flag", "crystal", "antenna", "crater",
		"carrot", "worm", "roots", "gem") var kind := "sunflower":
	set(value):
		kind = value
		queue_redraw()
@export var size := 1.0:
	set(value):
		size = value
		queue_redraw()

const EDGE := Color("#2b1a2a")
var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	if kind in ["sunflower", "rocket", "antenna", "crystal", "worm", "gem", "flag"] and Cull.on_screen(self, 600.0 * size):
		queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(size, size))
	match kind:
		"sunflower":
			_sunflower()
		"watering_can":
			_watering_can()
		"mushroom":
			_mushroom()
		"fence":
			_fence()
		"snail":
			_snail()
		"rocket":
			_rocket()
		"flag":
			_flag()
		"crystal":
			_crystal()
		"antenna":
			_antenna()
		"crater":
			_crater()
		"carrot":
			_carrot()
		"worm":
			_worm()
		"roots":
			_roots()
		"gem":
			_gem()


func _outlined_poly(pts: Array, color: Color) -> void:
	var p := PackedVector2Array(pts)
	draw_colored_polygon(p, color)
	p.append(p[0])
	draw_polyline(p, EDGE, 5.0, true)


func _sunflower() -> void:
	Art.stand(self, "sunflower", 560, size, Vector2.ZERO, Vector2(0.5, 1.0), sin(_time * 1.2) * 0.02)


func _watering_can() -> void:
	Art.stand(self, "watering_can", 250, size, Vector2(60, 0))
	for i in 3:
		var t := fmod(_time * 1.2 + i * 0.33, 1.0)
		draw_circle(Vector2(268 + t * 40.0, -235 + t * 215.0), 7.0, Color(0.6, 0.85, 1.0, 1.0 - t))


func _mushroom() -> void:
	Art.stand(self, "mushroom", 240, size)


func _fence() -> void:
	Art.fit(self, "fence", Rect2(-170, -145, 340, 145))


func _snail() -> void:
	Art.stand(self, "snail", 180, size)


func _rocket() -> void:
	var flame := 0.8 + 0.2 * sin(_time * 20.0)
	_outlined_poly([Vector2(-26, 25), Vector2(0, 25 + 75 * flame), Vector2(26, 25)], Color("#ffb33b"))
	Art.stand(self, "rocket", 460, size, Vector2(0, 40))


func _flag() -> void:
	Art.stand(self, "flag", 305, size, Vector2.ZERO, Vector2(0.04, 1.0), 0.0, Vector2(1.0 + 0.04 * sin(_time * 2.0), 1.0))


func _crystal() -> void:
	var glow := 0.5 + 0.5 * sin(_time * 2.5)
	draw_circle(Vector2(0, -90), 120.0, Color(0.6, 0.9, 1.0, 0.12 + 0.1 * glow))
	Art.stand(self, "crystal", 200, size)


func _antenna() -> void:
	Art.stand(self, "antenna", 345, size, Vector2.ZERO, Vector2(0.47, 1.0))
	var blink := 0.9 if fmod(_time, 1.2) < 0.6 else 0.0
	draw_circle(Vector2(0, -338), 11.0, Color(1.0, 0.3, 0.4, blink))
	for k in 3:
		var r := 30.0 + fmod(_time * 40.0 + k * 30.0, 90.0)
		draw_arc(Vector2(0, -338), r, -1.2, -0.2, 10, Color(1, 1, 1, 0.6 * (1.0 - r / 120.0)), 4.0)


func _crater() -> void:
	Art.fit(self, "crater", Rect2(-115, -40, 230, 70))


func _carrot() -> void:
	Art.stand(self, "carrot", 300, size, Vector2(0, -130), Vector2(0.5, 0.0))


func _worm() -> void:
	# Slices that bob one after the other: it wriggles.
	for i in 12:
		var y := -22.0 + sin(i * 13.0 * 0.06 + _time * 4.0) * 12.0
		Art.fit(self, "worm", Rect2(-78 + i * 13, y, 13.5, 44), Rect2(i / 12.0, 0, 1.0 / 12.0, 1))


func _roots() -> void:
	Art.stand(self, "roots", 235, size, Vector2.ZERO, Vector2(0.5, 0.0))


func _gem() -> void:
	var glow := 0.5 + 0.5 * sin(_time * 3.0)
	draw_circle(Vector2.ZERO, 50.0, Color(1.0, 0.6, 0.9, 0.15 + 0.15 * glow))
	Art.stand(self, "gem", 58, size, Vector2.ZERO, Vector2(0.5, 0.5))
