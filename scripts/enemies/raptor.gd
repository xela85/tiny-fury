extends "res://scripts/enemies/enemy.gd"
## Baby raptor (scene: res://scenes/enemies/raptor.tscn). Origin at its FEET.
## Walks slowly and turns around at walls and at the edge of its platform,
## so it never falls into a pit. Stomp it to pop it (see enemy.gd).

const SPEED := 90.0
const GRAVITY := 2200.0
const MAX_FALL_SPEED := 1400.0
## Hurtbox height (must match scenes/enemies/raptor.tscn).
const HURTBOX_HEIGHT := 80.0
## Feet above this line (y offset, its lower third) while falling = stomp:
## very forgiving, landing on its nose still counts.
const STOMP_LINE := -20.0
## Ledge probe: starts this far in front of its body, a bit above the feet,
## and looks this far down.
const LEDGE_PROBE_AHEAD := 30.0
const LEDGE_PROBE_DEPTH := 40.0
## After hitting the heroine it hops and walks away from her.
const SMALL_HOP := -300.0
## Raptors don't like thorns: they turn this far before a hazard (px).
const HAZARD_TURN_DISTANCE := 60.0
const HAZARD_GROUP := &"hazards"
## Wind-up toys (`scurry`): stop to wind up, then dash.
const SCURRY_CYCLE := 2.4
const SCURRY_PAUSE := 0.7
const SCURRY_SPEED := 135.0

## -1 = walking left (the sprite's natural facing), 1 = right.
@export var direction := -1
@export var scurry := false
var _scurry_time := 0.0

var _ledge_ray: RayCast2D
var _ignores_player := false


func _ready() -> void:
	super()
	_ledge_ray = RayCast2D.new()
	_ledge_ray.name = "LedgeRay"
	_ledge_ray.collision_mask = 1
	_ledge_ray.target_position = Vector2(0, LEDGE_PROBE_DEPTH)
	add_child(_ledge_ray)
	_place_ray()
	_sprite.play(&"walk")


static func hazard_ahead(dir: int, pos: Vector2, hazard_positions: Array[Vector2]) -> bool:
	for h in hazard_positions:
		var dx := (h.x - pos.x) * dir
		if dx > 0.0 and dx <= HAZARD_TURN_DISTANCE and absf(h.y - pos.y) < 64.0:
			return true
	return false


## Pure: direction for the next frame. Turns at a wall (or a thorny hazard) in
## front of it, or when there is no ground ahead (only while standing).
static func next_direction(dir: int, on_floor: bool, wall_ahead: bool, ground_ahead: bool) -> int:
	if wall_ahead or (on_floor and not ground_ahead):
		return -dir
	return dir


func _move(delta: float) -> void:
	if not _ignores_player:
		var player := find_player()
		if player != null:
			# She walks through raptors (the hurtbox handles contact).
			_ledge_ray.add_exception(player)
			add_collision_exception_with(player)
			_ignores_player = true
	_place_ray()
	_ledge_ray.force_raycast_update()
	var wall_ahead := (is_on_wall() and get_wall_normal().x * direction < 0.0) \
		or hazard_ahead(direction, global_position, _hazard_positions())
	direction = next_direction(direction, is_on_floor(), wall_ahead, _ground_ahead())

	velocity.x = direction * _speed() + knockback.x
	if is_on_floor():
		if knockback.y < 0.0:
			velocity.y = knockback.y * 0.5
			knockback.y = 0.0
	else:
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)
	move_and_slide()
	_sprite.flip_h = direction > 0


func push(from_position: Vector2, strength: float) -> void:
	super(from_position, strength)
	# Always a little hop, whatever the angle.
	knockback.y = minf(knockback.y, -absf(strength) * 0.5)


func _hazard_positions() -> Array[Vector2]:
	var positions: Array[Vector2] = []
	for node in get_tree().get_nodes_in_group(HAZARD_GROUP):
		if node is Node2D:
			positions.append((node as Node2D).global_position)
	return positions


## Walking speed this frame (px/s). Subclasses pause or dash by overriding it.
func _speed() -> float:
	if not scurry:
		return SPEED
	_scurry_time += get_physics_process_delta_time()
	return scurry_speed(_scurry_time)


## Pure: speed of a wind-up toy `t` seconds into its life.
static func scurry_speed(t: float) -> float:
	return 0.0 if fposmod(t, SCURRY_CYCLE) < SCURRY_PAUSE else SCURRY_SPEED


## Solid ground ahead. A raft, cloud or buoy (a moving AnimatableBody2D) only
## counts when the raptor already stands on it: raptors stay off rafts, where a
## stomp would send the heroine into the lava.
func _ground_ahead() -> bool:
	if not _ledge_ray.is_colliding():
		return false
	var ahead := _ledge_ray.get_collider()
	if not ahead is AnimatableBody2D:
		return true
	for i in get_slide_collision_count():
		if get_slide_collision(i).get_collider() == ahead:
			return true
	return false


func _place_ray() -> void:
	_ledge_ray.position = Vector2(direction * LEDGE_PROBE_AHEAD, -8.0)


func _stomp_line() -> float:
	return STOMP_LINE


func _centre() -> Vector2:
	return global_position + Vector2(0, -HURTBOX_HEIGHT / 2.0)


func _on_hit_player(player: Player) -> void:
	var away := int(signf(global_position.x - player.global_position.x))
	if away != 0:
		direction = away
	if is_on_floor():
		velocity.y = SMALL_HOP
