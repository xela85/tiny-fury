extends "res://scripts/enemies/boss_base.gd"
## Beach boss: the Champion, a giant (but friendly) bodybuilder, beaten with
## his own orange workout band (muscle_band.gd). Two rounds:
## 1. JOG: he jogs back and forth, the handle trails behind him. She grabs it
##    and runs: stretched to the max, the band snaps back and whips him (x2).
## 2. SHOW: he ties the band around his belt, stands in the middle and poses.
##    Fists on his hips he is hard as steel (grey, shiny): the band bounces
##    off. Arms up, showing his biceps, his belly is soft (golden target): she
##    must let go (A) at that moment. Three good ones and he gives up.
## A wrong moment costs nothing: "boing", he is proud, she tries again.

const Band := preload("res://scripts/enemies/muscle_band.gd")
const EnemyRig := preload("res://scripts/fx/enemy_rig.gd")
const Player := preload("res://scripts/player/player.gd")

enum Phase { JOG, TO_CENTRE, SHOW, REEL }
enum Pose { STEEL, FEINT, OPEN }

## A friendly jog, slower than the T-Rex's charge.
const JOG_SPEED := 240.0
## While she pulls, he slowly steps away from her (px/s).
const PULL_STEP_SPEED := 200.0
## Whips to end the first round, and to win.
const ROUND_1_WHIPS := 2
const TOTAL_WHIPS := 5
## The show: [pose, seconds] in a loop, one list per whip already landed in
## round 2. The last one adds a feint: only one arm goes up, still steel.
const SHOWS: Array[Array] = [
	[[Pose.STEEL, 1.4], [Pose.OPEN, 2.8]],
	[[Pose.STEEL, 1.3], [Pose.OPEN, 2.2]],
	[[Pose.STEEL, 1.0], [Pose.FEINT, 0.8], [Pose.STEEL, 0.6], [Pose.OPEN, 2.0]],
]
## Letting go just after he lowers his arms still counts (s).
const OPEN_GRACE := 0.25
## Spinning like a top after a whip in round 2, then dizzy for a moment.
const SPIN_TIME := 0.9
const SPIN_TURNS := 3.0
const REEL_TIME := 1.6
const STEEL_TINT := Color(0.55, 0.74, 1.0)
const OPEN_TINT := Color(1.15, 1.08, 0.95)
## How fast his arms go up and down (whole moves per second).
const ARM_SPEED := 7.0
## The painted Champion, feet on the ground (px on screen).
const ART_SIZE := Vector2(189, 260)
## Only his middle hurts, and only while he jogs.
const HURT_WIDTH := 110.0
## His head and shoulders are a trampoline: her feet above this = on top.
const TOP_HEIGHT := 190.0
## Points of the painted picture (px): his fist (right arm) and belt buckle.
const PICTURE_FIST := Vector2(310, 402)
const PICTURE_BELT := Vector2(214, 389)
const HIP := Vector2(214, 440)

var band: Band
var phase := Phase.JOG
var phase_time := 0.0
var whips := 0
var pose := Pose.STEEL
var _pose_index := 0
var _pose_left := 0.0
var _since_open := INF
## False when he sets off with her against him: he only bumps her once she
## has been clear of him.
var _armed := true
var _spin_left := 0.0
var _steel := 0.0
## Arms: 0 = fists on the hips, 1 = up, biceps out ([left, right] in the picture).
var _arms: Array[float] = [0.0, 0.0]


func _ready() -> void:
	super()
	process_priority = 10 # after sprite_juice.gd: the arms are posed on top of the skeleton
	brain.charge_speed = JOG_SPEED
	band = Band.new()
	band.name = "MuscleBand"
	band.boss = self
	add_child(band)


func setup(player: CharacterBody2D, min_x: float, max_x: float) -> void:
	super(player, min_x, max_x)
	band.player = player
	band.watch_player()


# --- Rules --------------------------------------------------------------------

## Pure: the show after `round_whips` good whips in round 2.
static func show_for(round_whips: int) -> Array:
	return SHOWS[clampi(round_whips, 0, SHOWS.size() - 1)]


## Pure: does letting go now hurt him?
static func is_soft(p: Pose, since_open: float) -> bool:
	return p == Pose.OPEN or since_open <= OPEN_GRACE


