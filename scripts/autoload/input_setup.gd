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
## Godot's built-in menu actions, extended below so menus work with a pad.
const UI_ACCEPT := &"ui_accept"
const UI_CANCEL := &"ui_cancel"
const UI_UP := &"ui_up"
const UI_DOWN := &"ui_down"
const UI_LEFT := &"ui_left"
const UI_RIGHT := &"ui_right"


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
	# Menus (title screen, pause): A validates, B goes back, d-pad AND left
	# stick move the focus.
	_add_action(UI_ACCEPT, [_key(KEY_ENTER), _key(KEY_SPACE), _joy_button(JOY_BUTTON_A)])
	_add_action(UI_CANCEL, [_key(KEY_ESCAPE), _joy_button(JOY_BUTTON_B)])
	_add_action(UI_UP, [_key(KEY_UP), _joy_button(JOY_BUTTON_DPAD_UP),
		_joy_axis(JOY_AXIS_LEFT_Y, -1.0)])
	_add_action(UI_DOWN, [_key(KEY_DOWN), _joy_button(JOY_BUTTON_DPAD_DOWN),
		_joy_axis(JOY_AXIS_LEFT_Y, 1.0)])
	_add_action(UI_LEFT, [_key(KEY_LEFT), _joy_button(JOY_BUTTON_DPAD_LEFT),
		_joy_axis(JOY_AXIS_LEFT_X, -1.0)])
	_add_action(UI_RIGHT, [_key(KEY_RIGHT), _joy_button(JOY_BUTTON_DPAD_RIGHT),
		_joy_axis(JOY_AXIS_LEFT_X, 1.0)])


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
