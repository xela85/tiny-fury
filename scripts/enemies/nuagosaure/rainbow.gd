extends Node2D
## The rainbow after the final storm. Origin = middle of the arena, on the
## ground. It grows from left to right, soft on both edges, behind everyone.

const COLORS: Array[Color] = [Color("#ff6b6b"), Color("#ffa94d"), Color("#ffe066"),
	Color("#7bd88f"), Color("#5cc8ff"), Color("#6c8cff"), Color("#b58cff")]
const RADIUS := 760.0
const BAND := 24.0
const STEPS := 72
const GROW_TIME := 1.4
const ALPHA := 0.6

var grown := 0.0


func _ready() -> void:
	var t := create_tween()
	t.tween_property(self, "grown", 1.0, GROW_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _process(_delta: float) -> void:
	queue_redraw()
	if grown >= 1.0:
		set_process(false)


func _draw() -> void:
	var n := int(STEPS * grown)
	if n < 1:
		return
	# Rings of colour blended into each other, fading out on both edges.
	var rings := COLORS.size() + 2
	for i in rings - 1:
		var r0 := RADIUS - i * BAND
		var c0 := _ring_color(i)
		var c1 := _ring_color(i + 1)
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		for k in n + 1:
			pts.append(_at(k, r0))
			cols.append(c0)
		for k in range(n, -1, -1):
			pts.append(_at(k, r0 - BAND))
			cols.append(c1)
		draw_polygon(pts, cols)


static func _at(k: int, r: float) -> Vector2:
	var a := PI + PI * k / STEPS
	return Vector2(cos(a), sin(a)) * r


static func _ring_color(i: int) -> Color:
	if i <= 0:
		return Color(COLORS[0], 0.0)
	if i > COLORS.size():
		return Color(COLORS[-1], 0.0)
	return Color(COLORS[i - 1], ALPHA)
