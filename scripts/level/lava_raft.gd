extends "res://scripts/level/moving_cloud.gd"
## Lava raft: a flat slab of dark rock with glowing cracks that ferries the
## heroine across a lava pit. Child-proof (issue #79): it waits flush with its
## home bank, leaves only once she stands on it, and while it moves a low rock
## rim at both ends stops her from walking off into the lava (she can still
## jump). At the far bank it waits; once empty for `RETURN_DELAY` s it goes
## home again. `trip_between` places the trip. Origin at the middle of the top
## surface. Drawn in code.

## Ferry speed (px/s, mean over a one-way trip): brisk but gentle (#153).
const SPEED := 150.0
## Seconds the raft stays at the far bank, empty, before it goes home.
const RETURN_DELAY := 1.5
## An empty raft hurries home this many times faster.
const EMPTY_SPEED_SCALE := 3.0
## Height of the rock rim that holds her on board while it moves (px).
const RIM_HEIGHT := 44.0
const RIM_WIDTH := 10.0

var _glow_time := 0.0
## 0 = home bank, 1 = far bank.
var _progress := 0.0
var _target := 0.0
var _empty_for := 0.0
## She arrived on board: she must step off and on again before it leaves.
var _needs_new_boarding := false
var _rims: Array[CollisionShape2D] = []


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


## Pure: where the ferry heads next (0 = home, 1 = far bank), given where it
## is (`progress`), its current `target`, whether she stands on it, whether
## she must re-board first, and how long it has been empty.
static func next_target(progress: float, target: float, has_rider: bool, needs_new_boarding: bool, empty_for: float) -> float:
	if progress != target:
		return target # never turns around mid-lava
	if has_rider and not needs_new_boarding:
		return 1.0 - target
	if not has_rider and target == 1.0 and empty_for >= RETURN_DELAY:
		return 0.0
	return target


## Pure: `progress` moved toward `target` for `delta` s on a `distance` px trip
## (`speed_scale` > 1 when it hurries home empty).
static func step_progress(progress: float, target: float, distance: float, delta: float, speed_scale := 1.0) -> float:
	if distance <= 0.0:
		return target
	return move_toward(progress, target, SPEED * speed_scale * delta / distance)


## Pure: eased offset ratio (0..1) for a trip `progress` (0..1).
static func eased(progress: float) -> float:
	return 0.5 - 0.5 * cos(PI * progress)


## Pure: the rim holds her in only while the raft is under way.
static func rims_up(progress: float, target: float) -> bool:
	return progress != target


func _ready() -> void:
	super._ready()
	position = _origin
	for side in [-1.0, 1.0]:
		var rim := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(RIM_WIDTH, RIM_HEIGHT)
		rim.shape = shape
		rim.position = Vector2(side * (tiles * TILE / 2.0 - RIM_WIDTH / 2.0), -RIM_HEIGHT / 2.0)
		rim.disabled = true
		add_child(rim)
		_rims.append(rim)


## After a fall she finds every empty raft waiting at its home bank (the
## player may enter the tree after the raft, so connect lazily).
func _watch_respawns() -> void:
	for p in get_tree().get_nodes_in_group(&"player"):
		if p.has_signal(&"respawned") and not p.is_connected(&"respawned", _on_player_respawned):
			p.connect(&"respawned", _on_player_respawned)


func _on_player_respawned() -> void:
	if not has_rider():
		_progress = 0.0
		_target = 0.0
		_needs_new_boarding = false


func _physics_process(delta: float) -> void:
	_watch_respawns()
	var rider := has_rider()
	_empty_for = 0.0 if rider else _empty_for + delta
	if not rider:
		_needs_new_boarding = false
	var target := next_target(_progress, _target, rider, _needs_new_boarding, _empty_for)
	if target != _target:
		_target = target
		if rider:
			Fx.shake(3.0, 0.2)
			Fx.sparkle(global_position + Vector2(0, THICKNESS), Color("#ff9a2a"), 12)
	var was_moving := _progress != _target
	var scale := EMPTY_SPEED_SCALE if not rider and _target == 0.0 else 1.0
	_progress = step_progress(_progress, _target, absf(travel.x) + absf(travel.y), delta, scale)
	if was_moving and _progress == _target and rider:
		_needs_new_boarding = true
	position = _origin + travel * eased(_progress)
	var up := rims_up(_progress, _target)
	for rim in _rims:
		if rim.disabled == up:
			rim.set_deferred(&"disabled", not up)


## True while the heroine stands fully on the raft (geometric, so it still
## counts while she pushes against a rim).
func has_rider() -> bool:
	var half := tiles * TILE / 2.0
	for p in get_tree().get_nodes_in_group(&"player"):
		var body := p as CharacterBody2D
		if body == null or not body.is_on_floor():
			continue
		var size: Vector2 = body.get(&"SIZE")
		var feet := body.global_position + Vector2(0, size.y / 2.0)
		if stands_on(feet, size.x / 2.0, global_position, half):
			return true
	return false


## Pure: feet at `feet` (half-width `feet_half`) rest fully on a top surface
## centred at `top` with half-width `half`, between the rims (so a rim that
## rises never pushes her off).
static func stands_on(feet: Vector2, feet_half: float, top: Vector2, half: float) -> bool:
	return absf(feet.y - top.y) <= 8.0 and absf(feet.x - top.x) <= half - RIM_WIDTH - feet_half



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
	# Rock rim at both ends while under way.
	if rims_up(_progress, _target):
		for side in [-1.0, 1.0]:
			var rx: float = side * (half - RIM_WIDTH / 2.0)
			var rim := Rect2(rx - RIM_WIDTH / 2.0 - 2.0, -RIM_HEIGHT + 6.0, RIM_WIDTH + 4.0, RIM_HEIGHT - 6.0)
			draw_rect(rim, Color("#5d4545"))
			draw_rect(rim, ink, false, 3.0)
