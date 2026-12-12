extends "res://tests/test_case.gd"
## Banquise 3-1: fair layout, content, slippery ice and the link from the volcano.

const Player := preload("res://scripts/player/player.gd")

const SCENE := "res://scenes/levels/banquise_3_1.tscn"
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
	assert_true(level.get_node("Hazards").get_child_count() >= 4, "ice spikes")
	assert_true(level.get_node("EnemyMarkers").get_child_count() >= 8, "enough enemies")
	assert_true(level.get_node("Finish") != null, "finish flag")
	level.free()
	var volcano: Node = load("res://scenes/levels/volcan_2_1.tscn").instantiate()
	assert_eq(volcano.get("next_level"), SCENE, "the volcano leads to the ice floe:")
	volcano.free()


func test_ice_is_slippery_but_gentle() -> void:
	var on_snow := Player.step_horizontal(0.0, 1.0, 0.1)
	var on_ice := Player.step_horizontal(0.0, 1.0, 0.1, 1.0, true)
	assert_true(on_ice > 0.0 and on_ice < on_snow, "slower to start on ice")
	var snow_stop := Player.step_horizontal(Player.RUN_SPEED, 0.0, 0.1)
	var ice_stop := Player.step_horizontal(Player.RUN_SPEED, 0.0, 0.1, 1.0, true)
	assert_true(ice_stop > snow_stop, "slides on after letting go")
	# A full run stops within ~1.5 s (about 4 tiles): gentle for a child.
	var vx := Player.RUN_SPEED
	var time := 0.0
	while vx > 0.0:
		vx = Player.step_horizontal(vx, 0.0, 1.0 / 60.0, 1.0, true)
		time += 1.0 / 60.0
	assert_true(time < 1.8, "stops in under 1.8 s on ice, took %f" % time)


func test_level_has_ice_and_snow_tiles() -> void:
	var level: Node = load(SCENE).instantiate()
	var ground: TileMapLayer = level.get_node("Ground")
	var ice := 0
	var snow := 0
	for cell in ground.get_used_cells():
		var data := ground.get_cell_tile_data(cell)
		if data.get_custom_data("slippery"):
			ice += 1
		elif ground.get_cell_atlas_coords(cell).y == 0:
			snow += 1
	assert_true(ice >= 40, "ice tiles")
	assert_true(snow >= 40, "snow tiles to rest on")
	level.free()
