extends "res://scripts/enemies/trex_boss.gd"
## Moon boss: the Soucoupe, a little green dino in a flying saucer who stole
## the doudou. No charge, no stun, no stomp: a game of PING-PONG. The saucer
## glides over the arena and drops glowing moon balls, slowly (its lights
## blink first, a ring shows where each ball lands). The whole arena is a
## moon bubble (the signature mechanic of the world): she jumps very high,
## touches a ball (or screams at it) and it flies back up into the saucer.
## Three balls back and the saucer sputters, lands softly and the pilot
## waves (calm): the doudou falls. Balls never hurt; a missed ball fades.
## Everything is drawn in code, one drawing for every mood.

const Ball := preload("res://scripts/enemies/saucer/moon_ball.gd")
const Bubble := preload("res://scripts/level/low_gravity.gd")

enum Phase { WAIT, FLY, HIT, LAND, CALM }

const HITS := 3
## Saucer height above the floor while flying (px).
const FLY_HEIGHT := 560.0
## Gliding: centre of the arena +/- this, one sweep every SWEEP_TIME s.
const SWEEP := 640.0
const SWEEP_TIME := 9.0
const DROP_EVERY := 3.2
const WARN_TIME := 0.9
const HIT_TIME := 1.0
const LAND_TIME := 1.6
const EDGE := Color("#2b1a3a")
const HULL := Color("#c9c3e8")
const HULL_DARK := Color("#8d86b8")
const DOME := Color(0.7, 0.9, 1.0, 0.55)
const PILOT := Color("#7fe08a")

signal ball_returned(hits: int)

var phase := Phase.WAIT
var balls: Array[Ball] = []
var bubble: Bubble
var _phase_time := 0.0
var _drop_left := 0.0
var _warn_left := 0.0
var _centre_x := 0.0
var _floor_y := 0.0
var _sweep_time := 0.0


func _ready() -> void:
	super()
	_sprite.visible = false
	_dust.visible = false


## Pure: x of the saucer `t` s into its glide.
static func glide_x(centre_x: float, t: float) -> float:
	return centre_x + SWEEP * sin(TAU * t / SWEEP_TIME)


## Pure: highest point (px above the floor) her moon jump reaches.
static func moon_jump_reach() -> float:
	return Bubble.jump_height(980.0) + 60.0


func setup(player: CharacterBody2D, min_x: float, max_x: float) -> void:
	super(player, min_x, max_x)
	var left := min_x - 120.0
	var right := max_x + 120.0
	_floor_y = global_position.y
	_centre_x = (left + right) / 2.0
	bubble = Bubble.new()
	bubble.name = "ArenaBubble"
	bubble.size = Vector2(right - left, FLY_HEIGHT + 200.0)
	bubble.z_index = 0
	get_parent().add_child(bubble)
	bubble.global_position = Vector2(left, _floor_y - FLY_HEIGHT - 200.0)
	global_position = Vector2(_centre_x, _floor_y - FLY_HEIGHT)


func start_fight() -> void:
	brain.state = Brain.State.IDLE
	phase = Phase.FLY
	_drop_left = 1.5
	_sfx("ufo", 1.0)
	Fx.shake(4.0, 0.3)


func _physics_process(delta: float) -> void:
	_wobble_time += delta
	_phase_time += delta
	match phase:
		Phase.FLY:
			_sweep_time += delta
			global_position = Vector2(glide_x(_centre_x, _sweep_time), _floor_y - FLY_HEIGHT + 14.0 * sin(_wobble_time * 2.0))
			_update_drop(delta)
		Phase.HIT:
			global_position.x += sin(_phase_time * 40.0) * 3.0
			if _phase_time >= HIT_TIME:
				phase = Phase.LAND if brain.hits >= HITS else Phase.FLY
				_phase_time = 0.0
				if phase == Phase.LAND:
					_sfx("ufo", 0.6)
		Phase.LAND:
			var k := clampf(_phase_time / LAND_TIME, 0.0, 1.0)
			global_position.y = lerpf(_floor_y - FLY_HEIGHT, _floor_y - 60.0, k * k * (3.0 - 2.0 * k))
			if k >= 1.0:
				_calm()
	brain.x = global_position.x
	queue_redraw()


func _update_drop(delta: float) -> void:
	if _warn_left > 0.0:
		_warn_left -= delta
		if _warn_left <= 0.0:
			drop_ball()
		return
	_drop_left -= delta
	if _drop_left <= 0.0:
		_warn_left = WARN_TIME
		_sfx("not_ready", 1.4)


## A moon ball leaves the saucer.
func drop_ball() -> Ball:
	_drop_left = DROP_EVERY
	var ball := Ball.new()
	ball.name = "MoonBall"
	ball.floor_y = _floor_y
	ball.player = _player
	ball.target = self
	get_parent().add_child(ball)
	ball.global_position = global_position + Vector2(0, 50)
	ball.returned.connect(_on_ball_returned)
	balls.append(ball)
	_sfx("pop", 0.7)
	return ball


