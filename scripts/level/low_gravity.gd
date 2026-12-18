extends Area2D
## Moon bubble, signature mechanic of the Moon (docs/LEVEL_DESIGN.md, world
## 8): inside this soft glowing zone gravity is much weaker. She jumps about
## 2.5 times higher, floats over wide craters and comes down gently. Outside
## it the Moon is like everywhere else, so the bubbles read as "special
## places". Stardust rises slowly inside, so the child sees where it is.
## Origin at the TOP-LEFT of the zone. Drawn in code.

## Zone size (px).
const Cull := preload("res://scripts/fx/cull.gd")
@export var size := Vector2(640, 640)

const Player := preload("res://scripts/player/player.gd")

## Gravity inside, as a share of the normal one.
const GRAVITY_SCALE := 0.4
## Gentle fall: she never falls faster than this inside (px/s).
const MAX_FALL := 520.0
const COLOR := Color(0.75, 0.6, 1.0)

var riders: Array[CharacterBody2D] = []
var _time := 0.0


## Pure: her vertical speed after `delta` s in the bubble. The player script
## adds full gravity on its own; this gives most of it back and caps the fall.
static func moon_velocity(vy: float, delta: float, on_floor: bool) -> float:
	if on_floor:
		return vy
	return minf(vy - Player.GRAVITY * (1.0 - GRAVITY_SCALE) * delta, MAX_FALL)


## Pure: highest jump (px) with a jump speed `v0` (positive) in the bubble.
static func jump_height(v0: float) -> float:
	return v0 * v0 / (2.0 * Player.GRAVITY * GRAVITY_SCALE)


func _ready() -> void:
	add_to_group(&"moon_bubbles")
	monitorable = false
	collision_mask = 0xFFFFFFFF
	var shape := RectangleShape2D.new()
	shape.size = size
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	collision.shape = shape
	collision.position = size / 2.0
	add_child(collision)
	var dust := CPUParticles2D.new()
	dust.name = "Stardust"
	dust.amount = int(clampf(size.x * size.y / 9000.0, 10, 70))
	dust.lifetime = size.y / 70.0
	dust.preprocess = dust.lifetime
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(size.x / 2.0 - 10.0, 6.0)
	dust.position = Vector2(size.x / 2.0, size.y)
	dust.direction = Vector2.UP
	dust.spread = 10.0
	dust.gravity = Vector2.ZERO
	dust.initial_velocity_min = 50.0
	dust.initial_velocity_max = 90.0
	dust.scale_amount_min = 3.0
	dust.scale_amount_max = 7.0
	dust.color = Color(1.0, 0.95, 1.0, 0.8)
	add_child(dust)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node) -> void:
	if body is CharacterBody2D and body.is_in_group(&"player") and not riders.has(body):
		riders.append(body)
		_play_sound("bubble")


func _on_body_exited(body: Node) -> void:
	riders.erase(body)


func _physics_process(delta: float) -> void:
	_time += delta
	for rider in riders:
		if not is_instance_valid(rider) or rider.get(&"hanging_on") != null:
			continue
		rider.velocity.y = moon_velocity(rider.velocity.y, delta, rider.is_on_floor())
	if Cull.on_screen(self, 900.0):
		queue_redraw()


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_time * 1.5)
	# Soap-bubble look: rounded shape (no hard rectangle edges), brighter rim.
	draw_colored_polygon(_bubble(0.0), Color(COLOR, 0.13 + 0.04 * pulse))
	for k in 4:
		var ring := _bubble(6.0 + k * 10.0)
		ring.append(ring[0])
		draw_polyline(ring, Color(COLOR, 0.16 - k * 0.035), 8.0)
	# Dotted rim of little stars.
	var step := 64.0
	var x := step / 2.0
	while x < size.x:
		var u := clampf((x - size.x / 2.0) / (size.x / 2.0), -1.0, 1.0)
		var top := size.y / 2.0 * (1.0 - pow(1.0 - pow(absf(u), 4.0), 0.25))
		_spark(Vector2(x, top + 10.0 + 4.0 * sin(_time * 2.0 + x)), 5.0)
		x += step
	# Big "float up" arrows, faint, in the middle.
	var c := Vector2(size.x / 2.0, size.y * 0.55 - 20.0 * pulse)
	var a := Color(1, 1, 1, 0.18 + 0.1 * pulse)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -40), c + Vector2(34, 0), c + Vector2(12, 0),
			c + Vector2(12, 36), c + Vector2(-12, 36), c + Vector2(-12, 0), c + Vector2(-34, 0)]), a)


## Pure: rounded-rectangle outline (squircle) of the zone, shrunk by `inset` px.
func _bubble(inset: float) -> PackedVector2Array:
	var half := size / 2.0 - Vector2(inset, inset)
	var pts := PackedVector2Array()
	var n := 32
	for i in n:
		var t := TAU * i / n
		var cs := cos(t)
		var sn := sin(t)
		pts.append(size / 2.0 + Vector2(signf(cs) * pow(absf(cs), 0.5) * half.x, signf(sn) * pow(absf(sn), 0.5) * half.y))
	return pts


func _spark(c: Vector2, r: float) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 2), c + Vector2(r * 0.5, -r * 0.5),
			c + Vector2(r * 2, 0), c + Vector2(r * 0.5, r * 0.5), c + Vector2(0, r * 2),
			c + Vector2(-r * 0.5, r * 0.5), c + Vector2(-r * 2, 0), c + Vector2(-r * 0.5, -r * 0.5)]), Color(1, 1, 0.8, 0.8))


func _play_sound(sound: String) -> void:
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx != null and sfx.has_method(&"play"):
		sfx.call(&"play", sound)
