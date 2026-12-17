extends "res://tests/test_case.gd"
## Non-regression (Jardin, 2026-12-15): at the very top of a level (highest
## ledge, top of a beanstalk) plus a full jump, the camera must still show the
## heroine's head. It used to stop at the highest tiles and she left the screen.

const Level := preload("res://scripts/level/level.gd")
const Progress := preload("res://scripts/progress.gd")
const MagicSeed := preload("res://scripts/level/magic_seed.gd")
const Player := preload("res://scripts/player/player.gd")

## Height of a full jump (v² / 2g).
const JUMP_PX := Player.JUMP_VELOCITY * Player.JUMP_VELOCITY / (2.0 * Player.GRAVITY)
## From her body origin to the top of her hair, with margin.
const HEAD_PX := 110.0

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_headroom_covers_a_jump_from_the_tallest_stalk() -> void:
	assert_true(Level.CAMERA_HEADROOM >= JUMP_PX + HEAD_PX,
			"headroom %s >= jump %s + head" % [Level.CAMERA_HEADROOM, JUMP_PX])


func test_heroine_stays_on_screen_at_the_top_of_every_world() -> void:
	for entry in Progress.LEVELS:
		var level: Node = load(entry["scene"]).instantiate()
		_tree.root.add_child(level)
		await _tree.physics_frame
		var top := _highest_feet(level)
		var player: CharacterBody2D = level.get_node("Player")
		player.set_physics_process(false)
		player.global_position = Level.body_position_for_feet(top) - Vector2(0, JUMP_PX)
		player.reset_physics_interpolation()
		var camera: Camera2D = level.camera
		camera.reset_smoothing()
		# The camera follows on physics ticks (physics interpolation); the
		# anchor shifts it on the first tick, then smoothing is reset.
		await _tree.physics_frame
		camera.reset_smoothing()
		for i in 5:
			await _tree.physics_frame
		var view_h: float = level.get_viewport_rect().size.y / camera.zoom.y
		var screen_top := camera.get_screen_center_position().y - view_h / 2.0
		var head := player.global_position.y - HEAD_PX
		assert_true(head >= screen_top - 1.0, "%s: head y %d above screen top %d" % [entry["id"], head, screen_top])
		level.queue_free()
		await _tree.process_frame


## Highest place she can stand: the top tile row, or the top of a beanstalk.
func _highest_feet(level: Node) -> Vector2:
	var ground: TileMapLayer = level.get_node("Ground")
	var used := ground.get_used_rect()
	var best := Vector2.INF
	for x in range(used.position.x, used.end.x):
		var cell := Vector2i(x, used.position.y)
		if ground.get_cell_source_id(cell) != -1:
			best = ground.to_global(ground.map_to_local(cell)) - Vector2(0, 32)
			break
	for node in level.find_children("*", "Node2D", true, false):
		if node.get_script() == MagicSeed and node.get(&"height") != null:
			var tip: Vector2 = node.global_position - Vector2(0, node.height)
			if tip.y < best.y:
				best = tip
	return best