## Pure: is she (centre `player_x`) against the part of him that bumps?
static func touches_middle(player_x: float, boss_x: float) -> bool:
	return absf(player_x - boss_x) < (HURT_WIDTH + Player.SIZE.x) / 2.0


## Can she grab his band?
func band_ready() -> bool:
	if brain.is_waiting() or brain.is_calm() or brain.state == Brain.State.HURT:
		return false
	return phase == Phase.SHOW or (phase == Phase.JOG and whips < ROUND_1_WHIPS)


## Round 2: the band is tied to his belt and does not snap by itself.
func needs_release() -> bool:
	return phase == Phase.SHOW


## Arms up: now!
func is_open() -> bool:
	return phase == Phase.SHOW and is_soft(pose, _since_open)


## The band reached him. `good` = snapped, or let go at the right moment.
func whip_hit(good := true) -> bool:
	if brain.is_calm() or brain.is_waiting():
		return false
	if phase == Phase.SHOW:
		_turn_handle_to_her()
	if not good:
		_steel_bounce()
		return false
	whips += 1
	# The brain counts to MAX_HITS; this fight has its own count.
	brain.hits = Brain.MAX_HITS - 1 if whips >= TOTAL_WHIPS else 0
	brain.state = Brain.State.DIZZY
	if phase == Phase.SHOW:
		_enter_phase(Phase.REEL)
		_spin_left = SPIN_TIME
		_sfx("whoosh", 0.8)
	else:
		_squash(Vector2(1.25, 0.8))
	return take_hit()


func _steel_bounce() -> void:
	Fx.sparkle(global_position + Vector2(0, -120), Color("#d8ecff"), 24)
	Fx.shake(5.0, 0.2)
	_squash(Vector2(1.08, 0.95))
	_sfx("bar_knock", 0.7)
	_sfx("boing", 0.8)


# --- Round by round -----------------------------------------------------------

func _physics_process(delta: float) -> void:
	phase_time += delta
	if brain.is_calm() or brain.is_waiting():
		pose = Pose.STEEL
		super(delta)
		return
	match phase:
		Phase.JOG:
			if band.state == Band.State.HELD:
				_strain(delta)
				return
			if whips >= ROUND_1_WHIPS and brain.state != Brain.State.HURT:
				brain.state = Brain.State.CHARGE # the walk animation
				_enter_phase(Phase.TO_CENTRE)
			super(delta)
			return
		Phase.TO_CENTRE:
			var centre := (brain.min_x + brain.max_x) / 2.0
			brain.facing = 1 if centre > brain.x else -1
			brain.x = move_toward(brain.x, centre, JOG_SPEED * delta)
			if is_equal_approx(brain.x, centre):
				_start_show()
		Phase.SHOW:
			# He holds his pose while the band flies: what she saw counts.
			if band.state != Band.State.WHIP:
				_tick_show(delta)
		Phase.REEL:
			if phase_time >= REEL_TIME:
				_start_show()
	global_position.x = brain.x
	_wobble_time += delta
	_check_player_contact()
	_update_sprite()
	_show_signal(delta)
	queue_redraw()


## Round 1, she pulls: he stops jogging, leans away and steps back, so the
## band stretches even when she is stuck against a wall.
func _strain(delta: float) -> void:
	brain.state = Brain.State.IDLE
	brain.next_attack = Brain.State.SCRATCH
	brain.time_left = Brain.IDLE_TIME
	if is_instance_valid(_player):
		brain.facing = -Brain.facing_towards(brain.x, _player.global_position.x, brain.min_x, brain.max_x)
		brain.x = clampf(brain.x + brain.facing * PULL_STEP_SPEED * delta, brain.min_x, brain.max_x)
		global_position.x = brain.x
	_wobble_time += delta
	_visual.position.x = 0.0
	_check_player_contact()
	_update_sprite()
	_show_signal(delta)
	queue_redraw()


func _enter_phase(p: Phase) -> void:
	phase = p
	phase_time = 0.0


func _start_show() -> void:
	brain.state = Brain.State.IDLE
	_enter_phase(Phase.SHOW)
	_turn_handle_to_her()
	_since_open = INF
	_pose_index = -1
	_next_pose()


