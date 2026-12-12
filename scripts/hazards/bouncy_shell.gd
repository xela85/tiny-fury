extends Area2D
## Bouncy shell: a big friendly scallop that works like a trampoline. Stepping
## on it launches the heroine into the air (never a hazard). Placeholder drawn
## in code. Its bounce is a bit gentler than the volcano geysers.

const LAUNCH_VELOCITY := -1250.0
const SIZE := Vector2(104, 56)
const COOLDOWN := 0.4

var _cooldown := 0.0
var _squash := 0.0
var _time := 0.0


## Pure: the upward speed given by a shell (always stronger than a normal jump).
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


func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	_squash = maxf(0.0, _squash - delta * 3.0)
	_time += delta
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
	Fx.shake(4.0, 0.15)
	Fx.sparkle(global_position + Vector2(0, -40), Color("#ffd1dc"), 24)
	Fx.pop_text(global_position + Vector2(0, -150), "Boing !", Color("#ff8fb1"))
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"play"):
		sfx.call(&"play", "pop")


func _draw() -> void:
	var ink := Color("#6b2f4a")
	var h := SIZE.y * (1.0 - 0.35 * _squash)
	var w := SIZE.x / 2.0
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI + PI * float(i) / 12.0
		pts.append(Vector2(cos(a) * w, sin(a) * h))
	draw_colored_polygon(pts, Color("#ff9ec0"))
	for k in range(-2, 3):
		draw_line(Vector2(0, 0), Vector2(k * w * 0.4, -h * (1.0 - absf(k) * 0.12)), Color("#ffd1dc"), 5.0)
	draw_polyline(pts, ink, 4.0, true)
	draw_line(Vector2(-w, 0), Vector2(w, 0), ink, 4.0)
	var bob := 8.0 * sin(_time * 5.0)
	for i in 2:
		var y := -SIZE.y - 40.0 - i * 26.0 + bob
		var chevron := PackedVector2Array([Vector2(-22, y + 12), Vector2(0, y - 8), Vector2(22, y + 12)])
		draw_polyline(chevron, ink, 11.0, true)
		draw_polyline(chevron, Color("#ffe27a"), 6.0, true)
