extends Area2D
## Friendly lava geyser: stepping on it launches the heroine high into the air
## (a trampoline, never a hazard). Placeholder drawn in code.

const LAUNCH_VELOCITY := -1350.0
const SIZE := Vector2(96, 40)
const COOLDOWN := 0.4

var _cooldown := 0.0
var _puff_time := 0.0
var _spray: CPUParticles2D


## Pure: the upward speed given by a geyser (always stronger than a normal jump).
static func launch_velocity() -> float:
	return LAUNCH_VELOCITY


func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(SIZE.x, 30)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = Vector2(0, -15)
	add_child(collision)
	monitorable = false
	_spray = CPUParticles2D.new()
	_spray.amount = 14
	_spray.lifetime = 0.9
	_spray.direction = Vector2.UP
	_spray.spread = 12.0
	_spray.initial_velocity_min = 160.0
	_spray.initial_velocity_max = 320.0
	_spray.gravity = Vector2(0, 500)
	_spray.scale_amount_min = 4.0
	_spray.scale_amount_max = 8.0
	_spray.color = Color("#ff9a3c")
	_spray.position = Vector2(0, -20)
	add_child(_spray)


func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	_puff_time += delta
	queue_redraw()
	if _cooldown > 0.0:
		return
	for body in get_overlapping_bodies():
		if body.has_method(&"stomp_bounce") and body.get(&"velocity") != null:
			launch(body)
			break


func launch(body: Node2D) -> void:
	_cooldown = COOLDOWN
	body.call(&"stomp_bounce", true)
	body.set(&"velocity", Vector2(body.get(&"velocity").x, launch_velocity()))
	Fx.shake(5.0, 0.2)
	Fx.sparkle(global_position + Vector2(0, -40), Color("#ffb347"), 24)
	Fx.pop_text(global_position + Vector2(0, -160), "Pouf !", Color("#ffb347"))
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"play"):
		sfx.call(&"play", "geyser")


func _draw() -> void:
	var w := SIZE.x / 2
	var ink := Color("#2b1a12")
	var pulse := 1.0 + 0.15 * sin(_puff_time * 6.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-w, 0), Vector2(-w * 0.6, -SIZE.y * pulse),
		Vector2(w * 0.6, -SIZE.y * pulse), Vector2(w, 0)]), Color("#8a4b2f"))
	draw_polyline(PackedVector2Array([
		Vector2(-w, 0), Vector2(-w * 0.6, -SIZE.y * pulse),
		Vector2(w * 0.6, -SIZE.y * pulse), Vector2(w, 0)]), ink, 4.0, true)
	draw_circle(Vector2(0, -SIZE.y * pulse), 16.0, Color("#ffcf4a"))
	# Friendly "jump on me!" chevrons bobbing above it (it is a trampoline).
	var bob := 8.0 * sin(_puff_time * 5.0)
	for i in 2:
		var y := -SIZE.y - 50.0 - i * 26.0 + bob
		var chevron := PackedVector2Array([Vector2(-22, y + 12), Vector2(0, y - 8), Vector2(22, y + 12)])
		draw_polyline(chevron, ink, 11.0, true)
		draw_polyline(chevron, Color("#ffe27a"), 6.0, true)
