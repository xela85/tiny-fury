extends "res://scripts/enemies/boss_base.gd"
## Sky boss (final boss): the balloon dino, in three acts, one power each.
## 1. JUMP: he hangs from three balloons, out of reach. She rides the gliding
##    wind currents up and touches them: POP, POP, POP! (hail falls under him)
## 2. SCREAM: furious, he swallows air until he is a balloon himself and
##    bounces around. She screams: he deflates, whooshing all over the sky
##    like a balloon let go. Three times, bigger each time.
## 3. RAGE: he rides a huge thunderstorm. A fury crystal waits on the other
##    side: full gauge, rage, and she rams the storm. It shrinks and flees;
##    three rams and it bursts: blue sky, rainbow, he is calm.
## Each act won is one hit of the brain (three = calm). Touching him never
## hurts (she just bounces off); only hail and lightning do, always announced
## by a mark on the ground.

const FallingRock := preload("res://scripts/enemies/falling_rock.gd")
const Updraft := preload("res://scripts/level/updraft.gd")
const StormCloud := preload("res://scripts/enemies/nuagosaure/storm_cloud.gd")
const StormBolt := preload("res://scripts/enemies/nuagosaure/storm_bolt.gd")
const Rainbow := preload("res://scripts/enemies/nuagosaure/rainbow.gd")
const PowerCue := preload("res://scripts/enemies/nuagosaure/power_cue.gd")
const FuryGem := preload("res://scripts/level/fury_gem.gd")
const PuffShader := preload("res://scripts/enemies/nuagosaure/puff.gdshader")
const INFLATE_SOUND := preload("res://assets/audio/sfx/inflate.wav")
const DEFLATE_SOUND := preload("res://assets/audio/sfx/deflate.wav")
const THUNDER_SOUND := preload("res://assets/audio/sfx/thunder.wav")

enum Phase { INTRO, FLOAT, FALL, INHALE, BALL, WHOOSH, REST, STORM_RISE, STORM }

## Height of his feet above the ground with 3, 2, 1 balloons left (px).
const HANG: Array[float] = [0.0, 150.0, 250.0, 350.0]
const SINK_SPEED := 160.0
## Once calm he comes down in time for his doudou.
const CALM_SINK := 420.0
## He drifts slowly across the arena (s for a full sway).
const DRIFT_PERIOD := 11.0
const DRIFT_MARGIN := 260.0
## Balloons: radius and how high above his feet (px), string from his back.
const BALLOON_R := 58.0
const BALLOON_UP := 330.0
const BALLOON_COLORS: Array[Color] = [Color("#ff5a6e"), Color("#ffd23b"), Color("#4fb3ff")]
const STRING_FROM := Vector2(0, -150)
## Her body, for touching a balloon (half size, px).
const HER_HALF := Vector2(30, 62)
## Wind currents: two columns gliding left and right.
const CURRENT_SIZE := Vector2(230, 640)
const CURRENT_SPOTS: Array[float] = [0.28, 0.72]
const CURRENT_SWAY := 200.0
const CURRENT_PERIOD := 9.0
## After a pop, no other balloon can pop for a moment (he sinks onto her).
const POP_COOLDOWN := 1.6
const HAIL_EVERY := 2.6
const HAIL_WARN := 0.9

## Act 2. Each time he inflates bigger (scale of the picture) and bounces higher.
const PUFF_ROUNDS := 3
const BALL_SCALES: Array[float] = [1.4, 1.75, 2.1]
const BALL_HEIGHTS: Array[float] = [130.0, 165.0, 200.0]
const BALL_SPEED := 210.0
const BALL_PERIOD := 1.35
## Half his height (px at scale 1): the ball turns around its middle.
const BODY_HALF := 103.0
const INHALE_TIME := 1.1
const WHOOSH_TIME := 2.0
const REST_TIME := 0.8
## The scream reaches this far beyond the ball's skin (px): very generous.
const SCREAM_MARGIN := 240.0
## No deflating in the first moments, so the joke is always seen.
const BALL_MIN_TIME := 0.6
const FALL_GRAVITY := 1500.0

