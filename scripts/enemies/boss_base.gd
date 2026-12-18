extends Node2D
## Base class of every boss (the T-Rex was the first, see trex_boss.gd; scene: res://scenes/enemies/trex_boss.tscn, issue #14).
## Origin at his feet. All the rules live in trex_brain.gd; this node moves,
## animates and juices him, and handles contact with the heroine:
## - landing on his head: a hit if he is dizzy, else just a big bounce;
## - touching his body from the side: hurts her only while he is "dangerous" (not dizzy);
## - the sonic scream calls `pop()`: a hit if he is dizzy, else nothing.
## He is in the group "enemies" so the scream finds him.

const Brain := preload("res://scripts/enemies/trex_brain.gd")
const ScreamWave := preload("res://scripts/fx/scream_wave.gd")

## A hit landed (1..Brain.MAX_HITS).
signal hit_taken(hits: int)
## Third hit: the fight is won, he is calm now.
signal calmed
## The roar wave left his mouth. Hook for tests / sounds.
signal roared

const GROUP := &"enemies"
## Contact box around his body (must match the Hurtbox shape in the scene).
const BODY_SIZE := Vector2(150, 150)
## Her feet above this height (px above his feet) while falling = on his head.
const STOMP_HEIGHT := 70.0
const BOUNCE_VELOCITY := -950.0
const ROAR_REACH := 900.0
const ROAR_PUSH := 650.0
const CHARGE_SHAKE := 3.0
const BONK_SHAKE := 14.0
const HIT_SHAKE := 10.0
const HIT_HITSTOP := 0.08
## The scratching warning: shaking sprite, dust under his foot.
const SCRATCH_WOBBLE := 4.0
## Where his mouth is, relative to his feet when facing left.
const MOUTH := Vector2(-70, -130)
## While he is dizzy, a big bouncing arrow over his head says "jump here!".
const HINT_ARROW_Y := -BODY_SIZE.y - 70.0
const HINT_ARROW_BOB := 14.0
const HINT_TEXT := "Saute sur sa tête !"
## Readable states for a 6-year-old (issue #81): dizzy = stars circling his
## head, lighter colours, gentle sway, little tweets; about to attack = a red
## "!" bubble and a red pulse for at least 1 s.
const SIGNAL_NONE := &""
const SIGNAL_DIZZY := &"dizzy"
const SIGNAL_WARNING := &"warning"
const DIZZY_TINT := Color(1.25, 1.25, 1.15)
const WARNING_TINT := Color(1.45, 0.75, 0.65)
const DIZZY_SWAY := 0.06
const DIZZY_STARS := 3
const DIZZY_STAR_Y := -BODY_SIZE.y - 15.0
const TWEET_EVERY := 0.7
const WARNING_BUBBLE_Y := -BODY_SIZE.y - 60.0

var brain := Brain.new()
var _player: CharacterBody2D
var _wobble_time := 0.0
var _dust: CPUParticles2D
## True once he holds his doudou again (hug pose). Calm but without the
## doudou yet, he stays dizzy.
var hugging := false
var _tweet_time := 0.0

@onready var _visual: Node2D = $Visual
@onready var _sprite: AnimatedSprite2D = $Visual/AnimatedSprite2D
@onready var _hurtbox: Area2D = $Hurtbox


func _ready() -> void:
	add_to_group(GROUP)
	brain.x = global_position.x
	_dust = _make_dust()
	add_child(_dust)
	_update_sprite()


## Called by the arena: the limits of his run and who to watch.
func setup(player: CharacterBody2D, min_x: float, max_x: float) -> void:
	_player = player
	brain.min_x = min_x
	brain.max_x = max_x
	brain.x = clampf(global_position.x, min_x, max_x)


## The heroine is in the arena: GRRR!
func start_fight() -> void:
	_handle(brain.start())


