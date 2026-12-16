extends Node2D
## Decor of the Pony world (the riding school), drawn in code: white fences,
## strings of little flags, round trees, a red barn, a giant rosette, a
## striped tribune and a weather vane horse. Nothing to touch: pure decor.
## Origin at the foot of the prop. `size` scales it; for a fence or a string
## of flags it is the length in tiles.

const Art := preload("res://scripts/fx/prop_art.gd")
@export var kind := "fence"
@export var size := 1.0

const Cull := preload("res://scripts/fx/cull.gd")
const INK := Color("#3a2638")
const WHITE := Color("#fffaf0")
const FLAG_COLORS: Array[Color] = [Color("#e8304a"), Color("#ffd24a"), Color("#4fb3ff"), Color("#5fd36a"), Color("#ff7ab8")]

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
	var n := maxi(1, roundi(length / 260.0))
	var w := length / n
	for i in n:
		Art.fit(self, "fence", Rect2(-length / 2.0 + i * w, -66.0, w, 66.0))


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
	Art.stand(self, "tree", 260.0 * s, 1.0, Vector2.ZERO, Vector2(0.5, 1.0), sin(_time * 1.3) * 0.015)


func _barn(s: float) -> void:
	Art.stand(self, "barn", 240.0 * s)


func _rosette(s: float) -> void:
	Art.stand(self, "rosette", 200.0 * s, 1.0, Vector2(0, 3.0 * sin(_time * 2.0)))


func _tribune(s: float) -> void:
	Art.fit(self, "tribune", Rect2(-150.0 * s, -200.0 * s, 300.0 * s, 200.0 * s))