## Act 3.
const STORM_RAMS := 3
const STORM_HANG := 210.0
const STORM_RISE_TIME := 1.8
const STORM_HALF_WIDTH := 235.0
const STORM_SIZES: Array[float] = [1.0, 0.82, 0.66]
const STORM_SLIDE := 780.0
const STORM_SLIDE_TIME := 0.6
const STORM_SWAY := 70.0
const BOLT_EVERY := 2.6
const BOLT_WARN := 1.2
const GEM_UP := 70.0
const RAGE_LEFT := 0.6
const STORM_SKY := Color("#252a5c")
## She bounces off him, unharmed.
const BUMP := Vector2(520.0, -560.0)
const BUMP_COOLDOWN := 0.5

var phase := Phase.INTRO
var balloons: Array[Color] = []
var currents: Array[Area2D] = []
var hang := 0.0
var _ground_y := 0.0
var _t := 0.0
var _hail_timer := HAIL_EVERY
var _current_base: Array[float] = []
var _flail := 0.0
var _cooldown := 0.0
var _drift_t := 0.0
var _bump_left := 0.0
var _phase_t := 0.0
var _fall_speed := 0.0
## Act 2: how many times he was deflated.
var puffs := 0
var _ball_dir := -1
var _whoosh_from := Vector2.ZERO
var _whoosh_dir := 1
var _puffy: Sprite2D
var _trail: CPUParticles2D
## Act 3.
var rams := 0
var storm: StormCloud
var gem: FuryGem
var _storm_from := 0.0
var _storm_to := 0.0
var _slide_t := 1.0
var _bolt_timer := BOLT_EVERY
var _veil: ColorRect
var _cue: PowerCue
var _voice: AudioStreamPlayer


func _ready() -> void:
	super()
	_puffy = Sprite2D.new()
	_puffy.name = "Puffy"
	_puffy.visible = false
	var mat := ShaderMaterial.new()
	mat.shader = PuffShader
	_puffy.material = mat
	add_child(_puffy)
	_trail = _make_trail()
	add_child(_trail)
	_cue = PowerCue.new()
	_cue.name = "PowerCue"
	_cue.top_level = true
	add_child(_cue)
	_voice = AudioStreamPlayer.new()
	_voice.bus = &"SFX"
	add_child(_voice)
	if OS.has_feature("web"):
		# Sent to the browser now, or the first play freezes the game.
		for sound: AudioStream in [INFLATE_SOUND, DEFLATE_SOUND, THUNDER_SOUND]:
			if not AudioServer.is_stream_registered_as_sample(sound):
				AudioServer.register_stream_as_sample(sound)
	balloons = BALLOON_COLORS.duplicate()
	_ground_y = position.y
	hang = HANG[balloons.size()]
	position.y = _ground_y - hang


func setup(player: CharacterBody2D, min_x: float, max_x: float) -> void:
	super(player, min_x, max_x)
	for c in currents:
		c.queue_free()
	currents.clear()
	_current_base.clear()
	for f in CURRENT_SPOTS:
		var current := Updraft.new()
		current.name = "BossCurrent"
		current.size = CURRENT_SIZE
		var base_x := lerpf(min_x, max_x, f) - CURRENT_SIZE.x / 2.0
		_current_base.append(base_x)
		get_parent().add_child.call_deferred(current)
		current.position = Vector2(base_x - get_parent().global_position.x, _ground_y - CURRENT_SIZE.y)
		currents.append(current)


## Pure: his feet height above the ground with `left` balloons.
static func hang_for(left: int) -> float:
	return HANG[clampi(left, 0, HANG.size() - 1)]


## Pure: where balloon `i` of `count` floats, from his feet.
static func balloon_offset(i: int, count: int) -> Vector2:
	var spread := 110.0
	var x := (i - (count - 1) / 2.0) * spread
	return Vector2(x, -BALLOON_UP - absf(x) * -0.15 - (20.0 if i % 2 == 1 else 0.0))


## Pure: does her body (centre `her`) touch a balloon at `balloon`?
static func touches(her: Vector2, balloon: Vector2) -> bool:
	return absf(her.x - balloon.x) <= BALLOON_R + HER_HALF.x and absf(her.y - balloon.y) <= BALLOON_R + HER_HALF.y


## Pure: his x while drifting (a slow sway between the margins).
static func drift_x(t: float, left: float, right: float) -> float:
	return lerpf(left, right, 0.5 + 0.5 * sin(TAU * t / DRIFT_PERIOD))


