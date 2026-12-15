extends Node2D
## Decor drawn in code for the Giant Garden and the Moon: one big prop per
## act tells the child where she is. Origin at its foot. No collision.
## Garden: sunflower, watering can, mushroom, picket fence, snail shell.
## Moon: rocket, flag, crystal, antenna, little crater.
## Underground (drawn in front of the soil of tall cliffs): buried carrot,
## worm, roots, gem.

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
	if kind in ["sunflower", "rocket", "antenna", "crystal", "worm", "gem"]:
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


func _outlined_circle(c: Vector2, r: float, color: Color) -> void:
	draw_circle(c, r + 5.0, EDGE)
	draw_circle(c, r, color)


func _outlined_poly(pts: Array, color: Color) -> void:
	var p := PackedVector2Array(pts)
	draw_colored_polygon(p, color)
	p.append(p[0])
	draw_polyline(p, EDGE, 5.0, true)


func _sunflower() -> void:
	var sway := sin(_time * 1.2) * 8.0
	draw_line(Vector2(0, 0), Vector2(sway, -420), EDGE, 26.0)
	draw_line(Vector2(0, 0), Vector2(sway, -420), Color("#4caf3a"), 18.0)
	for side in [-1.0, 1.0]:
		draw_set_transform(Vector2(side * 50.0 + sway * 0.4, -180 - side * 40.0) * size, side * 0.5, Vector2(size, size * 0.4))
		draw_circle(Vector2.ZERO, 60.0, EDGE)
		draw_circle(Vector2.ZERO, 55.0, Color("#5cbf3a"))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(size, size))
	var head := Vector2(sway, -440)
	for i in 14:
		var a := TAU * i / 14.0 + sin(_time) * 0.05
		_outlined_circle(head + Vector2(cos(a), sin(a)) * 78.0, 30.0, Color("#ffd93b"))
	_outlined_circle(head, 62.0, Color("#7a4a24"))
	for i in 12:
		var a := TAU * i / 12.0
		draw_circle(head + Vector2(cos(a), sin(a)) * 36.0, 5.0, Color("#4a2a14"))
	# A smile: the garden is friendly.
	draw_arc(head + Vector2(0, 6), 26.0, 0.3, PI - 0.3, 12, Color("#ffd93b"), 6.0, true)


func _watering_can() -> void:
	_outlined_poly([Vector2(-110, 0), Vector2(110, 0), Vector2(95, -190), Vector2(-95, -190)], Color("#4fa8ff"))
	draw_rect(Rect2(-95, -150, 190, 24), Color("#8ec5ff"))
	_outlined_poly([Vector2(95, -60), Vector2(230, -230), Vector2(250, -215), Vector2(110, -30)], Color("#4fa8ff"))
	_outlined_poly([Vector2(225, -250), Vector2(275, -255), Vector2(270, -200), Vector2(235, -205)], Color("#3a8ee0"))
	draw_arc(Vector2(0, -200), 80.0, PI, TAU, 20, EDGE, 22.0)
	draw_arc(Vector2(0, -200), 80.0, PI, TAU, 20, Color("#3a8ee0"), 14.0)
	for i in 3:
		var t := fmod(_time * 1.2 + i * 0.33, 1.0)
		draw_circle(Vector2(270 + t * 40.0, -200 + t * 180.0), 7.0, Color(0.6, 0.85, 1.0, 1.0 - t))


func _mushroom() -> void:
	_outlined_poly([Vector2(-40, 0), Vector2(40, 0), Vector2(30, -150), Vector2(-30, -150)], Color("#fff4e0"))
	var cap := []
	for i in 17:
		var a := PI + PI * i / 16.0
		cap.append(Vector2(cos(a) * 135.0, -140.0 + sin(a) * 90.0))
	_outlined_poly(cap, Color("#ff4f4f"))
	for p in [Vector2(-60, -180), Vector2(30, -205), Vector2(85, -165), Vector2(-15, -160)]:
		draw_circle(p, 16.0, Color("#fff7ee"))


