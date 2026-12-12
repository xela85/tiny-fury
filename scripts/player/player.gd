extends CharacterBody2D
## The heroine. Placeholder visuals are drawn in code until real art lands.
## Movement is deliberately forgiving for a 6-year-old: coyote time,
## jump buffering and variable jump height.

const Actions := preload("res://scripts/autoload/input_setup.gd")

const SIZE := Vector2(48, 80)
const RUN_SPEED := 420.0
const ACCEL := 3000.0
const FRICTION := 2600.0
const GRAVITY := 2200.0
const MAX_FALL_SPEED := 1400.0
const JUMP_VELOCITY := -980.0
const JUMP_CUT := 0.5
const COYOTE_TIME := 0.12
const JUMP_BUFFER_TIME := 0.15
## Landing faster than this (a "big fall", e.g. from a high platform) shakes
## the screen a little. A normal jump on flat ground lands at ~980 px/s.
const BIG_LANDING_SPEED := 1100.0
const BIG_LANDING_SHAKE := 4.0
const BIG_LANDING_SHAKE_TIME := 0.2

var facing := 1
var _coyote_timer := 0.0
var _jump_buffer_timer := 0.0
var _dust: CPUParticles2D


func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = SIZE
	var collision := CollisionShape2D.new()
	collision.shape = shape
	add_child(collision)
	_dust = _make_dust()
	add_child(_dust)


func _physics_process(delta: float) -> void:
	var dir := Input.get_axis(Actions.MOVE_LEFT, Actions.MOVE_RIGHT)
	velocity.x = step_horizontal(velocity.x, dir, delta)

	if is_on_floor():
		_coyote_timer = COYOTE_TIME
	else:
		_coyote_timer -= delta
		velocity.y = apply_gravity(velocity.y, delta)

	if Input.is_action_just_pressed(Actions.JUMP):
		_jump_buffer_timer = JUMP_BUFFER_TIME
	else:
		_jump_buffer_timer -= delta

	if can_jump(is_on_floor(), _coyote_timer, _jump_buffer_timer):
		velocity.y = JUMP_VELOCITY
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		_puff()

	if Input.is_action_just_released(Actions.JUMP) and velocity.y < 0.0:
		velocity.y *= JUMP_CUT

	var was_on_floor := is_on_floor()
	var fall_speed := velocity.y
	move_and_slide()
	if not was_on_floor and is_on_floor():
		_puff()
		if is_big_landing(fall_speed):
			Fx.shake(BIG_LANDING_SHAKE, BIG_LANDING_SHAKE_TIME)

	if dir != 0.0 and int(signf(dir)) != facing:
		facing = int(signf(dir))
		queue_redraw()


## Pure movement helpers: keep them static so they can be unit-tested.
static func step_horizontal(vx: float, dir: float, delta: float) -> float:
	if dir != 0.0:
		return move_toward(vx, dir * RUN_SPEED, ACCEL * delta)
	return move_toward(vx, 0.0, FRICTION * delta)


static func apply_gravity(vy: float, delta: float) -> float:
	return minf(vy + GRAVITY * delta, MAX_FALL_SPEED)


static func is_big_landing(fall_speed: float) -> bool:
	return fall_speed >= BIG_LANDING_SPEED


static func can_jump(on_floor: bool, coyote_timer: float, jump_buffer_timer: float) -> bool:
	return jump_buffer_timer > 0.0 and (on_floor or coyote_timer > 0.0)


func _puff() -> void:
	_dust.restart()
	_dust.emitting = true


func _make_dust() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = 16
	p.lifetime = 0.4
	p.explosiveness = 1.0
	p.position = Vector2(0, SIZE.y / 2)
	p.direction = Vector2.UP
	p.spread = 80.0
	p.initial_velocity_min = 80.0
	p.initial_velocity_max = 220.0
	p.gravity = Vector2(0, 400)
	p.scale_amount_min = 4.0
	p.scale_amount_max = 9.0
	p.color = Color(1, 1, 1, 0.8)
	return p


func _draw() -> void:
	var half := SIZE / 2
	# Body (dress)
	draw_rect(Rect2(-half.x, -half.y + 34, SIZE.x, SIZE.y - 34), Color("#7b4dff"))
	# Head
	draw_circle(Vector2(0, -half.y + 20), 22.0, Color("#ffd2b0"))
	# Spiky angry hair
	var hair := PackedVector2Array([
		Vector2(-24, -half.y + 14), Vector2(-18, -half.y - 10), Vector2(-8, -half.y + 2),
		Vector2(0, -half.y - 16), Vector2(8, -half.y + 2), Vector2(18, -half.y - 10),
		Vector2(24, -half.y + 14),
	])
	draw_colored_polygon(hair, Color("#e8442e"))
	# Angry eyebrows + eyes, looking where she faces
	var f := float(facing)
	var eye_y := -half.y + 22
	draw_line(Vector2(-14 + 4 * f, eye_y - 10), Vector2(-4 + 4 * f, eye_y - 6), Color.BLACK, 3.0)
	draw_line(Vector2(14 + 4 * f, eye_y - 10), Vector2(4 + 4 * f, eye_y - 6), Color.BLACK, 3.0)
	draw_circle(Vector2(-8 + 4 * f, eye_y), 3.0, Color.BLACK)
	draw_circle(Vector2(8 + 4 * f, eye_y), 3.0, Color.BLACK)
