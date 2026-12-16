extends "res://scripts/enemies/enemy.gd"
## Dancing hamster of the Music world, now a gentle enemy. It keeps dancing
## to the beat (the drawing is `music_animal.gd`) and waddles slowly around
## where it stands, turning at walls and ledges. Stomp it to pop it.
## Built entirely in code (no .tscn): origin at its FEET.

const Animal := preload("res://scripts/level/music/music_animal.gd")

const SPEED := 34.0
const GRAVITY := 2200.0
const MAX_FALL_SPEED := 1400.0
## How far (px) it wanders from where it stands.
const WANDER := 56.0
## Very forgiving stomp: anything above its knees.
const STOMP_LINE := -24.0
const LEDGE_PROBE_AHEAD := 26.0
const LEDGE_PROBE_DEPTH := 40.0

@export var size := 1.0
@export var flip := false
@export var delay := 0.0

var _direction := 1
var _home_x := 0.0
var _ledge_ray: RayCast2D
var _animal: Node2D


func _init() -> void:
	collision_layer = 4
	collision_mask = 1
	var body := CollisionShape2D.new()
	body.name = "CollisionShape2D"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(44, 48)
	body.shape = shape
	body.position = Vector2(0, -24)
	add_child(body)
	var visual := Node2D.new()
	visual.name = "Visual"
	add_child(visual)
	var sprite := AnimatedSprite2D.new()
	sprite.name = "AnimatedSprite2D"
	sprite.sprite_frames = SpriteFrames.new()
	visual.add_child(sprite)
	_animal = Node2D.new()
	_animal.set_script(Animal)
	_animal.name = "Dancer"
	visual.add_child(_animal)
	var hurtbox := Area2D.new()
	hurtbox.name = "Hurtbox"
	hurtbox.collision_layer = 0
	hurtbox.collision_mask = 1
	hurtbox.monitorable = false
	var hshape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(60, 64)
	hshape.shape = rect
	hshape.position = Vector2(0, -34)
	hurtbox.add_child(hshape)
	add_child(hurtbox)


func _ready() -> void:
	super()
	_animal.set(&"kind", "hamster")
	_animal.set(&"size", size)
	_animal.set(&"flip", flip)
	_animal.set(&"delay", delay)
	_home_x = global_position.x
	_direction = -1 if flip else 1
	_ledge_ray = RayCast2D.new()
	_ledge_ray.collision_mask = 1
	_ledge_ray.target_position = Vector2(0, LEDGE_PROBE_DEPTH)
	add_child(_ledge_ray)


## Pure: direction for the next frame. Turns at a wall, at a ledge, or when
## it strays too far from home.
static func next_direction(dir: int, x: float, home_x: float, wall_ahead: bool, ground_ahead: bool) -> int:
	if wall_ahead or not ground_ahead:
		return -dir
	if absf(x - home_x) > WANDER and signf(x - home_x) == float(dir):
		return -dir
	return dir


func _move(delta: float) -> void:
	_ledge_ray.position = Vector2(_direction * LEDGE_PROBE_AHEAD, -8.0)
	_ledge_ray.force_raycast_update()
	var wall := is_on_wall() and get_wall_normal().x * _direction < 0.0
	_direction = next_direction(_direction, global_position.x, _home_x, wall, _ledge_ray.is_colliding())
	velocity.x = _direction * SPEED + knockback.x
	if is_on_floor():
		if knockback.y < 0.0:
			velocity.y = knockback.y * 0.5
			knockback.y = 0.0
	else:
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)
	move_and_slide()
	# The dancer faces where it walks.
	_animal.set(&"flip", _direction < 0)


func _stomp_line() -> float:
	return STOMP_LINE


func _centre() -> Vector2:
	return global_position + Vector2(0, -40)


func _on_hit_player(player: Node2D) -> void:
	# A little hop away from her, still dancing.
	if is_on_floor():
		velocity.y = -260.0
		_direction = int(signf(global_position.x - player.global_position.x)) if player.global_position.x != global_position.x else _direction
