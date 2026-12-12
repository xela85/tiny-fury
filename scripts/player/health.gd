extends RefCounted
## Heart counter of the heroine. Pure logic, no nodes: unit-testable.
## She can lose hearts but never the game: at 0 hearts the player respawns
## with full hearts (see player.gd).

const MAX_HEARTS := 3
const INVINCIBILITY_TIME := 1.5
## Blink period while invincible (one visible/hidden cycle = 2 * BLINK_STEP).
const BLINK_STEP := 0.08

var max_hearts := MAX_HEARTS
var current := MAX_HEARTS
var invincible_left := 0.0


func _init(hearts := MAX_HEARTS) -> void:
	max_hearts = maxi(hearts, 1)
	current = max_hearts


## Removes `amount` hearts unless invincible. Starts the invincibility window.
## Returns true if the hit landed.
func hit(amount := 1) -> bool:
	if not can_be_hit():
		return false
	current = damaged(current, amount)
	invincible_left = INVINCIBILITY_TIME
	return true


func can_be_hit() -> bool:
	return current > 0 and invincible_left <= 0.0


func is_dead() -> bool:
	return current <= 0


func is_invincible() -> bool:
	return invincible_left > 0.0


func tick(delta: float) -> void:
	invincible_left = maxf(invincible_left - delta, 0.0)


## Back to full hearts (respawn). `invincible_for` gives a grace period.
func refill(invincible_for := 0.0) -> void:
	current = max_hearts
	invincible_left = maxf(invincible_for, 0.0)


## Pure: hearts left after a hit, never below 0.
static func damaged(hearts: int, amount: int) -> int:
	return maxi(hearts - maxi(amount, 0), 0)


## Pure: is the heroine drawn this frame while `invincible_left` remains?
static func blink_visible(invincible_left_time: float) -> bool:
	if invincible_left_time <= 0.0:
		return true
	return int(invincible_left_time / BLINK_STEP) % 2 == 0
