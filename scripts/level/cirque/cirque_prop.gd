extends Node2D
## Decor of the Circus world (world 11), drawn in code: a striped big top
## entrance, star drums (pedestals), bunches of balloons, a popcorn cart,
## giant hoops (stars float through them) and spotlights sweeping the air.
## Nothing to touch: pure decor. Origin at the foot of the prop (centre of a
## hoop). `size` scales it.

@export var kind := "drum"
@export var size := 1.0

const Cull := preload("res://scripts/fx/cull.gd")
const INK := Color("#3a2638")
const RED := Color("#e8394a")
const CREAM := Color("#fff3d6")
const GOLD := Color("#ffd24a")
const BLUE := Color("#3f7fe0")
const PURPLE := Color("#7a4fd6")
const COLORS: Array[Color] = [Color("#ff6f91"), Color("#ffd24a"), Color("#6fd0ff"), Color("#9be06a"), Color("#b48cff")]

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


func _outline(p: PackedVector2Array, w := 4.0) -> void:
	var q := p.duplicate()
	q.append(p[0])
	draw_polyline(q, INK, w, true)


func _tent(s: float) -> void:
	# A big top entrance: striped cone roof, curtains open, a flag on top.
	var w := 320.0 * s
	var h := 260.0 * s
	var roof_h := 200.0 * s
	for i in 8:
		var x0 := -w + i * w / 4.0
		var x1 := x0 + w / 4.0
		draw_colored_polygon(PackedVector2Array([Vector2(x0, -h), Vector2(x1, -h), Vector2(x1, 0), Vector2(x0, 0)]), RED if i % 2 == 0 else CREAM)
	for i in 8:
		var x0 := -w + i * w / 4.0
		var x1 := x0 + w / 4.0
		draw_colored_polygon(PackedVector2Array([Vector2(0, -h - roof_h), Vector2(x0, -h), Vector2(x1, -h)]), RED if i % 2 == 1 else CREAM)
	_outline(PackedVector2Array([Vector2(-w, 0), Vector2(-w, -h), Vector2(0, -h - roof_h), Vector2(w, -h), Vector2(w, 0)]))
	# Scalloped edge of the roof.
	for i in 16:
		var c := Vector2(-w + (i + 0.5) * w / 8.0, -h)
		draw_circle(c, w / 16.0, GOLD if i % 2 == 0 else BLUE)
	# The door: dark inside, curtains tied back.
	var dw := 90.0 * s
	draw_colored_polygon(PackedVector2Array([Vector2(-dw, 0), Vector2(-dw * 0.6, -h * 0.8), Vector2(dw * 0.6, -h * 0.8), Vector2(dw, 0)]), Color("#3a1d4a"))
	draw_colored_polygon(PackedVector2Array([Vector2(-dw * 1.2, 0), Vector2(-dw * 0.6, -h * 0.85), Vector2(-dw * 0.5, -h * 0.4), Vector2(-dw * 0.8, 0)]), PURPLE)
	draw_colored_polygon(PackedVector2Array([Vector2(dw * 1.2, 0), Vector2(dw * 0.6, -h * 0.85), Vector2(dw * 0.5, -h * 0.4), Vector2(dw * 0.8, 0)]), PURPLE)
	draw_line(Vector2(0, -h - roof_h), Vector2(0, -h - roof_h - 70 * s), INK, 4.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -h - roof_h - 70 * s), Vector2(50 * s, -h - roof_h - 56 * s), Vector2(0, -h - roof_h - 42 * s)]), GOLD)


func _drum(s: float) -> void:
	# A circus pedestal drum with a star (decor only).
	var w := 70.0 * s
	var h := 80.0 * s
	draw_rect(Rect2(-w, -h, 2 * w, h), RED)
	for k in 5:
		var x := -w + k * w / 2.0
		draw_line(Vector2(x, -h), Vector2(x + w / 2.0, 0), GOLD, 5.0, true)
	draw_rect(Rect2(-w, -h, 2 * w, h), INK, false, 4.0)
	var top := PackedVector2Array()
	for i in 24:
		var t := i * TAU / 24.0
		top.append(Vector2(cos(t) * w, -h + sin(t) * 16.0 * s))
	draw_colored_polygon(top, BLUE)
	_outline(top, 3.0)
	_star(Vector2(0, -h * 0.5), 18.0 * s, GOLD)


func _balloons(s: float) -> void:
	for i in 5:
		var off := Vector2((i - 2) * 30.0 * s, -220.0 * s - 30.0 * s * float(i % 2)) + Vector2(4.0 * sin(_time * 1.7 + i), 5.0 * sin(_time * 2.1 + i * 1.3))
		draw_line(Vector2.ZERO, off + Vector2(0, 34 * s), Color(1, 1, 1, 0.8), 2.0, true)
		draw_circle(off, 30.0 * s, COLORS[i % COLORS.size()])
		draw_circle(off + Vector2(-9, -10) * s, 8.0 * s, Color(1, 1, 1, 0.45))
	draw_circle(Vector2.ZERO, 5.0, INK)


func _popcorn(s: float) -> void:
	# A popcorn cart: striped box on wheels, a mountain of popcorn.
	var w := 70.0 * s
	draw_rect(Rect2(-w, -150 * s, 2 * w, 110 * s), CREAM)
	for k in 4:
		draw_rect(Rect2(-w + k * w / 2.0, -150 * s, w / 4.0, 110 * s), RED)
	draw_rect(Rect2(-w, -150 * s, 2 * w, 110 * s), INK, false, 4.0)
	for i in 14:
		var p := Vector2(-w * 0.8 + (i % 7) * w * 0.27, -160 * s - (i / 7) * 18.0 * s - 10.0 * sin(i * 1.7) * s)
		draw_circle(p, 14.0 * s, Color("#fff8e0"))
		draw_circle(p + Vector2(4, 3) * s, 6.0 * s, Color("#ffe08a"))
	for x in [-w * 0.6, w * 0.6]:
		draw_circle(Vector2(x, -26 * s), 24.0 * s, BLUE)
		draw_arc(Vector2(x, -26 * s), 24.0 * s, 0.0, TAU, 20, INK, 3.0, true)


func _hoop(s: float) -> void:
	# A giant golden hoop with ribbons (stars float through it).
	var r := 110.0 * s
	var spin := _time * 0.8
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, INK, 22.0, true)
	for i in 12:
		draw_arc(Vector2.ZERO, r, spin + i * TAU / 12.0, spin + (i + 1) * TAU / 12.0, 6, COLORS[i % COLORS.size()] if i % 2 else GOLD, 16.0, true)
	draw_line(Vector2(0, r), Vector2(0, r + 400.0), Color(1, 1, 1, 0.35), 3.0, true)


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


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2.UP.rotated(i * TAU / 10.0) * rr)
	draw_colored_polygon(pts, col)
	_outline(pts, 2.0)
