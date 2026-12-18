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
	assert_true(Input.is_action_pressed("move_right"), "right held")
	pad.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	Input.flush_buffered_events()
	assert_false(Input.is_action_pressed("move_right"), "right released on focus loss")
	Input.flush_buffered_events()
	assert_false(Input.is_action_pressed("jump"), "jump released on focus loss")
	pad.free()


func test_reused_finger_index_lets_go_of_the_old_button() -> void:
	InputSetup.register_actions()
	var pad: Control = TouchControls.new()
	pad._set_finger(0, &"left")
	pad._set_finger(0, &"right")
	Input.flush_buffered_events()
	assert_false(Input.is_action_pressed("move_left"), "left released")
	Input.flush_buffered_events()
	assert_true(Input.is_action_pressed("move_right"), "right held")
	pad._set_finger(0, &"")
	Input.flush_buffered_events()
	assert_false(Input.is_action_pressed("move_right"), "right released")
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
	assert_false(Input.is_action_pressed("move_left"), "cancelled touch released")
	pad.free()


func test_two_fingers_on_one_button_keep_it_until_both_lift() -> void:
	InputSetup.register_actions()
	var pad: Control = TouchControls.new()
	pad._set_finger(0, &"jump")
	pad._set_finger(1, &"jump")
	pad._set_finger(0, &"")
	Input.flush_buffered_events()
	assert_true(Input.is_action_pressed("jump"), "still held by second finger")
	pad._set_finger(1, &"")
	Input.flush_buffered_events()
	assert_false(Input.is_action_pressed("jump"))
	pad.free()


func test_pressed_set_follows_the_real_finger_list() -> void:
	var b := TouchControls.layout(SIZE)
	var both := PackedVector2Array([b[&"left"][0], b[&"jump"][0]])
	var s := TouchControls.pressed_set(SIZE, both)
	assert_true(s.has(&"left") and s.has(&"jump") and s.size() == 2, "two fingers, two buttons")
	assert_true(TouchControls.pressed_set(SIZE, PackedVector2Array()).is_empty(), "no fingers, no buttons")


func test_sync_points_heals_a_lost_touch_end() -> void:
	InputSetup.register_actions()
	var pad: Control = TouchControls.new()
	var b := TouchControls.layout(SIZE)
	pad.sync_points(PackedVector2Array([b[&"right"][0], b[&"jump"][0]]), SIZE)
	Input.flush_buffered_events()
	assert_true(Input.is_action_pressed("move_right") and Input.is_action_pressed("jump"), "both held")
	# The browser's list now only has the jump finger: right must let go with no touch-end event.
	pad.sync_points(PackedVector2Array([b[&"jump"][0]]), SIZE)
	Input.flush_buffered_events()
	assert_false(Input.is_action_pressed("move_right"), "right healed")
	assert_true(Input.is_action_pressed("jump"), "jump still held")
	pad.sync_points(PackedVector2Array(), SIZE)
	Input.flush_buffered_events()
	assert_false(Input.is_action_pressed("jump"), "all released")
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

func test_menu_actions_are_not_sent_in_a_level() -> void:
	assert_true(TouchControls._is_menu_action(&"ui_up"))
	assert_false(TouchControls._is_menu_action(&"move_up"))
	InputSetup.register_actions()
	var pad: Control = TouchControls.new()
	# Outside the tree it counts as a menu: ui_* goes through and is released with the button.
	pad.sync_points(PackedVector2Array([TouchControls.layout(SIZE)[&"up"][0]]), SIZE)
	Input.flush_buffered_events()
	assert_true(Input.is_action_pressed("move_up") and Input.is_action_pressed("ui_up"), "menu: both")
	pad.sync_points(PackedVector2Array(), SIZE)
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
	var b := TouchControls.layout(pad.get_viewport_rect().size)
	for id in b:
		assert_eq(pad._id_at(b[id][0]), id, "%s with the camera scrolled" % id)
	cam.queue_free()
	layer.queue_free()