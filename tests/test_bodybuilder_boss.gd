extends "res://tests/test_case.gd"
## Beach boss: the Champion bodybuilder and his orange workout band.
## Stretch the band to the max -> it whips him -> 3 whips and he is calm.

const Brain := preload("res://scripts/enemies/trex_brain.gd")
const Band := preload("res://scripts/enemies/muscle_band.gd")
const BossScene := preload("res://scenes/enemies/bodybuilder_boss.tscn")

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_tension_and_thickness() -> void:
	assert_eq(Band.tension(100.0, 100.0), 0.0, "loose at the post:")
	assert_almost_eq(Band.tension(100.0, 100.0 + Band.MAX_STRETCH / 2.0), 0.5, 0.001, "half:")
	assert_eq(Band.tension(100.0, 100.0 - Band.MAX_STRETCH * 2.0), 1.0, "both sides, capped:")
	assert_true(Band.thickness(1.0) < Band.thickness(0.0), "thinner when stretched")
	# A fair pull for a small kid: well under half the arena.
	assert_true(Band.MAX_STRETCH < 1920.0 / 2.0, "short enough")


func test_wall_bump_never_makes_him_dizzy() -> void:
	var arena := Node2D.new()
	_tree.root.add_child(arena)
	var boss := BossScene.instantiate()
	arena.add_child(boss)
	boss.position = Vector2(1500, 0)
	boss.setup(null, 100.0, 1800.0)
	boss.brain.facing = 1
	boss.brain.state = Brain.State.CHARGE
	boss.brain.x = 1795.0
	for i in 10:
		await _tree.physics_frame
	assert_eq(boss.brain.state, Brain.State.IDLE, "wall bump: not dizzy")
	arena.queue_free()
	await _wait_hitstop()


func test_three_full_stretches_win_the_fight() -> void:
	var arena := Node2D.new()
	_tree.root.add_child(arena)
	var boss := BossScene.instantiate()
	arena.add_child(boss)
	boss.position = Vector2(1500, 0)
	var kid := CharacterBody2D.new()
	arena.add_child(kid)
	boss.setup(kid, 100.0, 1800.0)
	boss.set_physics_process(false) # stands still: only the band matters here
	await _tree.process_frame
	boss.start_fight()
	var band: Band = boss.band
	assert_true(band != null and band.is_inside_tree(), "he holds his band")
	var calm := false
	for round in 3:
		for i in 80:
			if band.state == Band.State.REST:
				break
			await _tree.physics_frame
		kid.global_position = band.handle
		await _tree.physics_frame
		await _tree.physics_frame
		assert_eq(band.state, Band.State.HELD, "grabbed (round %d)" % round)
		# Run away from the post, step by step.
		for i in 40:
			kid.global_position.x += 20.0
			await _tree.physics_frame
			if band.state != Band.State.HELD:
				break
		for i in 60:
			if boss.brain.hits > round:
				break
			await _tree.physics_frame
		assert_eq(boss.brain.hits, round + 1, "whipped (round %d):" % round)
		await _wait_hitstop()
		kid.global_position = Vector2(-2000, 0) # far away: no regrab
	calm = boss.brain.is_calm()
	assert_true(calm, "three whips: he is calm")
	assert_false(boss.is_alive(), "fight over")
	arena.queue_free()
	await _tree.process_frame


func test_he_stops_and_cheers_while_she_pulls() -> void:
	var arena := Node2D.new()
	_tree.root.add_child(arena)
	var boss := BossScene.instantiate()
	arena.add_child(boss)
	boss.position = Vector2(1500, 0)
	boss.setup(null, 100.0, 1800.0)
	await _tree.process_frame
	boss.brain.state = Brain.State.CHARGE
	boss.brain.facing = -1
	boss.band.state = Band.State.HELD
	var x0: float = boss.brain.x
	for i in 30:
		await _tree.physics_frame
	assert_eq(boss.brain.state, Brain.State.IDLE, "stops jogging:")
	assert_true(absf(boss.brain.x - x0) < 30.0 / 60.0 * 200.0 + 60.0, "only steps back slowly:")
	arena.queue_free()
	await _tree.process_frame


func _wait_hitstop() -> void:
	for i in 600:
		if not Fx.is_hitstop_active():
			return
		await _tree.process_frame
