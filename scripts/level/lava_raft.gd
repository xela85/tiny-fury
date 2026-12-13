extends "res://scripts/level/moving_cloud.gd"
## Rock raft drifting on a lava river (Volcan signature mechanic): a flat
## slab of cooled rock that glides back and forth between two banks, flush
## with the ground so she simply walks on and off. Same motion as the moving
## cloud (eased round trip, she rides along). With `wait_for_rider` (default)
## it waits at its start bank until she stands on it, carries her across,
## then comes back by itself and waits again: never a lava gap to wait out.
## Drawn in code.

@export var wait_for_rider := true

const ROCK := Color("#5a3a2e")
const ROCK_LIGHT := Color("#8a5a44")
const INK := Color("#2b1a12")
const GLOW := Color("#ffb347")

var _glow_time := 0.0
var _cycle := 0.0


## Pure: the horizontal speed (px/s) at the middle of the trip, the fastest
## moment of the eased round trip (to keep rafts calm for a child).
static func top_speed(trip_x: float, round_trip: float) -> float:
	return PI * absf(trip_x) / round_trip


## Pure: next time inside the round trip. A waiting raft stays at 0 (its
## start bank) until someone rides it; a started trip always finishes.
static func next_cycle(cycle: float, delta: float, round_trip: float, has_rider: bool) -> float:
	if cycle <= 0.0 and not has_rider:
		return 0.0
	var next := cycle + delta
	return 0.0 if next >= round_trip else next


func _physics_process(delta: float) -> void:
	if not wait_for_rider:
		super(delta)
		return
	_cycle = next_cycle(_cycle, delta, period, _has_rider())
	position = _origin + offset_at(_cycle, travel, period)


## The heroine is standing on the slab.
func _has_rider() -> bool:
	var half := tiles * TILE / 2.0 + 8.0
	for body in get_tree().get_nodes_in_group(&"player"):
		var b := body as CharacterBody2D
		if b == null or not b.is_on_floor():
			continue
		var local := b.global_position - global_position
		if absf(local.x) <= half and local.y > -100.0 and local.y < -20.0:
			return true
	return false


func _process(delta: float) -> void:
	_glow_time += delta
	queue_redraw()


func _draw() -> void:
	var half := tiles * TILE / 2.0
	var bob := 2.0 * sin(_glow_time * 2.5)
	# Lava glow licking the sides.
	draw_rect(Rect2(-half - 6, 18 + bob, tiles * TILE + 12, 18), Color(1.0, 0.55, 0.15, 0.55))
	var slab := PackedVector2Array([
		Vector2(-half, 0), Vector2(half, 0), Vector2(half - 10, 30 + bob),
		Vector2(-half + 10, 30 + bob)])
	draw_colored_polygon(slab, ROCK)
	draw_rect(Rect2(-half + 4, 2, tiles * TILE - 8, 8), ROCK_LIGHT)
	slab.append(slab[0])
	draw_polyline(slab, INK, 4.0, true)
	# Glowing cracks so it reads as warm rock, not ground.
	for i in tiles:
		var x := -half + (i + 0.5) * TILE
		var a := 0.6 + 0.4 * sin(_glow_time * 3.0 + i)
		draw_line(Vector2(x - 12, 14), Vector2(x + 4, 22 + bob), Color(GLOW, a), 3.0, true)
