extends "res://scripts/level/moving_cloud.gd"
## Lava raft: a flat slab of dark rock with glowing cracks that drifts on the
## lava (same back-and-forth trip as the moving cloud, so it carries the
## heroine). Start and end of the trip touch the banks (see `trip_between`).
## Origin at the middle of the top surface. Drawn in code.

## Default drifting speed (px/s, mean over a trip).
const SPEED := 90.0

var _glow_time := 0.0


## Pure: seconds of a round trip for a one-way `distance` (px) at a mean
## `speed` (px/s).
static func period_for_speed(distance: float, speed := SPEED) -> float:
	return 2.0 * distance / speed


## Pure: [origin x of the centre, travel in px] of a raft of `raft_tiles`
## tiles that starts flush with the bank ending at `left_edge_x` and ends
## flush with the bank starting at `right_edge_x`.
static func trip_between(left_edge_x: float, right_edge_x: float, raft_tiles: int) -> Vector2:
	var width := raft_tiles * TILE
	return Vector2(left_edge_x + width / 2.0, right_edge_x - left_edge_x - width)


func _process(delta: float) -> void:
	_glow_time += delta
	queue_redraw()


func _draw() -> void:
	var half := tiles * TILE / 2.0
	var ink := Color("#1d1210")
	# Hot glow bleeding under the slab.
	draw_rect(Rect2(-half + 8.0, THICKNESS - 6.0, half * 2.0 - 16.0, 10.0), Color("#ff6a1f", 0.55))
	var body := PackedVector2Array([
		Vector2(-half, 0), Vector2(half, 0), Vector2(half - 6.0, THICKNESS - 6.0),
		Vector2(half - 22.0, THICKNESS), Vector2(-half + 22.0, THICKNESS), Vector2(-half + 6.0, THICKNESS - 6.0)])
	draw_colored_polygon(body, Color("#3a2a2a"))
	draw_rect(Rect2(-half, 0.0, half * 2.0, 7.0), Color("#5d4545"))
	draw_polyline(PackedVector2Array([body[0], body[1], body[2], body[3], body[4], body[5], body[0]]), ink, 4.0, true)
	# Glowing cracks, breathing slowly.
	var glow := 0.75 + 0.25 * sin(_glow_time * 2.5)
	var crack := Color("#ff9a2a", glow)
	var n := tiles
	for i in n:
		var x := -half + (i + 0.5) * TILE
		draw_polyline(PackedVector2Array([Vector2(x - 18.0, 8.0), Vector2(x - 4.0, 14.0),
				Vector2(x + 2.0, 20.0), Vector2(x + 16.0, 24.0)]), crack, 3.0, true)
		draw_polyline(PackedVector2Array([Vector2(x - 4.0, 14.0), Vector2(x - 8.0, 24.0)]), crack, 2.0, true)
