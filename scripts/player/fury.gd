extends RefCounted
## Fury meter of the heroine. Pure logic, no nodes: unit-testable.
## Fills from 0 to 100 (bolts, popped enemies, getting hit). Once full, the
## power button starts a SUPER FURY: a few seconds of invincibility and speed.
## While super furious the meter drains with the timer and gains are ignored.

const MAX := 100
## Gains per event (issue #10).
const GAIN_BOLT := 20
const GAIN_ENEMY_POPPED := 10
const GAIN_HIT := 15
const SUPER_TIME := 6.0
const SUPER_SPEED_MULTIPLIER := 1.3

var value := 0
## 1.0 normally; the "fast fury" reward fills the meter faster.
var gain_mult := 1.0
var super_left := 0.0


## Adds `amount` fury (ignored during super fury). Returns the amount gained.
func add(amount: int) -> int:
	if is_super():
		return 0
	var before := value
	value = filled(value, roundi(amount * gain_mult))
	return value - before


func is_full() -> bool:
	return value >= MAX


func is_super() -> bool:
	return super_left > 0.0


func can_activate() -> bool:
	return is_full() and not is_super()


## Starts the super fury if the meter is full. Empties the meter.
func activate() -> bool:
	if not can_activate():
		return false
	value = 0
	super_left = SUPER_TIME
	return true


## Cuts the super fury short: at most `seconds` are left (a gate just burst).
func shorten(seconds: float) -> void:
	if is_super():
		super_left = minf(super_left, seconds)


## Advances the super fury timer. Returns true on the frame it ends.
func tick(delta: float) -> bool:
	if not is_super():
		return false
	super_left = maxf(super_left - delta, 0.0)
	return super_left <= 0.0


## 0..1 shown by the HUD gauge: the meter, or the draining super timer.
func display_ratio() -> float:
	return gauge_ratio(value, super_left)


func speed_multiplier() -> float:
	return speed_multiplier_for(is_super())


## Pure: meter after gaining `amount`, clamped to 0..MAX.
static func filled(current: int, amount: int) -> int:
	return clampi(current + amount, 0, MAX)


## Pure: gauge fill ratio. During super fury it shows the time left.
static func gauge_ratio(meter: int, super_time_left: float) -> float:
	if super_time_left > 0.0:
		return clampf(super_time_left / SUPER_TIME, 0.0, 1.0)
	return clampf(float(meter) / MAX, 0.0, 1.0)


## Pure: run speed multiplier.
static func speed_multiplier_for(super_active: bool) -> float:
	return SUPER_SPEED_MULTIPLIER if super_active else 1.0
