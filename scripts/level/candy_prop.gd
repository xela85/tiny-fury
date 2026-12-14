extends Node2D
## Candy-world decor drawn in code (Pays des Bonbons): giant lollipops,
## candy canes, cupcakes and gumdrops standing behind the path. One big
## prop per act tells the child where she is. Origin at its foot. No collision.

@export_enum("lollipop", "cane", "cupcake", "gumdrop") var kind := "lollipop":
	set(value):
		kind = value
		queue_redraw()
@export var size := 1.0:
	set(value):
		size = value
		queue_redraw()

const EDGE := Color("#2b1a1a")
var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	if kind == "lollipop":
		queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(size, size))
	match kind:
		"lollipop":
			_lollipop()
		"cane":
			_cane()
		"cupcake":
			_cupcake()
		"gumdrop":
			_gumdrop()


func _lollipop() -> void:
	draw_rect(Rect2(-10, -300, 20, 300), EDGE)
	draw_rect(Rect2(-6, -300, 12, 300), Color("#fff7ee"))
	var c := Vector2(0, -360)
	draw_circle(c, 98, EDGE)
	draw_circle(c, 92, Color("#fff4fb"))
	var pts := PackedVector2Array()
	for k in 60:
		var t := float(k) / 59.0
		var a := t * TAU * 3.0 + _time * 0.8
		pts.append(c + Vector2(cos(a), sin(a)) * 88.0 * t)
	draw_polyline(pts, Color("#ff5fa2"), 16.0, true)
	draw_circle(c + Vector2(-38, -40), 14, Color(1, 1, 1, 0.6))


func _cane() -> void:
	var path := PackedVector2Array()
	for k in 12:
		path.append(Vector2(0, -k * 30.0))
	for k in 13:
		var a := PI - PI * k / 12.0
		path.append(Vector2(60, -330) + Vector2(cos(a), -sin(a)) * 60.0)
	draw_polyline(path, EDGE, 40.0, true)
	draw_polyline(path, Color("#fff7ee"), 32.0, true)
	for i in range(0, path.size() - 1, 2):
		draw_line(path[i], path[i + 1], Color("#ff3b5c"), 30.0, true)


func _cupcake() -> void:
	var cup := PackedVector2Array([Vector2(-120, -170), Vector2(120, -170), Vector2(90, 0), Vector2(-90, 0)])
	draw_colored_polygon(cup, Color("#7fd6c8"))
	for i in 7:
		var x := -100.0 + i * 33.0
		draw_line(Vector2(x, -170), Vector2(x * 0.75, 0), Color("#4fb3a5"), 6.0)
	cup.append(cup[0])
	draw_polyline(cup, EDGE, 6.0, true)
	for r in [[Vector2(0, -210), 120.0], [Vector2(0, -290), 90.0], [Vector2(0, -350), 55.0]]:
		draw_circle(r[0], r[1] + 6.0, EDGE)
		draw_circle(r[0], r[1], Color("#ffd6ea"))
		draw_circle(r[0] + Vector2(-r[1] * 0.35, -r[1] * 0.35), r[1] * 0.25, Color(1, 1, 1, 0.55))
	draw_circle(Vector2(0, -420), 30, EDGE)
	draw_circle(Vector2(0, -420), 25, Color("#ff3b5c"))
	var cols := [Color("#ffd93b"), Color("#3bb0ff"), Color("#4cc35a"), Color("#b05cff")]
	for i in 14:
		var a := i * 2.4
		var p := Vector2(cos(a) * (40.0 + (i % 4) * 22.0), -230.0 - (i % 5) * 26.0)
		draw_line(p, p + Vector2(10, 4).rotated(a), cols[i % 4], 7.0, true)


func _gumdrop() -> void:
	var pts := PackedVector2Array()
	for k in 25:
		var a := PI * k / 24.0
		pts.append(Vector2(cos(a) * 110.0, -sin(a) * 150.0))
	draw_colored_polygon(pts, Color("#b48cff"))
	pts.append(pts[0])
	draw_polyline(pts, EDGE, 6.0, true)
	for i in 16:
		var p := Vector2(-80.0 + (i * 37) % 160, -20.0 - (i * 53) % 110)
		draw_circle(p, 5.0, Color(1, 1, 1, 0.7))
