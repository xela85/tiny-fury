extends "res://tests/test_case.gd"
## Smoke test: the main scene loads, builds the level and spawns the player.

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_main_scene_builds_level() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	assert_true(packed != null, "main.tscn failed to load")
	if packed == null:
		return
	var main := packed.instantiate()
	_tree.root.add_child(main)
	var player := main.get_node_or_null("Player")
	assert_true(player is CharacterBody2D, "Player not spawned")
	var platforms := 0
	for child in main.get_children():
		if child is StaticBody2D:
			platforms += 1
	assert_true(platforms >= 3, "expected platforms, got %d" % platforms)
	main.free()
