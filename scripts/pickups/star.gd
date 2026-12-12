extends Area2D
## Star pickup: +1 star, spins and bobs, sparkles when collected.
## Never blocks movement (Area2D). Placeholder art drawn in code.

signal collected

const RADIUS := 26.0
const SPIN_SPEED := 2.5 ## rad/s
const BOB_HEIGHT := 6.0
const BOB_SPEED := 3.0
const STAR_VALUE := 1
const FILL := Color("#ffd93b")
const OUTLINE := Color("#e08a00")

var _time := 0.0
var _taken := false
var _base_y := 0.0
@onready var _visual: Node2D = $Visual


func _ready() -> void:
	monitorable = false
	_base_y = _visual.position.y
	_time = randf() * TAU
	_visual.draw.connect(_draw_star)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	if not _taken:
		_visual.rotation += SPIN_SPEED * delta * absf(cos(_time))
		_visual.position.y = _base_y + sin(_time * BOB_SPEED) * BOB_HEIGHT


func _on_body_entered(body: Node2D) -> void:
	if _taken or not body.has_method(&"add_star"):
		return
	_taken = true
	body.call(&"add_star", STAR_VALUE)
	Fx.sparkle(global_position)
	collected.emit()
	set_deferred(&"monitoring", false)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_visual, "scale", Vector2(1.8, 1.8), 0.15)
	tween.tween_property(_visual, "modulate:a", 0.0, 0.15)
	tween.chain().tween_callback(queue_free)


## Pure: the 10 points of a 5-branch star.
static func star_points(outer: float, inner: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var r := outer if i % 2 == 0 else inner
		var a := -PI / 2 + i * PI / 5
		pts.append(Vector2(cos(a), sin(a)) * r)
	return pts


func _draw_star() -> void:
	var pts := star_points(RADIUS, RADIUS * 0.48)
	_visual.draw_colored_polygon(pts, FILL)
	pts.append(pts[0])
	_visual.draw_polyline(pts, OUTLINE, 4.0, true)
	_visual.draw_circle(Vector2(-6, -4), 3.0, Color.WHITE)
