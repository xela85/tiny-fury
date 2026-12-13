extends "res://scripts/enemies/enemy.gd"
## Pterodactyl (scene: res://scenes/enemies/pterodactyl.tscn). Origin at the
## centre of its body. Flies a slow sine wave back and forth around its spawn
## point and never comes lower than MIN_GROUND_CLEARANCE above the ground
## under it, so the heroine can always walk under it. Stomp it to pop it in
## feathers + confetti.

const SPEED := 60.0
const AMPLITUDE := 40.0
const PERIOD := 2.0
## Half-width of the patrol around the spawn x (px).
const PATROL_RANGE := 192.0
## Its hurtbox bottom always stays at least 2 tiles above the ground.
const MIN_GROUND_CLEARANCE := 128.0
## Hurtbox height (must match scenes/enemies/pterodactyl.tscn).
const HURTBOX_HEIGHT := 50.0
## Feet above this line (y offset from its centre) while falling = stomp.
const STOMP_LINE := 8.0
## How far down it looks for the ground.
const GROUND_PROBE := 2000.0
const FEATHER_LIFETIME := 1.2
const FEATHER_COLORS: Array[Color] = [Color("#f59cc4"), Color("#ffd0e4"), Color("#c46a9c")]

## -1 = flying left (the sprite's natural facing), 1 = right.
@export var direction := -1

## Centre of the flight (set from the spawn position in _ready).
var home := Vector2.ZERO
var _time := 0.0
var _x_offset := 0.0
var _push_offset := Vector2.ZERO
## True once the flight centre was lifted above the ground (needs one
## physics frame: the ground is not queryable in _ready).
var _home_lifted := false


func _ready() -> void:
	super()
	home = global_position
	_sprite.play(&"fly")


## Pure: sine-wave height offset at `time` seconds.
static func wave_offset(time: float) -> float:
	return AMPLITUDE * sin(TAU * time / PERIOD)


## Pure: the altitude rule. Returns `y` raised if needed so the hurtbox
## bottom stays MIN_GROUND_CLEARANCE above `ground_y` (no ground = no limit).
static func clamp_altitude(y: float, ground_y: float, has_ground: bool) -> float:
	if not has_ground:
		return y
	return minf(y, ground_y - MIN_GROUND_CLEARANCE - HURTBOX_HEIGHT / 2.0)


## Pure: flight centre raised so the lowest point of the wave respects the
## altitude rule above `ground_y`.
static func lift_home(home_y: float, ground_y: float) -> float:
	return minf(home_y, ground_y - MIN_GROUND_CLEARANCE - HURTBOX_HEIGHT / 2.0 - AMPLITUDE)


## Pure: patrol step. Returns [new x offset, new direction].
static func patrol_step(x_offset: float, dir: int, delta: float) -> Array:
	var x := x_offset + dir * SPEED * delta
	if x <= -PATROL_RANGE:
		return [-PATROL_RANGE, 1]
	if x >= PATROL_RANGE:
		return [PATROL_RANGE, -1]
	return [x, dir]


func _move(delta: float) -> void:
	_time += delta
	var step := patrol_step(_x_offset, direction, delta)
	_x_offset = step[0]
	direction = step[1]
	_push_offset += knockback * delta
	var x := home.x + _x_offset + _push_offset.x
	var y := home.y + _wave(_time) + _push_offset.y
	var ground := _ground_y_under(x)
	if ground.x > 0.0 and not _home_lifted:
		# Spawned too low: raise the whole flight so the wave stays above.
		_home_lifted = true
		home.y = lift_home(home.y, ground.y)
		y = home.y + _wave(_time) + _push_offset.y
	global_position = Vector2(x, clamp_altitude(y, ground.y, ground.x > 0.0))
	_sprite.flip_h = direction > 0


## Height offset of the flight at `time` (subclasses fly other shapes, but
## must stay within ±AMPLITUDE so the altitude rule still holds).
func _wave(time: float) -> float:
	return wave_offset(time)


## Feather colours of the pop burst.
func _feather_colors() -> Array[Color]:
	return FEATHER_COLORS


## Returns Vector2(1, ground y) or Vector2(0, 0) when there is no ground.
func _ground_y_under(x: float) -> Vector2:
	var from := Vector2(x, home.y - AMPLITUDE)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, GROUND_PROBE), 1)
	var exclude: Array[RID] = [get_rid()]
	var player := find_player()
	if player != null:
		exclude.append(player.get_rid())
	query.exclude = exclude
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return Vector2.ZERO
	return Vector2(1.0, (hit["position"] as Vector2).y)


func _stomp_line() -> float:
	return STOMP_LINE


func _pop_fx() -> void:
	var p := CPUParticles2D.new()
	p.name = "Feathers"
	p.z_index = 50
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 14
	p.lifetime = FEATHER_LIFETIME
	var img := Image.create(6, 18, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	p.texture = ImageTexture.create_from_image(img)
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 320.0
	p.gravity = Vector2(0, 180)
	p.damping_min = 120.0
	p.damping_max = 200.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -240.0
	p.angular_velocity_max = 240.0
	var colors := Gradient.new()
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	colors.offsets = PackedFloat32Array([0.0, 0.34, 0.67])
	colors.colors = PackedColorArray(_feather_colors())
	p.color_initial_ramp = colors
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	p.color_ramp = fade
	var parent := get_parent() if get_parent() != null else self
	parent.add_child(p)
	p.global_position = global_position
	p.emitting = true
	p.finished.connect(p.queue_free)
