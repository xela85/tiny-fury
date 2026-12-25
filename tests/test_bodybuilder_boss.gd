extends "res://tests/test_case.gd"
## Beach boss: the Champion bodybuilder and his orange workout band.
## Round 1: stretched to the max the band whips him (x2). Round 2: she lets go
## while his arms are up (x3).

const Brain := preload("res://scripts/enemies/trex_brain.gd")
const Band := preload("res://scripts/enemies/muscle_band.gd")
const Champion := preload("res://scripts/enemies/bodybuilder_boss.gd")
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


func test_two_snaps_then_three_well_timed_releases_win() -> void:
	var boss := await _fight()
	var kid: CharacterBody2D = boss._player
	var band: Band = boss.band
	for i in Champion.ROUND_1_WHIPS:
		await _grab(boss)
		await _pull(boss)
		await _until(func() -> bool: return boss.whips > i, 60)
		assert_eq(boss.whips, i + 1, "snapped by itself:")
		assert_false(boss.brain.is_calm(), "not beaten yet")
		await _wait_hitstop()
		kid.global_position = Vector2(-2000, -60)
	await _until(func() -> bool: return boss.phase == Champion.Phase.SHOW, 900)
	assert_eq(boss.phase, Champion.Phase.SHOW, "round 2:")
	assert_almost_eq(boss.global_position.x, 950.0, 1.0, "in the middle:")
	for i in Champion.TOTAL_WHIPS - Champion.ROUND_1_WHIPS:
		await _grab(boss)
		await _pull(boss)
		assert_eq(band.state, Band.State.HELD, "it does not snap by itself:")
		await _until(func() -> bool: return band.shows_button(), 600)
		assert_true(band.shows_button(), "the button bubble says when")
		band.release()
		await _until(func() -> bool: return boss.whips > Champion.ROUND_1_WHIPS + i, 60)
		assert_eq(boss.whips, Champion.ROUND_1_WHIPS + i + 1, "good moment:")
		await _wait_hitstop()
	assert_true(boss.brain.is_calm(), "he gives up")
	assert_false(boss.is_alive(), "fight over")
	boss.get_parent().queue_free()
	await _tree.process_frame


func test_wrong_moment_bounces_and_costs_nothing() -> void:
	var boss := await _fight()
	var band: Band = boss.band
	boss.whips = Champion.ROUND_1_WHIPS
	boss.brain.x = 950.0
	boss._start_show()
	for i in 60: # the handle slides to his side
		await _tree.physics_frame
	await _grab(boss)
	band.release()
	assert_eq(band.state, Band.State.HELD, "too loose: she keeps the handle:")
	await _pull(boss)
	boss.pose = Champion.Pose.STEEL
	boss._since_open = 9.0
	boss._pose_left = 5.0
	assert_false(band.shows_button(), "no button while he is steel")
	band.release()
	await _until(func() -> bool: return band.state == Band.State.REST, 120)
	assert_eq(boss.whips, Champion.ROUND_1_WHIPS, "boing, nothing lost or won:")
	assert_eq(boss.phase, Champion.Phase.SHOW, "the show goes on:")
	assert_true(boss.band_ready(), "she can try again")
	boss.get_parent().queue_free()
	await _tree.process_frame


func test_show_rules() -> void:
	assert_true(Champion.is_soft(Champion.Pose.OPEN, INF), "arms up: soft")
	assert_true(Champion.is_soft(Champion.Pose.STEEL, 0.1), "just after: still counts")
	assert_false(Champion.is_soft(Champion.Pose.STEEL, 1.0), "steel")
	assert_false(Champion.is_soft(Champion.Pose.FEINT, 1.0), "one arm up is still steel")
	for show: Array in Champion.SHOWS:
		for step: Array in show:
			if step[0] == Champion.Pose.OPEN:
				assert_true(step[1] >= 1.8, "time enough for a 6-year-old")