## Pure: height of the bouncing ball above the ground, `t` s after a landing.
static func ball_height(t: float, top: float) -> float:
	return absf(sin(PI * t / BALL_PERIOD)) * top


## Pure: where he is (his middle, from the arena centre on the ground) while
## deflating; `k` goes from 0 (let go) to 1 (flat on the ground).
static func whoosh_point(k: float, from: Vector2, dir: int) -> Vector2:
	var loops := Vector2(sin(k * TAU * 2.0) * 620.0 * dir, -absf(sin(k * TAU * 1.5)) * 330.0)
	return from.lerp(Vector2(0, -BODY_HALF), k) + loops * sqrt(maxf(0.0, sin(PI * k)))


## Pure: where the storm flees to when she rams it from `her_x`: away from
## her, or over her head when the wall is too close.
static func flee_x(storm_x: float, her_x: float, left: float, right: float) -> float:
	var away := 1.0 if storm_x >= her_x else -1.0
	var to := storm_x + away * STORM_SLIDE
	if to < left or to > right:
		to = storm_x - away * STORM_SLIDE
	return clampf(to, left, right)


## Pure: the crystal waits on the side of the arena the storm is not on.
static func gem_x(storm_x: float, left: float, right: float) -> float:
	return lerpf(left, right, 0.12 if storm_x > (left + right) / 2.0 else 0.88)


func _physics_process(delta: float) -> void:
	_t += delta
	_phase_t += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	_bump_left = maxf(0.0, _bump_left - delta)
	_move_currents()
	if phase == Phase.INTRO or brain.is_waiting():
		super(delta)
		position.y = _ground_y - hang
		if phase == Phase.INTRO and brain.state == Brain.State.IDLE:
			_enter(Phase.FLOAT)
			brain.state = Brain.State.HURT # harmless: touching him never hurts
		return
	if brain.is_calm():
		hang = move_toward(hang, 0.0, CALM_SINK * delta)
		position.y = _ground_y - hang
		super(delta)
		_visual.rotation = 0.0
		return
	match phase:
		Phase.FLOAT:
			_float(delta)
		Phase.FALL:
			_fall(delta)
		Phase.INHALE:
			_inhale()
		Phase.BALL:
			_ball(delta)
		Phase.WHOOSH:
			_whoosh()
		Phase.REST:
			if _phase_t >= REST_TIME:
				_enter(Phase.INHALE)
		Phase.STORM_RISE:
			_storm_rise()
		Phase.STORM:
			_storm(delta)
	global_position.x = brain.x
	position.y = _ground_y - hang
	_update_cue()
	queue_redraw()


func _enter(next: Phase) -> void:
	phase = next
	_phase_t = 0.0
	_visual.modulate = Color.WHITE
	_visual.rotation = 0.0
	match next:
		Phase.FALL:
			_fall_speed = -260.0
			_sprite.play(&"dizzy")
			for c in currents:
				if is_instance_valid(c):
					c.create_tween().tween_property(c, "modulate:a", 0.0, 0.5)
					c.get_tree().create_timer(0.5, false).timeout.connect(c.queue_free)
			currents.clear()
		Phase.INHALE:
			hang = 0.0
			_show_puffy(true, &"idle")
			_say(INFLATE_SOUND, 1.0 - 0.08 * puffs)
			if is_instance_valid(_player):
				_ball_dir = -1 if _player.global_position.x < brain.x else 1
			brain.facing = _ball_dir
			_puffy.flip_h = brain.facing > 0
		Phase.WHOOSH:
			_show_puffy(true, &"dizzy")
			_trail.emitting = true
			_say(DEFLATE_SOUND, 1.12 - 0.1 * puffs)
		Phase.REST:
			_show_puffy(false)
			_sprite.play(&"dizzy")
		Phase.STORM_RISE:
			_show_puffy(false)
			_sprite.play(&"roar")
			_start_storm()


# --- Act 1: the balloons (jump, wind) -----------------------------------------

