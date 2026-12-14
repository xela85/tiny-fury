extends "res://tests/test_case.gd"
## Candy boss: the Bébé Glouton. She wins by FEEDING him three candies
## (jar -> belt -> mouth); after the second one the belt runs backwards until
## she pulls the lollipop lever. No charge, no stun, no stomp.

const Brain := preload("res://scripts/enemies/trex_brain.gd")
const Baby := preload("res://scripts/enemies/baby_boss.gd")
const Jar := preload("res://scripts/enemies/baby/candy_jar.gd")
const Candy := preload("res://scripts/enemies/baby/candy_drop.gd")
const Puff := preload("res://scripts/enemies/baby/cream_puff.gd")
const BossScene := preload("res://scenes/enemies/baby_boss.tscn")

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_pure_rules() -> void:
	assert_eq(Baby.jar_for_meal(0), 0)
	assert_eq(Baby.jar_for_meal(2), 2)
	assert_true(Baby.throw_interval(2) < Baby.throw_interval(0), "throws a bit faster when nearly full")
	assert_true(Baby.throw_interval(2) > Baby.WARN_TIME + Puff.FLIGHT_TIME, "always time to read the warning")
	assert_true(Baby.sulks_after(2) and not Baby.sulks_after(0), "sulks before the last candy")
	assert_true(Baby.candy_arrived(1000.0, 1030.0), "at the end of the belt")
	assert_false(Baby.candy_arrived(800.0, 1030.0))
	assert_almost_eq(Candy.ride(100.0, -500.0, 1.0, 0.0, 400.0), Candy.RADIUS, 0.001, "waits at the belt end")
	assert_true(Jar.is_head_bump(Vector2(500, 305), -300.0, Vector2(510, 300)), "head-bump from below")
	assert_false(Jar.is_head_bump(Vector2(500, 305), 300.0, Vector2(510, 300)), "falling: no bump")
	assert_false(Jar.is_head_bump(Vector2(700, 305), -300.0, Vector2(510, 300)), "beside it")
	assert_true(Puff.hits(Vector2(500, 0), Vector2(540, 10)), "splat on her feet")
	assert_false(Puff.hits(Vector2(500, 0), Vector2(700, 0)), "out of the ring")
	assert_almost_eq(Puff.arc_point(Vector2.ZERO, Vector2(100, 0), 0.5, 200.0).y, -200.0, 0.001, "top of the arc")


func test_three_candies_put_him_to_sleep() -> void:
	var arena := Node2D.new()
	_tree.root.add_child(arena)
	var boss: Baby = BossScene.instantiate()
	arena.add_child(boss)
	boss.position = Vector2(1500, 600)
	boss.setup(null, 120.0, 1800.0)
	await _tree.process_frame
	boss.start_fight()
	assert_false(boss.brain.is_calm())
	assert_true(boss.jars[0].lit, "first jar lit")
	var calm := [false]
	boss.calmed.connect(func() -> void: calm[0] = true)
	for meal in 3:
		boss.drop_candy()
		assert_true(boss.candy != null, "candy %d dropped" % meal)
		if meal == 2:
			assert_eq(boss.belt.direction, -1, "he sulks: belt backwards")
			for i in 60:
				await _tree.physics_frame
			assert_eq(boss.meals, 2, "candy goes the wrong way, not eaten")
			boss.lever.pull()
			assert_eq(boss.belt.direction, 1, "lever turns the belt back")
		for i in 600:
			await _tree.physics_frame
			if boss.meals > meal and boss._eat_left <= 0.0:
				break
		assert_eq(boss.meals, meal + 1, "meal %d eaten" % (meal + 1))
	assert_true(calm[0], "asleep after three candies")
	assert_true(boss.brain.is_calm())
	assert_false(boss.take_hit(), "never hit")
	arena.queue_free()
	await _tree.process_frame


func test_lever_in_the_arena_only_turns_the_belt_forward() -> void:
	var arena := Node2D.new()
	_tree.root.add_child(arena)
	var boss: Baby = BossScene.instantiate()
	arena.add_child(boss)
	boss.position = Vector2(1500, 600)
	boss.setup(null, 120.0, 1800.0)
	await _tree.process_frame
	boss.lever.pull()
	assert_eq(boss.belt.direction, 1, "walking past the lever changes nothing")
	arena.queue_free()
	await _tree.process_frame


func test_the_candy_world_ends_with_the_baby() -> void:
	var level: Node = load("res://scenes/levels/bonbons_6_1.tscn").instantiate()
	var arena: Node = level.get_node("BossArena")
	assert_eq((arena.get(&"boss_scene") as PackedScene).resource_path, "res://scenes/enemies/baby_boss.tscn")
	level.free()
