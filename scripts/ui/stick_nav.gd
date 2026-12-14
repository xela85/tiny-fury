extends RefCounted
## Turns the analog stick into clean menu steps (pure logic, no Node).
## - Hysteresis: a step fires once the stick passes PRESS, and the stick must
##   come back under RELEASE before it can fire again.
## - Holding the stick repeats slowly (REPEAT_DELAY, then every REPEAT_RATE).
## - Bounce guard: when the stick springs back to the centre it can overshoot to
##   the opposite side; a push the other way right after a release is ignored
##   for BOUNCE_TIME seconds.
## Only the dominant axis counts, so a diagonal never moves twice.

const PRESS := 0.6
const RELEASE := 0.35
const REPEAT_DELAY := 0.55
const REPEAT_RATE := 0.3
const BOUNCE_TIME := 0.25

## Direction currently held (one axis only), ZERO when centred.
var held := Vector2i.ZERO
var _next_repeat := 0.0
var _released_dir := Vector2i.ZERO
var _released_at := -1000.0


## Feeds the current stick position at time `now` (seconds). Returns the step
## to take this frame (e.g. Vector2i.DOWN), or Vector2i.ZERO for none.
func feed(stick: Vector2, now: float) -> Vector2i:
	if held != Vector2i.ZERO:
		var along := stick.x * held.x + stick.y * held.y
		if along >= RELEASE:
			if now >= _next_repeat:
				_next_repeat = now + REPEAT_RATE
				return held
			return Vector2i.ZERO
		_released_dir = held
		_released_at = now
		held = Vector2i.ZERO
	var dir := direction_of(stick, PRESS)
	if dir == Vector2i.ZERO:
		return Vector2i.ZERO
	if dir == -_released_dir and now - _released_at < BOUNCE_TIME:
		return Vector2i.ZERO
	held = dir
	_next_repeat = now + REPEAT_DELAY
	return dir


## Pure: the dominant direction of `stick` if it is pushed past `threshold`.
static func direction_of(stick: Vector2, threshold: float) -> Vector2i:
	if absf(stick.x) >= absf(stick.y):
		if absf(stick.x) >= threshold:
			return Vector2i(int(signf(stick.x)), 0)
	elif absf(stick.y) >= threshold:
		return Vector2i(0, int(signf(stick.y)))
	return Vector2i.ZERO