func _float(delta: float) -> void:
	hang = move_toward(hang, hang_for(balloons.size()), SINK_SPEED * delta)
	# Fewer balloons: he sways a little faster.
	_drift_t += delta * (1.0 + 0.2 * (BALLOON_COLORS.size() - balloons.size()))
	var target_x := drift_x(_drift_t, brain.min_x + DRIFT_MARGIN, brain.max_x - DRIFT_MARGIN)
	brain.facing = 1 if target_x > brain.x else -1
	# From wherever he stood, he glides (never jumps) into his sway.
	brain.x = move_toward(brain.x, target_x, 400.0 * delta)
	global_position.x = brain.x
	if _cooldown <= 0.0:
		_check_balloons()
		if phase != Phase.FLOAT:
			return
	_hail_timer -= delta
	if _hail_timer <= 0.0:
		_hail_timer = HAIL_EVERY
		_drop_hail()
	_flail = maxf(0.0, _flail - delta)
	_sprite.flip_h = brain.facing > 0
	_sprite.play(&"dizzy" if _flail > 0.0 else &"idle")
	_visual.rotation = sin(_t * 1.7) * 0.05 + sin(_t * 30.0) * 0.08 * _flail


func _move_currents() -> void:
	for i in currents.size():
		var c := currents[i]
		if not is_instance_valid(c) or not c.is_inside_tree():
			continue
		var phase_shift := PI * i
		var x := _current_base[i] + sin(TAU * _t / CURRENT_PERIOD + phase_shift) * CURRENT_SWAY
		c.global_position.x = x


func balloon_position(i: int) -> Vector2:
	return global_position + balloon_offset(i, balloons.size()) + Vector2(0, sin(_t * 3.0 + i) * 6.0)


func _check_balloons() -> void:
	if not is_instance_valid(_player):
		return
	if _player.has_method(&"is_respawning") and _player.call(&"is_respawning"):
		return
	var screaming := _is_screaming()
	for i in balloons.size():
		var at := balloon_position(i)
		if touches(_player.global_position, at) or (screaming and _player.global_position.distance_to(at) < SCREAM_MARGIN):
			pop_balloon(i)
			return


## A balloon pops. The last one: he drops to the ground, act 1 is won.
func pop_balloon(i: int) -> bool:
	if i < 0 or i >= balloons.size() or phase != Phase.FLOAT:
		return false
	_cooldown = POP_COOLDOWN
	var at := balloon_position(i)
	var color := balloons[i]
	balloons.remove_at(i)
	Fx.confetti(at, 50)
	Fx.sparkle(at, color, 24)
	Fx.pop_text(at + Vector2(0, -60), "POP !", color)
	_sfx("balloon_pop", 1.0)
	_flail = 0.8
	Fx.shake(HIT_SHAKE, 0.3)
	_squash(Vector2(0.85, 1.15))
	if balloons.is_empty():
		_win_act()
		_enter(Phase.FALL)
	return true


## One act is won: one hit for the brain (the third calms him).
func _win_act() -> void:
	brain.state = Brain.State.DIZZY
	take_hit()
	if not brain.is_calm():
		brain.state = Brain.State.HURT


## The scream found him (group "enemies"): deflates him in act 2. Everything
## else is checked every frame with _is_screaming(), more generously.
func pop(_from_position: Vector2 = Vector2.ZERO) -> void:
	if phase == Phase.BALL:
		deflate()


func _drop_hail() -> void:
	var hail := FallingRock.new()
	hail.warn_time = HAIL_WARN
	hail.fall_time = 0.2
	hail.radius = 60.0
	hail.color = Color("#cfe9ff")
	hail.picture = preload("res://assets/ai/plein_air/hail.png")
	hail.warn_color = Color("#8ee3ff")
	get_parent().add_child(hail)
	hail.global_position = Vector2(global_position.x, _ground_y)


## Touching him never hurts (he is busy holding his balloons).
func _check_player_contact() -> void:
	pass


func _is_screaming() -> bool:
	if not is_instance_valid(_player):
		return false
	var scream: Variant = _player.get(&"scream")
	return scream != null and scream.is_active()


func _is_furious() -> bool:
	return is_instance_valid(_player) and _player.has_method(&"is_super_furious") and _player.call(&"is_super_furious")


## She bounces off, unharmed: away from him, or to the given side.
func _bump(from_x: float, to_side := 0.0) -> void:
	if _bump_left > 0.0:
		return
	_bump_left = BUMP_COOLDOWN
	var side := to_side
	if side == 0.0:
		side = 1.0 if _player.global_position.x >= from_x else -1.0
	if _player.has_method(&"launch"):
		_player.call(&"launch", BUMP.y)
	_player.velocity.x = side * BUMP.x
	_sfx("boing", 1.1)


