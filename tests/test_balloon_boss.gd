extends "res://tests/test_case.gd"
## Sky boss: the balloon dino. Ride a wind current up, touch a balloon: POP.
## Three balloons and he floats down, calm.

const Brain := preload("res://scripts/enemies/trex_brain.gd")
const Balloon := preload("res://scripts/enemies/nuagosaure_boss.gd")
const BossScene := preload("res://scenes/enemies/nuagosaure_boss.tscn")
const PLAYER_JUMP := 218.0

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_out_of_reach_of_a_jump_but_not_of_a_current() -> void:
	for left in [1, 2, 3]:
		var lowest := -Balloon.hang_for(left) - Balloon.BALLOON_UP + Balloon.BALLOON_R + 40.0
		assert_true(-lowest > PLAYER_JUMP + 120.0, "a jump from the ground never reaches (%d)" % left)
		# Hovering at the top of a current, her centre is about this high.
		var hover := Balloon.CURRENT_SIZE.y
		assert_true(-Balloon.hang_for(left) - Balloon.BALLOON_UP >= -hover - Balloon.BALLOON_R - Balloon.HER_HALF.y,
				"the current reaches it (%d)" % left)
	assert_eq(Balloon.hang_for(0), 0.0, "lands when no balloon is left:")


func test_touch_and_drift() -> void:
	assert_true(Balloon.touches(Vector2(0, 0), Vector2(60, 100)), "touching")
	assert_true(not Balloon.touches(Vector2(0, 0), Vector2(200, 0)), "too far")
	var x := Balloon.drift_x(0.0, 100.0, 900.0)
	assert_almost_eq(x, 500.0, 0.01, "starts in the middle:")


func test_three_pops_and_he_lands_calm() -> void:
	var arena := Node2D.new()
	_tree.root.add_child(arena)
	var boss := BossScene.instantiate() as Balloon
	arena.add_child(boss)
	boss.position = Vector2(1000, 0)
	boss.setup(null, 100.0, 1800.0)
	await _tree.process_frame
	assert_eq(boss.currents.size(), 2, "two wind currents:")
	boss.start_fight()
	for i in 400:
		await _tree.physics_frame
	assert_eq(boss.phase, Balloon.Phase.FLOAT, "floating:")
	assert_true(boss.position.y < -300.0, "high up")
	for n in 3:
		assert_true(boss.pop_balloon(0), "pop %d" % n)
		assert_eq(boss.brain.hits, n + 1, "hits:")
	assert_true(boss.brain.is_calm(), "calm without balloons")
	for i in 480:
		await _tree.physics_frame
	assert_almost_eq(boss.position.y, 0.0, 1.0, "landed softly:")
	arena.queue_free()
	for i in 600:
		if not Fx.is_hitstop_active():
			break
		await _tree.process_frame
