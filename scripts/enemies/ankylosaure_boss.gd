extends "res://scripts/enemies/boss_base.gd"
## Volcano boss: "le Bouchon", a chubby Ankylosaurus who plugs the geysers.
## Loop: he walks to a lava vent (touching him then hurts, like any boss) and
## SITS on it to plug it. He swells, turns red, steam puffs from his ears and
## the vent glows: he is harmless now. She jumps on him (or screams): tickled,
## he jumps up just as the geyser blows, flies up spinning like a champagne
## cork and lands ON HIS BACK, legs in the air. Then (dizzy) she jumps on his
## belly: a hit. He rolls back up and walks to another vent. Three hits and he
## is calm. If she waits too long he just lets the steam out ("pfff") and
## walks to another vent: nothing bad happens.

const Vent := preload("res://scripts/fx/lava_vent.gd")
const Player := preload("res://scripts/player/player.gd")

enum Phase { INTRO, WALK, SIT, FLY, BACK, ROLL }

const WALK_SPEED := 210.0
## Sitting on the vent: how long before he lets the steam out by himself.
const SIT_TIME := 6.0
## The cork flight: duration and height (px).
const FLY_TIME := 1.3
const FLY_HEIGHT := 520.0
## Half a turn more than two: he comes down already on his back.
const FLY_SPINS := 2.5
## On his back: the time she has to jump on his belly.
const BACK_TIME := 5.5
## Rolling back onto his feet.
const ROLL_TIME := 0.5
## How fat he gets when the pressure is at its max (x, y scale).
const SWELL := Vector2(1.28, 1.12)
## Vents, as fractions of his run (min_x..max_x).
const VENT_SPOTS: Array[float] = [0.12, 0.5, 0.88]
## The painted dino, without the empty margin at the top of the picture (px).
const ART_SIZE := Vector2(231, 190)
## Upside down he turns around the middle of the painted dino, so his back
## lies exactly on the ground.
const FLIP_PIVOT := ART_SIZE.y / 2.0
## Contact box: as big as the drawing (minus the tips of tail, nose, spikes),
## so she bounces ON him, never inside him.
const CONTACT_SIZE := Vector2(200, 178)
## Only his middle hurts while he walks: brushing nose or tail is fine.
const HURT_WIDTH := 150.0
const STEAM_EVERY := 0.45
## Astride the vent: his belly plugs the hole, his feet stay on the ground.
const SIT_LIFT := 4.0
## The "thud" when he sits (a tween) ends before he starts to swell.
const SIT_SETTLE := 0.4

var phase := Phase.INTRO
var phase_time := 0.0
var vents: Array[Node2D] = []
var vent_index := -1
var _target_x := 0.0
var _ground_y := 0.0
var _steam_t := 0.0
## False while he starts walking with her against him: he only hurts again
## once she has been clear of him.
var _armed := true

@onready var _contact_shape: CollisionShape2D = $Hurtbox/CollisionShape2D
@onready var _juice: Node2D = $Visual/Juice


func setup(player: CharacterBody2D, min_x: float, max_x: float) -> void:
	super(player, min_x, max_x)
	z_index = 1
	_ground_y = global_position.y
	for v in vents:
		v.queue_free()
	vents.clear()
	for f in VENT_SPOTS:
		var vent := Vent.new()
		vent.name = "LavaVent"
		get_parent().add_child.call_deferred(vent)
		vent.position = Vector2(lerpf(min_x, max_x, f) - get_parent().global_position.x, position.y)
		vents.append(vent)


## Pure: the next vent to plug: the one nearest to her, never the one he
## just left (so she never waits long and he always moves).
static func pick_vent(vent_xs: Array[float], current: int, player_x: float) -> int:
	var best := -1
	for i in vent_xs.size():
		if i == current:
			continue
		if best < 0 or absf(vent_xs[i] - player_x) < absf(vent_xs[best] - player_x):
			best = i
	return best


## Pure: height (px, up) of the cork flight at time `t`: a parabola.
static func fly_height(t: float, duration: float, peak: float) -> float:
	var k := clampf(t / duration, 0.0, 1.0)
	return 4.0 * peak * k * (1.0 - k)


## Pure: how far he has turned at time `t` of the flight.
static func fly_angle(t: float, facing: int) -> float:
	return TAU * FLY_SPINS * clampf(t / FLY_TIME, 0.0, 1.0) * facing


## Pure: body scale for a pressure 0..1 (he puffs up, wobbling at the end).
static func swell_scale(pressure: float) -> Vector2:
	return Vector2.ONE.lerp(SWELL, clampf(pressure, 0.0, 1.0))


## Pure: swelling pressure (0..1) `t` seconds after he sat down.
static func pressure_at(t: float) -> float:
	return clampf((t - SIT_SETTLE) / (SIT_TIME - SIT_SETTLE), 0.0, 1.0)