# --- Act 2: he is a balloon himself (scream) ----------------------------------

func _fall(delta: float) -> void:
	_fall_speed += FALL_GRAVITY * delta
	hang = maxf(0.0, hang - _fall_speed * delta)
	_visual.rotation = sin(_t * 24.0) * 0.1
	if hang <= 0.0:
		Fx.shake(BONK_SHAKE, 0.35)
		_squash(Vector2(1.35, 0.65))
		_sfx("land", 0.6)
		_enter(Phase.REST)


func ball_scale() -> float:
	return BALL_SCALES[clampi(puffs, 0, BALL_SCALES.size() - 1)]


## Middle of the ball, in the world.
func ball_centre() -> Vector2:
	return global_position + _puffy.position


func ball_radius() -> float:
	return BODY_HALF * ball_scale()


func _inhale() -> void:
	var k := clampf(_phase_t / INHALE_TIME, 0.0, 1.0)
	# Three gulps of air: it grows in steps, with a wobble.
	var steps := (floorf(k * 3.0) + smoothstep(0.0, 0.6, fposmod(k * 3.0, 1.0))) / 3.0 if k < 1.0 else 1.0
	_pose_puffy(lerpf(1.0, ball_scale(), steps), steps, sin(_t * 26.0) * 0.03)
	if k >= 1.0:
		_enter(Phase.BALL)


func _ball(delta: float) -> void:
	var left := brain.min_x + ball_radius()
	var right := brain.max_x - ball_radius()
	brain.x += _ball_dir * BALL_SPEED * delta
	if brain.x <= left or brain.x >= right:
		brain.x = clampf(brain.x, left, right)
		_ball_dir = -_ball_dir
		brain.facing = _ball_dir
		_puffy.flip_h = brain.facing > 0
		_sfx("boing", 0.9)
	var before := fposmod(_phase_t - delta, BALL_PERIOD)
	var now := fposmod(_phase_t, BALL_PERIOD)
	if now < before and _phase_t > delta:
		Fx.shake(5.0, 0.2)
		_sfx("boing", 0.7)
	hang = ball_height(_phase_t, BALL_HEIGHTS[clampi(puffs, 0, 2)])
	# Squashed on the ground, round in the air.
	var flat := 1.0 - smoothstep(0.0, 45.0, hang)
	_pose_puffy(ball_scale(), 1.0, sin(_phase_t * 3.0) * 0.14, Vector2(1.0 + 0.16 * flat, 1.0 - 0.2 * flat))
	global_position.x = brain.x
	position.y = _ground_y - hang
	if not is_instance_valid(_player) or _is_away():
		return
	var gap := _player.global_position.distance_to(ball_centre()) - ball_radius()
	if (_is_screaming() and gap < SCREAM_MARGIN) or (_is_furious() and gap < 40.0):
		deflate()
	elif gap < 34.0:
		_bump(brain.x)


func _is_away() -> bool:
	return _player.has_method(&"is_respawning") and _player.call(&"is_respawning")


## PFFFRRRT! Let go like a balloon. False if he is not a ball (yet).
func deflate() -> bool:
	if phase != Phase.BALL or _phase_t < BALL_MIN_TIME:
		return false
	var mid := (brain.min_x + brain.max_x) / 2.0
	_whoosh_from = Vector2(brain.x - mid, _puffy.position.y - hang)
	_whoosh_dir = 1 if not is_instance_valid(_player) or _player.global_position.x < brain.x else -1
	Fx.confetti(ball_centre(), 30)
	Fx.shake(HIT_SHAKE, 0.4)
	_enter(Phase.WHOOSH)
	return true