## The handle hangs behind him: he turns so that it lies on her side.
func _turn_handle_to_her() -> void:
	if is_instance_valid(_player):
		brain.facing = -Brain.facing_towards(brain.x, _player.global_position.x, brain.min_x, brain.max_x)


func _next_pose() -> void:
	var show := show_for(whips - ROUND_1_WHIPS)
	_pose_index = (_pose_index + 1) % show.size()
	pose = show[_pose_index][0]
	_pose_left = show[_pose_index][1]
	if pose == Pose.OPEN:
		Fx.sparkle(global_position + Vector2(0, -ART_SIZE.y - 10), Color("#fff27a"), 24)
		_sfx("flex", 1.1)
	else:
		_sfx("tick", 0.6)


func _tick_show(delta: float) -> void:
	_since_open = 0.0 if pose == Pose.OPEN else _since_open + delta
	_pose_left -= delta
	if _pose_left <= 0.0:
		_next_pose()


func _handle(events: Array[StringName]) -> void:
	var rest: Array[StringName] = []
	for ev in events:
		match ev:
			Brain.EV_BONK:
				_shrug()
			Brain.EV_SCRATCH:
				pass # the red "!" bubble says it
			Brain.EV_CHARGE:
				_armed = false
				rest.append(ev)
			Brain.EV_ROAR_WAVE:
				_show_off()
			_:
				rest.append(ev)
	super(rest)


## Bumping into the wall: no dizzy, he just shrugs.
func _shrug() -> void:
	brain.state = Brain.State.IDLE
	brain.time_left = Brain.IDLE_TIME
	brain.next_attack = Brain.State.SCRATCH
	Fx.shake(4.0, 0.2)


## His "roar": a big flex with sparkles that gently pushes her back.
func _show_off() -> void:
	Fx.sparkle(global_position + Vector2(0, -ART_SIZE.y - 10), Color("#fff27a"), 30)
	Fx.shake(5.0, 0.4)
	_sfx("flex", 0.8)
	if is_instance_valid(_player):
		var push := Brain.roar_push(global_position.x, _player.global_position.x, ROAR_REACH * 0.5, ROAR_PUSH * 0.4)
		if push != Vector2.ZERO:
			_player.velocity = push
	roared.emit()


# --- Contact ------------------------------------------------------------------

## His head is a trampoline (never a hit); his belly only bumps her while he
## jogs, never just as he sets off with her against him.
func _check_player_contact() -> void:
	if brain.is_waiting() or brain.is_calm() or not is_instance_valid(_player):
		return
	var middle := touches_middle(_player.global_position.x, global_position.x)
	if not middle:
		_armed = true
	if not _hurtbox.get_overlapping_bodies().has(_player):
		return
	if _player.has_method(&"is_respawning") and _player.call(&"is_respawning"):
		return
	var feet_y := _player.global_position.y + Player.SIZE.y / 2.0
	if feet_y <= global_position.y - TOP_HEIGHT:
		if _player.velocity.y > 0.0:
			_bounce(_player)
	elif middle and _armed and phase == Phase.JOG and brain.state == Brain.State.CHARGE and _player.has_method(&"take_hit"):
		_player.call(&"take_hit", global_position)


# --- Looks --------------------------------------------------------------------

## No "roar" animation: its lunge lifts his feet off the sand. He shows his
## biceps instead (see _process).
func _update_sprite() -> void:
	_sprite.flip_h = brain.facing > 0
	var anim := Brain.animation_for(brain.state)
	if brain.is_calm() and not hugging:
		anim = &"dizzy"
	elif anim == &"roar" or brain.state == Brain.State.SCRATCH:
		anim = &"idle"
	if _sprite.animation != anim:
		_sprite.play(anim)
	_sprite.speed_scale = 1.8 if brain.state == Brain.State.CHARGE else 1.0


func _process(delta: float) -> void:
	_steel = move_toward(_steel, 1.0 if phase == Phase.SHOW and pose != Pose.OPEN else 0.0, delta * 6.0)
	if phase == Phase.SHOW and not brain.is_calm():
		_visual.modulate = OPEN_TINT.lerp(STEEL_TINT, _steel)
	if _spin_left > 0.0:
		_spin_left = maxf(_spin_left - delta, 0.0)
		_visual.scale.x = spin_scale(_spin_left)
	var up := arms_up(phase, pose, brain.state)
	for i in 2:
		_arms[i] = move_toward(_arms[i], up[i], delta * ARM_SPEED)
	_pose_skeleton()


