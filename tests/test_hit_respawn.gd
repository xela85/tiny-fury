extends "res://tests/test_case.gd"
## Multi-frame: hit -> knockback + invincibility -> death -> respawn, falling
## out of the level, and the spiky bush hazard in the test level (scenes/levels/test_level.tscn).

const Health := preload("res://scripts/player/health.gd")

const TICKS_PER_SECOND := 120

var _tree: SceneTree
var _events: Array[String] = []


func setup(tree: SceneTree) -> void:
	_tree = tree


func _spawn_main() -> Node:
	_events.clear()
	var main: Node = load("res://scenes/levels/test_level.tscn").instantiate()
	_tree.root.add_child(main)
	var player: Node = main.get_node("Player")
	player.died.connect(func() -> void: _events.append("died"))
	player.respawned.connect(func() -> void: _events.append("respawned"))
	player.health_changed.connect(
			func(current: int, max_hearts: int) -> void: _events.append("hp %d/%d" % [current, max_hearts]))
	return main


func _frames(n: int) -> void:
	for i in n:
		await _tree.physics_frame


func _cleanup(main: Node) -> void:
	main.queue_free()
	await _tree.process_frame


func test_hit_knockback_invincibility_then_respawn() -> void:
	var main := _spawn_main()
	var player: CharacterBody2D = main.get_node("Player")
	await _frames(10)
	var spawn: Vector2 = player.respawn_point

	assert_true(player.take_hit(player.global_position + Vector2(-40, 0)), "first hit lands")
	assert_eq(player.health.current, 2, "hearts after hit:")
	assert_true(player.velocity.x > 0.0, "knocked back away from the source")
	assert_true(_events.has("hp 2/3"), "health_changed emitted")
	assert_false(player.take_hit(player.global_position), "invincible right after a hit")
	assert_eq(player.health.current, 2)

	# Blinks while invincible, then fully visible again after 1.5 s.
	var blinked := false
	for i in int(1.6 * TICKS_PER_SECOND):
		await _tree.physics_frame
		blinked = blinked or player.modulate.a < 1.0
	assert_true(blinked, "should blink while invincible")
	assert_almost_eq(player.modulate.a, 1.0, 0.001, "visible after invincibility:")
	assert_false(player.health.is_invincible(), "invincibility should be over")

	# Two more hits -> 0 hearts -> died -> respawn with full hearts.
	player.take_hit(player.global_position + Vector2(40, 0))
	player.health.invincible_left = 0.0
	player.take_hit(player.global_position + Vector2(40, 0))
	assert_true(_events.has("died"), "died emitted at 0 hearts")
	assert_true(player.is_respawning(), "waiting to respawn")
	assert_false(player.take_hit(player.global_position), "no hit while respawning")
	await _frames(int((player.RESPAWN_DELAY + 0.1) * TICKS_PER_SECOND))
	assert_true(_events.has("respawned"), "respawned emitted")
	assert_eq(player.health.current, Health.MAX_HEARTS, "full hearts after respawn:")
	assert_true(player.visible, "visible again")
	assert_true(player.global_position.distance_to(spawn) < 40.0,
			"respawned near spawn, at %s" % player.global_position)
	assert_true(main.is_inside_tree(), "never a game over: level still running")
	await _cleanup(main)


func test_falling_below_limit_respawns_without_losing_hearts() -> void:
	var main := _spawn_main()
	var player: CharacterBody2D = main.get_node("Player")
	await _frames(5)
	player.respawn_point = Vector2(900, 200)
	player.global_position = Vector2(300, main.fall_limit_y + 50.0)
	await _frames(3)
	assert_true(player.is_respawning(), "fall detected")
	assert_false(_events.has("respawned"), "waits before respawning")
	await _frames(int(0.6 * TICKS_PER_SECOND))
	assert_true(_events.has("respawned"), "respawned after the fall")
	assert_false(_events.has("died"), "a fall is not a death")
	assert_eq(player.health.current, Health.MAX_HEARTS)
	assert_true(player.global_position.y < main.fall_limit_y, "back in the level")
	assert_true(player.global_position.distance_to(Vector2(900, 200)) < 40.0,
			"at respawn_point, got %s" % player.global_position)
	await _cleanup(main)


func test_spiky_bush_hurts_the_heroine() -> void:
	var main := _spawn_main()
	var player: CharacterBody2D = main.get_node("Player")
	var bush: Node2D = main.get_node("SpikyBush")
	await _frames(5)
	player.global_position = bush.global_position + Vector2(20, -40)
	await _frames(10)
	assert_eq(player.health.current, 2, "bush should cost one heart:")
	assert_true(player.health.is_invincible())
	await _cleanup(main)