## The painted feet stay on the sand in every pose, and the box follows the drawing.
func test_feet_on_the_sand_and_box_like_the_drawing() -> void:
	var boss := await _fight()
	var rig := boss.get_node("Visual/AnimatedSprite2D/Rig") as Node2D
	boss.brain.x = 950.0
	var kid: CharacterBody2D = boss._player
	for step in 3:
		if step == 0:
			boss.brain._enter(Brain.State.ROAR)
		elif step == 1:
			await _grab(boss)
			kid.global_position.x = boss.global_position.x + 300.0 * signf(kid.global_position.x - boss.global_position.x)
		else:
			boss.whips = Champion.ROUND_1_WHIPS
			boss._start_show()
		for i in 60:
			await _tree.physics_frame
			await _tree.process_frame
			if i > 20: # after the little "pop" of the pose change
				assert_true(rig.visible, "skeleton shown")
				for leg: String in ["leg_left", "leg_right"]:
					var node := rig.get_node(leg) as Sprite2D
					var bottom := (node.global_transform * Vector2(node.texture.get_size().x / 2.0, node.texture.get_size().y)).y
					assert_true(absf(bottom) < 12.0, "%s in step %d: %.1f px off the sand" % [leg, step, bottom])
	var shape := (boss.get_node("Hurtbox/CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D
	assert_true(shape.size.x > Champion.ART_SIZE.x * 0.85 and shape.size.x <= Champion.ART_SIZE.x, "width")
	assert_true(shape.size.y > Champion.ART_SIZE.y * 0.9 and shape.size.y <= Champion.ART_SIZE.y, "height")
	boss.get_parent().queue_free()
	await _tree.process_frame


func test_only_his_middle_bumps_her() -> void:
	assert_true(Champion.touches_middle(1050.0, 1000.0), "belly")
	assert_false(Champion.touches_middle(1100.0, 1000.0), "brushing his arm")


func test_arms_go_up_and_belly_target_follow_the_pose() -> void:
	assert_eq(Champion.arms_up(Champion.Phase.SHOW, Champion.Pose.OPEN, 0), [1.0, 1.0] as Array[float], "biceps:")
	assert_eq(Champion.arms_up(Champion.Phase.SHOW, Champion.Pose.FEINT, 0), [1.0, 0.0] as Array[float], "feint:")
	assert_eq(Champion.arms_up(Champion.Phase.SHOW, Champion.Pose.STEEL, 0), [0.0, 0.0] as Array[float], "steel:")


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


## A started fight with a stand-in heroine far away.
func _fight() -> Champion:
	var arena := Node2D.new()
	_tree.root.add_child(arena)
	var boss := BossScene.instantiate() as Champion
	arena.add_child(boss)
	boss.position = Vector2(1500, 0)
	var kid := CharacterBody2D.new()
	arena.add_child(kid)
	kid.global_position = Vector2(-2000, -60)
	boss.setup(kid, 100.0, 1800.0)
	await _tree.process_frame
	boss.start_fight()
	return boss


func _until(done: Callable, frames: int) -> void:
	for i in frames:
		if done.call():
			return
		await _tree.physics_frame


func _grab(boss: Champion) -> void:
	await _until(func() -> bool: return boss.band.state == Band.State.REST and boss.band_ready(), 600)
	boss._player.global_position = boss.band.handle
	await _until(func() -> bool: return boss.band.state == Band.State.HELD, 5)
	assert_eq(boss.band.state, Band.State.HELD, "grabbed:")


## Runs away from him, step by step, until the band is at its max.
func _pull(boss: Champion) -> void:
	var side := signf(boss._player.global_position.x - boss.global_position.x)
	for i in 60:
		if boss.band.state != Band.State.HELD or boss.band.current_tension() >= 1.0:
			return
		boss._player.global_position.x += 14.0 * side
		await _tree.physics_frame


func _wait_hitstop() -> void:
	for i in 600:
		if not Fx.is_hitstop_active():
			return
		await _tree.process_frame
