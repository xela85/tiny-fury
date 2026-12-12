extends "res://tests/test_case.gd"
## Ending screen after the last boss: a press goes back to the title; the
## clouds level leads here and has its own music and a boss arena.

const Ending := preload("res://scripts/ui/ending.gd")
const EndingScene := preload("res://scenes/ui/ending.tscn")
const Actions := preload("res://scripts/autoload/input_setup.gd")

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_a_press_leaves_the_ending_once() -> void:
	var ending := EndingScene.instantiate() as Ending
	ending.input_grace = 0.0
	_tree.root.add_child(ending)
	var count := [0]
	ending.back_requested.connect(func() -> void: count[0] += 1)
	var ev := InputEventJoypadButton.new()
	ev.button_index = JOY_BUTTON_A
	ev.pressed = true
	assert_true(Ending.is_continue_event(ev), "A continues")
	ending._unhandled_input(ev)
	ending.leave()
	assert_eq(count[0], 1, "back_requested fired once:")
	ending.queue_free()
	await _tree.process_frame


func test_presses_are_ignored_at_first() -> void:
	var ending := EndingScene.instantiate() as Ending
	_tree.root.add_child(ending)
	var ev := InputEventJoypadButton.new()
	ev.button_index = JOY_BUTTON_A
	ev.pressed = true
	ending._unhandled_input(ev)
	assert_true(not ending.is_leaving, "grace time")
	ending.queue_free()
	await _tree.process_frame


func test_clouds_level_has_music_boss_and_ends_the_game() -> void:
	var level: Node = load("res://scenes/levels/nuages_5_1.tscn").instantiate()
	assert_eq(level.get(&"music"), &"nuages_loop", "own music:")
	assert_eq(level.get(&"next_level"), "res://scenes/ui/ending.tscn", "leads to the ending:")
	var arena: Node2D = level.get_node("BossArena")
	var finish: Node2D = level.get_node("Finish")
	assert_true(finish.position.x > arena.position.x and finish.position.x < arena.position.x + arena.width, "flag inside the arena")
	level.free()