func _physics_process(delta: float) -> void:
	var player_x := _player.global_position.x if is_instance_valid(_player) else brain.x
	_handle(brain.tick(delta, player_x))
	global_position.x = brain.x
	_wobble_time += delta
	_visual.position.x = scratch_wobble(_wobble_time) if brain.state == Brain.State.SCRATCH else 0.0
	_check_player_contact()
	_update_sprite()
	_show_signal(delta)
	queue_redraw()


## Pure: what the child should read on him right now.
static func signal_for(state: int, vulnerable: bool, calm: bool, roar_time_left: float) -> StringName:
	if calm:
		return SIGNAL_NONE
	if vulnerable:
		return SIGNAL_DIZZY
	if state == Brain.State.SCRATCH:
		return SIGNAL_WARNING
	if state == Brain.State.ROAR and roar_time_left > Brain.ROAR_TIME - Brain.ROAR_WAVE_AT:
		return SIGNAL_WARNING
	return SIGNAL_NONE


func current_signal() -> StringName:
	return signal_for(brain.state, brain.is_vulnerable(), brain.is_calm(), brain.time_left)


func _show_signal(delta: float) -> void:
	var sig := current_signal()
	var pulse := 0.5 + 0.5 * sin(_wobble_time * 12.0)
	if sig == SIGNAL_DIZZY:
		_visual.modulate = DIZZY_TINT
		_visual.rotation = DIZZY_SWAY * sin(_wobble_time * 5.0)
		_tweet_time -= delta
		if _tweet_time <= 0.0:
			_tweet_time = TWEET_EVERY
			_sfx("star", 1.9)
	elif sig == SIGNAL_WARNING:
		_visual.modulate = Color.WHITE.lerp(WARNING_TINT, pulse)
		_visual.rotation = 0.0
	else:
		_visual.modulate = Color.WHITE
		_visual.rotation = 0.0
		_tweet_time = 0.0


## Pure: show the "jump on his head" arrow? Only while he can be hit.
static func shows_hint(vulnerable: bool, calm: bool) -> bool:
	return vulnerable and not calm


func _draw() -> void:
	var sig := current_signal()
	if sig == SIGNAL_DIZZY:
		for i in DIZZY_STARS:
			var a := _wobble_time * 4.0 + TAU * i / DIZZY_STARS
			var at := Vector2(cos(a) * 70.0, DIZZY_STAR_Y + sin(a) * 18.0)
			_draw_star(at, 16.0 if sin(a) > 0.0 else 12.0)
	elif sig == SIGNAL_WARNING:
		var k := 1.0 + 0.15 * sin(_wobble_time * 12.0)
		var c := Vector2(0, WARNING_BUBBLE_Y)
		draw_circle(c, 30.0 * k, Color("#5a1414"))
		draw_circle(c, 25.0 * k, Color("#ff3b3b"))
		draw_rect(Rect2(c + Vector2(-4, -16) * k, Vector2(8, 20) * k), Color.WHITE)
		draw_circle(c + Vector2(0, 12) * k, 4.5 * k, Color.WHITE)
	if not shows_hint(brain.is_vulnerable(), brain.is_calm()):
		return
	var y := HINT_ARROW_Y + HINT_ARROW_BOB * sin(_wobble_time * 8.0)
	var arrow := PackedVector2Array([
		Vector2(-18, y - 60), Vector2(18, y - 60), Vector2(18, y - 24),
		Vector2(40, y - 24), Vector2(0, y + 16), Vector2(-40, y - 24), Vector2(-18, y - 24)])
	draw_colored_polygon(arrow, Color("#ffd93b"))
	arrow.append(arrow[0])
	draw_polyline(arrow, Color("#5a2a14"), 5.0, true)


func _draw_star(at: Vector2, r: float) -> void:
	var pts := PackedVector2Array()
	for k in 10:
		var rr := r if k % 2 == 0 else r * 0.45
		var a := -PI / 2.0 + TAU * k / 10.0
		pts.append(at + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, Color("#ffd93b"))
	pts.append(pts[0])
	draw_polyline(pts, Color("#5a2a14"), 3.0, true)


