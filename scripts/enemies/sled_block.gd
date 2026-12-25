extends Node2D
## An ice block thrown by the Yéti in the sled race (glacier_boss.gd). It
## flies to her, lands on the snow and slides at her. A scream (X) or a jump
## on it sends it back: it flies to the Yéti and breaks on his head (`landed`).
## Bumping into it only pushes her back a little (no heart lost). Missed
## blocks slide off the screen. Origin at its bottom.

## It is on its way back to the Yéti.
signal sent_back
## It broke on him.
signal landed

const SledTrack := preload("res://scripts/fx/sled_track.gd")

enum State { FLYING, SLIDING, BACK, GONE }

const SIZE := 84.0
const FLY_TIME := 0.8
const FLY_ARC := 190.0
const SLIDE_SPEED := 340.0
const BACK_TIME := 0.5
const BACK_ARC := 150.0
const PUSH := Vector2(-260, -380)
const HER_HALF_WIDTH := 28.0
## A little wider than drawn: a child's jump on it always counts.
const STOMP_MARGIN := 16.0
const FILL := Color(0.75, 0.93, 1.0, 0.95)
const EDGE := Color("#3f7fae")
const PICTURE := preload("res://assets/ai/objets/ice.png")

var track: SledTrack
## Who threw it: where it goes back to (his middle).
var target: Callable
var start := Vector2.ZERO
## Where it lands (px from the arena's left edge).
var land_x := 0.0
var state := State.FLYING
var _t := 0.0
var _back_from := Vector2.ZERO
var _player: CharacterBody2D


func _ready() -> void:
	add_to_group(&"enemies")
	_player = get_tree().get_first_node_in_group(&"player") as CharacterBody2D


## Pure: a point of the arc between two places, `k` 0..1, `arc` px high.
static func arc_point(from: Vector2, to: Vector2, k: float, arc: float) -> Vector2:
	var u := clampf(k, 0.0, 1.0)
	return from.lerp(to, u) + Vector2(0, -4.0 * arc * u * (1.0 - u))


## Pure: does she (feet at `feet`) touch the block (bottom at `at`)?
static func touches(feet: Vector2, at: Vector2, margin := 0.0) -> bool:
	return absf(feet.x - at.x) < SIZE * 0.5 + HER_HALF_WIDTH + margin \
		and feet.y > at.y - SIZE - 6.0 and feet.y - 120.0 < at.y


## Pure: does her feet position mean she landed on top of it?
static func is_stomp(feet_y: float, vel_y: float, block_bottom_y: float) -> bool:
	return vel_y > 0.0 and feet_y <= block_bottom_y - SIZE * 0.45


func _on_snow(x: float) -> Vector2:
	return track.global_position + Vector2(x, -track.height_at(x))


func _physics_process(delta: float) -> void:
	if state == State.GONE:
		return
	if not is_instance_valid(track):
		_poof()
		return
	_t += delta
	match state:
		State.FLYING:
			global_position = arc_point(start, _on_snow(land_x), _t / FLY_TIME, FLY_ARC)
			rotation = -_t * TAU / FLY_TIME
			if _t >= FLY_TIME:
				state = State.SLIDING
				rotation = 0.0
				reset_physics_interpolation()
				Fx.shake(3.0, 0.12)
				Fx.sparkle(global_position, Color("#e8f8ff"), 8)
				_sfx("land", 1.4)
		State.SLIDING:
			var x := global_position.x - track.global_position.x - SLIDE_SPEED * delta
			if x < -SIZE:
				_poof()
				return
			global_position = _on_snow(x)
			rotation = track.slope_at(x)
			_check_player()
		State.BACK:
			var to: Vector2 = target.call()
			global_position = arc_point(_back_from, to, _t / BACK_TIME, BACK_ARC)
			rotation = _t * 16.0
			if _t >= BACK_TIME:
				state = State.GONE
				_burst(18)
				_sfx("ice_break", 1.0)
				landed.emit()
				queue_free()
	queue_redraw()


func _check_player() -> void:
	if not is_instance_valid(_player):
		return
	if _player.has_method(&"is_respawning") and _player.call(&"is_respawning"):
		return
	var feet := _player.global_position + Vector2(0, 60)
	if is_stomp(feet.y, _player.velocity.y, global_position.y):
		if touches(feet, global_position, STOMP_MARGIN):
			_player.call(&"stomp_bounce", true)
			send_back()
	elif touches(feet, global_position):
		if _player.call(&"is_super_furious"):
			send_back()
			return
		# A friendly bump: pushed back, no heart lost.
		_player.velocity = PUSH
		_sfx("land", 1.6)
		_poof()


# --- Enemy contract (sonic scream) -------------------------------------------
func is_alive() -> bool:
	return state == State.SLIDING


func push(_from: Vector2, _strength: float) -> void:
	pass


func pop(_from: Vector2 = Vector2.ZERO) -> void:
	send_back()


## Back to sender!
func send_back() -> void:
	if state != State.SLIDING:
		return
	state = State.BACK
	_t = 0.0
	_back_from = global_position
	remove_from_group(&"enemies")
	Fx.sparkle(global_position + Vector2(0, -SIZE / 2.0), Color("#ffd93b"), 14)
	Fx.shake(4.0, 0.1)
	_sfx("whoosh", 1.2)
	sent_back.emit()


## Gone without counting (slid away, bumped into her, or the race is over).
func _poof() -> void:
	if state == State.GONE:
		return
	state = State.GONE
	remove_from_group(&"enemies")
	_burst(6)
	queue_free()


func _burst(amount: int) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.amount = amount
	p.lifetime = 0.8
	p.explosiveness = 0.95
	p.direction = Vector2.UP
	p.spread = 70.0
	p.initial_velocity_min = 220.0
	p.initial_velocity_max = 480.0
	p.gravity = Vector2(0, 1400)
	p.scale_amount_min = 6.0
	p.scale_amount_max = 13.0
	p.color = FILL
	get_parent().add_child(p)
	p.global_position = global_position + Vector2(0, -SIZE / 2.0)
	p.emitting = true
	get_tree().create_timer(1.2, false).timeout.connect(p.queue_free)


func _draw() -> void:
	var r := Rect2(Vector2(-SIZE / 2.0, -SIZE), Vector2(SIZE, SIZE))
	draw_texture_rect(PICTURE, r, false)
	# Cracks (it breaks easily!).
	var c := r.get_center()
	draw_polyline(PackedVector2Array([c + Vector2(-26, -20), c + Vector2(-4, -2), c + Vector2(-12, 18)]), EDGE, 3.0)
	draw_polyline(PackedVector2Array([c + Vector2(-4, -2), c + Vector2(22, 6)]), EDGE, 3.0)
	# Snow puffs at the bottom while it slides.
	if state == State.SLIDING:
		var k := fmod(_t * 8.0, 1.0)
		draw_circle(Vector2(SIZE * 0.55 + 10.0 * k, -6), 9.0 * (1.0 - k), Color(1, 1, 1, 0.8))


func _sfx(sound: String, pitch: float) -> void:
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx == null or not sfx.has_method(&"play"):
		return
	var p: AudioStreamPlayer = sfx.call(&"play", sound, 0.0)
	if p != null:
		p.pitch_scale = pitch
