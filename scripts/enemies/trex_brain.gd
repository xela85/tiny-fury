extends RefCounted
## T-Rex boss "le T-Rex grognon qui a perdu son doudou" (issue #14).
## Pure state machine, no nodes: unit-testable. boss_base.gd shows it.
##
## Loop: IDLE -> SCRATCH (1 s of scratching the ground, the warning) ->
## CHARGE (slow run towards the heroine until he bonks into the arena wall)
## -> DIZZY (4.5 s, the only time he can be hit) -> IDLE -> ROAR (a wave that
## only pushes her back) -> IDLE -> SCRATCH... The fight starts with a roar.
## A hit (jump on his head or sonic scream while he is dizzy) -> HURT; after
## MAX_HITS hits he is CALM: the doudou falls from the sky and he hugs it.

enum State { WAITING, IDLE, SCRATCH, CHARGE, DIZZY, HURT, ROAR, CALM }

## What happened during a `tick()` (for sounds / FX).
const EV_SCRATCH := &"scratch"
const EV_CHARGE := &"charge"
const EV_BONK := &"bonk"
const EV_ROAR := &"roar"
const EV_ROAR_WAVE := &"roar_wave"
const EV_RECOVERED := &"recovered"

const MAX_HITS := 3
const IDLE_TIME := 1.2
## The warning before a charge: he scratches the ground, steam puffs.
const SCRATCH_TIME := 1.0
## Slower than the heroine (420 px/s): she can always run away or jump.
const CHARGE_SPEED := 330.0
## Safety: a charge never lasts longer than this (s).
const CHARGE_MAX_TIME := 8.0
const DIZZY_TIME := 4.5
## Flashing after a hit: he cannot be hit again during it.
const HURT_TIME := 0.9
## Roar: mouth opens, the wave leaves after ROAR_WAVE_AT s (1 s of warning,
## issue #81).
const ROAR_TIME := 1.8
const ROAR_WAVE_AT := 1.0

var state := State.WAITING
var time_left := 0.0
var hits := 0
## 1 = facing right, -1 = facing left (the sprite looks left by default).
var facing := -1
## Feet position (x) and the limits of his run (px).
var x := 0.0
var min_x := 0.0
var max_x := 0.0
## The attack after the next IDLE: SCRATCH (-> charge) or ROAR.
var next_attack := State.SCRATCH
## Charge speed (px/s): bosses with their own mechanic may change it.
var charge_speed := CHARGE_SPEED
var _roar_waved := false


func _init(start_x := 0.0, left := -INF, right := INF) -> void:
	x = start_x
	min_x = left
	max_x = right


## The heroine entered the arena: an intro roar, then the loop.
func start() -> Array[StringName]:
	if state != State.WAITING:
		return []
	return _enter(State.ROAR)


func is_waiting() -> bool:
	return state == State.WAITING


## Can she hit him now? Only while dizzy.
func is_vulnerable() -> bool:
	return state == State.DIZZY


## Does touching him (not on his head) hurt her? Never while dizzy, hurt or calm.
func is_dangerous() -> bool:
	return is_dangerous_state(state)


func is_calm() -> bool:
	return state == State.CALM


## Knocked silly by the level itself (a boulder, a wave...): dizzy at once.
## Only while he is on the move (idle, scratching, charging). True if it worked.
func stun(seconds := DIZZY_TIME) -> bool:
	if state not in [State.IDLE, State.SCRATCH, State.CHARGE]:
		return false
	_enter(State.DIZZY)
	time_left = seconds
	return true


## Hit by a stomp or a scream. Returns true if it counted (only while dizzy).
func hit() -> bool:
	if not is_vulnerable():
		return false
	hits += 1
	if hits >= MAX_HITS:
		_enter(State.CALM)
	else:
		_enter(State.HURT)
	return true


## Advances `delta` seconds; `player_x` is where the heroine is (he turns to
## face her before an attack). Returns the events of this tick.
func tick(delta: float, player_x: float) -> Array[StringName]:
	var events: Array[StringName] = []
	match state:
		State.WAITING, State.CALM:
			return events
		State.CHARGE:
			x += facing * charge_speed * delta
			time_left -= delta
			if x <= min_x or x >= max_x or time_left <= 0.0:
				x = clampf(x, min_x, max_x)
				events.append(EV_BONK)
				events.append_array(_enter(State.DIZZY))
			return events
		State.ROAR:
			time_left -= delta
			if not _roar_waved and time_left <= ROAR_TIME - ROAR_WAVE_AT:
				_roar_waved = true
				events.append(EV_ROAR_WAVE)
			if time_left <= 0.0:
				next_attack = State.SCRATCH
				events.append_array(_enter(State.IDLE))
			return events
	time_left -= delta
	if time_left > 0.0:
		return events
	match state:
		State.IDLE:
			facing = facing_towards(x, player_x, min_x, max_x)
			events.append_array(_enter(next_attack))
		State.SCRATCH:
			events.append_array(_enter(State.CHARGE))
		State.DIZZY, State.HURT:
			next_attack = State.ROAR
			events.append(EV_RECOVERED)
			events.append_array(_enter(State.IDLE))
	return events


func _enter(new_state: State) -> Array[StringName]:
	state = new_state
	time_left = state_duration(new_state)
	match new_state:
		State.SCRATCH:
			return [EV_SCRATCH]
		State.CHARGE:
			return [EV_CHARGE]
		State.ROAR:
			_roar_waved = false
			return [EV_ROAR]
	return []


## Pure: how long each state lasts (0 = until something happens).
static func state_duration(s: State) -> float:
	match s:
		State.IDLE:
			return IDLE_TIME
		State.SCRATCH:
			return SCRATCH_TIME
		State.CHARGE:
			return CHARGE_MAX_TIME
		State.DIZZY:
			return DIZZY_TIME
		State.HURT:
			return HURT_TIME
		State.ROAR:
			return ROAR_TIME
	return 0.0


static func is_dangerous_state(s: State) -> bool:
	return s in [State.IDLE, State.SCRATCH, State.CHARGE, State.ROAR]


## Pure: which way to face to look at the heroine. If she is right on top of
## him, he faces the side with the most room (so a charge is never 0 px).
static func facing_towards(from_x: float, target_x: float, left: float, right: float) -> int:
	if absf(target_x - from_x) < 1.0:
		return 1 if right - from_x > from_x - left else -1
	return 1 if target_x > from_x else -1


## Pure: animation name for a state (see trex_frames.tres).
static func animation_for(s: State) -> StringName:
	match s:
		State.SCRATCH, State.CHARGE:
			return &"walk"
		State.ROAR:
			return &"roar"
		State.DIZZY, State.HURT:
			return &"dizzy"
		State.CALM:
			return &"hug"
	return &"idle"


## Pure: velocity given to the heroine by the roar wave: away from him, with
## a small hop. Zero if she is farther than `reach` px. Never hurts.
static func roar_push(boss_x: float, player_x: float, reach: float, strength: float) -> Vector2:
	var dx := player_x - boss_x
	if absf(dx) > reach:
		return Vector2.ZERO
	var side := signf(dx) if dx != 0.0 else 1.0
	return Vector2(side * strength, -strength * 0.6)
