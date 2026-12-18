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
## X / J: sonic scream (always available). B / K: rage (needs a full gauge).
const POWER := &"power"
const RAGE := &"rage"
## LB / RB (shoulder buttons) or L: hold to rewind time (Clock world).
const REWIND := &"rewind"
const PAUSE := &"pause"
const RESET_PROGRESS := &"reset_progress"
## Godot's built-in menu actions, extended below so menus work with a pad.
const UI_ACCEPT := &"ui_accept"
const UI_CANCEL := &"ui_cancel"
const UI_UP := &"ui_up"
const UI_DOWN := &"ui_down"
const UI_LEFT := &"ui_left"
const UI_RIGHT := &"ui_right"

const StickNav := preload("res://scripts/ui/stick_nav.gd")
const TouchControls := preload("res://scripts/ui/touch_controls.gd")
## Self-made glyphs (star, heart, check, space bar) missing from Godot's
## default font. Desktop finds them in system fonts; the web build cannot.
const SYMBOLS_FONT_PATH := "res://assets/fonts/symbols.ttf"

## Emitted when the player switches between keyboard and gamepad, so button
## prompts can redraw as key caps or pad buttons.
signal device_changed

## True when the last input came from the keyboard (or mouse). The web build
## starts on the keyboard, the PC build on the gamepad.
static var using_keyboard := OS.has_feature("web")

## Menus read the left stick through StickNav (one step per push, slow repeat,
## no bounce) instead of raw axis events, which fire on every tiny motion.
var _stick_nav := StickNav.new()
var _stick_action := &""


func _ready() -> void:
	# Web (phones): the physics runs at 60 Hz instead of 120, which is where the frames went (about
	# 50 -> 80 fps measured on a Pixel 9); the interpolation keeps the motion smooth. PC unchanged.
	if OS.has_feature("web"):
		Engine.physics_ticks_per_second = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	register_actions()
	add_symbol_fallback(ThemeDB.fallback_font)
	# Tablet / phone: on-screen buttons (hidden until the first touch).
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.add_child(TouchControls.new())
	var overlay := load("res://scripts/fx/perf_overlay.gd") as GDScript
	if overlay.wanted():
		layer.add_child(overlay.new())
	add_child(layer)


func _input(event: InputEvent) -> void:
	# The browser turns touches into mouse clicks: while the touch buttons show, ignore the mouse.
	if event is InputEventMouse and TouchControls.active:
		return
	var keyboard := is_keyboard_event(event)
	if keyboard != using_keyboard and (keyboard or is_pad_event(event)):
		using_keyboard = keyboard
		device_changed.emit()


## Pure: a key press or a mouse click.
static func is_keyboard_event(event: InputEvent) -> bool:
	return (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed()


## Pure: a pad button press or a clear stick push (ignores stick drift).
static func is_pad_event(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		return event.is_pressed()
	return event is InputEventJoypadMotion and absf(event.axis_value) > 0.5


## Adds the symbols font as a fallback of `font` (once).
## Loaded at runtime (not preloaded) so a fresh `--import` parses this script
## before the font is imported.
static func add_symbol_fallback(font: Font) -> void:
	var symbols := load(SYMBOLS_FONT_PATH) as Font
	if font == null or symbols == null or font.fallbacks.has(symbols):
		return
	var fallbacks := font.fallbacks
	fallbacks.append(symbols)
	font.fallbacks = fallbacks


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var step := _stick_nav.feed(strongest_left_stick(), now)
	if _stick_nav.held == Vector2i.ZERO and _stick_action != &"":
		_send_action(_stick_action, false)
		_stick_action = &""
	if step != Vector2i.ZERO:
		if _stick_action != &"":
			_send_action(_stick_action, false)
		_stick_action = ui_action_for(step)
		_send_action(_stick_action, true)


static func _send_action(action: StringName, pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	ev.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(ev)


## Left stick of the connected pad pushed the furthest.
static func strongest_left_stick() -> Vector2:
	var best := Vector2.ZERO
	for device in Input.get_connected_joypads():
		var v := Vector2(Input.get_joy_axis(device, JOY_AXIS_LEFT_X),
				Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))
		if v.length_squared() > best.length_squared():
			best = v
	return best


## Pure: the ui_* action for a StickNav step.
static func ui_action_for(step: Vector2i) -> StringName:
	if step.x < 0:
		return UI_LEFT
	if step.x > 0:
		return UI_RIGHT
	return UI_UP if step.y < 0 else UI_DOWN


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
	_add_action(POWER, [_key(KEY_J), _joy_button(JOY_BUTTON_X)])
	_add_action(RAGE, [_key(KEY_K), _key(KEY_SHIFT), _joy_button(JOY_BUTTON_B)])
	# Shoulder buttons (either one: easy to find for small hands).
	_add_action(REWIND, [_key(KEY_L), _joy_button(JOY_BUTTON_LEFT_SHOULDER), _joy_button(JOY_BUTTON_RIGHT_SHOULDER)])
	_add_action(RESET_PROGRESS, [_key(KEY_R), _joy_button(JOY_BUTTON_Y)])
	_add_action(PAUSE, [_key(KEY_ESCAPE), _key(KEY_P), _joy_button(JOY_BUTTON_START)])
	# Menus (title screen, pause, map): A validates, B goes back, the d-pad
	# moves the focus. The left stick is NOT bound here: `_process` turns it
	# into clean ui_* steps (see StickNav).
	_add_action(UI_ACCEPT, [_key(KEY_ENTER), _key(KEY_SPACE), _joy_button(JOY_BUTTON_A)])
	_add_action(UI_CANCEL, [_key(KEY_ESCAPE), _joy_button(JOY_BUTTON_B)])
	_add_action(UI_UP, [_key(KEY_UP), _key(KEY_W), _joy_button(JOY_BUTTON_DPAD_UP)])
	_add_action(UI_DOWN, [_key(KEY_DOWN), _key(KEY_S), _joy_button(JOY_BUTTON_DPAD_DOWN)])
	_add_action(UI_LEFT, [_key(KEY_LEFT), _key(KEY_A), _joy_button(JOY_BUTTON_DPAD_LEFT)])
	_add_action(UI_RIGHT, [_key(KEY_RIGHT), _key(KEY_D), _joy_button(JOY_BUTTON_DPAD_RIGHT)])
	# Godot's defaults bind the stick to ui_*: drop it (bouncy, see above).
	for action in [UI_UP, UI_DOWN, UI_LEFT, UI_RIGHT]:
		for ev in InputMap.action_get_events(action):
			if ev is InputEventJoypadMotion:
				InputMap.action_erase_event(action, ev)


static func _add_action(action: StringName, events: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, DEADZONE)
	for ev: InputEvent in events:
		if not InputMap.action_has_event(action, ev):
			InputMap.action_add_event(action, ev)


static func _key(keycode: Key) -> InputEventKey:
	# Physical keys: KEY_W/A/S/D are Z/Q/S/D on a French AZERTY keyboard.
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
