extends RefCounted
## Sonic scream of the heroine (issue #11). Pure logic, no nodes: unit-testable.
## POWER (X) shouts a shockwave in front of her: for ACTIVE_TIME seconds every
## enemy inside the wave is pushed back then popped. She can scream again
## COOLDOWN seconds after the start of the previous scream.

## How far the wave reaches in front of her (px).
const RANGE := 220.0
## The wave starts this close to her mouth and grows to RANGE.
const START_REACH := 60.0
## Half height of the wave (px), centred on her body: generous for a child.
const HALF_HEIGHT := 100.0
## Enemies just behind her (overlapping her back) are still hit.
const BACK_MARGIN := 30.0
## The wave hits for this long (s).
const ACTIVE_TIME := 0.25
## Minimum time between two screams (s), counted from the start of one.
const COOLDOWN := 0.6
## Knockback given to the enemies hit (px/s), before they pop.
const PUSH_STRENGTH := 600.0

var cooldown_left := 0.0
var active_left := 0.0
## 1.0 normally; the "giant scream" reward makes it reach further.
var range_mult := 1.0


## Starts a scream if the cooldown allows it. Returns true if it started.
func start() -> bool:
	if not can_scream(cooldown_left):
		return false
	cooldown_left = COOLDOWN
	active_left = ACTIVE_TIME
	return true


func is_active() -> bool:
	return active_left > 0.0


## Advances the timers by `delta` seconds.
func tick(delta: float) -> void:
	cooldown_left = tick_timer(cooldown_left, delta)
	active_left = tick_timer(active_left, delta)


## How far the wave reaches right now (px).
func reach() -> float:
	return wave_reach(ACTIVE_TIME - active_left) * range_mult


func reset() -> void:
	cooldown_left = 0.0
	active_left = 0.0


## Pure: may she scream with `cooldown_left` seconds of cooldown remaining?
static func can_scream(left: float) -> bool:
	return left <= 0.0


## Pure: a countdown timer after `delta` seconds (never below 0).
static func tick_timer(left: float, delta: float) -> float:
	return maxf(left - delta, 0.0)


## Pure: reach of the wave `elapsed` seconds after the scream (eases out from
## START_REACH to RANGE over ACTIVE_TIME, then stays at RANGE).
static func wave_reach(elapsed: float) -> float:
	var t := clampf(elapsed / ACTIVE_TIME, 0.0, 1.0)
	return lerpf(START_REACH, RANGE, 1.0 - (1.0 - t) * (1.0 - t))


## Pure: is `target` inside a wave shouted from `origin` towards `facing`
## (1 = right, -1 = left) that currently reaches `reach` px?
static func in_wave(origin: Vector2, facing: int, target: Vector2, reach := RANGE) -> bool:
	var ahead := (target.x - origin.x) * (1.0 if facing >= 0 else -1.0)
	return ahead >= -BACK_MARGIN and ahead <= reach \
		and absf(target.y - origin.y) <= HALF_HEIGHT