func _fence() -> void:
	draw_rect(Rect2(-160, -90, 320, 18), EDGE)
	draw_rect(Rect2(-160, -86, 320, 10), Color("#fff7ee"))
	for i in 5:
		var x := -150.0 + i * 75.0
		_outlined_poly([Vector2(x, 0), Vector2(x + 34, 0), Vector2(x + 34, -120), Vector2(x + 17, -145), Vector2(x, -120)], Color("#fff7ee"))


func _snail() -> void:
	draw_set_transform(Vector2(0, -10) * size, 0.0, Vector2(size, size * 0.35))
	draw_circle(Vector2.ZERO, 90.0, EDGE)
	draw_circle(Vector2.ZERO, 85.0, Color("#ffd6a0"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(size, size))
	_outlined_circle(Vector2(10, -80), 70.0, Color("#ff9f4a"))
	for k in 3:
		draw_arc(Vector2(10, -80), 55.0 - k * 18.0, 0.0, TAU * 0.8, 20, Color("#c8642a"), 6.0)
	draw_line(Vector2(-70, -20), Vector2(-95, -90), EDGE, 8.0)
	_outlined_circle(Vector2(-95, -95), 10.0, Color("#ffd6a0"))


func _rocket() -> void:
	var flame := 0.8 + 0.2 * sin(_time * 20.0)
	_outlined_poly([Vector2(-30, 0), Vector2(0, 70 * flame), Vector2(30, 0)], Color("#ffb33b"))
	_outlined_poly([Vector2(-70, 0), Vector2(-60, -280), Vector2(0, -420), Vector2(60, -280), Vector2(70, 0)], Color("#fff7ee"))
	_outlined_poly([Vector2(-70, 0), Vector2(-130, 40), Vector2(-110, -120), Vector2(-64, -150)], Color("#ff4f6f"))
	_outlined_poly([Vector2(70, 0), Vector2(130, 40), Vector2(110, -120), Vector2(64, -150)], Color("#ff4f6f"))
	_outlined_poly([Vector2(-55, -300), Vector2(0, -420), Vector2(55, -300)], Color("#ff4f6f"))
	_outlined_circle(Vector2(0, -200), 36.0, Color("#8ec5ff"))
	draw_circle(Vector2(-10, -212), 12.0, Color(1, 1, 1, 0.7))


func _flag() -> void:
	draw_line(Vector2(0, 0), Vector2(0, -300), EDGE, 12.0)
	draw_line(Vector2(0, 0), Vector2(0, -300), Color("#d8d8e8"), 6.0)
	var wave := sin(_time * 2.0) * 6.0
	_outlined_poly([Vector2(4, -295), Vector2(170, -280 + wave), Vector2(170, -180 + wave), Vector2(4, -195)], Color("#ff5fa2"))
	# A star on the flag (no words).
	var c := Vector2(88, -238 + wave * 0.5)
	var pts := []
	for i in 10:
		var r := 30.0 if i % 2 == 0 else 13.0
		var a := -PI / 2 + i * PI / 5
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	_outlined_poly(pts, Color("#ffd93b"))


func _crystal() -> void:
	var glow := 0.5 + 0.5 * sin(_time * 2.5)
	draw_circle(Vector2(0, -90), 120.0, Color(0.6, 0.9, 1.0, 0.12 + 0.1 * glow))
	for s in [[-50.0, 130.0, -0.3], [0.0, 190.0, 0.0], [50.0, 120.0, 0.35]]:
		var x: float = s[0]
		var h: float = s[1]
		var a: float = s[2]
		var tip := Vector2(x + sin(a) * h, -h)
		_outlined_poly([Vector2(x - 26, 0), Vector2(x - 24, -h * 0.6) + Vector2(sin(a) * h * 0.6, 0), tip,
				Vector2(x + 24, -h * 0.6) + Vector2(sin(a) * h * 0.6, 0), Vector2(x + 26, 0)], Color("#7fe3ff"))


func _antenna() -> void:
	draw_line(Vector2(0, 0), Vector2(0, -260), EDGE, 14.0)
	draw_line(Vector2(0, 0), Vector2(0, -260), Color("#c9c3e8"), 8.0)
	draw_set_transform(Vector2(0, -250) * size, -0.5, Vector2(size, size * 0.5))
	draw_circle(Vector2.ZERO, 90.0, EDGE)
	draw_circle(Vector2.ZERO, 84.0, Color("#e8e4ff"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(size, size))
	var blink := 1.0 if fmod(_time, 1.2) < 0.6 else 0.3
	_outlined_circle(Vector2(30, -300), 12.0, Color(1.0, 0.3, 0.4, blink))
	for k in 3:
		var r := 30.0 + fmod(_time * 40.0 + k * 30.0, 90.0)
		draw_arc(Vector2(30, -300), r, -1.2, -0.2, 10, Color(1, 1, 1, 0.6 * (1.0 - r / 120.0)), 4.0)


func _crater() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(size, size * 0.3))
	draw_circle(Vector2.ZERO, 110.0, EDGE)
	draw_circle(Vector2.ZERO, 104.0, Color("#b9b0e8"))
	draw_circle(Vector2(0, 10), 80.0, Color("#7d70c0"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(size, size))


func _carrot() -> void:
	for k in 3:
		var a := -0.5 + k * 0.5
		_outlined_poly([Vector2(-8, -40), Vector2(8, -40), Vector2(sin(a) * 60.0, -40 - cos(a) * 90.0)], Color("#4caf3a"))
	_outlined_poly([Vector2(-46, -40), Vector2(46, -40), Vector2(8, 170), Vector2(-8, 170)], Color("#ff8f2a"))
	for k in 4:
		var y := -10.0 + k * 40.0
		draw_line(Vector2(-30 + k * 6, y), Vector2(-10 + k * 4, y + 6), Color("#c8641a"), 5.0)


func _worm() -> void:
	var pts := PackedVector2Array()
	for i in 12:
		var x := -70.0 + i * 13.0
		pts.append(Vector2(x, sin(x * 0.06 + _time * 4.0) * 14.0))
	draw_polyline(pts, EDGE, 30.0, true)
	draw_polyline(pts, Color("#ff9ec8"), 22.0, true)
	draw_circle(pts[pts.size() - 1] + Vector2(-4, -4), 4.0, EDGE)
	draw_arc(pts[pts.size() - 1] + Vector2(-8, 4), 6.0, 0.3, PI - 0.3, 6, EDGE, 3.0)


func _roots() -> void:
	var col := Color("#c9945a")
	for b in [[Vector2(0, 0), Vector2(-40, 120)], [Vector2(-40, 120), Vector2(-90, 200)], [Vector2(-40, 120), Vector2(10, 230)],
			[Vector2(0, 0), Vector2(60, 90)], [Vector2(60, 90), Vector2(110, 160)], [Vector2(60, 90), Vector2(50, 190)]]:
		draw_line(b[0], b[1], EDGE, 16.0, true)
		draw_line(b[0], b[1], col, 9.0, true)


func _gem() -> void:
	var glow := 0.5 + 0.5 * sin(_time * 3.0)
	draw_circle(Vector2.ZERO, 50.0, Color(1.0, 0.6, 0.9, 0.15 + 0.15 * glow))
	_outlined_poly([Vector2(-26, -10), Vector2(-12, -28), Vector2(12, -28), Vector2(26, -10), Vector2(0, 28)], Color("#ff7ad9"))
	draw_line(Vector2(-12, -28), Vector2(-4, -10), Color(1, 1, 1, 0.7), 4.0)
