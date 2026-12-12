extends "res://tests/test_case.gd"
## Banquise 3-1: dedicated music, glacier boss arena and painted decor.

const SCENE := "res://scenes/levels/banquise_3_1.tscn"

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_ice_floe_has_its_own_music() -> void:
	var level: Node = load(SCENE).instantiate()
	assert_eq(level.get(&"music"), &"ice_loop")
	level.free()
	assert_true(load("res://assets/audio/music/ice_loop.ogg") != null, "track exists")
	assert_true("ice_loop" in Sfx.MUSIC, "track registered")


func test_ice_floe_ends_with_the_glacier_arena() -> void:
	var level: Node = load(SCENE).instantiate()
	_tree.root.add_child(level)
	var arena: Node2D = level.get_node("BossArena")
	assert_eq(arena.boss.name, "GlacierBoss", "the ice boss:")
	var finish: Node2D = level.get_node("Finish")
	assert_true(finish.global_position.x > arena.global_position.x, "flag inside the arena")
	assert_true(finish.global_position.x < arena.global_position.x + arena.width, "flag inside the arena")
	level.queue_free()
	await _tree.process_frame


func test_decor_is_painted_and_dedicated() -> void:
	var level: Node = load(SCENE).instantiate()
	var kinds := {}
	for sprite in level.get_node("Decor").get_children():
		var path := (sprite as Sprite2D).texture.resource_path
		assert_true("/ice/painted/" in path, "ice decor, got %s" % path)
		kinds[path.get_file()] = true
	assert_true(kinds.size() >= 3, "pines, rocks and crystals")
	level.free()
