extends Node2D
## Drawing of the Bébé Glouton (candy-world boss): a giant baby dinosaur in
## his high chair, with a bib. ONE drawing, its moods only change the eyes,
## the mouth and an arm, so every pose is strictly the same character.
## Origin at the feet of the high chair; he looks left. Drawn in code.

enum Mood { CRY, THROW, OPEN, CHEW, HAPPY, SULK, SLEEP }

const EDGE := Color("#2b1a3a")
const SKIN := Color("#8fe3b0")
const SKIN_DARK := Color("#5cc28a")
const SPOT := Color("#ff9fcf")
const BELLY := Color("#fff4d6")
const BIB := Color("#ffffff")
const CHAIR := Color("#ffb36b")
const CHAIR_DARK := Color("#d9823b")
const TEAR := Color("#8ec5ff")
const PUFF := Color("#fff7ee")

## Where his mouth is, relative to the origin (candies go there).
const MOUTH := Vector2(-118, -392)
## Where a thrown cream puff leaves his hand.
const HAND_UP := Vector2(40, -560)

var mood := Mood.CRY:
	set(value):
		mood = value
		queue_redraw()
## 0..3 candies eaten: the tummy grows.
var fullness := 0
var time := 0.0


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	_chair()
	var breathe := 1.0 + 0.03 * sin(time * (1.5 if mood == Mood.SLEEP else 4.0))
	var shake := Vector2(sin(time * 40.0) * 4.0, 0) if mood == Mood.CRY else Vector2.ZERO
	# Tail and feet.
	_poly_outline([Vector2(60, -250), Vector2(190, -200), Vector2(150, -270)], SKIN)
	for fx in [-40.0, 30.0]:
		_ellipse(Vector2(fx, -190), Vector2(34, 22), SKIN)
	# Tummy.
	var belly_r := Vector2(95, 100) * (1.0 + 0.1 * fullness) * breathe
	_ellipse(Vector2(0, -300) + shake, belly_r, SKIN)
	_ellipse(Vector2(-12, -292) + shake, belly_r * Vector2(0.72, 0.8), BELLY)
	# Bib with a heart.
	var bib := [Vector2(-90, -390), Vector2(40, -390), Vector2(30, -320), Vector2(-20, -300), Vector2(-80, -320)]
	_poly_outline(bib, BIB)
	_heart(Vector2(-25, -350) + shake, 18.0, SPOT)
	# Arms: the left one on the tray, the right one up when throwing.
	if mood == Mood.THROW:
		draw_line(Vector2(50, -380), HAND_UP + Vector2(0, 40), EDGE, 30.0, true)
		draw_line(Vector2(50, -380), HAND_UP + Vector2(0, 40), SKIN, 22.0, true)
		_ellipse(HAND_UP, Vector2(34, 30), PUFF)
		_ellipse(HAND_UP + Vector2(0, -26), Vector2(10, 10), Color("#ff3b5c"))
	else:
		var wave := 10.0 * sin(time * 12.0) if mood == Mood.CRY else 0.0
		draw_line(Vector2(50, -360), Vector2(90, -290 + wave), EDGE, 30.0, true)
		draw_line(Vector2(50, -360), Vector2(90, -290 + wave), SKIN, 22.0, true)
	draw_line(Vector2(-60, -350), Vector2(-130, -282), EDGE, 30.0, true)
	draw_line(Vector2(-60, -350), Vector2(-130, -282), SKIN, 22.0, true)
	_head(shake)
	# Tray of the high chair in front of him.
	draw_rect(Rect2(-200, -276, 170, 22), EDGE)
	draw_rect(Rect2(-196, -272, 162, 14), CHAIR)


func _chair() -> void:
	for x in [-110.0, 110.0]:
		draw_line(Vector2(x * 0.8, -200), Vector2(x, 0), EDGE, 22.0, true)
		draw_line(Vector2(x * 0.8, -200), Vector2(x, 0), CHAIR, 14.0, true)
	draw_line(Vector2(-100, -80), Vector2(100, -80), CHAIR_DARK, 10.0, true)
	draw_rect(Rect2(-120, -215, 240, 30), EDGE)
	draw_rect(Rect2(-116, -211, 232, 22), CHAIR)
	draw_rect(Rect2(70, -520, 26, 320), EDGE)
	draw_rect(Rect2(74, -516, 18, 312), CHAIR)


