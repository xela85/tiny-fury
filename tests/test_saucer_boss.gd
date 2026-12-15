extends "res://tests/test_case.gd"
## Moon boss: the flying saucer. A game of ping-pong: she sends its moon
## balls back (touch or scream) in the low-gravity arena. Three hits and it
## lands. No charge, no stun, no stomp; balls never hurt.

const Saucer := preload("res://scripts/enemies/saucer_boss.gd")
const Ball := preload("res://scripts/enemies/saucer/moon_ball.gd")
const BossScene := preload("res://scenes/enemies/saucer_boss.tscn")

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_pure_rules() -> void:
	assert_almost_eq(Saucer.glide_x(1000.0, 0.0), 1000.0, 0.01)
	assert_true(absf(Saucer.glide_x(1000.0, Saucer.SWEEP_TIME / 4.0) - 1000.0 - Saucer.SWEEP) < 0.1, "sweeps the arena")
	assert_true(Saucer.moon_jump_reach() > Saucer.FLY_HEIGHT * 0.8, "a moon jump nearly reaches it")
	assert_true(Ball.is_touch(Vector2(0, 0), Vector2(60, 40)), "touching the ball")
	assert_false(Ball.is_touch(Vector2(0, 0), Vector2(300, 0)), "far from it")
	assert_eq(Ball.fly_back(Vector2.ZERO, Vector2(0, -10), 1.0), Vector2(0, -10), "never overshoots")
	assert_true(Saucer.DROP_EVERY > Saucer.WARN_TIME, "warning before each ball")


func test_three_balls_back_and_it_lands() -> void:
	var arena := Node2D.new()
	_tree.root.add_child(arena)
	var boss: Saucer = BossScene.instantiate()
	arena.add_child(boss)
	boss.position = Vector2(1500, 600)
	boss.setup(null, 120.0, 1800.0)
	await _tree.process_frame
	assert_true(boss.bubble != null, "the whole arena is a moon bubble")
	boss.start_fight()
	assert_true(boss.is_flying())
	var calm := [false]
	boss.calmed.connect(func() -> void: calm[0] = true)
	for n in 3:
		for i in 400:
			await _tree.physics_frame
			if boss.is_flying():
				break
		var ball := boss.drop_ball()
		ball.send_back()
		for i in 120:
			await _tree.physics_frame
			if boss.brain.hits > n:
				break
		assert_eq(boss.brain.hits, n + 1, "ball %d back in the saucer" % (n + 1))
	for i in 400:
		await _tree.physics_frame
		if calm[0]:
			break
	assert_true(calm[0], "lands after three hits")
	assert_false(boss.take_hit(), "never hit directly")
	arena.queue_free()
	await _tree.process_frame


func test_the_moon_ends_with_the_saucer() -> void:
	var level: Node = load("res://scenes/levels/lune_8_1.tscn").instantiate()
	var arena: Node = level.get_node("BossArena")
	assert_eq((arena.get(&"boss_scene") as PackedScene).resource_path, "res://scenes/enemies/saucer_boss.tscn")
	level.free()
