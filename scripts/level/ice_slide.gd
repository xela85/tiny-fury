extends Area2D
## The big ice slide (Banquise): inside this zone the heroine is carried to
## the right at SLIDE speed at least, she "files" down the icy stairs on her
## own and only has to jump for the stars. Snow sprays from her feet.
## Origin at the top-left of the zone. Runs before the heroine each physics
## frame (negative priority), so her own movement starts from the push.

## Zone (px) from the origin.
@export var size := Vector2(1920, 640)
## Minimum speed to the right while inside (px/s), a bit above her run.
@export var speed := 600.0

var _player: CharacterBody2D
var _spray: CPUParticles2D


func _ready() -> void:
	monitorable = false
	process_physics_priority = -10
	var shape := RectangleShape2D.new()
	shape.size = size
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	collision.shape = shape
	collision.position = size / 2.0
	add_child(collision)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_spray = CPUParticles2D.new()
	_spray.name = "Spray"
	_spray.emitting = false
	_spray.amount = 40
	_spray.lifetime = 0.5
	_spray.local_coords = false
	_spray.direction = Vector2(-1, -1)
	_spray.spread = 25.0
	_spray.initial_velocity_min = 120.0
	_spray.initial_velocity_max = 260.0
	_spray.gravity = Vector2(0, 900)
	_spray.scale_amount_min = 3.0
	_spray.scale_amount_max = 7.0
	_spray.color = Color(1, 1, 1, 0.9)
	add_child(_spray)


## Pure: horizontal speed after the slide's push (never slower than `push`).
static func slide_velocity(vx: float, push: float) -> float:
	return maxf(vx, push)


func is_sliding() -> bool:
	return is_instance_valid(_player)


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(_player):
		_spray.emitting = false
		return
	_player.velocity.x = slide_velocity(_player.velocity.x, speed)
	_spray.emitting = _player.is_on_floor()
	_spray.global_position = _player.global_position + Vector2(-10, 56)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"player") and body is CharacterBody2D:
		_player = body


func _on_body_exited(body: Node2D) -> void:
	if body == _player:
		_player = null
