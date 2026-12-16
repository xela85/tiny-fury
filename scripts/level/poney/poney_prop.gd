extends Node2D
## Decor of the Pony world (the riding school), drawn in code: white fences,
## strings of little flags, round trees, a red barn, a giant rosette, a
## striped tribune and a weather vane horse. Nothing to touch: pure decor.
## Origin at the foot of the prop. `size` scales it; for a fence or a string
## of flags it is the length in tiles.

@export var kind := "fence"
@export var size := 1.0

const Cull := preload("res://scripts/fx/cull.gd")
const INK := Color("#3a2638")
const WHITE := Color("#fffaf0")
const FLAG_COLORS: Array[Color] = [Color("#e8304a"), Color("#ffd24a"), Color("#4fb3ff"), Color("#5fd36a"), Color("#ff7ab8")]
const LEAF := Color("#5fae48")
const LEAF_LIGHT := Color("#8fd46a")
const TRUNK := Color("#8a5a3a")
const BARN := Color("#d8413f")
const ROOF := Color("#6a3a4a")

var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	if kind in ["flags", "tree", "rosette"] and Cull.on_screen(self, 450.0 + 64.0 * size):
		queue_redraw()


func _draw() -> void:
	match kind:
		"fence":
			_fence(size * 64.0)
		"flags":
			_flags(size * 64.0)
		"tree":
			_tree(size)
		"barn":
			_barn(size)
		"rosette":
			_rosette(size)
		"tribune":
			_tribune(size)


func _fence(length: float) -> void:
	var posts := maxi(2, int(length / 64.0) + 1)
	for i in posts:
		var x := length * i / (posts - 1) - length / 2.0
		draw_rect(Rect2(x - 5.0, -62.0, 10.0, 62.0), WHITE)
		draw_rect(Rect2(x - 5.0, -62.0, 10.0, 62.0), INK, false, 1.5)
	for y in [-50.0, -26.0]:
		draw_rect(Rect2(-length / 2.0, y, length, 9.0), WHITE)
		draw_rect(Rect2(-length / 2.0, y, length, 9.0), INK, false, 1.5)


func _flags(length: float) -> void:
	var h := 150.0
	for x in [-length / 2.0, length / 2.0]:
		draw_rect(Rect2(x - 4.0, -h, 8.0, h), WHITE)
		draw_rect(Rect2(x - 4.0, -h, 8.0, h), INK, false, 1.5)
	var n := maxi(3, int(length / 40.0))
	var prev := Vector2(-length / 2.0, -h)
	for i in n + 1:
		var t := float(i) / n
		var p := Vector2(lerpf(-length / 2.0, length / 2.0, t), -h + 34.0 * sin(t * PI))
		draw_line(prev, p, INK, 1.5)
		if i < n:
			var tn := (float(i) + 0.5) / n
			var mid := Vector2(lerpf(-length / 2.0, length / 2.0, tn), -h + 34.0 * sin(tn * PI))
			var tip := mid + Vector2(3.0 * sin(_time * 4.0 + i), 26.0)
			var c := FLAG_COLORS[i % FLAG_COLORS.size()]
			draw_colored_polygon(PackedVector2Array([mid + Vector2(-12, -2), mid + Vector2(12, -2), tip]), c)
		prev = p


func _tree(s: float) -> void:
	draw_rect(Rect2(-12.0 * s, -110.0 * s, 24.0 * s, 110.0 * s), TRUNK)
	draw_rect(Rect2(-12.0 * s, -110.0 * s, 24.0 * s, 110.0 * s), INK, false, 2.0)
	var sway := 3.0 * sin(_time * 1.3)
	var blobs := [Vector2(-50, -150), Vector2(48, -150), Vector2(0, -200), Vector2(-28, -110), Vector2(30, -112)]
	for b: Vector2 in blobs:
		draw_circle(b * s + Vector2(sway, 0), 52.0 * s, INK)
	for b: Vector2 in blobs:
		draw_circle(b * s + Vector2(sway, 0), 49.0 * s, LEAF)
	for b: Vector2 in blobs:
		draw_circle(b * s + Vector2(sway - 12.0 * s, -14.0 * s), 24.0 * s, LEAF_LIGHT)
	for a in [Vector2(-40, -130), Vector2(26, -180), Vector2(40, -120)]:
		draw_circle(a * s + Vector2(sway, 0), 7.0 * s, Color("#ff5b6e"))


