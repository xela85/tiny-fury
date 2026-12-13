extends "res://tests/test_case.gd"
## Plage 4-1: fair layout (gaps, steps), content, bouncy shells, crabs.

const Shell := preload("res://scripts/hazards/bouncy_shell.gd")
const Player := preload("res://scripts/player/player.gd")

const SCENE := "res://scenes/levels/plage_4_1.tscn"
const MAX_GAP_TILES := 3
const MAX_STEP_UP_TILES := 2

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_layout_gaps_and_steps_are_small() -> void:
	var level: Node = load(SCENE).instantiate()
	var ground: TileMapLayer = level.get_node("Ground")
	var used := ground.get_used_rect()
	var gap := 0
	var previous_top := -1
	for x in range(used.position.x, used.end.x):
		var top := -1
		for y in range(used.position.y, used.end.y):
			var cell := Vector2i(x, y)
			if ground.get_cell_source_id(cell) == -1 or ground.get_cell_atlas_coords(cell).y == 2:
				continue
			top = y
			break
		if top == -1:
			gap += 1
			assert_true(gap <= MAX_GAP_TILES, "gap wider than %d tiles at column %d" % [MAX_GAP_TILES, x])
			continue
		gap = 0
		if previous_top != -1:
			assert_true(previous_top - top <= MAX_STEP_UP_TILES, "step too high at column %d" % x)
		previous_top = top
	level.free()


func test_content_and_links() -> void:
	var level: Node = load(SCENE).instantiate()
	assert_true(level.get_node("Checkpoints").get_child_count() >= 4, "a flag every ~30 columns")
	assert_true(level.get_node("Hazards").get_child_count() >= 3, "bushes")
	assert_true(level.get_node("EnemyMarkers").get_child_count() >= 8, "enough enemies")
	assert_true(level.get_node("Finish") != null, "finish flag")
	assert_true(level.get_node("Shells").get_child_count() >= 4, "bouncy shells")
	var crabs := 0
	for m in level.get_node("EnemyMarkers").get_children():
		if String(m.name).begins_with("Crab"):
			crabs += 1
	assert_true(crabs >= 8, "enough crabs")
	level.free()


func test_shell_launches_higher_than_a_jump() -> void:
	assert_true(Shell.launch_velocity() < Player.JUMP_VELOCITY, "shell stronger than a jump")


## A child may jump OVER a shell: there must be solid ground where she lands.
func test_no_pit_right_after_a_shell() -> void:
	var level: Node = load(SCENE).instantiate()
	var ground: TileMapLayer = level.get_node("Ground")
	for shell in level.get_node("Shells").get_children():
		var col := int(floor((shell as Node2D).position.x / 64.0))
		for c in range(col - 2, col + 6):
			var solid := false
			for row in range(8, 16):
				if ground.get_cell_source_id(Vector2i(c, row)) != -1:
					solid = true
			assert_true(solid, "pit at column %d next to %s" % [c, shell.name])
	level.free()


func test_crab_walks_and_pops() -> void:
	var crab: Node = load("res://scenes/enemies/crab.tscn").instantiate()
	_tree.root.add_child(crab)
	assert_true(crab.is_in_group("enemies"), "crab is an enemy")
	assert_true(crab.has_method(&"pop"), "crab can pop")
	crab.queue_free()
	await _tree.process_frame


func test_ice_floe_leads_to_the_beach() -> void:
	var ice: Node = load("res://scenes/levels/banquise_3_1.tscn").instantiate()
	assert_eq(ice.get("next_level"), SCENE, "the ice floe leads to the beach:")
	ice.free()


func test_beach_ends_with_the_champion_arena() -> void:
	var level: Node = load(SCENE).instantiate()
	_tree.root.add_child(level)
	var arena: Node2D = level.get_node("BossArena")
	assert_eq(arena.boss.name, "BodybuilderBoss", "the beach boss:")
	var finish: Node = level.get_node("Finish")
	assert_true(finish.global_position.x > arena.global_position.x, "flag inside the arena")
	assert_true(finish.global_position.x < arena.global_position.x + arena.width, "flag inside the arena")
	assert_eq(level.get(&"music"), &"beach_loop", "beach music")
	level.queue_free()
	await _tree.process_frame
