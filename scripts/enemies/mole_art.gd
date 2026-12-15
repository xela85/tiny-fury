extends Node2D
## Drawing of the Taupinosaure (garden boss): a round, dusty-lilac mole-dino
## with a big pink star nose, round glasses, green back plates and shovel
## hands. ONE drawing; moods only change the eyes, the mouth and how far he
## sticks out of the ground (`rise`: 0 hidden, 0.35 peeking, 1 popped out).
## Origin at ground level, at the centre of his molehill. Drawn in code.

enum Mood { PEEK, SURPRISED, GIGGLE, THROW, HAPPY }

const EDGE := Color("#2b1a3a")
const FUR := Color("#a48fd0")
const FUR_DARK := Color("#7d68ad")
const BELLY := Color("#efe4ff")
const NOSE := Color("#ff7ab8")
const PLATE := Color("#6fd07a")
const CLAW := Color("#fff4d6")
const HEIGHT := 230.0

var mood := Mood.PEEK
## 0 (under the ground) .. 1 (fully out).
var rise := 0.0
var time := 0.0
## Holding the doudou at the end.
var hugging := false


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	if rise <= 0.01:
		return
	var y0 := HEIGHT * (1.0 - rise)
	var wob := sin(time * (14.0 if mood == Mood.GIGGLE else 3.0)) * (6.0 if mood == Mood.GIGGLE else 2.0)
	# Everything below the ground line is hidden by the molehill drawn on top.
	var c := Vector2(wob, y0 - 120.0)
	# Back plates.
	for i in 4:
		var a := -2.4 + i * 0.35
		var p := c + Vector2(cos(a), sin(a)) * 104.0
		_poly([p + Vector2(-16, 6), p + Vector2(0, -30).rotated(a + PI / 2), p + Vector2(16, 6)], PLATE)
	# Body.
	_ellipse(c, Vector2(100, 120), FUR)
	_ellipse(c + Vector2(-8, 30), Vector2(62, 72), BELLY)
	# Hands (shovels with claws).
	var hand_y := -40.0 if mood in [Mood.SURPRISED, Mood.THROW, Mood.HAPPY] else 30.0
	for side in [-1.0, 1.0]:
		var h := c + Vector2(side * 96.0, hand_y)
		_ellipse(h, Vector2(30, 24), FUR_DARK)
		for k in 3:
			draw_circle(h + Vector2(side * 18.0 + (k - 1) * 12.0 * side, -18 + k * 4.0), 7.0, CLAW)
	if hugging:
		_ellipse(c + Vector2(-10, 20), Vector2(40, 46), Color("#8ec5ff"))
	# Face: glasses, eyes, star nose, mouth.
	var face := c + Vector2(-14, -50)
	for side in [-1.0, 1.0]:
		var e := face + Vector2(side * 30.0, 0)
		draw_circle(e, 24.0, EDGE)
		draw_circle(e, 19.0, Color(1, 1, 1, 0.9))
		match mood:
			Mood.SURPRISED:
				draw_circle(e, 9.0, EDGE)
			Mood.GIGGLE, Mood.HAPPY:
				draw_arc(e + Vector2(0, 6), 10.0, PI + 0.3, TAU - 0.3, 8, EDGE, 5.0)
			_:
				draw_circle(e + Vector2(-3, 2), 6.0, EDGE)
	draw_line(face + Vector2(-8, 0), face + Vector2(8, 0), EDGE, 4.0)
	_star(face + Vector2(0, 34), 26.0 + 2.0 * sin(time * 6.0), NOSE)
	var m := face + Vector2(0, 66)
	match mood:
		Mood.SURPRISED:
			_ellipse(m, Vector2(12, 14), EDGE)
		Mood.GIGGLE, Mood.HAPPY:
			draw_arc(m + Vector2(0, -6), 18.0, 0.2, PI - 0.2, 10, EDGE, 5.0)
		Mood.THROW:
			draw_line(m + Vector2(-12, 0), m + Vector2(12, -4), EDGE, 5.0)
		_:
			draw_arc(m + Vector2(0, -4), 10.0, 0.3, PI - 0.3, 8, EDGE, 4.0)


func _ellipse(c: Vector2, r: Vector2, color: Color) -> void:
	draw_set_transform(c, 0.0, Vector2(1.0, r.y / r.x))
	draw_circle(Vector2.ZERO, r.x + 5.0, EDGE)
	draw_circle(Vector2.ZERO, r.x, color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _poly(pts: Array, color: Color) -> void:
	var p := PackedVector2Array(pts)
	draw_colored_polygon(p, color)
	p.append(p[0])
	draw_polyline(p, EDGE, 4.0, true)


func _star(c: Vector2, r: float, color: Color) -> void:
	var pts := []
	for i in 10:
		var radius := r if i % 2 == 0 else r * 0.55
		var a := -PI / 2 + i * PI / 5
		pts.append(c + Vector2(cos(a), sin(a)) * radius)
	_poly(pts, color)
