extends CharacterBody2D
## The heroine (scene: res://scenes/player/player.tscn). Sprites come from
## heroine_frames.tres; squash & stretch is tweened on the `Visual` pivot node
## (at her feet), never on the body itself. Movement is deliberately forgiving for a 6-year-old: coyote time,
## jump buffering and variable jump height.

const Actions := preload("res://scripts/autoload/input_setup.gd")
const Health := preload("res://scripts/player/health.gd")

## Hearts changed (hit or refill). Hook for the HUD.
signal health_changed(current: int, max_hearts: int)
## Hearts reached 0. Never a game over: `respawned` follows shortly.
signal died
## Back at `respawn_point` with full hearts (after dying or falling).
signal respawned
## Left the ground with a jump. Hook for sounds / FX.
signal jumped
## Touched the ground after being airborne; `fall_speed` is the vertical speed (px/s) at impact.
signal landed(fall_speed: float)
## A hit landed (heart lost). Hook for sounds / FX.
signal hurt

## Collision box (must match the CollisionShape2D in player.tscn). Origin is
## its centre; the sprite's feet sit on its bottom edge.
const SIZE := Vector2(56, 120)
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
## Getting hit: pushed away from the hazard, input ignored for a moment.
const KNOCKBACK_SPEED := 300.0
const KNOCKBACK_LIFT := -420.0
const KNOCKBACK_TIME := 0.25
const HIT_SHAKE := 6.0
const HIT_SHAKE_TIME := 0.2
const BLINK_ALPHA := 0.3
## Delay before reappearing after 0 hearts or a fall.
const RESPAWN_DELAY := 0.5
## Animation: below this horizontal speed (px/s) on the floor she is idle.
const RUN_ANIM_MIN_SPEED := 30.0
## The "hurt" pose is held a little longer than the knockback itself.
const HURT_ANIM_TIME := 0.4
## Squash & stretch (scale of the Visual pivot), then springs back to 1.
const JUMP_STRETCH := Vector2(0.8, 1.2)
const LAND_SQUASH := Vector2(1.3, 0.7)
const SQUASH_IN_TIME := 0.05
const SQUASH_OUT_TIME := 0.2

var facing := 1
var _coyote_timer := 0.0
var _jump_buffer_timer := 0.0
var _dust: CPUParticles2D
var health := Health.new()
## Where she reappears. Checkpoints update it; defaults to the spawn position.
var respawn_point := Vector2.ZERO
var _respawn_point_set := false
var _knockback_timer := 0.0
var _respawn_timer := 0.0
var _respawning := false
var _hurt_timer := 0.0
## Set by future powers to show the "power" pose.
var powering := false
var _squash_tween: Tween

@onready var _visual: Node2D = $Visual
@onready var _sprite: AnimatedSprite2D = $Visual/AnimatedSprite2D


func _ready() -> void:
	_dust = _make_dust()
	add_child(_dust)
	if not _respawn_point_set:
		respawn_point = global_position
		_respawn_point_set = true
	health_changed.emit.call_deferred(health.current, health.max_hearts)


func set_respawn_point(point: Vector2) -> void:
	respawn_point = point
	_respawn_point_set = true


func _physics_process(delta: float) -> void:
	if _respawning:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			respawn()
		return
	health.tick(delta)
	modulate.a = 1.0 if Health.blink_visible(health.invincible_left) else BLINK_ALPHA
	_knockback_timer -= delta
	_hurt_timer -= delta

	var dir := Input.get_axis(Actions.MOVE_LEFT, Actions.MOVE_RIGHT)
	if _knockback_timer <= 0.0:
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
		_squash(JUMP_STRETCH)
		jumped.emit()

	if Input.is_action_just_released(Actions.JUMP) and velocity.y < 0.0:
		velocity.y *= JUMP_CUT

	var was_on_floor := is_on_floor()
	var fall_speed := velocity.y
	move_and_slide()
	if not was_on_floor and is_on_floor():
		_puff()
		_squash(LAND_SQUASH)
		landed.emit(fall_speed)
		if is_big_landing(fall_speed):
			Fx.shake(BIG_LANDING_SHAKE, BIG_LANDING_SHAKE_TIME)

	if dir != 0.0 and int(signf(dir)) != facing:
		facing = int(signf(dir))
	_update_sprite()


## Hurts the heroine (1 heart) from a hazard/enemy at `from_position`.
## Ignored while invincible or respawning. Returns true if the hit landed.
func take_hit(from_position: Vector2, amount := 1) -> bool:
	if _respawning or not health.hit(amount):
		return false
	health_changed.emit(health.current, health.max_hearts)
	_hurt_timer = HURT_ANIM_TIME
	hurt.emit()
	Fx.flash(_sprite)
	Fx.shake(HIT_SHAKE, HIT_SHAKE_TIME)
	if health.is_dead():
		_die()
	else:
		velocity = knockback_velocity(from_position, global_position)
		_knockback_timer = KNOCKBACK_TIME
	return true


## Fell out of the level: reappear at `respawn_point` after a short delay.
## Costs no heart.
func fall_out() -> void:
	if _respawning:
		return
	_start_respawn()


func is_respawning() -> bool:
	return _respawning


## Back at `respawn_point` with full hearts and a short grace period.
func respawn() -> void:
	_respawning = false
	_respawn_timer = 0.0
	_knockback_timer = 0.0
	_hurt_timer = 0.0
	global_position = respawn_point
	velocity = Vector2.ZERO
	visible = true
	health.refill(Health.INVINCIBILITY_TIME)
	reset_physics_interpolation()
	health_changed.emit(health.current, health.max_hearts)
	respawned.emit()
	_puff()
	_squash(LAND_SQUASH)
	_update_sprite()


func _die() -> void:
	# A little "angry cloud" puff, never anything scary.
	Fx.confetti(global_position, 30)
	Fx.pop_text(global_position + Vector2(0, -SIZE.y), "Grrr !", Color("#ff6f3b"))
	died.emit()
	_start_respawn()


func _start_respawn() -> void:
	_respawning = true
	_respawn_timer = RESPAWN_DELAY
	velocity = Vector2.ZERO
	visible = false


## Pure: pushed away horizontally from the source, with a small hop.
static func knockback_velocity(from_position: Vector2, player_position: Vector2) -> Vector2:
	var side := signf(player_position.x - from_position.x)
	if side == 0.0:
		side = -1.0
	return Vector2(side * KNOCKBACK_SPEED, KNOCKBACK_LIFT)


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


## Pure: which heroine animation to show. Hurt wins over everything, then a
## power, then airborne (rising = jump, else fall), then run/idle on the floor.
static func animation_for(on_floor: bool, vel: Vector2, is_hurt: bool, is_powering := false) -> StringName:
	if is_hurt:
		return &"hurt"
	if is_powering:
		return &"power"
	if not on_floor:
		return &"jump" if vel.y < 0.0 else &"fall"
	if absf(vel.x) >= RUN_ANIM_MIN_SPEED:
		return &"run"
	return &"idle"


func _update_sprite() -> void:
	_sprite.flip_h = facing < 0
	var anim := animation_for(is_on_floor(), velocity, _hurt_timer > 0.0, powering)
	if _sprite.animation != anim:
		_sprite.play(anim)


## Snaps the Visual pivot to `target` scale, then springs back to normal.
func _squash(target: Vector2) -> void:
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	_squash_tween = create_tween()
	_squash_tween.tween_property(_visual, "scale", target, SQUASH_IN_TIME) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_squash_tween.tween_property(_visual, "scale", Vector2.ONE, SQUASH_OUT_TIME) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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

