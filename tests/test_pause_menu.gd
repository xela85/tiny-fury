extends "res://tests/test_case.gd"
## Pause menu, driven only with gamepad events: Start opens it (tree paused),
## d-pad / stick move the focus, A validates, B or Start resume.

const PauseMenu := preload("res://scripts/ui/pause_menu.gd")
const PauseMenuScene := preload("res://scenes/ui/pause_menu.tscn")
const Actions := preload("res://scripts/autoload/input_setup.gd")
const StickNav := preload("res://scripts/ui/stick_nav.gd")

var _tree: SceneTree
## Same path as the game: stick -> StickNav -> ui_* action events.
var _nav := StickNav.new()
var _now := 0.0


func setup(tree: SceneTree) -> void:
	_tree = tree


func _spawn() -> PauseMenu:
	var menu := PauseMenuScene.instantiate() as PauseMenu
	_tree.root.add_child(menu)
	return menu


func _cleanup(node: Node) -> void:
	node.free()
	_tree.paused = false


func _press(button: JoyButton) -> void:
	for pressed in [true, false]:
		var ev := InputEventJoypadButton.new()
		ev.button_index = button
		ev.pressed = pressed
		_tree.root.push_input(ev)


## Stick at `value` for `seconds`, then sends the resulting ui_* steps.
func _stick_y(value: float, seconds := 0.05) -> void:
	_now += seconds
	var step := _nav.feed(Vector2(0.0, value), _now)
	if step == Vector2i.ZERO:
		return
	for pressed in [true, false]:
		var ev := InputEventAction.new()
		ev.action = Actions.ui_action_for(step)
		ev.pressed = pressed
		_tree.root.push_input(ev)


func _focused() -> String:
	var owner := _tree.root.gui_get_focus_owner()
	return String(owner.name) if owner != null else ""


func test_start_opens_and_pauses() -> void:
	var menu := _spawn()
	assert_false(menu.visible, "hidden at first")
	_press(JOY_BUTTON_START)
	assert_true(menu.is_open, "open")
	assert_true(menu.visible, "visible")
	assert_true(_tree.paused, "tree paused")
	assert_eq(menu.process_mode, Node.PROCESS_MODE_ALWAYS, "process mode:")
	assert_eq(_focused(), "Resume", "focus:")
	_cleanup(menu)


func test_start_again_resumes() -> void:
	var menu := _spawn()
	var resumed := [0]
	menu.resumed.connect(func() -> void: resumed[0] += 1)
	_press(JOY_BUTTON_START)
	_press(JOY_BUTTON_START)
	assert_false(menu.is_open, "closed")
	assert_false(_tree.paused, "unpaused")
	assert_eq(resumed[0], 1, "resumed:")
	_cleanup(menu)


func test_b_resumes() -> void:
	var menu := _spawn()
	_press(JOY_BUTTON_START)
	_press(JOY_BUTTON_B)
	assert_false(menu.is_open, "B closes the menu")
	assert_false(_tree.paused, "unpaused")
	_cleanup(menu)


func test_b_does_nothing_when_closed() -> void:
	var menu := _spawn()
	_press(JOY_BUTTON_B)
	assert_false(menu.is_open, "B does not open the menu")
	assert_false(_tree.paused, "not paused")
	_cleanup(menu)


func test_a_on_resume() -> void:
	var menu := _spawn()
	_press(JOY_BUTTON_START)
	_press(JOY_BUTTON_A)
	assert_false(menu.is_open, "Reprendre closes the menu")
	assert_false(_tree.paused, "unpaused")
	_cleanup(menu)


func test_dpad_and_stick_move_focus_with_wrap() -> void:
	var menu := _spawn()
	_press(JOY_BUTTON_START)
	_press(JOY_BUTTON_DPAD_DOWN)
	assert_eq(_focused(), "Restart", "after down:")
	_stick_y(1.0)
	_stick_y(0.0)
	assert_eq(_focused(), "Menu", "after stick down:")
	_press(JOY_BUTTON_DPAD_DOWN)
	assert_eq(_focused(), "Resume", "down wraps to the top:")
	_press(JOY_BUTTON_DPAD_UP)
	assert_eq(_focused(), "Menu", "up wraps to the bottom:")
	_cleanup(menu)


