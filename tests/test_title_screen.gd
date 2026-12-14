extends "res://tests/test_case.gd"
## Title screen: loads as the project's main scene, and a gamepad press (A or
## Start) asks to start the game. The scene change itself only happens when the
## title is the current scene, so here we check the `start_requested` signal.

const Title := preload("res://scripts/ui/title.gd")
const TitleScene := preload("res://scenes/ui/title.tscn")
const Actions := preload("res://scripts/autoload/input_setup.gd")

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func _spawn() -> Title:
	var title := TitleScene.instantiate() as Title
	title.input_grace = 0.0
	_tree.root.add_child(title)
	return title


static func _pad(button: JoyButton, pressed := true) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	ev.pressed = pressed
	return ev


func test_title_is_the_main_scene() -> void:
	assert_eq(ProjectSettings.get_setting("application/run/main_scene"), "res://scenes/ui/title.tscn",
		"main scene:")


func test_title_scene_has_logo_heroine_prompt_and_parallax() -> void:
	var title := _spawn()
	var letters := 0
	for row in title.get_node("Logo").get_children():
		letters += row.get_child_count()
	assert_eq(letters, "TINYFURY".length(), "logo letters:")
	var heroine := title.get_node("Heroine") as AnimatedSprite2D
	assert_true(heroine.is_playing(), "heroine animated")
	assert_eq(heroine.animation, &"idle", "heroine animation:")
	var label := title.get_node("Prompt/Row/Label") as Label
	assert_false(label.visible, "no words: the A button icon is the prompt")
	var scrolling := 0
	for layer in title.get_node("Background").get_children():
		if layer is Parallax2D and (layer as Parallax2D).autoscroll.x < 0.0:
			scrolling += 1
	assert_eq(scrolling, 3, "scrolling parallax layers:")
	title.free()


func test_pad_a_requests_start_once() -> void:
	var title := _spawn()
	var count := [0]
	title.start_requested.connect(func() -> void: count[0] += 1)
	_tree.root.push_input(_pad(JOY_BUTTON_A))
	_tree.root.push_input(_pad(JOY_BUTTON_A, false))
	_tree.root.push_input(_pad(JOY_BUTTON_A))
	assert_eq(count[0], 1, "start_requested emitted:")
	assert_true(title.is_starting, "starting")
	assert_true(title.is_inside_tree(), "no scene change when not the current scene")
	title.free()


func test_pad_start_also_starts() -> void:
	var title := _spawn()
	var count := [0]
	title.start_requested.connect(func() -> void: count[0] += 1)
	_tree.root.push_input(_pad(JOY_BUTTON_START))
	assert_eq(count[0], 1, "start_requested emitted:")
	title.free()


func test_pad_b_does_not_start() -> void:
	var title := _spawn()
	_tree.root.push_input(_pad(JOY_BUTTON_B))
	assert_false(title.is_starting, "B must not start the game")
	title.free()


func test_presses_during_grace_are_ignored() -> void:
	var title := TitleScene.instantiate() as Title
	_tree.root.add_child(title)
	_tree.root.push_input(_pad(JOY_BUTTON_A))
	assert_false(title.is_starting, "a press held from the last screen is ignored")
	title.free()


func test_is_start_event() -> void:
	var enter := InputEventKey.new()
	enter.physical_keycode = KEY_ENTER
	enter.pressed = true
	assert_true(Title.is_start_event(enter), "Enter starts")
	assert_true(Title.is_start_event(_pad(JOY_BUTTON_A)), "A starts")
	assert_false(Title.is_start_event(_pad(JOY_BUTTON_A, false)), "release does not start")
	assert_false(Title.is_start_event(_pad(JOY_BUTTON_X)), "X does not start")


func test_letter_bob_is_small() -> void:
	for i in 8:
		assert_true(absf(Title.letter_bob(1.3, i)) <= 10.0, "bob within 10 px")
