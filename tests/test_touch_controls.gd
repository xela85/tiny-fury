extends "res://tests/test_case.gd"

const TouchControls := preload("res://scripts/ui/touch_controls.gd")
const SIZE := Vector2(1920, 1080)


func test_every_button_is_on_screen_and_hittable() -> void:
	for size in [Vector2(1920, 1080), Vector2(2400, 1080), Vector2(1280, 720)]:
		var b := TouchControls.layout(size)
		for id in b:
			var c: Vector2 = b[id][0]
			assert_true(Rect2(Vector2.ZERO, size).has_point(c), "%s off screen at %s" % [id, size])
			assert_eq(TouchControls.button_at(b, c), id, "centre of %s" % id)


func test_no_buttons_overlap() -> void:
	var b := TouchControls.layout(Vector2(1920, 1080))
	var ids := b.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var gap: float = (b[ids[i]][0] as Vector2).distance_to(b[ids[j]][0]) - float(b[ids[i]][1]) - float(b[ids[j]][1])
			assert_true(gap > 0.0, "%s touches %s" % [ids[i], ids[j]])


func test_empty_space_hits_nothing() -> void:
	var b := TouchControls.layout(Vector2(1920, 1080))
	assert_eq(TouchControls.button_at(b, Vector2(960, 300)), &"")

func test_focus_loss_releases_every_button() -> void:
	InputSetup.register_actions()
	var pad: Control = TouchControls.new()
	pad._set_finger(0, &"right")
	pad._set_finger(1, &"jump")
	Input.flush_buffered_events()
	assert_true(Input.is_action_pressed("ui_right"), "right held")
	pad.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	Input.flush_buffered_events()
	assert_false(Input.is_action_pressed("ui_right"), "right released on focus loss")
	Input.flush_buffered_events()
	assert_false(Input.is_action_pressed("ui_accept"), "jump released on focus loss")
	pad.free()


func test_reused_finger_index_lets_go_of_the_old_button() -> void:
	InputSetup.register_actions()
	var pad: Control = TouchControls.new()
	pad._set_finger(0, &"left")
	pad._set_finger(0, &"right")
	Input.flush_buffered_events()
	assert_false(Input.is_action_pressed("ui_left"), "left released")
	Input.flush_buffered_events()
	assert_true(Input.is_action_pressed("ui_right"), "right held")
	pad._set_finger(0, &"")
	Input.flush_buffered_events()
	assert_false(Input.is_action_pressed("ui_right"), "right released")
	pad.free()


func test_cancelled_touch_releases() -> void:
	InputSetup.register_actions()
	var pad: Control = TouchControls.new()
	pad.visible = true
	pad._set_finger(2, &"left")
	var ev := InputEventScreenTouch.new()
	ev.index = 2
	ev.pressed = true
	ev.canceled = true
	pad._input(ev)
	Input.flush_buffered_events()
	assert_false(Input.is_action_pressed("ui_left"), "cancelled touch released")
	pad.free()


func test_two_fingers_on_one_button_keep_it_until_both_lift() -> void:
	InputSetup.register_actions()
	var pad: Control = TouchControls.new()
	pad._set_finger(0, &"jump")
	pad._set_finger(1, &"jump")
	pad._set_finger(0, &"")
	Input.flush_buffered_events()
	assert_true(Input.is_action_pressed("ui_accept"), "still held by second finger")
	pad._set_finger(1, &"")
	Input.flush_buffered_events()
	assert_false(Input.is_action_pressed("ui_accept"))
	pad.free()