func _barn(s: float) -> void:
	var w := 220.0 * s
	var h := 150.0 * s
	var body := PackedVector2Array([Vector2(-w / 2, 0), Vector2(-w / 2, -h), Vector2(0, -h - 80.0 * s),
			Vector2(w / 2, -h), Vector2(w / 2, 0)])
	draw_colored_polygon(body, BARN)
	var roof := PackedVector2Array([Vector2(-w / 2 - 14.0 * s, -h + 6.0 * s), Vector2(0, -h - 86.0 * s),
			Vector2(w / 2 + 14.0 * s, -h + 6.0 * s)])
	draw_polyline(roof, ROOF, 16.0 * s, true)
	body.append(body[0])
	draw_polyline(body, INK, 2.5)
	# Big doors with the white cross, and a round hay window.
	var door := Rect2(-50.0 * s, -110.0 * s, 100.0 * s, 110.0 * s)
	draw_rect(door, BARN.darkened(0.15))
	draw_rect(door, WHITE, false, 5.0 * s)
	draw_line(door.position, door.end, WHITE, 5.0 * s)
	draw_line(Vector2(door.position.x, door.end.y), Vector2(door.end.x, door.position.y), WHITE, 5.0 * s)
	draw_circle(Vector2(0, -h - 20.0 * s), 20.0 * s, WHITE)
	draw_circle(Vector2(0, -h - 20.0 * s), 15.0 * s, Color("#f2c84b"))


func _rosette(s: float) -> void:
	draw_rect(Rect2(-5.0 * s, -120.0 * s, 10.0 * s, 120.0 * s), WHITE)
	var c := Vector2(0, -150.0 * s) + Vector2(0, 3.0 * sin(_time * 2.0))
	for i in 2:
		var x := (-14.0 + 28.0 * i) * s
		draw_colored_polygon(PackedVector2Array([c + Vector2(x - 10.0 * s, 0), c + Vector2(x + 10.0 * s, 0),
				c + Vector2(x + 8.0 * s, 80.0 * s), c + Vector2(x, 68.0 * s), c + Vector2(x - 8.0 * s, 80.0 * s)]),
				Color("#4fb3ff") if i == 0 else Color("#e8304a"))
	var petals := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0 + _time * 0.3
		petals.append(c + Vector2.from_angle(a) * (40.0 if i % 2 == 0 else 34.0) * s)
	draw_colored_polygon(petals, Color("#4fb3ff"))
	draw_circle(c, 26.0 * s, Color("#ffd24a"))
	draw_circle(c, 26.0 * s, INK, false, 2.0)
	# A tiny gold horseshoe in the middle.
	draw_arc(c + Vector2(0, 2.0 * s), 11.0 * s, -PI / 2.0 + 0.7, -PI / 2.0 + TAU - 0.7, 16, Color("#a0603a"), 5.0 * s)


func _tribune(s: float) -> void:
	var w := 300.0 * s
	for i in 3:
		var y := -40.0 * s * (i + 1)
		var r := Rect2(-w / 2 + i * 30.0 * s, y, w - i * 60.0 * s, 40.0 * s)
		draw_rect(r, Color("#d9c2a0") if i % 2 == 0 else Color("#c4a882"))
		draw_rect(r, INK, false, 2.0)
	var top := -160.0 * s
	var n := 8
	for i in n:
		var x0 := -w / 2 + w * i / n
		draw_colored_polygon(PackedVector2Array([Vector2(x0, top), Vector2(x0 + w / n, top),
				Vector2(x0 + w / n, top - 40.0 * s), Vector2(x0, top - 40.0 * s)]),
				Color("#e8304a") if i % 2 == 0 else WHITE)
		draw_circle(Vector2(x0 + w / n / 2.0, top), w / n / 2.0, Color("#e8304a") if i % 2 == 0 else WHITE)
	for x in [-w / 2, w / 2]:
		draw_rect(Rect2(x - 5.0 * s, top - 40.0 * s, 10.0 * s, 40.0 * s - top), WHITE)
		draw_rect(Rect2(x - 5.0 * s, top - 40.0 * s, 10.0 * s, 40.0 * s - top), INK, false, 1.5)

