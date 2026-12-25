extends "res://tests/test_case.gd"
## Final boss: the balloon dino. Act 1: ride the wind, pop three balloons.
## Act 2: he is a balloon himself, scream at him three times. Act 3: he rides
## a storm, rage and ram it three times. Then he floats down, calm.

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


func test_flight_paths_stay_in_the_arena() -> void:
	var from := Vector2(500, -400)
	assert_true(Balloon.whoosh_point(0.0, from, 1).is_equal_approx(from), "starts where he was")
	assert_almost_eq(Balloon.whoosh_point(1.0, from, 1).y, -Balloon.BODY_HALF, 1.0, "ends on the ground:")
	for i in 21:
		var y := Balloon.whoosh_point(i / 20.0, from, -1).y
		assert_true(y < 0.0 and y > -860.0, "on screen at %d" % i)
	assert_almost_eq(Balloon.ball_height(0.0, 200.0), 0.0, 0.01, "bounces from the ground:")


func test_storm_flees_and_crystal_waits_far_from_it() -> void:
	assert_eq(Balloon.flee_x(500.0, 300.0, 0.0, 1600.0), 500.0 + Balloon.STORM_SLIDE, "away from her:")
	assert_eq(Balloon.flee_x(1400.0, 1200.0, 0.0, 1600.0), 1400.0 - Balloon.STORM_SLIDE, "over her head near the wall:")
	for x in [100.0, 700.0, 900.0, 1500.0]:
		assert_true(absf(Balloon.gem_x(x, 0.0, 1680.0) - x) > 500.0, "crystal far from %d" % x)
	assert_true(Balloon.storm_touches(Vector2(200, -60), Vector2.ZERO, 1.0), "against it")
	assert_true(not Balloon.storm_touches(Vector2(500, -60), Vector2.ZERO, 1.0), "beside it")


## Waits (at most `frames` physics frames) for a phase of the fight.
func _until(boss: Balloon, phase: Balloon.Phase, frames := 600) -> bool:
	for i in frames:
		if boss.phase == phase:
			return true
		await _tree.physics_frame
	return boss.phase == phase


## `frames` physics frames (120 a second), once the hitstop is over (it runs on real time).
func _wait(frames: int) -> void:
	for i in 100000:
		if not Fx.is_hitstop_active():
			break
		await _tree.process_frame
	for i in frames:
		await _tree.physics_frame


func test_three_acts_and_he_lands_calm() -> void:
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
	assert_true(not boss.pop_balloon(0), "no balloon left")
	assert_eq(boss.brain.hits, 1, "act 1 = one hit:")
	for n in Balloon.PUFF_ROUNDS:
		assert_true(await _until(boss, Balloon.Phase.BALL), "he inflates (%d)" % n)
		assert_true(not boss.deflate(), "not in the first moment")
		await _wait(120)
		boss.pop() # the scream
		assert_eq(boss.phase, Balloon.Phase.WHOOSH, "pfffrrt:")
	assert_true(await _until(boss, Balloon.Phase.STORM), "the storm rises")
	assert_eq(boss.brain.hits, 2, "act 2 = second hit:")
	assert_true(is_instance_valid(boss.gem), "a fury crystal waits")
	for n in Balloon.STORM_RAMS:
		assert_true(boss.ram(), "ram %d" % n)
		assert_true(not boss.ram(), "not while it flees")
		await _wait(120)
	assert_true(boss.brain.is_calm(), "calm without his storm")
	await _wait(240)
	assert_almost_eq(boss.position.y, 0.0, 1.0, "landed softly:")
	assert_true(not is_instance_valid(boss.storm), "the storm is gone")
	arena.queue_free()
	for i in 600:
		if not Fx.is_hitstop_active():
			break
		await _tree.process_frame
