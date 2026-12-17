extends "res://scripts/enemies/trex_boss.gd"
## Sky boss (final boss): the balloon dino. The Nuagosaure floats high above
## the arena, hanging from three big balloons (red, yellow, blue), out of
## reach of a jump. Two rising wind currents slowly glide left and right:
## she rides one up and touches a balloon (or screams at it): POP! He sinks a
## little. When the last balloon pops he floats down gently and is calm.
## He drops a little hail now and then (a mark on the ground warns her).
## Touching him never hurts.

const FallingRock := preload("res://scripts/enemies/falling_rock.gd")
const Updraft := preload("res://scripts/level/updraft.gd")

enum Phase { INTRO, FLOAT, LANDING }

## Height of his feet above the ground with 3, 2, 1 balloons left (px).
const HANG: Array[float] = [0.0, 150.0, 250.0, 350.0]
const SINK_SPEED := 160.0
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


func _ready() -> void:
	super()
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


func _physics_process(delta: float) -> void:
	_t += delta
	_move_currents()
	if phase == Phase.INTRO or brain.is_waiting():
		super(delta)
		position.y = _ground_y - hang
		if phase == Phase.INTRO and brain.state == Brain.State.IDLE:
			phase = Phase.FLOAT
			brain.state = Brain.State.HURT # harmless: touching him never hurts
		return
	if brain.is_calm():
		hang = move_toward(hang, 0.0, SINK_SPEED * 1.5 * delta)
		position.y = _ground_y - hang
		super(delta)
		_visual.rotation = 0.0
		return
	hang = move_toward(hang, hang_for(balloons.size()), SINK_SPEED * delta)
	position.y = _ground_y - hang + sin(_t * 2.2) * 10.0
	var target_x := drift_x(_t, brain.min_x + DRIFT_MARGIN, brain.max_x - DRIFT_MARGIN)
	brain.facing = 1 if target_x > brain.x else -1
	brain.x = target_x
	global_position.x = brain.x
	_cooldown = maxf(0.0, _cooldown - delta)
	if _cooldown <= 0.0:
		_check_balloons()
	_hail_timer -= delta
	if _hail_timer <= 0.0:
		_hail_timer = HAIL_EVERY
		_drop_hail()
	_flail = maxf(0.0, _flail - delta)
	_wobble_time += delta
	_sprite.flip_h = brain.facing > 0
	_sprite.play(&"dizzy" if _flail > 0.0 else &"idle")
	_visual.modulate = Color.WHITE
	_visual.rotation = sin(_t * 1.7) * 0.05 + sin(_t * 30.0) * 0.08 * _flail
	queue_redraw()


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
	for i in balloons.size():
		if touches(_player.global_position, balloon_position(i)):
			pop_balloon(i)
			return


## A balloon pops: a hit. The last one and he is calm.
func pop_balloon(i: int) -> bool:
	if i < 0 or i >= balloons.size() or brain.is_calm():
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
	brain.state = Brain.State.DIZZY
	var ok := take_hit()
	if not brain.is_calm():
		brain.state = Brain.State.HURT
	return ok


## The scream pops the lowest balloon in front of her (if any).
func pop(_from_position: Vector2 = Vector2.ZERO) -> void:
	if balloons.is_empty() or not is_instance_valid(_player):
		return
	var best := -1
	for i in balloons.size():
		var d := balloon_position(i).distance_to(_player.global_position)
		if d < 420.0 and (best < 0 or d < balloon_position(best).distance_to(_player.global_position)):
			best = i
	if best >= 0:
		pop_balloon(best)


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


func _draw() -> void:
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