## Pure: width of the drawing while he spins like a top (1 = facing us).
static func spin_scale(left: float) -> float:
	return cos(TAU * SPIN_TURNS * (1.0 - left / SPIN_TIME))


## Pure: which arms go up [left, right].
static func arms_up(ph: Phase, p: Pose, state: int) -> Array[float]:
	if ph == Phase.SHOW:
		match p:
			Pose.OPEN:
				return [1.0, 1.0]
			Pose.FEINT:
				return [1.0, 0.0]
	elif ph == Phase.JOG and state == Brain.State.ROAR:
		return [1.0, 1.0]
	return [0.0, 0.0]


func _rig() -> Node2D:
	var rig := _sprite.get_node_or_null(^"Rig") as Node2D
	return rig if rig != null and rig.visible else null


## On top of the skeleton's own motion: arms flipped up around the shoulders
## (the bent elbow stays outside: a real double biceps), and his whole upper
## body leans away from her pull while his feet stay planted.
func _pose_skeleton() -> void:
	var rig := _rig()
	if rig == null:
		return
	var pull := band.current_tension() if band != null else 0.0
	var lean := -9.0 * pull + sin(_wobble_time * 45.0) * 1.2 * pull * pull
	if phase == Phase.SHOW:
		lean *= 0.35
	var hip: Vector2 = HIP - (rig.get(&"_size") as Vector2) / 2.0
	var lean_xf := EnemyRig.joint(hip, [lean, 0.0, 0.0, 1.0, 1.0])
	for part: Dictionary in rig.get(&"_parts"):
		var role: StringName = part["role"]
		if role == &"leg":
			continue
		var node := part["node"] as Sprite2D
		var xf := node.transform
		if role == &"arm":
			var right: bool = part["phase"] == 1
			var k := smoothstep(0.0, 1.0, _arms[1 if right else 0])
			var turn := -55.0 * pull if right and phase == Phase.JOG else 0.0
			var at := Transform2D(0.0, part["at"])
			xf = xf * at.affine_inverse() * EnemyRig.joint(part["pivot"], [turn, 0.0, 0.0, 1.0, lerpf(1.0, -1.0, k)]) * at
		node.transform = lean_xf * xf


## Where the band is tied, on the drawing: his back fist, then his belt.
func tie_point() -> Vector2:
	var belt := phase != Phase.JOG or brain.is_calm()
	var at := PICTURE_BELT if belt else PICTURE_FIST
	var rig := _rig()
	if rig != null:
		for part: Dictionary in rig.get(&"_parts"):
			if part["role"] == (&"body" if belt else &"arm") and (belt or part["phase"] == 1):
				return (part["node"] as Sprite2D).global_transform * (at - (part["at"] as Vector2))
	var local := at - Vector2(428, 553) / 2.0
	if _sprite.flip_h:
		local.x = -local.x
	return _sprite.global_transform * (local + _sprite.offset)


## Half the length of the band around his belt (thin while he spins).
func belt_half_width() -> float:
	return 46.0 * absf(_visual.scale.x)


## The base draws the "!" bubble for a small boss: move it above his hair.
func _draw() -> void:
	draw_set_transform(Vector2(0, BODY_SIZE.y - ART_SIZE.y))
	super()
	draw_set_transform(Vector2.ZERO)
	if phase != Phase.SHOW or _steel < 0.5 or brain.is_calm():
		return
	# Steel: little glints running over his muscles.
	for i in 4:
		var life := fposmod(_wobble_time * 0.9 + i * 0.27, 1.0)
		var at: Vector2 = [Vector2(-62, -165), Vector2(38, -178), Vector2(70, -130), Vector2(-22, -120)][i]
		_glint(at, 22.0 * sin(life * PI))


func _glint(at: Vector2, r: float) -> void:
	if r < 2.0:
		return
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r * 0.18, -r * 0.18),
			at + Vector2(r, 0), at + Vector2(r * 0.18, r * 0.18), at + Vector2(0, r),
			at + Vector2(-r * 0.18, r * 0.18), at + Vector2(-r, 0), at + Vector2(-r * 0.18, -r * 0.18)]), Color.WHITE)
