extends Node
## Platformer camera: vertically it follows the floor she stands on, not the
## height of a jump. A jump leaves the camera still; it only moves when she
## lands on another floor, or when she goes too high or too low on screen
## (beanstalk, wind, vertical levels, long falls). The Camera2D is a child of
## the player, so the anchor only shifts its local `position.y`.

const LOOK_AHEAD_Y := -40.0
## Free room above / below the floor level, as a share of the view height.
const ABOVE_SHARE := 0.30
const BELOW_SHARE := 0.22

var level: Node2D
var _anchor_y := 0.0
var _has_anchor := false


## Pure: the floor level (world y of her body) the camera must keep, given
## the current one, her body's `y`, whether she stands on a floor and the
## view height. She stays within the free room of that level.
static func next_anchor(anchor_y: float, body_y: float, on_floor: bool, view_h: float) -> float:
	if on_floor:
		return body_y
	var above := view_h * ABOVE_SHARE
	var below := view_h * BELOW_SHARE
	return clampf(anchor_y, body_y - below, body_y + above)


func _ready() -> void:
	level = get_parent() as Node2D
	# Before the player and her camera, so the camera reads this tick's shift.
	process_physics_priority = -10


func _physics_process(_delta: float) -> void:
	var player: Node2D = level.get(&"player")
	var camera: Camera2D = level.get(&"camera")
	if player == null or camera == null:
		return
	var view_h: float = level.get_viewport_rect().size.y / camera.zoom.y
	var on_floor: bool = player.is_on_floor() if player is CharacterBody2D else true
	if not _has_anchor:
		_anchor_y = player.global_position.y
		_has_anchor = true
	_anchor_y = next_anchor(_anchor_y, player.global_position.y, on_floor, view_h)
	camera.position.y = LOOK_AHEAD_Y + (_anchor_y - player.global_position.y)