func test_a_on_restart_requests_restart() -> void:
	var menu := _spawn()
	var restarts := [0]
	menu.restart_requested.connect(func() -> void: restarts[0] += 1)
	_press(JOY_BUTTON_START)
	_press(JOY_BUTTON_DPAD_DOWN)
	_press(JOY_BUTTON_A)
	assert_eq(restarts[0], 1, "restart_requested:")
	assert_false(_tree.paused, "unpaused")
	assert_false(menu.is_open, "closed")
	_cleanup(menu)


func test_a_on_menu_requests_menu() -> void:
	var menu := _spawn()
	var menus := [0]
	menu.menu_requested.connect(func() -> void: menus[0] += 1)
	_press(JOY_BUTTON_START)
	_press(JOY_BUTTON_DPAD_UP)
	_press(JOY_BUTTON_A)
	assert_eq(menus[0], 1, "menu_requested:")
	assert_false(_tree.paused, "unpaused")
	_cleanup(menu)


func test_music_is_ducked_while_open() -> void:
	var bus := AudioServer.get_bus_index(PauseMenu.MUSIC_BUS)
	if bus < 0:
		return
	var before := AudioServer.get_bus_volume_db(bus)
	var menu := _spawn()
	menu.open()
	assert_almost_eq(AudioServer.get_bus_volume_db(bus), PauseMenu.ducked_volume_db(before), 0.01,
		"ducked volume:")
	menu.resume()
	assert_almost_eq(AudioServer.get_bus_volume_db(bus), before, 0.01, "volume restored:")
	_cleanup(menu)


func test_freeing_while_open_unpauses() -> void:
	var menu := _spawn()
	menu.open()
	_cleanup(menu)
	assert_false(_tree.paused, "never left paused")


func test_menu_action_for() -> void:
	assert_eq(PauseMenu.menu_action_for(false, true, false), &"open", "closed + Start:")
	assert_eq(PauseMenu.menu_action_for(false, false, true), &"", "closed + B:")
	assert_eq(PauseMenu.menu_action_for(true, true, false), &"resume", "open + Start:")
	assert_eq(PauseMenu.menu_action_for(true, false, true), &"resume", "open + B:")
	assert_eq(PauseMenu.menu_action_for(true, false, false), &"", "open + other:")


func test_level_has_pause_menu_and_restart_from_it() -> void:
	var level: Node = load("res://scenes/main.tscn").instantiate()
	_tree.root.add_child(level)
	var menu := level.get_node_or_null("PauseMenu") as PauseMenu
	assert_true(menu != null, "level instantiates the pause menu")
	if menu == null:
		_cleanup(level)
		return
	var player := level.get_node("Player") as Node2D
	var spawn: Vector2 = level.spawn_point()
	player.global_position = spawn + Vector2(600, 0)
	_press(JOY_BUTTON_START)
	assert_true(_tree.paused, "Start pauses the level")
	_press(JOY_BUTTON_DPAD_DOWN)
	_press(JOY_BUTTON_A)
	assert_false(_tree.paused, "unpaused after Recommencer")
	assert_true(player.global_position.distance_to(spawn) < 1.0, "heroine back at the start")
	# Menu: goes back to the title only when the level is the current scene.
	_press(JOY_BUTTON_START)
	_press(JOY_BUTTON_DPAD_UP)
	_press(JOY_BUTTON_A)
	assert_false(_tree.paused, "unpaused after Menu")
	assert_true(level.is_inside_tree(), "a test level stays put")
	_cleanup(level)


func test_holding_the_stick_moves_one_step() -> void:
	var menu := _spawn()
	_press(JOY_BUTTON_START)
	for v in [0.6, 0.8, 1.0, 0.9]:
		_stick_y(v)
	assert_eq(_focused(), "Restart", "one step while held:")
	_stick_y(0.0)
	_stick_y(-0.7)
	assert_eq(_focused(), "Restart", "spring-back bounce ignored:")
	_stick_y(0.0, 0.5)
	_stick_y(-1.0)
	assert_eq(_focused(), "Resume", "stick up:")
	_cleanup(menu)
