extends Area2D
## Star pickup: +1 star, spins and bobs, sparkles when collected.
## Never blocks movement (Area2D). Painted sprite (tools/paint/pickups_hazards.py).
## A "big star" (value > 1, hidden in secrets) is bigger and worth more.

signal collected

const TEXTURE := preload("res://assets/sprites/pickups/painted/star.png")
const RADIUS := 26.0
const SPIN_SPEED := 2.5 ## rad/s
const BOB_HEIGHT := 6.0
const BOB_SPEED := 3.0
const STAR_VALUE := 1
const BIG_STAR_VALUE := 5
const BIG_SCALE := 1.9
const FILL := Color("#ffd93b")
const OUTLINE := Color("#e08a00")

## Stars given when collected (BIG_STAR_VALUE for a big star).
@export var value := STAR_VALUE

var _time := 0.0
var _taken := false
var _base_y := 0.0
@onready var _visual: Node2D = $Visual


func _ready() -> void:
	monitorable = false
	if is_big():
		_visual.scale = Vector2(BIG_SCALE, BIG_SCALE)
		scale = Vector2(1.4, 1.4)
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
	body.call(&"add_star", value)
	Fx.sparkle(global_position)
	if is_big():
		Fx.confetti(global_position, 50)
		Fx.pop_text(global_position + Vector2(0, -50), "+%d" % value)
		Fx.shake(4.0, 0.15)
		Sfx.play("fury_full")
	collected.emit()
	set_deferred(&"monitoring", false)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_visual, "scale", _visual.scale * 1.8, 0.15)
	tween.tween_property(_visual, "modulate:a", 0.0, 0.15)
	tween.chain().tween_callback(queue_free)


func is_big() -> bool:
	return value > STAR_VALUE


## Pure: the 10 points of a 5-branch star.
static func star_points(outer: float, inner: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var r := outer if i % 2 == 0 else inner
		var a := -PI / 2 + i * PI / 5
		pts.append(Vector2(cos(a), sin(a)) * r)
	return pts


func _draw_star() -> void:
	_visual.draw_texture(TEXTURE, -TEXTURE.get_size() / 2.0)
