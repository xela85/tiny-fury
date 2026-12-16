extends "res://tests/test_case.gd"
## Keyboard play (web build): key bindings, device switching, key-cap prompts
## and the symbol glyphs missing from Godot's default font.

const InputSetupScript := preload("res://scripts/autoload/input_setup.gd")
const ButtonGlyph := preload("res://scripts/ui/button_glyph.gd")


func _key_event(keycode: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	ev.pressed = true
	return ev


func test_zqsd_and_arrows_move_and_navigate_menus() -> void:
	InputSetupScript.register_actions()
	# Physical W/A/S/D = Z/Q/S/D on an AZERTY keyboard.
	for pair in [[KEY_A, &"move_left"], [KEY_D, &"move_right"], [KEY_W, &"move_up"],
			[KEY_S, &"move_down"], [KEY_A, &"ui_left"], [KEY_D, &"ui_right"],
			[KEY_LEFT, &"ui_left"], [KEY_SPACE, &"jump"], [KEY_J, &"power"], [KEY_K, &"rage"],
			[KEY_ENTER, &"ui_accept"], [KEY_ESCAPE, &"pause"]]:
		assert_true(_key_event(pair[0]).is_action_pressed(pair[1]), "%s -> %s" % [pair[0], pair[1]])


func test_device_detection() -> void:
	assert_true(InputSetupScript.is_keyboard_event(_key_event(KEY_SPACE)))
	var pad := InputEventJoypadButton.new()
	pad.pressed = true
	assert_true(InputSetupScript.is_pad_event(pad))
	assert_false(InputSetupScript.is_keyboard_event(pad))
	var drift := InputEventJoypadMotion.new()
	drift.axis_value = 0.2
	assert_false(InputSetupScript.is_pad_event(drift), "stick drift is not a switch")


func test_key_caps() -> void:
	assert_eq(ButtonGlyph.key_for("A"), "space")
	assert_eq(ButtonGlyph.key_for("X"), "J")
	assert_eq(ButtonGlyph.key_for("Y"), "R")
	assert_true(ButtonGlyph.cap_size("space", 10).x > ButtonGlyph.cap_size("J", 10).x)


func test_symbol_glyphs_available() -> void:
	var font := FontFile.new()
	InputSetupScript.add_symbol_fallback(font)
	InputSetupScript.add_symbol_fallback(font)
	assert_eq(font.fallbacks.size(), 1, "added once")
	var symbols: Font = font.fallbacks[0]
	for ch in ["★", "♥", "✓", "␣"]:
		assert_true(symbols.has_char(ch.unicode_at(0)), "glyph %s" % ch)
