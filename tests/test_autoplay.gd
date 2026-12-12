extends "res://tests/test_case.gd"
## Scripted playthrough ("partie automatique"): holds right on the main scene
## (jungle 1-1), jumping regularly like a child mashing A, and checks the
## heroine keeps moving right without getting stuck or falling out of the world
## during the first 6 s (two pits). The full level, with a smarter bot that
## reaches the finish flag, is in test_playthrough_jungle_1_1.gd.

const Actions := preload("res://scripts/autoload/input_setup.gd")

const FRAMES := 720 ## 6 s at 120 physics ticks per second
const JUMP_EVERY := 90 ## frames between two jump presses
const JUMP_HOLD := 30 ## frames the jump button stays pressed
const WINDOW := 120 ## stuck check: progress measured over 1 s windows
const MIN_PROGRESS_PER_WINDOW := 150.0
const MIN_TOTAL_PROGRESS := 1800.0
## Ground surface of jungle 1-1 is at y = 774: below 900 she fell into a pit.
const KILL_Y := 900.0

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_hero_runs_right_and_never_gets_stuck() -> void:
	Actions.register_actions()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	_tree.root.add_child(main)
	var player := main.get_node_or_null("Player") as CharacterBody2D
	assert_true(player != null, "Player not spawned")
	if player == null:
		main.free()
		return

	var start_x := player.global_position.x
	var start_y := player.global_position.y
	var window_x := start_x
	var max_y := player.global_position.y
	var min_y := player.global_position.y
	for frame in FRAMES:
		await _tree.physics_frame
		Input.action_press(Actions.MOVE_RIGHT)
		var phase := frame % JUMP_EVERY
		if phase == 0:
			Input.action_press(Actions.JUMP)
		elif phase == JUMP_HOLD:
			Input.action_release(Actions.JUMP)
		max_y = maxf(max_y, player.global_position.y)
		min_y = minf(min_y, player.global_position.y)
		if frame > 0 and frame % WINDOW == 0:
			var dx := player.global_position.x - window_x
			assert_true(dx >= MIN_PROGRESS_PER_WINDOW,
					"stuck around x=%.0f at frame %d (moved %.0f px in %d frames)"
					% [player.global_position.x, frame, dx, WINDOW])
			window_x = player.global_position.x
	Input.action_release(Actions.MOVE_RIGHT)
	Input.action_release(Actions.JUMP)

	var total := player.global_position.x - start_x
	assert_true(total >= MIN_TOTAL_PROGRESS,
			"only progressed %.0f px in %d frames" % [total, FRAMES])
	assert_true(min_y < start_y - 100.0, "heroine never jumped (min y=%.0f)" % min_y)
	assert_true(max_y < KILL_Y, "heroine fell out of the level (y=%.0f)" % max_y)
	assert_true(player.is_on_floor() or player.velocity.y != 0.0, "heroine frozen in mid-air")
	main.queue_free()
	await _tree.process_frame
