extends "res://tests/test_case.gd"

const Actions := preload("res://scripts/autoload/input_setup.gd")


func test_all_actions_registered() -> void:
	Actions.register_actions()
	for action in [Actions.MOVE_LEFT, Actions.MOVE_RIGHT, Actions.MOVE_UP, Actions.MOVE_DOWN,
			Actions.JUMP, Actions.POWER, Actions.RAGE, Actions.PAUSE]:
		assert_true(InputMap.has_action(action), "missing action %s" % action)


func test_every_action_has_a_gamepad_binding() -> void:
	Actions.register_actions()
	for action in [Actions.MOVE_LEFT, Actions.MOVE_RIGHT, Actions.JUMP, Actions.POWER, Actions.RAGE, Actions.PAUSE]:
		var has_pad := false
		for ev in InputMap.action_get_events(action):
			if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
				has_pad = true
		assert_true(has_pad, "no gamepad binding for %s" % action)


func test_register_is_idempotent() -> void:
	Actions.register_actions()
	var count := InputMap.action_get_events(Actions.JUMP).size()
	Actions.register_actions()
	assert_eq(InputMap.action_get_events(Actions.JUMP).size(), count, "duplicate events:")
