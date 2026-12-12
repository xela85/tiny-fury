extends "res://tests/test_case.gd"
## The hat won with stars.

const Hat := preload("res://scripts/player/hat.gd")

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_unlock_threshold() -> void:
	assert_false(Hat.is_unlocked(Hat.STARS_NEEDED - 1), "one star short")
	assert_true(Hat.is_unlocked(Hat.STARS_NEEDED), "enough stars")
	assert_eq(Hat.stars_missing(Hat.STARS_NEEDED - 3), 3, "missing:")
	assert_eq(Hat.stars_missing(99), 0, "none missing:")


func test_player_wins_hat() -> void:
	var player: Node = load("res://scenes/player/player.tscn").instantiate()
	_tree.root.add_child(player)
	await _tree.process_frame
	player.add_star(Hat.STARS_NEEDED - 1)
	assert_true(player.hat == null, "no hat yet")
	player.add_star(1)
	assert_true(player.hat != null, "hat won")
	player.add_star(5)
	assert_eq(player.get_node("Visual").get_children().filter(func(n): return n is StarHat).size(), 1, "single hat:")
	player.queue_free()
	await _tree.process_frame
