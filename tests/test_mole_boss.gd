extends "res://tests/test_case.gd"
## Garden boss: the Taupinosaure plays hide-and-seek in his molehills. She
## wins by finding him three times; the last time he hides on the flower
## pot, reached with the magic seed. No charge, no stun, no stomp.

const Mole := preload("res://scripts/enemies/mole_boss.gd")
const Hill := preload("res://scripts/enemies/mole/molehill.gd")
const BossScene := preload("res://scenes/enemies/mole_boss.tscn")

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_pure_rules() -> void:
	assert_eq(Mole.hill_for_find(0), 1)
	assert_eq(Mole.hill_for_find(2), Mole.POT_HILL, "the last time on the flower pot")
	assert_almost_eq(Mole.hill_position(Mole.POT_HILL, 0.0, 600.0).y, 600.0 - Mole.POT_SIZE.y, 0.01)
	assert_true(Mole.POT_SIZE.y > 3.4 * 64.0, "too high to jump: the seed is needed")
	assert_true(Hill.is_touch(Vector2(40, 0), Vector2.ZERO), "touching the mound")
	assert_false(Hill.is_touch(Vector2(300, 0), Vector2.ZERO), "far from it")
	assert_false(Hill.is_touch(Vector2(0, -320), Vector2.ZERO), "on a pot above it")
	assert_true(Mole.needs_help(Mole.HELP_AFTER) and not Mole.needs_help(0.5), "arrow after a while")
	assert_true(Mole.THROW_EVERY > Mole.WARN_TIME + 1.0, "time to read the warning")


func test_three_finds_and_he_gives_up() -> void:
	var arena := Node2D.new()
	_tree.root.add_child(arena)
	var boss: Mole = BossScene.instantiate()
	arena.add_child(boss)
	boss.position = Vector2(1500, 600)
	boss.setup(null, 120.0, 1800.0)
	await _tree.process_frame
	assert_true(boss.pot != null and boss.seed != null, "flower pot and its seed")
	boss.start_fight()
	var calm := [false]
	boss.calmed.connect(func() -> void: calm[0] = true)
	for n in 3:
		assert_true(boss.is_peeking(), "hiding before find %d" % (n + 1))
		assert_true(boss.hills[Mole.hill_for_find(n)].active, "his mound trembles")
		assert_almost_eq(boss.global_position.x, boss.hills[Mole.hill_for_find(n)].global_position.x, 1.0, "in that mound:")
		boss.find()
		assert_eq(boss.finds, n + 1)
		for i in 500:
			await _tree.physics_frame
			if calm[0] or (boss.is_peeking() and n < 2):
				break
	assert_true(calm[0], "gives up after three finds")
	assert_true(boss.brain.is_calm())
	assert_false(boss.take_hit(), "never hit")
	arena.queue_free()
	await _tree.process_frame


func test_the_garden_ends_with_the_mole() -> void:
	var level: Node = load("res://scenes/levels/jardin_7_1.tscn").instantiate()
	var arena: Node = level.get_node("BossArena")
	assert_eq((arena.get(&"boss_scene") as PackedScene).resource_path, "res://scenes/enemies/mole_boss.tscn")
	level.free()
