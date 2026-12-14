extends "res://tests/test_case.gd"
## Volcan 2-1: fair layout (gaps, steps), content, geysers and the link from 1-1.

const Geyser := preload("res://scripts/hazards/geyser.gd")
const Player := preload("res://scripts/player/player.gd")
const Progress := preload("res://scripts/progress.gd")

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
	assert_true(used.size.x >= 250 and used.size.x <= 300, "~260 tiles long: %d" % used.size.x)
	assert_true(used.position.y <= -16, "a tall level (the chimney), top row %d" % used.position.y)
	var raft_cols := _raft_columns(level)
	var geyser_cols := _geyser_columns(level)
	var gap := 0
	var previous_top := -1
	for x in range(used.position.x, used.end.x):
		# Walkable "floor" of the column: top solid tile (thin platforms are
		# one-way and checked apart).
		var top := -1
		for y in range(used.position.y, used.end.y):
			var cell := Vector2i(x, y)
			if ground.get_cell_source_id(cell) == -1:
				continue
			if ground.get_cell_atlas_coords(cell).y == 2:
				if not geyser_cols.has(x):
					assert_true(_has_surface_below(ground, cell), "platform %s too high" % cell)
				continue
			top = y
			break
		if top == -1:
			gap += 1
			if raft_cols.has(x):
				continue
			assert_true(gap <= MAX_GAP_TILES, "gap wider than %d tiles at column %d" % [MAX_GAP_TILES, x])
			continue
		gap = 0
		if previous_top != -1 and not geyser_cols.has(x):
			assert_true(previous_top - top <= MAX_STEP_UP_TILES,
					"step of %d tiles at column %d" % [previous_top - top, x])
		previous_top = top
	level.free()


## Columns a raft sweeps over: pits there may be wider than 3 tiles.
static func _raft_columns(level: Node) -> Dictionary:
	var cols := {}
	for raft in level.get_node("Rafts").get_children():
		var half: float = float(raft.get("tiles")) * 32.0
		var x0: float = raft.position.x
		var x1: float = x0 + (raft.get("travel") as Vector2).x
		for c in range(int(floor((minf(x0, x1) - half) / 64.0)), int(ceil((maxf(x0, x1) + half) / 64.0)) + 1):
			cols[c] = true
	return cols


## Columns within 6 of a geyser: it lifts her, so platforms may be high and
## walls tall there (the chimney).
static func _geyser_columns(level: Node) -> Dictionary:
	var cols := {}
	for geyser in level.get_node("Hazards").get_children():
		if not String(geyser.name).begins_with("Geyser"):
			continue
		var c := int(floor((geyser as Node2D).position.x / 64.0))
		for dx in range(-6, 7):
			cols[c + dx] = true
	return cols


## Something to stand on 1..2 rows below, within 4 columns on either side.
static func _has_surface_below(ground: TileMapLayer, cell: Vector2i) -> bool:
	for dx in range(-4, 5):
		for dy in range(1, MAX_STEP_UP_TILES + 1):
			if ground.get_cell_source_id(cell + Vector2i(dx, dy)) != -1:
				return true
	return false


func test_every_act_uses_rafts_or_geysers_and_has_three_big_stars() -> void:
	var level: Node = load(SCENE).instantiate()
	var acts := [0, 0, 0, 0]
	var mechanics: Array[Node] = []
	mechanics.append_array(level.get_node("Rafts").get_children())
	for geyser in level.get_node("Hazards").get_children():
		if String(geyser.name).begins_with("Geyser"):
			assert_true(geyser.rhythm_period > 0.0, "%s has a rhythm" % geyser.name)
			mechanics.append(geyser)
	for m in mechanics:
		var col := (m as Node2D).position.x / 64.0
		acts[0 if col < 63 else (1 if col < 131 else (2 if col < 200 else 3))] += 1
	for i in 4:
		assert_true(acts[i] >= 1, "act %d has a raft or a geyser" % (i + 1))
	assert_true(level.get_node("Rafts").get_child_count() >= 5, "rafts in relay")
	var big := 0
	for node in level.find_children("BigStar*", "", true, false):
		big += 1
		assert_eq(node.value, 5, "%s worth 5:" % node.name)
	assert_eq(big, 3, "big stars:")
	assert_eq(level.get_node("Secrets").get_child_count(), 1, "secret rooms:")
	assert_true(level.get_node("Signs").get_child_count() >= 3, "wordless hint signs")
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


func test_star_count_matches_the_progress_max() -> void:
	var level: Node = load(SCENE).instantiate()
	var regular := 0
	for child in level.get_node("Pickups").get_children():
		if String(child.name).begins_with("Star"):
			regular += 1
	assert_true(regular >= 35 and regular <= 50, "about 40 stars, got %d" % regular)
	var maximum := regular + 15
	var listed := 0
	for l in Progress.LEVELS:
		if l["id"] == "volcan":
			listed = l["stars"]
	assert_eq(listed, maximum, "Progress.LEVELS stars for the volcano:")
	level.free()


func test_the_sky_covers_the_chimney() -> void:
	var level: Node = load(SCENE).instantiate()
	var fill: Control = level.get_node("Background/SkyFill")
	var ground: TileMapLayer = level.get_node("Ground")
	var top := float(ground.get_used_rect().position.y) * 64.0
	assert_true(fill.position.y <= top, "extra sky above the highest tile (the camera stops there)")
	assert_true(fill.position.y + fill.size.y >= -50.0, "extra sky meets the painted sky")
	level.free()


func test_content_and_links() -> void:
	var level: Node = load(SCENE).instantiate()
	assert_true(level.get_node("Checkpoints").get_child_count() >= 10, "a flag at every act and novelty")
	assert_true(level.get_node("Hazards").get_child_count() >= 10, "bushes + geysers")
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
	assert_eq(boss.name, "AnkylosaureBoss", "the volcano boss (le Bouchon):")
	var finish: Node = level.get_node("Finish")
	assert_true(finish.global_position.x > arena.global_position.x, "flag inside the arena")
	assert_true(finish.global_position.x < arena.global_position.x + arena.width, "flag inside the arena")
	level.queue_free()
	await _tree.process_frame