# --- Enemy contract (sonic scream) -------------------------------------------

func is_alive() -> bool:
	return not brain.is_calm()


## The scream only pushes enemies; he is far too big to move.
func push(_from_position: Vector2, _strength: float) -> void:
	pass


## The scream "pops" enemies: for him it is a hit, only while dizzy.
func pop(_from_position: Vector2 = Vector2.ZERO) -> void:
	take_hit()


## The level knocks him silly (boulder, wave...): dizzy now. True if it worked.
func stun_now(seconds := Brain.DIZZY_TIME) -> bool:
	if not brain.stun(seconds):
		return false
	_dust.emitting = false
	Fx.shake(BONK_SHAKE, 0.4)
	Fx.sparkle(global_position + Vector2(0, -BODY_SIZE.y - 20))
	Fx.pop_text(global_position + Vector2(0, -BODY_SIZE.y - 200), HINT_TEXT, Color("#ffd93b"))
	_squash(Vector2(0.8, 1.15))
	_sfx("land", 0.5)
	return true


## A hit (stomp or scream). Returns true if it counted.
func take_hit() -> bool:
	if not brain.hit():
		return false
	Fx.flash(_sprite)
	Fx.shake(HIT_SHAKE, 0.3)
	Fx.hitstop(HIT_HITSTOP)
	Fx.confetti(global_position + Vector2(0, -BODY_SIZE.y), 40)
	Fx.pop_text(global_position + Vector2(0, -BODY_SIZE.y - 80), "BOING !", Color("#ffd93b"))
	_sfx("boss_hit", 1.0)
	if is_instance_valid(_player) and _player.has_method(&"on_enemy_popped"):
		_player.call(&"on_enemy_popped", global_position)
	hit_taken.emit(brain.hits)
	if brain.is_calm():
		remove_from_group(GROUP)
		calmed.emit()
	return true


## The doudou landed in his arms: hug pose, hearts and a happy hop.
func hug() -> void:
	hugging = true
	_update_sprite()
	_squash(Vector2(0.85, 1.2))
	Fx.sparkle(global_position + Vector2(0, -BODY_SIZE.y), Color("#ff6fd8"), 40)


# --- Pure helpers -------------------------------------------------------------

## Pure: does she land on his head? Falling, feet above STOMP_HEIGHT.
static func is_stomp(player_feet_y: float, player_vel_y: float, boss_feet_y: float) -> bool:
	return player_vel_y > 0.0 and is_on_head(player_feet_y, boss_feet_y)


## Pure: are her feet up on his head/back (where touching never hurts)?
static func is_on_head(player_feet_y: float, boss_feet_y: float) -> bool:
	return player_feet_y <= boss_feet_y - STOMP_HEIGHT


## Pure: little side-to-side shake while he scratches the ground.
static func scratch_wobble(t: float) -> float:
	return sin(t * 40.0) * SCRATCH_WOBBLE


# --- Contact ------------------------------------------------------------------

func _check_player_contact() -> void:
	if brain.is_waiting() or brain.is_calm():
		return
	for body in _hurtbox.get_overlapping_bodies():
		if not body.has_method(&"take_hit") or not body is CharacterBody2D:
			continue
		var player := body as CharacterBody2D
		if player.has_method(&"is_respawning") and player.call(&"is_respawning"):
			continue
		var feet_y := player.global_position.y + 60.0
		if is_stomp(feet_y, player.velocity.y, global_position.y):
			_bounce(player)
			take_hit()
		elif is_on_head(feet_y, global_position.y):
			pass # still above his back after a bounce: his head is always safe
		elif brain.is_dangerous():
			player.call(&"take_hit", global_position)
		return


