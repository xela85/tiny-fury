extends "res://tests/test_case.gd"
## Smoke test: the main scene loads the first real level (jungle 1-1) with its
## tiles, parallax, heroine, camera, HUD, checkpoints, finish and markers.

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_main_scene_loads_jungle_1_1() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	assert_true(packed != null, "main.tscn failed to load")
	if packed == null:
		return
	var main := packed.instantiate()
	_tree.root.add_child(main)
	assert_eq(main.scene_file_path, "res://scenes/main.tscn")
	assert_true(main.has_method(&"enemy_markers"), "main.tscn root uses level.gd")
	var ground := main.get_node_or_null("Ground") as TileMapLayer
	assert_true(ground != null and ground.tile_set != null, "Ground TileMapLayer with the jungle tileset")
	if ground != null:
		assert_true(ground.get_used_rect().size.x >= 110, "~120 tiles long, got %d" % ground.get_used_rect().size.x)
	var player := main.get_node_or_null("Player")
	assert_true(player is CharacterBody2D, "Player spawned")
	assert_true(main.get_node_or_null("HUD") is CanvasLayer, "HUD instanced")
	var camera := main.get_node_or_null("Player/Camera2D") as Camera2D
	assert_true(camera != null, "camera follows the heroine")
	if camera != null and ground != null:
		assert_eq(camera.limit_left, 0, "camera left limit:")
		assert_eq(camera.limit_right, int(main.bounds.end.x), "camera right limit:")
	var parallax := 0
	for node in main.get_node("Background").get_children():
		if node is Parallax2D:
			parallax += 1
	assert_eq(parallax, 3, "parallax layers:")
	assert_true(main.get_node("Checkpoints").get_child_count() >= 4, "a flag every ~30 columns")
	assert_true(main.get_node_or_null("Finish") is Area2D, "finish flag")
	assert_true(main.get_node_or_null("PlayerSpawn") is Marker2D, "spawn marker")
	main.free()
