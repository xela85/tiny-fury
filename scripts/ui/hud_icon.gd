extends Control
## Big HUD icon drawn in code (heart, star or lightning bolt), readable
## without knowing how to read. `filled = false` draws an empty heart.

enum Kind { HEART, STAR, BOLT }

const HEART_FILL := Color("#ff3b5c")
const HEART_EMPTY := Color(0.2, 0.15, 0.3, 0.45)
const STAR_FILL := Color("#ffd93b")
const BOLT_FILL := Color("#ffe14d")
const OUTLINE := Color("#2b1a4a")

@export var kind := Kind.HEART:
	set(v):
		kind = v
		queue_redraw()
@export var filled := true:
	set(v):
		if v == filled:
			return
		filled = v
		queue_redraw()
		bounce()


func _ready() -> void:
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(72, 72)
	resized.connect(_center_pivot)
	_center_pivot()


func _center_pivot() -> void:
	pivot_offset = size / 2


## Little "boing" when the icon changes.
func bounce() -> void:
	if not is_inside_tree():
		return
	scale = Vector2(1.4, 1.4)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE, 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Pure: heart outline points in a unit box centered on 0 (radius ~1).
static func heart_points(steps := 24) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in steps:
		var t := TAU * i / steps
		# Classic parametric heart, normalized to about [-1, 1].
		var x := 16.0 * pow(sin(t), 3)
		var y := 13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t)
		pts.append(Vector2(x, -y) / 17.0)
	return pts


func _draw() -> void:
	var c := size / 2
	var r := minf(size.x, size.y) * 0.45
	var pts := PackedVector2Array()
	var color := Color.WHITE
	match kind:
		Kind.HEART:
			for p in heart_points():
				pts.append(c + p * r + Vector2(0, r * 0.1))
			color = HEART_FILL if filled else HEART_EMPTY
		Kind.STAR:
			for i in 10:
				var rr := r if i % 2 == 0 else r * 0.48
				var a := -PI / 2 + i * PI / 5
				pts.append(c + Vector2(cos(a), sin(a)) * rr)
			color = STAR_FILL
		Kind.BOLT:
			for p in [Vector2(0.2, -1), Vector2(-0.5, 0.12), Vector2(-0.06, 0.12),
					Vector2(-0.25, 1), Vector2(0.5, -0.18), Vector2(0.06, -0.18), Vector2(0.32, -1)]:
				pts.append(c + p * r)
			color = BOLT_FILL
	draw_colored_polygon(pts, color)
	pts.append(pts[0])
	draw_polyline(pts, OUTLINE, 5.0, true)
	if kind == Kind.HEART and filled:
		draw_circle(c + Vector2(-r * 0.4, -r * 0.25), r * 0.14, Color(1, 1, 1, 0.8))
