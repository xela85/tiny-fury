extends "res://scripts/enemies/enemy.gd"
## Circus world enemy: a little performing seal balancing a striped ball on
## its nose. It waddles slowly to and fro around where it stands (turning at
## walls and ledges), clapping its flippers; the ball wobbles. Stomp it (her
## pony's hooves) to pop it: the ball flies off. Touching it from the side
## hurts like any small enemy. Built entirely in code: origin at its FEET.

const Hamster := preload("res://scripts/enemies/hamster_enemy.gd")
const Cull := preload("res://scripts/fx/cull.gd")

const SPEED := 46.0
const GRAVITY := 2200.0
const MAX_FALL_SPEED := 1400.0
const WANDER := 90.0
## Very forgiving stomp: anything above its shoulders.
const STOMP_LINE := -30.0
const LEDGE_PROBE_AHEAD := 30.0
const LEDGE_PROBE_DEPTH := 40.0

const SKIN := Color("#7f8fb3")
const SKIN_DARK := Color("#5a6a90")
const BELLY := Color("#c9d4ec")
const INK := Color("#2a2a3a")
const BALL: Array[Color] = [Color("#e8394a"), Color("#fff3d6"), Color("#3f7fe0"), Color("#ffd24a")]

@export var flip := false

var _direction := 1
var _home_x := 0.0
var _ledge_ray: RayCast2D
var _art: Node2D
var _clock := 0.0


func _init() -> void:
	collision_layer = 4
	collision_mask = 1
	var body := CollisionShape2D.new()
	body.name = "CollisionShape2D"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(60, 56)
	body.shape = shape
	body.position = Vector2(0, -28)
	add_child(body)
	var visual := Node2D.new()
	visual.name = "Visual"
	add_child(visual)
	var sprite := AnimatedSprite2D.new()
	sprite.name = "AnimatedSprite2D"
	sprite.sprite_frames = SpriteFrames.new()
	visual.add_child(sprite)
	_art = Node2D.new()
	_art.name = "Seal"
	visual.add_child(_art)
	_art.draw.connect(_draw_seal)
	var hurtbox := Area2D.new()
	hurtbox.name = "Hurtbox"
	hurtbox.collision_layer = 0
	hurtbox.collision_mask = 1
	hurtbox.monitorable = false
	var hshape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(70, 70)
	hshape.shape = rect
	hshape.position = Vector2(0, -38)
	hurtbox.add_child(hshape)
	add_child(hurtbox)


func _ready() -> void:
	super()
	_home_x = global_position.x
	_direction = -1 if flip else 1
	_clock = fposmod(global_position.x * 0.013, 3.0)
	_ledge_ray = RayCast2D.new()
	_ledge_ray.collision_mask = 1
	_ledge_ray.target_position = Vector2(0, LEDGE_PROBE_DEPTH)
	add_child(_ledge_ray)


func _move(delta: float) -> void:
	_clock += delta
	_ledge_ray.position = Vector2(_direction * LEDGE_PROBE_AHEAD, -8.0)
	_ledge_ray.force_raycast_update()
	var wall := is_on_wall() and get_wall_normal().x * _direction < 0.0
	_direction = Hamster.next_direction(_direction, global_position.x, _home_x, wall, _ledge_ray.is_colliding())
	# Waddle: it moves in little pushes.
	var push := 0.5 + 0.5 * absf(sin(_clock * 5.0))
	velocity.x = _direction * SPEED * push + knockback.x
	if is_on_floor():
		if knockback.y < 0.0:
			velocity.y = knockback.y * 0.5
			knockback.y = 0.0
	else:
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)
	move_and_slide()
	if Cull.on_screen(self, 120.0):
		_art.queue_redraw()


func _stomp_line() -> float:
	return STOMP_LINE


func _centre() -> Vector2:
	return global_position + Vector2(0, -40)


func _pop_fx() -> void:
	Sfx.play("boing")


func _on_hit_player(player: Node2D) -> void:
	if is_on_floor():
		velocity.y = -240.0
		_direction = int(signf(global_position.x - player.global_position.x)) if player.global_position.x != global_position.x else _direction


func _draw_seal() -> void:
	var a := _art
	var d := float(_direction)
	var wad := absf(sin(_clock * 5.0))
	var squash := 1.0 + 0.06 * wad
	# Body: a fat teardrop leaning up towards the nose.
	var pts := PackedVector2Array()
	for i in 24:
		var t := i * TAU / 24.0
		var r := Vector2(34.0 * squash, 26.0 / squash)
		var p := Vector2(cos(t) * r.x, sin(t) * r.y)
		if p.x * d > 0.0:
			p.y -= 22.0 * (p.x * d / r.x)
		pts.append(p + Vector2(0, -26))
	a.draw_colored_polygon(pts, SKIN)
	pts.append(pts[0])
	a.draw_polyline(pts, INK, 3.0, true)
	a.draw_circle(Vector2(6 * d, -20), 16.0, BELLY)
	# Tail flippers behind, front flipper clapping.
	a.draw_colored_polygon(PackedVector2Array([Vector2(-30 * d, -10), Vector2(-50 * d, -2), Vector2(-46 * d, -18)]), SKIN_DARK)
	var clap := 0.5 + 0.5 * sin(_clock * 12.0)
	a.draw_colored_polygon(PackedVector2Array([Vector2(8 * d, -18), Vector2((22 + 8 * clap) * d, -4 - 10 * clap), Vector2(24 * d, -14)]), SKIN_DARK)
	# Head and nose.
	var head := Vector2(26 * d, -58)
	a.draw_circle(head, 20.0, SKIN)
	a.draw_arc(head, 20.0, 0.0, TAU, 20, INK, 3.0, true)
	a.draw_circle(head + Vector2(10 * d, -4), 5.0, Color.WHITE)
	a.draw_circle(head + Vector2(11 * d, -4), 3.0, INK)
	a.draw_circle(head + Vector2(20 * d, 4), 5.0, INK)
	for k in 3:
		a.draw_line(head + Vector2(16 * d, 8), head + Vector2(30 * d, 4 + 4 * k), INK, 1.5, true)
	# The ball on the nose, wobbling.
	var ball := head + Vector2((14 + 6 * sin(_clock * 3.0)) * d, -34)
	var spin := _clock * 4.0 * d
	for k in 4:
		a.draw_colored_polygon(_wedge(ball, 18.0, spin + k * PI / 2.0, spin + (k + 1) * PI / 2.0), BALL[k])
	a.draw_arc(ball, 18.0, 0.0, TAU, 20, INK, 3.0, true)
	a.draw_circle(ball + Vector2(-6, -6), 4.0, Color(1, 1, 1, 0.6))


static func _wedge(c: Vector2, r: float, a0: float, a1: float) -> PackedVector2Array:
	var p := PackedVector2Array([c])
	for i in 7:
		p.append(c + Vector2.RIGHT.rotated(lerpf(a0, a1, i / 6.0)) * r)
	return p
