extends Area2D
## Bouncy cloud (trampoline, never a hazard): landing on it launches the
## heroine high into the sky. Origin on the surface it sits on. Painted.

const Cull := preload("res://scripts/fx/cull.gd")
const LAUNCH_VELOCITY := -1300.0
const SIZE := Vector2(110, 40)
const COOLDOWN := 0.4
const PICTURE := preload("res://assets/ai/plein_air/happy_cloud.png")

var _cooldown := 0.0
var _time := 0.0
## 0 = rest, 1 = fully squashed (decays after a launch).
var _squash := 0.0


## Pure: the upward speed of a bouncy cloud (stronger than a normal jump).
static func launch_velocity() -> float:
	return LAUNCH_VELOCITY


## Pure: how high (px) a launch carries her.
static func launch_height(gravity: float) -> float:
	return LAUNCH_VELOCITY * LAUNCH_VELOCITY / (2.0 * gravity)


func _ready() -> void:
	monitorable = false
	var shape := RectangleShape2D.new()
	shape.size = Vector2(SIZE.x, 30)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = Vector2(0, -15)
	add_child(collision)


func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	_time += delta
	_squash = maxf(0.0, _squash - delta * 5.0)
	if Cull.on_screen(self, 700.0):
		queue_redraw()
	if _cooldown > 0.0:
		return
	for body in get_overlapping_bodies():
		if body.has_method(&"stomp_bounce") and body.get(&"velocity") != null:
			launch(body)
			break


func launch(body: Node2D) -> void:
	_cooldown = COOLDOWN
	_squash = 1.0
	body.call(&"stomp_bounce", true)
	body.set(&"velocity", Vector2(body.get(&"velocity").x, launch_velocity()))
	Fx.shake(4.0, 0.2)
	Fx.sparkle(global_position + Vector2(0, -40), Color("#ffffff"), 24)
	Fx.pop_text(global_position + Vector2(0, -160), "Boing !", Color("#8fd0ff"))


func _draw() -> void:
	var sy := 1.0 - 0.35 * _squash
	var sx := 1.0 + 0.2 * _squash
	var bob := sin(_time * 3.0) * 1.5
	draw_texture_rect(PICTURE, Rect2(-70.0 * sx, -66.0 * sy + bob, 140.0 * sx, 70.0 * sy), false)