func _whoosh() -> void:
	var k := clampf(_phase_t / WHOOSH_TIME, 0.0, 1.0)
	var at := whoosh_point(k, _whoosh_from, _whoosh_dir)
	var mid := (brain.min_x + brain.max_x) / 2.0
	brain.x = clampf(mid + at.x, brain.min_x, brain.max_x)
	hang = maxf(0.0, -at.y - BODY_HALF)
	_pose_puffy(lerpf(ball_scale(), 1.0, k), 1.0 - k, _whoosh_dir * TAU * 4.0 * k,
			Vector2(1.0 + 0.1 * sin(_t * 50.0) * (1.0 - k), 1.0 - 0.1 * sin(_t * 50.0) * (1.0 - k)))
	_trail.position = _puffy.position
	if k < 1.0:
		return
	_trail.emitting = false
	hang = 0.0
	puffs += 1
	Fx.shake(BONK_SHAKE, 0.3)
	_sfx("plop", 0.8)
	if puffs < PUFF_ROUNDS:
		_enter(Phase.REST)
		_squash(Vector2(1.4, 0.6))
		return
	_show_puffy(false)
	_win_act()
	_enter(Phase.STORM_RISE)


## The plain painted picture, blown up round by puff.gdshader, in place of
## the skeleton (same picture, so always the same dino).
func _show_puffy(on: bool, pose := &"idle") -> void:
	_puffy.visible = on
	_visual.visible = not on
	if on:
		_puffy.texture = _sprite.sprite_frames.get_frame_texture(pose, 0)


func _pose_puffy(size: float, puff: float, turn: float, stretch := Vector2.ONE) -> void:
	_puffy.scale = _sprite_scale() * size * stretch
	_puffy.position = Vector2(0, -BODY_HALF * size * stretch.y)
	_puffy.rotation = turn
	(_puffy.material as ShaderMaterial).set_shader_parameter(&"puff", puff)


func _sprite_scale() -> float:
	return 2.0 * BODY_HALF / float(_puffy.texture.get_height())


# --- Act 3: the storm (rage) --------------------------------------------------

func _start_storm() -> void:
	storm = StormCloud.new()
	storm.name = "Storm"
	add_child(storm)
	storm.scale = Vector2.ZERO
	_storm_from = brain.x
	# Away from her, to leave the crystal on her side.
	var her_x := _player.global_position.x if is_instance_valid(_player) else brain.min_x
	_storm_to = lerpf(brain.min_x, brain.max_x, 0.8 if her_x < (brain.min_x + brain.max_x) / 2.0 else 0.2)
	_say(THUNDER_SOUND, 1.0)
	Fx.shake(12.0, 0.8)
	_darken_sky(0.62, 1.4)


func _storm_rise() -> void:
	var k := smoothstep(0.0, 1.0, clampf(_phase_t / STORM_RISE_TIME, 0.0, 1.0))
	hang = STORM_HANG * k
	brain.x = lerpf(_storm_from, _storm_to, k)
	brain.facing = -1 if _storm_to > (brain.min_x + brain.max_x) / 2.0 else 1
	_sprite.flip_h = brain.facing > 0
	storm.scale = Vector2.ONE * k
	if k >= 1.0:
		_storm_from = _storm_to
		_slide_t = 1.0
		_bolt_timer = 1.4
		_enter(Phase.STORM)
		_place_gem()


func _place_gem() -> void:
	if is_instance_valid(gem):
		gem.queue_free()
	gem = FuryGem.new()
	gem.name = "StormGem"
	get_parent().add_child(gem)
	gem.global_position = Vector2(gem_x(_storm_to, brain.min_x, brain.max_x), _ground_global_y() - GEM_UP)
	Fx.sparkle(gem.global_position, Color("#ff9a8f"), 24)


func _ground_global_y() -> float:
	return global_position.y + hang


func storm_size() -> float:
	return STORM_SIZES[clampi(rams, 0, STORM_SIZES.size() - 1)]