## Pure: where "Visual" (origin at his feet) goes so that a turn of `angle`
## spins him around the middle of his body.
static func flip_offset(angle: float, scale_y := 1.0) -> Vector2:
	return Vector2(0, -FLIP_PIVOT) + Vector2(0, FLIP_PIVOT * scale_y).rotated(angle)


## Pure: is she (centre `player_x`) against the part of him that hurts?
static func touches_middle(player_x: float, boss_x: float) -> bool:
	return absf(player_x - boss_x) < (HURT_WIDTH + Player.SIZE.x) / 2.0


func _vent_xs() -> Array[float]:
	var xs: Array[float] = []
	for v in vents:
		xs.append(v.global_position.x if is_instance_valid(v) else brain.x)
	return xs


func _physics_process(delta: float) -> void:
	if phase == Phase.INTRO or brain.is_calm() or brain.is_waiting():
		super(delta)
		if phase == Phase.INTRO and brain.state == Brain.State.IDLE:
			_walk_to_next_vent()
		if brain.is_calm():
			_calm_pose(delta)
		else:
			_reset_pose()
		return
	phase_time += delta
	match phase:
		Phase.WALK:
			brain.facing = 1 if _target_x > brain.x else -1
			brain.x = move_toward(brain.x, _target_x, WALK_SPEED * delta)
			if is_equal_approx(brain.x, _target_x):
				_sit()
		Phase.SIT:
			global_position.y = _ground_y - SIT_LIFT
			var pressure := pressure_at(phase_time)
			_vent().heat = pressure
			_steam_t -= delta
			if _steam_t <= 0.0:
				_steam_t = STEAM_EVERY * (1.0 - 0.6 * pressure)
				_ear_steam()
			if phase_time >= SIT_TIME:
				_let_steam_out()
		Phase.FLY:
			global_position.y = _ground_y - fly_height(phase_time, FLY_TIME, FLY_HEIGHT)
			if phase_time >= FLY_TIME:
				_land_on_back()
		Phase.BACK:
			if brain.state == Brain.State.HURT:
				brain.time_left -= delta
				if brain.time_left <= 0.0:
					_roll_up()
			elif phase_time >= BACK_TIME:
				_roll_up()
		Phase.ROLL:
			if phase_time >= ROLL_TIME:
				_walk_to_next_vent()
	if phase in [Phase.WALK, Phase.ROLL, Phase.BACK]:
		global_position.y = _ground_y
	global_position.x = brain.x
	_wobble_time += delta
	_fit_contact_box()
	_check_player_contact()
	_update_sprite()
	_show_signal(delta)
	_pose()
	queue_redraw()


func _vent() -> Node2D:
	return vents[vent_index] if vent_index >= 0 and vent_index < vents.size() else self


func _enter_phase(p: Phase) -> void:
	phase = p
	phase_time = 0.0


func _walk_to_next_vent() -> void:
	var player_x := _player.global_position.x if is_instance_valid(_player) else brain.x
	vent_index = pick_vent(_vent_xs(), vent_index, player_x)
	_target_x = _vent_xs()[vent_index] if vent_index >= 0 else brain.x
	brain.state = Brain.State.CHARGE # walking: dangerous, walk animation
	_armed = false # until she is clear of him
	_enter_phase(Phase.WALK)


func _sit() -> void:
	brain.state = Brain.State.HURT # harmless, cannot be hit: ticklish only
	_enter_phase(Phase.SIT)
	_steam_t = 0.0
	Fx.shake(5.0, 0.25)
	_squash(Vector2(1.3, 0.75))
	_sfx("land", 0.6)


## Tickled while plugging the vent: the geyser blows him away.
func _tickled() -> void:
	_enter_phase(Phase.FLY)
	brain.state = Brain.State.HURT
	_visual.scale = Vector2.ONE
	if _vent() is Vent:
		(_vent() as Vent).erupt()
	Fx.shake(12.0, 0.5)
	Fx.confetti(global_position + Vector2(0, -BODY_SIZE.y), 30)
	Fx.pop_text(global_position + Vector2(0, -BODY_SIZE.y - 80), "POP !", Color("#ffb43b"))
	_sfx("geyser", 0.8)
	_sfx("pop", 0.6)


func _land_on_back() -> void:
	global_position.y = _ground_y
	_enter_phase(Phase.BACK)
	brain.state = Brain.State.DIZZY
	brain.time_left = BACK_TIME
	Fx.shake(BONK_SHAKE, 0.4)
	Fx.sparkle(global_position + Vector2(0, -40))
	_sfx("land", 0.45)


func _roll_up() -> void:
	_enter_phase(Phase.ROLL)
	brain.state = Brain.State.HURT
	_squash(Vector2(0.85, 1.2))
	_sfx("jump", 0.6)


## Waited too long: a big harmless "pfff" and off to another vent.
func _let_steam_out() -> void:
	if _vent() is Vent:
		(_vent() as Vent).heat = 0.0
	for i in 3:
		Fx.sparkle(global_position + Vector2(-60 + 60 * i, -BODY_SIZE.y - 30), Color(1, 1, 1, 0.8), 12)
	_sfx("geyser", 1.4)
	_walk_to_next_vent()


