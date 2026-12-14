extends "res://tests/test_case.gd"
## Volcano boss "le Bouchon": he plugs a lava vent, she tickles him (stomp or
## scream), the geyser blows him up, he lands on his back, she jumps on his
## belly. Three times and he is calm.

const Brain := preload("res://scripts/enemies/trex_brain.gd")
const Bouchon := preload("res://scripts/enemies/ankylosaure_boss.gd")
const BossScene := preload("res://scenes/enemies/ankylosaure_boss.tscn")

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_pick_vent_nearest_to_her_never_the_same() -> void:
	var xs: Array[float] = [100.0, 500.0, 900.0]
	assert_eq(Bouchon.pick_vent(xs, -1, 480.0), 1, "nearest:")
	assert_eq(Bouchon.pick_vent(xs, 1, 480.0), 0, "not the one he left:")
	assert_eq(Bouchon.pick_vent(xs, 0, 2000.0), 2, "far right:")


func test_cork_flight_and_swell() -> void:
	assert_eq(Bouchon.fly_height(0.0, 1.0, 500.0), 0.0, "starts on the ground:")
	assert_almost_eq(Bouchon.fly_height(0.5, 1.0, 500.0), 500.0, 0.01, "peak:")
	assert_eq(Bouchon.fly_height(1.0, 1.0, 500.0), 0.0, "lands:")
	assert_eq(Bouchon.swell_scale(0.0), Vector2.ONE, "thin at first:")
	assert_true(Bouchon.swell_scale(1.0).x > 1.2, "fat when about to blow")


func test_tickle_fly_belly_three_times_calm() -> void:
	var arena := Node2D.new()
	_tree.root.add_child(arena)
	var boss := BossScene.instantiate() as Bouchon
	arena.add_child(boss)
	boss.position = Vector2(1500, 0)
	boss.setup(null, 100.0, 1800.0)
	await _tree.process_frame
	assert_eq(boss.vents.size(), 3, "three vents:")
	boss.start_fight()
	for round in 3:
		# Walk to a vent and sit on it (harmless there).
		var guard := 0
		while boss.phase != Bouchon.Phase.SIT and guard < 900:
			guard += 1
			await _tree.physics_frame
		assert_eq(boss.phase, Bouchon.Phase.SIT, "sits on a vent:")
		assert_true(not boss.brain.is_dangerous(), "harmless while plugging")
		assert_true(not boss.take_hit() or boss.phase == Bouchon.Phase.FLY, "tickled -> flies")
		assert_eq(boss.brain.hits, round, "a tickle is not a hit:")
		guard = 0
		while boss.phase != Bouchon.Phase.BACK and guard < 300:
			guard += 1
			await _tree.physics_frame
		assert_true(boss.brain.is_vulnerable(), "on his back: vulnerable")
		assert_true(boss.take_hit(), "belly jump counts")
		assert_eq(boss.brain.hits, round + 1, "hits:")
	assert_true(boss.brain.is_calm(), "calm after three")
	arena.queue_free()
	await _wait_hitstop()


func test_waiting_too_long_is_harmless() -> void:
	var arena := Node2D.new()
	_tree.root.add_child(arena)
	var boss := BossScene.instantiate() as Bouchon
	arena.add_child(boss)
	boss.position = Vector2(1500, 0)
	boss.setup(null, 100.0, 1800.0)
	await _tree.process_frame
	boss.brain.state = Brain.State.IDLE
	boss._walk_to_next_vent()
	boss.brain.x = boss._target_x
	await _tree.physics_frame
	await _tree.physics_frame
	assert_eq(boss.phase, Bouchon.Phase.SIT, "sitting:")
	var first := boss.vent_index
	boss.phase_time = Bouchon.SIT_TIME
	await _tree.physics_frame
	assert_eq(boss.phase, Bouchon.Phase.WALK, "lets the steam out and walks on:")
	assert_true(boss.vent_index != first, "to another vent")
	assert_eq(boss.brain.hits, 0, "no hit:")
	arena.queue_free()
	await _tree.process_frame


func _wait_hitstop() -> void:
	for i in 600:
		if not Fx.is_hitstop_active():
			return
		await _tree.process_frame