func _storm(delta: float) -> void:
	var sliding := _slide_t < 1.0
	_slide_t = minf(1.0, _slide_t + delta / STORM_SLIDE_TIME)
	var size := storm_size()
	storm.scale = storm.scale.move_toward(Vector2.ONE * size, delta * 1.5)
	var hop := 0.0
	if sliding:
		brain.x = lerpf(_storm_from, _storm_to, smoothstep(0.0, 1.0, _slide_t))
		hop = sin(PI * _slide_t) * 260.0
		if _slide_t >= 1.0:
			_phase_t = 0.0
			if not _is_furious():
				_place_gem()
	else:
		var x := _storm_to + sin(_phase_t * 0.9) * STORM_SWAY
		brain.x = clampf(x, brain.min_x, brain.max_x)
	hang = STORM_HANG * size + sin(_t * 2.4) * 8.0 + hop
	_visual.rotation = sin(_t * 30.0) * 0.1 if sliding else sin(_t * 2.0) * 0.04
	global_position.x = brain.x
	position.y = _ground_y - hang
	if is_instance_valid(_player) and not sliding:
		brain.facing = 1 if _player.global_position.x > brain.x else -1
	_sprite.flip_h = brain.facing > 0
	_sprite.play(&"dizzy" if sliding else (&"roar" if _bolt_timer < 0.0 or _bolt_timer > BOLT_EVERY - 0.8 else &"idle"))
	if not is_instance_valid(_player) or _is_away():
		return
	# Her rage faded before the end: the crystal comes back away from the storm.
	if not _is_furious() and not sliding and is_instance_valid(gem) and absf(gem.global_position.x - brain.x) < 480.0:
		_place_gem()
	_bolt_timer -= delta
	if _bolt_timer <= 0.0 and not _is_furious() and not sliding:
		_bolt_timer = BOLT_EVERY
		_drop_bolt()
	if sliding or not storm_touches(_player.global_position, Vector2(brain.x, _ground_global_y()), size):
		return
	if _is_furious():
		ram()
	elif _bump_left <= 0.0:
		# Always towards the crystal: never stuck between the storm and the wall.
		_bump(brain.x, signf(gem.global_position.x - brain.x) if is_instance_valid(gem) else 0.0)
		storm.crackle()


## Pure: is she against the storm standing on `ground` (its middle)?
static func storm_touches(her: Vector2, ground: Vector2, size: float) -> bool:
	return absf(her.x - ground.x) <= STORM_HALF_WIDTH * size + HER_HALF.x and her.y >= ground.y - 420.0 * size - HER_HALF.y


## Furious, she crashes into the storm: it shrinks and flees, the third bursts it.
func ram() -> bool:
	if phase != Phase.STORM or _slide_t < 1.0 or brain.is_calm():
		return false
	rams += 1
	var at := global_position + Vector2(0, hang * 0.5)
	Fx.confetti(at, 60)
	Fx.sparkle(at, Color("#cfd8ff"), 30)
	Fx.shake(16.0, 0.4)
	Fx.hitstop(HIT_HITSTOP)
	_say(THUNDER_SOUND, 1.0 + 0.15 * rams)
	storm.lose_puffs(rams)
	if rams < STORM_RAMS:
		_sfx("boss_hit", 1.0)
		_storm_from = brain.x
		_storm_to = flee_x(brain.x, _player.global_position.x if is_instance_valid(_player) else brain.min_x,
				brain.min_x + STORM_HALF_WIDTH, brain.max_x - STORM_HALF_WIDTH)
		_slide_t = 0.0
		return true
	_clear_sky()
	return true


func _clear_sky() -> void:
	storm.burst()
	if is_instance_valid(gem):
		gem.queue_free()
	get_tree().call_group(&"storm_bolts", &"queue_free")
	if is_instance_valid(_player) and "fury" in _player:
		_player.fury.shorten(RAGE_LEFT)
	_darken_sky(0.0, 0.7)
	var rainbow := Rainbow.new()
	rainbow.name = "Rainbow"
	get_parent().add_child(rainbow)
	get_parent().move_child(rainbow, 0) # behind him and the heroine
	rainbow.global_position = Vector2((brain.min_x + brain.max_x) / 2.0, _ground_global_y())
	_cue.show_kind("")
	_visual.rotation = 0.0
	_win_act()
	queue_redraw()


func _drop_bolt() -> void:
	var bolt := StormBolt.new()
	bolt.warn_time = BOLT_WARN
	get_parent().add_child(bolt)
	bolt.global_position = Vector2(clampf(_player.global_position.x, brain.min_x, brain.max_x), _ground_global_y())
	bolt.landed.connect(func(_b: Node2D) -> void: _say(THUNDER_SOUND, 1.35))
	storm.crackle()


