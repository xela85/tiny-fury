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
	assert_eq(player.get_node("Visual").find_children("*", "", true, false).filter(func(n): return n is StarHat).size(), 1, "single hat:")
	# The hat sits on her head, so it follows every pose.
	assert_true(player.hat.get_parent() == player.get_node("Visual/Rig").hat_anchor, "hat on the head:")
	player.queue_free()
	await _tree.process_frame


func test_hat_is_kept_between_levels() -> void:
	GameProgress.reset_all()
	var first: Node = load("res://scenes/player/player.tscn").instantiate()
	_tree.root.add_child(first)
	await _tree.process_frame
	assert_true(first.hat == null, "no hat in a fresh game")
	first.add_star(Hat.STARS_NEEDED)
	assert_true(first.hat != null, "hat won")
	GameProgress.bank_level("jungle", first.stars, true)
	first.queue_free()
	await _tree.process_frame
	# Next level: a new heroine wears it already, no stars needed.
	var second: Node = load("res://scenes/player/player.tscn").instantiate()
	_tree.root.add_child(second)
	await _tree.process_frame
	assert_true(second.hat != null, "hat worn again")
	assert_eq(second.stars, 0, "stars start again:")
	second.queue_free()
	await _tree.process_frame
	GameProgress.reset_all()
