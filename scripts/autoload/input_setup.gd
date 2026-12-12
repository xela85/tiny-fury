extends Node
## Registers every input action at startup so keyboard AND gamepad work
## without hand-editing project.godot. Add new actions here.

const ALL_DEVICES := -1
const DEADZONE := 0.25

## Action names used across the game. Gameplay code must use these constants.
const MOVE_LEFT := &"move_left"
const MOVE_RIGHT := &"move_right"
const MOVE_UP := &"move_up"
const MOVE_DOWN := &"move_down"
const JUMP := &"jump"
const POWER := &"power"
const PAUSE := &"pause"


func _ready() -> void:
	register_actions()


static func register_actions() -> void:
	_add_action(MOVE_LEFT, [
		_key(KEY_LEFT), _key(KEY_A),
		_joy_axis(JOY_AXIS_LEFT_X, -1.0), _joy_button(JOY_BUTTON_DPAD_LEFT),
	])
	_add_action(MOVE_RIGHT, [
		_key(KEY_RIGHT), _key(KEY_D),
		_joy_axis(JOY_AXIS_LEFT_X, 1.0), _joy_button(JOY_BUTTON_DPAD_RIGHT),
	])
	_add_action(MOVE_UP, [
		_key(KEY_UP), _key(KEY_W),
		_joy_axis(JOY_AXIS_LEFT_Y, -1.0), _joy_button(JOY_BUTTON_DPAD_UP),
	])
	_add_action(MOVE_DOWN, [
		_key(KEY_DOWN), _key(KEY_S),
		_joy_axis(JOY_AXIS_LEFT_Y, 1.0), _joy_button(JOY_BUTTON_DPAD_DOWN),
	])
	# A (Xbox) / Cross (PlayStation)
	_add_action(JUMP, [_key(KEY_SPACE), _joy_button(JOY_BUTTON_A)])
	# X (Xbox) / Square (PlayStation)
	_add_action(POWER, [_key(KEY_J), _key(KEY_SHIFT), _joy_button(JOY_BUTTON_X)])
	_add_action(PAUSE, [_key(KEY_ESCAPE), _key(KEY_P), _joy_button(JOY_BUTTON_START)])


static func _add_action(action: StringName, events: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, DEADZONE)
	for ev: InputEvent in events:
		if not InputMap.action_has_event(action, ev):
			InputMap.action_add_event(action, ev)


static func _key(keycode: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	return ev


static func _joy_button(button: JoyButton) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.device = ALL_DEVICES
	ev.button_index = button
	return ev


static func _joy_axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var ev := InputEventJoypadMotion.new()
	ev.device = ALL_DEVICES
	ev.axis = axis
	ev.axis_value = value
	return ev
