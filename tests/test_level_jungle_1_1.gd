extends "res://tests/test_case.gd"
## Jungle 1-1: level rules (pure helpers), layout fairness (gaps, steps),
## content counts, checkpoints, falling into a pit and the finish flag.

const Level := preload("res://scripts/level/level.gd")
const Checkpoint := preload("res://scripts/level/checkpoint.gd")
const FinishFlag := preload("res://scripts/level/finish_flag.gd")
const Health := preload("res://scripts/player/health.gd")

const SCENE := "res://scenes/levels/jungle_1_1.tscn"
const TICKS_PER_SECOND := 120
const MAX_GAP_TILES := 3
const MAX_STEP_UP_TILES := 2

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func _frames(n: int) -> void:
	for i in n:
		await _tree.physics_frame


func _spawn() -> Node:
	var level: Node = load(SCENE).instantiate()
	_tree.root.add_child(level)
	return level


func _cleanup(level: Node) -> void:
	level.queue_free()
	await _tree.process_frame


# --- Pure helpers -----------------------------------------------------------

func test_camera_limits_keep_short_levels_at_the_bottom() -> void:
	var limits := Level.camera_limits(Rect2(0, 0, 8000, 1024), Vector2(1920, 1080))
	assert_eq(limits.position, Vector2i(0, -56), "top-left:")
	assert_eq(limits.end, Vector2i(8000, 1024), "bottom-right:")
	var tall := Level.camera_limits(Rect2(0, -500, 8000, 2000), Vector2(1920, 1080))
	assert_eq(tall.position.y, -500, "tall level keeps its top:")
	var narrow := Level.camera_limits(Rect2(0, 0, 1000, 1200), Vector2(1920, 1080))
	assert_eq(narrow.end.x, 1920, "narrow level is at least one screen wide:")


func test_respawn_point_is_above_the_flag() -> void:
	var p := Checkpoint.respawn_point_for(Vector2(500, 772))
	assert_almost_eq(p.x, 500.0)
	assert_true(p.y < 772.0 - 60.0, "feet above the ground, got %s" % p)
	assert_eq(Level.body_position_for_feet(Vector2(10, 100)), Checkpoint.respawn_point_for(Vector2(10, 100)))


func test_finish_party_bursts_alternate_and_climb() -> void:
	var first := FinishFlag.burst_offset(0)
	var second := FinishFlag.burst_offset(1)
	var last := FinishFlag.burst_offset(FinishFlag.PARTY_BURSTS - 1)
	assert_true(first.x < 0.0 and second.x > 0.0, "left then right")
	assert_true(last.y < first.y, "later bursts are higher")


# --- Layout -----------------------------------------------------------------

## Thin platforms and the bridge are one-way (jump through from below).
static func _is_one_way(ground: TileMapLayer, cell: Vector2i) -> bool:
	var coords := ground.get_cell_atlas_coords(cell)
	return coords.y == 2 or coords == Vector2i(3, 1)


func test_layout_gaps_and_steps_are_small() -> void:
	var level: Node = load(SCENE).instantiate()
	var ground: TileMapLayer = level.get_node("Ground")
	var used := ground.get_used_rect()
	assert_true(used.size.x >= 110 and used.size.x <= 140, "~120 tiles long: %d" % used.size.x)
	var gap := 0
	var previous_top := -1
	for x in range(used.position.x, used.end.x):
		# Walkable "floor" of the column: top solid tile, or a bridge.
		var top := -1
		for y in range(used.position.y, used.end.y):
			var cell := Vector2i(x, y)
			if ground.get_cell_source_id(cell) == -1:
				continue
			if _is_one_way(ground, cell) and ground.get_cell_atlas_coords(cell).y == 2:
				# Thin platform: must be <= 2 rows above another surface nearby.
				assert_true(_has_surface_below(ground, cell), "platform %s too high" % cell)
				continue
			top = y
			break
		if top == -1:
			gap += 1
			assert_true(gap <= MAX_GAP_TILES, "gap wider than %d tiles at column %d" % [MAX_GAP_TILES, x])
			continue
		gap = 0
		if previous_top != -1:
			assert_true(previous_top - top <= MAX_STEP_UP_TILES,
					"step of %d tiles at column %d" % [previous_top - top, x])
		previous_top = top
	level.free()


## Something to stand on 1..2 rows below, within 4 columns on either side.
static func _has_surface_below(ground: TileMapLayer, cell: Vector2i) -> bool:
	for dx in range(-4, 5):
		for dy in range(1, MAX_STEP_UP_TILES + 1):
			if ground.get_cell_source_id(cell + Vector2i(dx, dy)) != -1:
				return true
	return false


