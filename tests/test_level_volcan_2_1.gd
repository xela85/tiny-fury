extends "res://tests/test_case.gd"
## Volcan 2-1: fair layout (gaps, steps), content, geysers and the link from 1-1.

const Geyser := preload("res://scripts/hazards/geyser.gd")
const Player := preload("res://scripts/player/player.gd")

const SCENE := "res://scenes/levels/volcan_2_1.tscn"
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
	assert_true(level.get_node("Hazards").get_child_count() >= 6, "bushes + geysers")
	assert_true(level.get_node("EnemyMarkers").get_child_count() >= 8, "enough enemies")
	assert_true(level.get_node("Finish") != null, "finish flag")
	level.free()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	assert_eq(main.get("next_level"), SCENE, "level 1-1 leads to the volcano:")
	main.free()


func test_geyser_launches_higher_than_a_jump() -> void:
	assert_true(Geyser.launch_velocity() < Player.JUMP_VELOCITY, "geyser stronger than a jump")


## A child may jump OVER a geyser: there must be solid ground where she lands.
func test_no_pit_right_after_a_geyser() -> void:
	var level: Node = load(SCENE).instantiate()
	var ground: TileMapLayer = level.get_node("Ground")
	for geyser in level.get_node("Hazards").get_children():
		if not String(geyser.name).begins_with("Geyser"):
			continue
		var col := int(floor((geyser as Node2D).position.x / 64.0))
		for c in range(col - 2, col + 6):
			var solid := false
			for row in range(8, 16):
				if ground.get_cell_source_id(Vector2i(c, row)) != -1:
					solid = true
			assert_true(solid, "pit at column %d next to %s" % [c, geyser.name])
	level.free()


func test_volcano_ends_with_the_ankylosaure_arena() -> void:
	var level: Node = load(SCENE).instantiate()
	_tree.root.add_child(level)
	var arena: Node2D = level.get_node("BossArena")
	var boss: Node2D = arena.boss
	assert_eq(boss.name, "AnkylosaureBoss", "the volcano boss:")
	var finish: Node = level.get_node("Finish")
	assert_true(finish.global_position.x > arena.global_position.x, "flag inside the arena")
	assert_true(finish.global_position.x < arena.global_position.x + arena.width, "flag inside the arena")
	level.queue_free()
	await _tree.process_frame