func _ear_steam() -> void:
	for side in [-1, 1]:
		Fx.sparkle(global_position + Vector2(side * 45, -BODY_SIZE.y - 20), Color(1, 1, 1, 0.75), 4)


## A stomp or a scream: on the vent it tickles him, on his back it hits.
func take_hit() -> bool:
	if phase == Phase.SIT:
		_tickled()
		return true
	if phase != Phase.BACK:
		return false
	return super()


## The contact box follows the drawing: it swells with him.
func _fit_contact_box() -> void:
	var size := CONTACT_SIZE
	if phase == Phase.SIT:
		size *= swell_scale(pressure_at(phase_time))
	(_contact_shape.shape as RectangleShape2D).size = size
	_contact_shape.position.y = -size.y / 2.0


## Fair contacts for a 6-year-old: nothing while he flies, and when he walks
## off with her against him he does not hurt until she has been clear of him.
func _check_player_contact() -> void:
	if phase == Phase.FLY:
		return
	if is_instance_valid(_player) and brain.is_dangerous():
		var feet_y := _player.global_position.y + Player.SIZE.y / 2.0
		var middle := touches_middle(_player.global_position.x, global_position.x)
		if phase == Phase.WALK and not middle:
			_armed = true
		if not (_armed and middle) and not is_stomp(feet_y, _player.velocity.y, global_position.y):
			return
	super()


## Calm: he rolls back onto his feet, then stays there for his doudou.
func _calm_pose(delta: float) -> void:
	global_position.y = _ground_y
	if phase == Phase.BACK:
		_enter_phase(Phase.ROLL)
	phase_time += delta
	if phase == Phase.ROLL and phase_time < ROLL_TIME:
		_pose()
	else:
		_reset_pose()


## Turned upside down (or spinning) around the middle of his body. The sprite
## itself is left to sprite_juice.gd, which moves it every frame.
func _flip(angle: float) -> void:
	_juice.set(&"amount", 0.0)
	_visual.rotation = angle
	_visual.position = flip_offset(angle, _visual.scale.y)


func _pose() -> void:
	match phase:
		Phase.WALK:
			_sprite.speed_scale = 1.3
		Phase.SIT:
			var pressure := pressure_at(phase_time)
			var s := swell_scale(pressure)
			var shiver := sin(_wobble_time * 40.0) * 0.03 * pressure
			if phase_time > SIT_SETTLE:
				_visual.scale = Vector2(s.x + shiver, s.y - shiver)
			_visual.modulate = Color.WHITE.lerp(Color(1.5, 0.6, 0.5), pressure * (0.6 + 0.4 * sin(_wobble_time * 10.0)))
			_visual.rotation = 0.0
			_visual.position = Vector2.ZERO
			# Not "roar": its lunge would lift his feet off the ground.
			_sprite.play(&"idle")
		Phase.FLY:
			_flip(fly_angle(phase_time, brain.facing))
			_visual.modulate = Color.WHITE
			_sprite.play(&"dizzy")
		Phase.BACK:
			# Belly up, legs wiggling.
			_flip(PI + sin(_wobble_time * 9.0) * 0.06)
			_sprite.play(&"dizzy")
		Phase.ROLL:
			var k := clampf(phase_time / ROLL_TIME, 0.0, 1.0)
			_flip(PI * (1.0 - k))
			# On his side he is longer than tall: hop so his nose clears the ground.
			_visual.position.y -= sin(k * PI) * (ART_SIZE.x - ART_SIZE.y) / 2.0
			_visual.modulate = Color.WHITE
		_:
			_reset_pose()


func _reset_pose() -> void:
	_juice.set(&"amount", 1.0)
	_visual.position = Vector2.ZERO
	if not brain.is_vulnerable():
		_visual.rotation = 0.0


func _draw() -> void:
	super()
	if phase != Phase.SIT:
		return
	# "Jump on him!": a bouncing arrow over his head while he plugs the vent.
	var y := -ART_SIZE.y * SWELL.y - 32.0 + HINT_ARROW_BOB * sin(_wobble_time * 8.0)
	var arrow := PackedVector2Array([
		Vector2(-18, y - 60), Vector2(18, y - 60), Vector2(18, y - 24),
		Vector2(40, y - 24), Vector2(0, y + 16), Vector2(-40, y - 24), Vector2(-18, y - 24)])
	draw_colored_polygon(arrow, Color("#ffd93b"))
	arrow.append(arrow[0])
	draw_polyline(arrow, Color("#5a2a14"), 5.0, true)
	# Pressure gauge: a ring that fills up.
	var c := Vector2(0, y - 100)
	var pressure := pressure_at(phase_time)
	draw_arc(c, 22.0, 0.0, TAU, 32, Color("#5a1414"), 8.0)
	draw_arc(c, 22.0, -PI / 2.0, -PI / 2.0 + TAU * pressure, 32, Color("#ff6b3b"), 8.0)