func test_level_content() -> void:
	var level: Node = load(SCENE).instantiate()
	var stars := 0
	var bolts := 0
	for child in level.get_node("Pickups").get_children():
		if child.name.begins_with("Star"):
			stars += 1
		elif child.name.begins_with("Bolt"):
			bolts += 1
	assert_true(stars >= 25 and stars <= 40, "about 30 stars, got %d" % stars)
	assert_true(bolts >= 4 and bolts <= 6, "4-5 bolts, got %d" % bolts)
	var bushes := level.get_node("Hazards").get_child_count()
	assert_true(bushes >= 2 and bushes <= 5, "a few spiky bushes, got %d" % bushes)
	var raptors := 0
	var pteros := 0
	for marker in level.get_node("EnemyMarkers").get_children():
		assert_true(marker is Marker2D, "%s is a Marker2D" % marker.name)
		if marker.name.begins_with("Raptor"):
			raptors += 1
		elif marker.name.begins_with("Pterodactyl"):
			pteros += 1
	assert_true(raptors >= 6 and raptors <= 8, "6-8 raptor markers, got %d" % raptors)
	assert_true(pteros >= 2 and pteros <= 3, "2-3 pterodactyl markers, got %d" % pteros)
	var finish: Node2D = level.get_node("Finish")
	var spawn: Node2D = level.get_node("PlayerSpawn")
	assert_true(finish.position.x - spawn.position.x > 100 * 64, "finish far from the start")
	level.free()


func test_enemy_markers_sorted_by_prefix() -> void:
	var level: Node = _spawn()
	var raptors: Array[Marker2D] = level.enemy_markers("Raptor")
	assert_true(raptors.size() >= 6, "raptor markers found")
	for i in range(1, raptors.size()):
		assert_true(raptors[i - 1].global_position.x <= raptors[i].global_position.x, "sorted left to right")
	assert_eq(level.enemy_markers().size(), level.get_node("EnemyMarkers").get_child_count(), "no prefix = all")
	await _cleanup(level)


# --- Multi-frame ------------------------------------------------------------

func test_checkpoint_raises_flag_and_sets_respawn() -> void:
	var level := _spawn()
	var player: CharacterBody2D = level.get_node("Player")
	var cp: Area2D = level.get_node("Checkpoints/Checkpoint1")
	var reached: Array[Node] = []
	cp.reached.connect(func(c: Area2D) -> void: reached.append(c))
	await _frames(5)
	assert_false(cp.active, "flag down at start")
	player.global_position = cp.global_position + Vector2(0, -64)
	await _frames(4)
	assert_true(cp.active, "flag raised on touch")
	assert_eq(reached.size(), 1, "reached emitted once:")
	assert_eq(cp.get_node("Flag").texture, Checkpoint.TEX_UP, "flag texture up:")
	assert_eq(player.respawn_point, cp.respawn_point(), "respawn point moved to the flag:")
	await _cleanup(level)


func test_fall_in_pit_respawns_at_checkpoint_without_losing_hearts() -> void:
	var level := _spawn()
	var player: CharacterBody2D = level.get_node("Player")
	var camera: Camera2D = player.get_node("Camera2D")
	var cp: Area2D = level.get_node("Checkpoints/Checkpoint1")
	await _frames(5)
	cp.activate(player)
	player.take_hit(player.global_position + Vector2(-40, 0))
	player.health.invincible_left = 0.0
	var hearts: int = player.health.current
	# Drop her into the first pit (columns 18-19).
	player.global_position = Vector2(19 * 64, 1170)
	player.velocity = Vector2.ZERO
	var respawned: Array[bool] = []
	player.respawned.connect(func() -> void: respawned.append(true))
	await _frames(int(0.2 * TICKS_PER_SECOND))
	assert_true(player.is_respawning(), "fell out of the level")
	assert_true(respawned.is_empty(), "waits before reappearing")
	await _frames(int((player.RESPAWN_DELAY) * TICKS_PER_SECOND))
	assert_false(respawned.is_empty(), "reappeared after ~0.5 s")
	assert_true(player.global_position.distance_to(cp.respawn_point()) < 40.0,
			"at the checkpoint, got %s" % player.global_position)
	assert_true(player.health.current >= hearts, "no heart lost by falling")
	assert_true(camera.get_screen_center_position().distance_to(player.global_position) < 1200.0,
			"camera snapped back to her")
	await _cleanup(level)


func test_finish_flag_party_stops_the_heroine_then_restarts() -> void:
	var level := _spawn()
	level.restart_delay = 0.5
	var player: CharacterBody2D = level.get_node("Player")
	var finish: Area2D = level.get_node("Finish")
	var finished: Array[bool] = []
	level.finished.connect(func() -> void: finished.append(true))
	await _frames(5)
	assert_true(finish.locked, "flag locked until the T-Rex is calm")
	player.global_position = finish.global_position + Vector2(-20, -70)
	await _frames(4)
	assert_eq(finished.size(), 0, "a locked flag does nothing:")
	player.global_position = level.spawn_point()
	await _frames(2)
	finish.unlock()
	player.global_position = finish.global_position + Vector2(-20, -70)
	await _frames(4)
	assert_eq(finished.size(), 1, "finished emitted once:")
	assert_true(finish.done, "flag party started")
	assert_false(player.controls_enabled, "heroine stops at the flag")
	await _frames(int(0.6 * TICKS_PER_SECOND))
	assert_true(player.controls_enabled, "controls back after the restart")
	assert_true(player.global_position.distance_to(level.spawn_point()) < 40.0,
			"back at the start, got %s" % player.global_position)
	await _cleanup(level)