func test_dpad_sides_are_forgiving_in_height() -> void:
	var b := TouchControls.layout(SIZE)
	var l: Vector2 = b[&"left"][0]
	var r: Vector2 = b[&"right"][0]
	assert_eq(TouchControls.hit(SIZE, l + Vector2(0, -140)), &"left", "above left")
	assert_eq(TouchControls.hit(SIZE, r + Vector2(10, 150)), &"right", "below right")
	assert_eq(TouchControls.hit(SIZE, b[&"up"][0]), &"up", "up still reachable")
	assert_eq(TouchControls.hit(SIZE, b[&"down"][0]), &"down", "down still reachable")
	assert_eq(TouchControls.hit(SIZE, Vector2(960, 300)), &"", "far from the pad")
	assert_eq(TouchControls.hit(SIZE, b[&"jump"][0]), &"jump", "jump unaffected")

func test_menu_buttons_press_menu_actions_outside_a_level() -> void:
	InputSetup.register_actions()
	var pad: Control = TouchControls.new()
	# Outside the tree it counts as a menu: ui_* goes through and is released with the button.
	pad._set_finger(0, &"up")
	Input.flush_buffered_events()
	assert_true(Input.is_action_pressed("ui_up") and not Input.is_action_pressed("move_up"), "menu: ui only")
	pad._set_finger(0, &"")
	Input.flush_buffered_events()
	assert_false(Input.is_action_pressed("ui_up"), "ui_up released")
	pad.free()

func test_camera_scroll_does_not_move_the_buttons() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var layer := CanvasLayer.new()
	var pad: Control = TouchControls.new()
	layer.add_child(pad)
	tree.root.add_child(layer)
	var cam := Camera2D.new()
	tree.root.add_child(cam)
	cam.global_position = Vector2(4000, 300)
	cam.make_current()
	await tree.process_frame
	await tree.process_frame
	pad._shown = TouchControls.ALL_BUTTONS
	var b := TouchControls.layout(pad.get_viewport_rect().size)
	for id in b:
		assert_eq(pad._id_at(b[id][0]), id, "%s with the camera scrolled" % id)
	cam.queue_free()
	layer.queue_free()

func test_only_useful_buttons_are_shown() -> void:
	var menu := TouchControls.buttons_for(true, false, false)
	assert_true(menu.has(&"up") and menu.has(&"down") and menu.has(&"jump"), "menu: d-pad and accept")
	assert_false(menu.has(&"power") or menu.has(&"rage") or menu.has(&"rewind"), "menu: no game buttons")
	var level := TouchControls.buttons_for(false, false, false)
	assert_false(level.has(&"up") or level.has(&"down"), "level: no up/down")
	assert_false(level.has(&"rage"), "level: rage hidden while the gauge is empty")
	assert_false(level.has(&"rewind"), "level: rewind only in the Clock world")
	assert_true(level.has(&"left") and level.has(&"right") and level.has(&"jump") and level.has(&"power") and level.has(&"pause"))
	assert_true(TouchControls.buttons_for(false, false, true).has(&"rage"), "rage when the gauge is full")
	assert_true(TouchControls.buttons_for(false, true, false).has(&"rewind"), "rewind in the Clock world")


func test_hidden_buttons_cannot_be_hit() -> void:
	var level := TouchControls.buttons_for(false, false, false)
	var b := TouchControls.layout(SIZE)
	assert_true(TouchControls.hit(SIZE, b[&"up"][0], level) != &"up", "up is hidden in a level")
	assert_eq(TouchControls.hit(SIZE, b[&"jump"][0], level), &"jump")


func test_menus_send_menu_actions_and_levels_gameplay_ones() -> void:
	for id in TouchControls.MENU_ACTIONS:
		for action in TouchControls.MENU_ACTIONS[id]:
			assert_true(action == &"pause" or String(action).begins_with("ui_"), "menu: %s" % action)
	for id in TouchControls.LEVEL_ACTIONS:
		for action in TouchControls.LEVEL_ACTIONS[id]:
			assert_false(String(action).begins_with("ui_"), "level: %s" % action)


func test_prompts_have_a_touch_icon() -> void:
	for button in ["A", "X", "B", "LB", "down"]:
		assert_true(TouchControls.id_for_prompt(button) != &"", button)
	assert_eq(TouchControls.id_for_prompt("Y"), &"")