func _bounce(player: CharacterBody2D) -> void:
	if player.has_method(&"stomp_bounce"):
		player.call(&"stomp_bounce", true)
	player.velocity.y = BOUNCE_VELOCITY
	_squash(Vector2(1.15, 0.85))
	if not brain.is_vulnerable():
		_sfx("land", 1.4)


# --- Events -> juice ----------------------------------------------------------

func _handle(events: Array[StringName]) -> void:
	for ev in events:
		match ev:
			Brain.EV_SCRATCH:
				_dust.restart()
				_dust.emitting = true
				Fx.pop_text(global_position + Vector2(0, -BODY_SIZE.y - 60), "Grrr...", Color("#ff9f3b"))
			Brain.EV_CHARGE:
				_dust.emitting = false
				Fx.shake(CHARGE_SHAKE, 0.3)
			Brain.EV_BONK:
				Fx.shake(BONK_SHAKE, 0.4)
				Fx.sparkle(global_position + Vector2(0, -BODY_SIZE.y - 20))
				Fx.pop_text(global_position + Vector2(0, -BODY_SIZE.y - 60), "BONK !", Color("#3bd1ff"))
				Fx.pop_text(global_position + Vector2(0, -BODY_SIZE.y - 200), HINT_TEXT, Color("#ffd93b"))
				_squash(Vector2(0.8, 1.15))
				_sfx("land", 0.5)
			Brain.EV_ROAR:
				_squash(Vector2(1.1, 1.1))
			Brain.EV_ROAR_WAVE:
				_roar_wave()


func _roar_wave() -> void:
	var mouth := global_position + Vector2(MOUTH.x * -brain.facing, MOUTH.y)
	for side in [-1, 1]:
		var wave := ScreamWave.new()
		wave.facing = side
		wave.reach = ROAR_REACH * 0.5
		wave.modulate = Color(1.0, 0.65, 0.35)
		wave.scale = Vector2(1.6, 1.6)
		get_parent().add_child(wave)
		wave.global_position = mouth
	Fx.shake(8.0, 0.5)
	Fx.pop_text(mouth + Vector2(0, -60), "ROAAAR !", Color("#ff9f3b"))
	_sfx("roar", 1.0)
	if is_instance_valid(_player):
		var push := Brain.roar_push(global_position.x, _player.global_position.x, ROAR_REACH, ROAR_PUSH)
		if push != Vector2.ZERO:
			_player.velocity = push
	roared.emit()


func _update_sprite() -> void:
	# The sprite looks left: flip it when facing right.
	_sprite.flip_h = brain.facing > 0
	var anim := Brain.animation_for(brain.state)
	if brain.is_calm() and not hugging:
		anim = &"dizzy"
	if _sprite.animation != anim:
		_sprite.play(anim)
	_sprite.speed_scale = 2.5 if brain.state == Brain.State.CHARGE else 1.0
	_dust.position = Vector2(40.0 * -brain.facing, 0)


func _squash(target: Vector2) -> void:
	var tween := create_tween()
	tween.tween_property(_visual, "scale", target, 0.06)
	tween.tween_property(_visual, "scale", Vector2.ONE, 0.3) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _sfx(sound: String, pitch: float) -> void:
	var sfx := get_node_or_null(^"/root/Sfx")
	if sfx == null or not sfx.has_method(&"play"):
		return
	var p: AudioStreamPlayer = sfx.call(&"play", sound, 0.0)
	if p != null:
		p.pitch_scale = pitch


func _make_dust() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.emitting = false
	p.amount = 24
	p.lifetime = 0.5
	p.direction = Vector2.UP
	p.spread = 60.0
	p.initial_velocity_min = 80.0
	p.initial_velocity_max = 200.0
	p.gravity = Vector2(0, 500)
	p.scale_amount_min = 6.0
	p.scale_amount_max = 12.0
	p.color = Color(0.85, 0.7, 0.5, 0.85)
	return p
