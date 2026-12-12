class_name StarHat
extends Node2D
## Party hat the heroine wins by collecting stars. Drawn in code (no asset),
## child of the player's Visual so it squashes and flips with her.

## Stars needed in a level to win the hat (about half of a jungle level).
const STARS_NEEDED := 15 ## = the first reward of GameProgress.REWARDS
const HEIGHT := 56.0
const HALF_WIDTH := 28.0
const BODY := Color("#ff5fa2")
const STRIPE := Color("#ffd93b")
const OUTLINE := Color("#7a1f55")

var _wobble := 0.0


## Pure: true once enough stars were collected.
static func is_unlocked(star_count: int) -> bool:
	return star_count >= STARS_NEEDED


## Pure: stars still missing (0 when unlocked), for tests / HUD hints.
static func stars_missing(star_count: int) -> int:
	return maxi(STARS_NEEDED - star_count, 0)


func _process(delta: float) -> void:
	_wobble += delta
	rotation = sin(_wobble * 6.0) * 0.06


func _draw() -> void:
	var tip := Vector2(0, -HEIGHT)
	var left := Vector2(-HALF_WIDTH, 0)
	var right := Vector2(HALF_WIDTH, 0)
	draw_colored_polygon(PackedVector2Array([left, tip, right]), BODY)
	draw_colored_polygon(PackedVector2Array([
		left.lerp(tip, 0.35), left.lerp(tip, 0.55),
		right.lerp(tip, 0.55), right.lerp(tip, 0.35)]), STRIPE)
	draw_polyline(PackedVector2Array([left, tip, right, left]), OUTLINE, 4.0)
	draw_circle(tip, 9.0, STRIPE)
	draw_arc(tip, 9.0, 0.0, TAU, 16, OUTLINE, 3.0)