func _head(shake: Vector2) -> void:
	var c := Vector2(-30, -440) + shake
	if mood == Mood.SLEEP:
		c += Vector2(0, 10)
	_ellipse(c, Vector2(88, 80), SKIN)
	_ellipse(c + Vector2(-80, 40), Vector2(62, 44), SKIN) # snout
	for s in [Vector2(30, -50), Vector2(55, -10), Vector2(10, -70)]:
		_ellipse(c + s, Vector2(12, 10), SPOT)
	# Little crest.
	for i in 4:
		var p := c + Vector2(40 - i * 30, -78 + absf(i - 1.5) * 6)
		_poly_outline([p + Vector2(-12, 6), p + Vector2(0, -22), p + Vector2(12, 6)], SPOT)
	_ellipse(c + Vector2(-112, 30), Vector2(5, 4), EDGE) # nostril
	var eye := c + Vector2(-30, -10)
	match mood:
		Mood.CRY, Mood.SULK:
			draw_line(eye + Vector2(-26, -4), eye + Vector2(20, 6), EDGE, 7.0, true)
			if mood == Mood.CRY:
				for k in 3:
					var t := fposmod(time * 1.6 + k / 3.0, 1.0)
					_ellipse(eye + Vector2(-10 - t * 40, 20 + t * 140), Vector2(7, 11), TEAR)
		Mood.SLEEP:
			draw_arc(eye + Vector2(0, 2), 18.0, 0.2, PI - 0.2, 12, EDGE, 6.0, true)
			for k in 3:
				var t := fposmod(time * 0.5 + k / 3.0, 1.0)
				var z := c + Vector2(60 + t * 60, -110 - t * 120)
				_zed(z, 14.0 + t * 14.0, Color(1, 1, 1, 1.0 - t))
		Mood.HAPPY, Mood.CHEW:
			draw_arc(eye + Vector2(0, 10), 18.0, PI + 0.3, TAU - 0.3, 12, EDGE, 7.0, true)
		_:
			_ellipse(eye, Vector2(24, 26), Color.WHITE)
			_ellipse(eye + Vector2(-6, 4), Vector2(13, 15), EDGE)
			_ellipse(eye + Vector2(-10, -2), Vector2(5, 5), Color.WHITE)
	_ellipse(c + Vector2(-40, 34), Vector2(18, 10), Color(1.0, 0.55, 0.7, 0.6)) # blush
	var m := c + Vector2(-88, 48)
	match mood:
		Mood.CRY:
			_ellipse(m, Vector2(34, 28 + 4 * sin(time * 20.0)), Color("#7a1f3d"))
			_ellipse(m + Vector2(0, 12), Vector2(18, 8), Color("#ff7a9a"))
		Mood.OPEN, Mood.THROW:
			_ellipse(m, Vector2(30, 24), Color("#7a1f3d"))
			_ellipse(m + Vector2(0, 10), Vector2(16, 7), Color("#ff7a9a"))
		Mood.CHEW:
			var k := 0.5 + 0.5 * sin(time * 18.0)
			_ellipse(m + Vector2(30, -6), Vector2(28 + 6 * k, 22 + 6 * k), SKIN) # full cheek
			draw_line(m + Vector2(-20, 0), m + Vector2(14, 2 - 6 * k), EDGE, 6.0, true)
		Mood.SULK:
			draw_arc(m + Vector2(0, 16), 18.0, PI + 0.4, TAU - 0.4, 10, EDGE, 6.0, true)
		_:
			draw_arc(m + Vector2(0, -6), 20.0, 0.3, PI - 0.3, 10, EDGE, 6.0, true)


func _zed(at: Vector2, s: float, col: Color) -> void:
	var pts := PackedVector2Array([at + Vector2(-s, -s), at + Vector2(s, -s), at + Vector2(-s, s), at + Vector2(s, s)])
	draw_polyline(pts, Color(EDGE, col.a), 8.0, true)
	draw_polyline(pts, col, 4.0, true)


func _ellipse(c: Vector2, r: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 28:
		var a := TAU * k / 28.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, col)
	pts.append(pts[0])
	draw_polyline(pts, EDGE, 4.0, true)


func _poly_outline(points: Array, col: Color) -> void:
	var pts := PackedVector2Array(points)
	draw_colored_polygon(pts, col)
	pts.append(pts[0])
	draw_polyline(pts, EDGE, 4.0, true)


func _heart(c: Vector2, s: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 30:
		var t := TAU * k / 30.0
		pts.append(c + Vector2(16 * pow(sin(t), 3), -(13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))) * s / 16.0)
	draw_colored_polygon(pts, col)
