extends "res://tests/test_case.gd"
## Banquise 3-1: fair layout, content, slippery ice, the link from the volcano
## and the redesign around cracked ice blocks + the big slide (4 acts, 3 big
## stars, a flag every 25 columns at most).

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
	assert_true(used.size.x >= 240 and used.size.x <= 300, "~260 tiles long: %d" % used.size.x)
	var gap := 0
	var previous_top := -1
	for x in range(used.position.x, used.end.x):
		for y in range(used.position.y, used.end.y):
			var cell := Vector2i(x, y)
			# Left end of a thin platform: reachable from a surface <= 3 rows below.
			if _is_thin(ground, cell) and not _is_thin(ground, cell + Vector2i.LEFT):
				var end := cell
				while _is_thin(ground, end + Vector2i.RIGHT):
					end += Vector2i.RIGHT
				assert_true(_has_surface_below(ground, cell, 3) or _has_surface_below(ground, end, 3),
						"platform at %s too high" % cell)
		# Steps and gaps are measured on solid ground (thin platforms are extras).
		var solid := _solid_top(ground, x, used)
		if solid == -1:
			gap += 1
			assert_true(gap <= MAX_GAP_TILES, "gap wider than %d tiles at column %d" % [MAX_GAP_TILES, x])
			continue
		gap = 0
		if previous_top != -1:
			assert_true(previous_top - solid <= MAX_STEP_UP_TILES, "step of %d at column %d" % [previous_top - solid, x])
		previous_top = solid
	level.free()


static func _is_thin(ground: TileMapLayer, cell: Vector2i) -> bool:
	return ground.get_cell_source_id(cell) != -1 and ground.get_cell_atlas_coords(cell).y == 2


static func _solid_top(ground: TileMapLayer, x: int, used: Rect2i) -> int:
	for y in range(used.position.y, used.end.y):
		var cell := Vector2i(x, y)
		if ground.get_cell_source_id(cell) != -1 and ground.get_cell_atlas_coords(cell).y != 2:
			return y
	return -1


## Something to stand on 1..`rows` rows below, within 4 columns on either side.
static func _has_surface_below(ground: TileMapLayer, cell: Vector2i, rows: int) -> bool:
	for dx in range(-4, 5):
		for dy in range(1, rows + 1):
			if ground.get_cell_source_id(cell + Vector2i(dx, dy)) != -1:
				return true
	return false


func test_ice_blocks_in_every_act_and_three_big_stars() -> void:
	var level: Node = load(SCENE).instantiate()
	var acts := [0, 0, 0, 0]
	var chains := {}
	for block in level.get_node("IceBlocks").get_children():
		var col := (block as Node2D).position.x / 64.0
		acts[0 if col < 63 else (1 if col < 129 else (2 if col < 200 else 3))] += 1
		if int(block.get(&"chain")) > 0:
			chains[block.get(&"chain")] = true
	# Act 3 is the slide (its twist): its ice is the slide, plus the act-2 ceiling.
	assert_true(acts[0] >= 4 and acts[1] >= 8 and acts[3] >= 4, "ice blocks per act: %s" % [acts])
	assert_true(chains.size() >= 4, "several walls that break at once")
	var slide: Area2D = level.get_node("IceSlide")
	var slide_col := slide.position.x / 64.0
	assert_true(slide_col >= 129 and slide_col < 200, "the big slide is in act 3")
	assert_true(slide.get(&"size").x >= 20 * 64, "a long slide")
	var big := 0
	var stars := 0
	for child in level.get_node("Pickups").get_children():
		if child.name.begins_with("BigStar"):
			big += 1
			assert_eq(child.value, 5, "%s worth 5:" % child.name)
		if child.name.begins_with("Star") or child.name.begins_with("BigStar"):
			stars += int(child.value)
	assert_eq(big, 3, "big stars:")
	assert_true(level.get_node("Signs").get_child_count() >= 3, "wordless hint signs")
	assert_eq(GameProgress.LEVELS[GameProgress.level_index("banquise")]["stars"], stars, "map counter max:")
	level.free()


func test_checkpoints_are_close_together() -> void:
	var level: Node = load(SCENE).instantiate()
	var xs: Array[float] = [(level.get_node("PlayerSpawn") as Node2D).position.x]
	for cp in level.get_node("Checkpoints").get_children():
		xs.append((cp as Node2D).position.x)
	xs.append((level.get_node("BossArena") as Node2D).position.x)
	xs.sort()
	for i in range(1, xs.size()):
		assert_true(xs[i] - xs[i - 1] <= 25 * 64 + 1, "flags %.0f and %.0f too far apart" % [xs[i - 1], xs[i]])
	level.free()


func test_content_and_links() -> void:
	var level: Node = load(SCENE).instantiate()
	assert_true(level.get_node("Checkpoints").get_child_count() >= 4, "a flag every ~30 columns")
	assert_true(level.get_node("Hazards").get_child_count() >= 3, "ice spikes")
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