## Night falls on the painted sky (a veil between the sky and the ground).
func _darken_sky(alpha: float, time: float) -> void:
	if not is_instance_valid(_veil):
		var level := get_parent().get_parent() if get_parent() != null else null
		var sky := level.get_node_or_null(^"Landmarks") if level != null else null
		if sky == null:
			return
		_veil = ColorRect.new()
		_veil.name = "StormVeil"
		_veil.color = Color(STORM_SKY, 0.0)
		_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		level.add_child(_veil)
		level.move_child(_veil, sky.get_index() + 1)
		_veil.size = Vector2(brain.max_x - brain.min_x + 2400.0, 3200.0)
		_veil.global_position = Vector2(brain.min_x - 1200.0, _ground_global_y() - 2400.0)
	_veil.create_tween().tween_property(_veil, "color:a", alpha, time)


# --- Signs, sounds ------------------------------------------------------------

## The button to press floats over her head, each time it is the moment.
func _update_cue() -> void:
	var kind := ""
	if is_instance_valid(_player) and not _is_away():
		if phase == Phase.BALL and _phase_t >= BALL_MIN_TIME:
			kind = PowerCue.SCREAM
		elif phase == Phase.STORM and "fury" in _player and _player.fury.can_activate():
			kind = PowerCue.RAGE
		_cue.global_position = _player.global_position + Vector2(0, -170)
	_cue.show_kind(kind)


func _say(sound: AudioStream, pitch: float) -> void:
	_voice.stream = sound
	_voice.pitch_scale = pitch
	_voice.play()


## Little puffs of cloud flying out behind him while he deflates.
func _make_trail() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = "Trail"
	p.emitting = false
	p.amount = 36
	p.lifetime = 0.8
	p.local_coords = false
	p.show_behind_parent = true
	p.texture = preload("res://assets/ai/plein_air/cloud.png")
	p.spread = 180.0
	p.gravity = Vector2(0, -60)
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 120.0
	p.scale_amount_min = 0.15
	p.scale_amount_max = 0.4
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	p.color_ramp = fade
	return p


## Bouncing arrow over the crystal, while her gauge is not full.
func _draw_gem_arrow() -> void:
	if phase != Phase.STORM or not is_instance_valid(gem) or not is_instance_valid(_player) or _is_furious():
		return
	if "fury" in _player and _player.fury.can_activate():
		return
	var at := gem.global_position - global_position + Vector2(0, -80.0 + 12.0 * sin(_t * 8.0))
	var arrow := PackedVector2Array([
		at + Vector2(-16, -70), at + Vector2(16, -70), at + Vector2(16, -34),
		at + Vector2(36, -34), at, at + Vector2(-36, -34), at + Vector2(-16, -34)])
	draw_colored_polygon(arrow, Color("#ffd93b"))
	arrow.append(arrow[0])
	draw_polyline(arrow, Color("#5a2a14"), 5.0, true)


func _draw() -> void:
	_draw_gem_arrow()
	# Strings then balloons (with a shine and a little knot).
	for i in balloons.size():
		var b := balloon_offset(i, balloons.size()) + Vector2(0, sin(_t * 3.0 + i) * 6.0)
		var mid := (STRING_FROM + b) / 2.0 + Vector2(sin(_t * 2.0 + i) * 12.0, 0)
		draw_polyline(PackedVector2Array([STRING_FROM, mid, b + Vector2(0, BALLOON_R)]), Color("#5a4a6a"), 3.0, true)
		draw_set_transform(b, 0.0, Vector2(1.0, 1.15))
		draw_circle(Vector2.ZERO, BALLOON_R + 4.0, Color("#3a2a4a"))
		draw_circle(Vector2.ZERO, BALLOON_R, balloons[i])
		draw_circle(Vector2(-18, -22), 13.0, Color(1, 1, 1, 0.65))
		draw_set_transform(Vector2.ZERO)
		var knot := b + Vector2(0, BALLOON_R * 1.15)
		draw_colored_polygon(PackedVector2Array([knot + Vector2(-8, 10), knot + Vector2(8, 10), knot]), balloons[i].darkened(0.3))
	# His shadow on the ground: where the hail falls.
	var k := clampf(1.0 - hang / 500.0, 0.3, 1.0)
	draw_set_transform(Vector2(0, hang), 0.0, Vector2(1.0, 0.25))
	draw_circle(Vector2.ZERO, 110.0 * k, Color(0, 0, 0, 0.22))
	draw_set_transform(Vector2.ZERO)