func _on_ball_returned() -> void:
	if phase == Phase.CALM or phase == Phase.LAND:
		return
	brain.hits += 1
	phase = Phase.HIT
	_phase_time = 0.0
	_warn_left = 0.0
	Fx.sparkle(global_position, Color("#fff27a"), 40)
	Fx.confetti(global_position, 30)
	Fx.pop_text(global_position + Vector2(0, -120), "Bing !", Color("#ffd93b"))
	Fx.shake(6.0, 0.25)
	_sfx("boss_hit", 1.3)
	if is_instance_valid(_player) and _player.has_method(&"on_enemy_popped"):
		_player.call(&"on_enemy_popped", global_position)
	hit_taken.emit(brain.hits)
	ball_returned.emit(brain.hits)


func _calm() -> void:
	phase = Phase.CALM
	brain.state = Brain.State.CALM
	for ball in balls:
		if is_instance_valid(ball):
			ball.queue_free()
	Fx.sparkle(global_position, Color("#7fe08a"), 40)
	_sfx("roar", 1.8)
	remove_from_group(GROUP)
	calmed.emit()


func is_warning() -> bool:
	return _warn_left > 0.0


func is_flying() -> bool:
	return phase == Phase.FLY


# --- Contact: the saucer never hurts and is never hit directly --------------

func _check_player_contact() -> void:
	pass


func pop(_from_position: Vector2 = Vector2.ZERO) -> void:
	pass


func stun_now(_seconds := Brain.DIZZY_TIME) -> bool:
	return false


func take_hit() -> bool:
	return false


func hug() -> void:
	hugging = true
	_squash(Vector2(0.9, 1.1))
	Fx.sparkle(global_position + Vector2(0, -80), Color("#ff6fd8"), 40)


func _update_sprite() -> void:
	pass


func _show_signal(_delta: float) -> void:
	pass


func _draw() -> void:
	var tilt := sin(_phase_time * 30.0) * 0.15 if phase == Phase.HIT else sin(_wobble_time * 1.5) * 0.05
	draw_set_transform(Vector2.ZERO, tilt, Vector2.ONE)
	# Tractor glow under the saucer while it is about to drop.
	if is_warning():
		var a := 0.25 + 0.15 * sin(_wobble_time * 20.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-40, 30), Vector2(40, 30), Vector2(110, 260), Vector2(-110, 260)]),
				Color(1.0, 0.95, 0.55, a + 0.1))
	# Pilot in the dome: a little green dino with big eyes.
	var happy := phase == Phase.CALM
	var pilot := Vector2(0, -50)
	draw_circle(pilot + Vector2(0, 10), 34.0, EDGE)
	draw_circle(pilot + Vector2(0, 10), 30.0, PILOT)
	for side in [-1.0, 1.0]:
		var e := pilot + Vector2(side * 12.0, 0)
		draw_circle(e, 10.0, Color.WHITE)
		if phase == Phase.HIT:
			draw_line(e + Vector2(-5, -5), e + Vector2(5, 5), EDGE, 3.0)
			draw_line(e + Vector2(-5, 5), e + Vector2(5, -5), EDGE, 3.0)
		else:
			draw_circle(e + Vector2(0, 2), 5.0, EDGE)
	if happy:
		draw_arc(pilot + Vector2(0, 18), 12.0, 0.2, PI - 0.2, 10, EDGE, 4.0)
		var wave := sin(_wobble_time * 8.0) * 0.5
		draw_line(pilot + Vector2(28, 10), pilot + Vector2(56, -30).rotated(wave), PILOT, 10.0)
	else:
		draw_line(pilot + Vector2(-8, 22), pilot + Vector2(8, 22), EDGE, 4.0)
	for k in 3:
		draw_circle(pilot + Vector2(-14 + k * 14, -26 - (k % 2) * 6), 6.0, Color("#4fb85a"))
	if hugging:
		draw_circle(pilot + Vector2(0, 28), 18.0, Color("#8ec5ff"))
	draw_circle(Vector2(0, -40), 64.0, DOME)
	draw_arc(Vector2(0, -40), 64.0, PI, TAU, 24, EDGE, 5.0, true)
	draw_circle(Vector2(-24, -72), 12.0, Color(1, 1, 1, 0.6))
	# Hull.
	draw_set_transform(Vector2(0, 0).rotated(tilt), tilt, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, 156.0, EDGE)
	draw_circle(Vector2.ZERO, 150.0, HULL)
	draw_circle(Vector2(0, 40), 120.0, HULL_DARK)
	draw_set_transform(Vector2.ZERO, tilt, Vector2.ONE)
	for i in 7:
		var x := -120.0 + i * 40.0
		var on := int(_wobble_time * 6.0 + i) % 2 == 0
		var col := Color("#ff3b5c") if is_warning() and on else (Color("#ffd93b") if on else Color("#fff4b0"))
		draw_circle(Vector2(x, 10.0 - absf(x) * 0.08), 9.0, EDGE)
		draw_circle(Vector2(x, 10.0 - absf(x) * 0.08), 7.0, col)
	if phase == Phase.LAND or phase == Phase.HIT:
		for k in 3:
			var t := fmod(_wobble_time * 1.5 + k * 0.33, 1.0)
			draw_circle(Vector2(90 + t * 40.0, -10 - t * 120.0), 14.0 + t * 16.0, Color(0.6, 0.6, 0.7, 0.6 * (1.0 - t)))
