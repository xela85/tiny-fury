extends "res://tests/test_case.gd"
## Non-regression (2026-12-17): the camera must not follow the height of a jump,
## only the floor she lands on, and must still follow a long climb or fall.

const CameraAnchor := preload("res://scripts/level/camera_anchor.gd")
const Player := preload("res://scripts/player/player.gd")

const VIEW_H := 1080.0
const JUMP_PX := Player.JUMP_VELOCITY * Player.JUMP_VELOCITY / (2.0 * Player.GRAVITY)


func test_a_full_jump_does_not_move_the_anchor() -> void:
	var anchor := 500.0
	for h in range(0, int(JUMP_PX) + 1, 10):
		anchor = CameraAnchor.next_anchor(anchor, 500.0 - h, false, VIEW_H)
		assert_eq(anchor, 500.0, "anchor stays at the floor at jump height %d" % h)


func test_landing_on_a_higher_floor_moves_the_anchor() -> void:
	assert_eq(CameraAnchor.next_anchor(500.0, 300.0, true, VIEW_H), 300.0)


func test_long_climb_is_followed() -> void:
	var anchor := 500.0
	var y := 500.0
	for i in 200:
		y -= 10.0
		anchor = CameraAnchor.next_anchor(anchor, y, false, VIEW_H)
	assert_true(y - anchor >= -VIEW_H * 0.3 - 0.01, "she stays near the anchor while climbing")
	assert_true(anchor < 500.0 - 1000.0, "anchor followed the climb")


func test_long_fall_is_followed() -> void:
	var anchor := 500.0
	var y := 500.0
	for i in 200:
		y += 15.0
		anchor = CameraAnchor.next_anchor(anchor, y, false, VIEW_H)
	assert_true(anchor - y >= -VIEW_H * 0.22 - 0.01, "she never falls out of the free room")


func test_heroine_stays_visible_at_the_edge_of_the_free_room() -> void:
	# Camera centre = anchor - 40; head 110 above the body.
	var head_offset := VIEW_H * CameraAnchor.ABOVE_SHARE + 110.0
	assert_true(head_offset < VIEW_H / 2.0 + 40.0, "head on screen at the top of the free room")
