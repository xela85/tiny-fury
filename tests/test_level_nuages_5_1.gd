extends "res://tests/test_case.gd"
## Nuages 5-1 (castle in the clouds): fair layout, moving + bouncy clouds.

const BounceCloud := preload("res://scripts/hazards/bounce_cloud.gd")
const MovingCloud := preload("res://scripts/level/moving_cloud.gd")
const Player := preload("res://scripts/player/player.gd")

const SCENE := "res://scenes/levels/nuages_5_1.tscn"
const TILE := 64.0
const MAX_GAP_TILES := 3
const MAX_STEP_UP_TILES := 2

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


## True when a moving cloud covers column `col` over its whole trip (or, with
## `touching`, ends right at its left edge, e.g. a lift next to a high island).
func _covered(level: Node, col: int, touching := false) -> bool:
	for cloud in level.get_node("MovingClouds").get_children():
		var span := MovingCloud.span_x((cloud as Node2D).position.x, (cloud.get("travel") as Vector2).x, float(cloud.get("tiles")) * TILE)
		if span.x <= col * TILE + 1.0 and span.y >= (col if touching else col + 1) * TILE - 1.0:
			return true
	return false


func test_gaps_and_steps_are_small_or_bridged() -> void:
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
			assert_true(gap <= MAX_GAP_TILES or _covered(level, x), "wide gap not crossed by a moving cloud at column %d" % x)
			continue
		gap = 0
		if previous_top != -1:
			assert_true(previous_top - top <= MAX_STEP_UP_TILES or _covered(level, x, true), "step too high at column %d" % x)
		previous_top = top
	level.free()


func test_content_and_mechanics() -> void:
	var level: Node = load(SCENE).instantiate()
	assert_true(level.get_node("Checkpoints").get_child_count() >= 6, "a flag every ~30 columns")
	assert_true(level.get_node("Hazards").get_child_count() >= 4, "bouncy clouds")
	assert_true(level.get_node("MovingClouds").get_child_count() >= 3, "moving clouds")
	assert_true(level.get_node("EnemyMarkers").get_child_count() >= 8, "enough enemies")
	assert_true(level.get_node("Finish") != null, "finish flag")
	level.free()


func test_bounce_reaches_high_platforms() -> void:
	assert_true(BounceCloud.launch_velocity() < Player.JUMP_VELOCITY, "stronger than a jump")
	assert_true(BounceCloud.launch_height(Player.GRAVITY) >= 5.5 * TILE, "carries her 5.5+ tiles up")


func test_moving_cloud_goes_there_and_back() -> void:
	var trip := Vector2(320, 0)
	assert_eq(MovingCloud.offset_at(0.0, trip, 4.0), Vector2.ZERO, "starts at its origin:")
	assert_true(MovingCloud.offset_at(2.0, trip, 4.0).is_equal_approx(trip), "halfway = far end")
	assert_true(MovingCloud.offset_at(4.0, trip, 4.0).is_equal_approx(Vector2.ZERO), "back at the start")


func test_moving_clouds_start_flush_with_land() -> void:
	var level: Node = load(SCENE).instantiate()
	var ground: TileMapLayer = level.get_node("Ground")
	for cloud in level.get_node("MovingClouds").get_children():
		var span := MovingCloud.span_x((cloud as Node2D).position.x, (cloud.get("travel") as Vector2).x, float(cloud.get("tiles")) * TILE)
		var surface_row := int(floor((cloud.position.y - 6.0 + 1.0) / TILE))
		var left_col := int(floor(span.x / TILE)) - 1
		var right_col := int(floor(span.y / TILE))
		var vertical := absf((cloud.get("travel") as Vector2).y) > 0.0
		if not vertical:
			assert_true(ground.get_cell_source_id(Vector2i(left_col, surface_row)) != -1, "%s: land on its left" % cloud.name)
			assert_true(ground.get_cell_source_id(Vector2i(right_col, surface_row)) != -1, "%s: land on its right" % cloud.name)
	level.free()


func test_level_loads_in_the_tree() -> void:
	var level: Node = load(SCENE).instantiate()
	_tree.root.add_child(level)
	await _tree.physics_frame
	await _tree.physics_frame
	assert_true(level.get("player") != null, "heroine spawned")
	level.queue_free()
	await _tree.process_frame


func test_beach_leads_to_the_clouds() -> void:
	var beach: Node = load("res://scenes/levels/plage_4_1.tscn").instantiate()
	assert_eq(beach.get("next_level"), SCENE, "the beach leads to the clouds:")
	beach.free()
