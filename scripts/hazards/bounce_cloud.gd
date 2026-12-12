extends Area2D
## Bouncy cloud (trampoline, never a hazard): landing on it launches the
## heroine high into the sky. Origin on the surface it sits on. Drawn in code.

const LAUNCH_VELOCITY := -1300.0
const SIZE := Vector2(110, 40)
const COOLDOWN := 0.4
const PUFFS: Array[Vector3] = [Vector3(-34, -22, 24), Vector3(-6, -32, 30), Vector3(26, -24, 26), Vector3(48, -14, 16), Vector3(-52, -12, 16)]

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
	for puff in PUFFS:
		var c := Vector2(puff.x * sx, puff.y * sy + bob)
		draw_circle(c + Vector2(0, 3), puff.z * sy, Color("#9fb4e6"))
	for puff in PUFFS:
		var c := Vector2(puff.x * sx, puff.y * sy + bob)
		draw_circle(c, puff.z * sy * 0.92, Color("#ffffff"))
	# A little happy face.
	draw_circle(Vector2(-10, -26 * sy), 3.0, Color("#3b3b5c"))
	draw_circle(Vector2(10, -26 * sy), 3.0, Color("#3b3b5c"))
	draw_arc(Vector2(0, -22 * sy), 8.0, 0.2, PI - 0.2, 8, Color("#3b3b5c"), 2.0)
