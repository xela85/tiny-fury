extends "res://tests/test_case.gd"
## Menu stick navigation: one step per push, slow repeat, no bounce.

const StickNav := preload("res://scripts/ui/stick_nav.gd")
const Actions := preload("res://scripts/autoload/input_setup.gd")


func _steps(nav: StickNav, samples: Array, dt := 0.016) -> Array:
	var out := []
	var t := 0.0
	for v: Vector2 in samples:
		t += dt
		var s := nav.feed(v, t)
		if s != Vector2i.ZERO:
			out.append(s)
	return out


func test_small_tilt_does_nothing() -> void:
	var nav := StickNav.new()
	assert_eq(_steps(nav, [Vector2(0, 0.3), Vector2(0, 0.5), Vector2(0.4, 0)]).size(), 0, "dead zone:")


func test_one_push_is_one_step() -> void:
	var nav := StickNav.new()
	var samples := [Vector2(0, 0.7), Vector2(0, 1.0), Vector2(0, 0.5), Vector2(0, 0.9), Vector2.ZERO]
	assert_eq(_steps(nav, samples), [Vector2i.DOWN], "steps:")


func test_spring_back_overshoot_is_not_a_step() -> void:
	var nav := StickNav.new()
	var samples := [Vector2(1, 0), Vector2(0.2, 0), Vector2(-0.8, 0), Vector2(-0.3, 0), Vector2.ZERO]
	assert_eq(_steps(nav, samples), [Vector2i.RIGHT], "steps:")


func test_new_push_after_returning_to_centre() -> void:
	var nav := StickNav.new()
	assert_eq(nav.feed(Vector2(1, 0), 0.0), Vector2i.RIGHT, "first:")
	assert_eq(nav.feed(Vector2.ZERO, 0.1), Vector2i.ZERO, "centre:")
	assert_eq(nav.feed(Vector2(1, 0), 0.2), Vector2i.RIGHT, "same way again:")
	assert_eq(nav.feed(Vector2.ZERO, 0.3), Vector2i.ZERO, "centre:")
	assert_eq(nav.feed(Vector2(-1, 0), 0.7), Vector2i.LEFT, "other way, later:")


func test_holding_repeats_slowly() -> void:
	var nav := StickNav.new()
	var samples := []
	for i in 60:  # one second held down
		samples.append(Vector2(0, 1))
	assert_eq(_steps(nav, samples).size(), 3, "first step + two slow repeats in 1 s:")


func test_diagonal_moves_one_axis_only() -> void:
	var nav := StickNav.new()
	assert_eq(nav.feed(Vector2(0.7, 0.9), 0.0), Vector2i.DOWN, "dominant axis:")
	assert_eq(nav.feed(Vector2(0.9, 0.7), 0.05), Vector2i.ZERO, "still held:")


func test_ui_action_for() -> void:
	assert_eq(Actions.ui_action_for(Vector2i.LEFT), Actions.UI_LEFT, "left:")
	assert_eq(Actions.ui_action_for(Vector2i.RIGHT), Actions.UI_RIGHT, "right:")
	assert_eq(Actions.ui_action_for(Vector2i.UP), Actions.UI_UP, "up:")
	assert_eq(Actions.ui_action_for(Vector2i.DOWN), Actions.UI_DOWN, "down:")


func test_ui_actions_have_no_raw_stick() -> void:
	Actions.register_actions()
	for action in [Actions.UI_UP, Actions.UI_DOWN, Actions.UI_LEFT, Actions.UI_RIGHT]:
		for ev in InputMap.action_get_events(action):
			assert_false(ev is InputEventJoypadMotion, "raw stick on %s" % action)
