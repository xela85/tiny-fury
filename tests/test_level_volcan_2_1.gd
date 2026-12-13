extends "res://tests/test_case.gd"
## Volcan 2-1: rock rafts on the lava, rhythmic geyser elevators and the
## chimney climb (docs/LEVEL_DESIGN.md). Fair layout, secrets, flags, the
## boss arena and the link from the jungle.

const Geyser := preload("res://scripts/hazards/geyser.gd")
const Raft := preload("res://scripts/level/lava_raft.gd")
const Player := preload("res://scripts/player/player.gd")

const SCENE := "res://scenes/levels/volcan_2_1.tscn"
const TILE := 64.0
const GY := 12
const MAX_GAP_TILES := 3
const MAX_STEP_UP_TILES := 2
## The chimney and the slide (act 3 and the top of act 4) are checked by
## their own test: they are vertical on purpose.
const CHIMNEY_COLS := Vector2i(128, 172)
const TICKS_PER_SECOND := 120

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func _frames(n: int) -> void:
	for i in n:
		await _tree.physics_frame


# --- Pure rules -------------------------------------------------------------

func test_geyser_launches_higher_than_a_jump() -> void:
	assert_true(Geyser.launch_velocity() < Player.JUMP_VELOCITY, "geyser stronger than a jump")
	var lift := Geyser.launch_velocity() * Geyser.launch_velocity() / (2.0 * Player.GRAVITY)
	assert_true(lift > 5.5 * TILE, "a geyser lifts her more than 5 rows (one chimney ledge), got %.0f" % lift)


func test_rhythmic_geyser_beats_and_warns() -> void:
	assert_true(Geyser.is_erupting(0.1), "erupts at the start of the cycle")
	assert_false(Geyser.is_erupting(Geyser.ACTIVE_TIME + 0.1), "rests after")
	assert_true(Geyser.is_erupting(Geyser.ACTIVE_TIME + Geyser.REST_TIME + 0.1), "and again")
	assert_false(Geyser.is_warning(Geyser.ACTIVE_TIME + 0.1), "no warning right after")
	assert_true(Geyser.is_warning(Geyser.ACTIVE_TIME + Geyser.REST_TIME - 0.5), "bubbles before erupting")
	assert_true(Geyser.WARN_TIME >= 1.0, "a 1 s warning")
	assert_true(Geyser.ACTIVE_TIME >= 1.0 and Geyser.REST_TIME <= 2.0, "never a long wait")
	assert_false(Geyser.is_erupting(0.1, 0.5), "phase shifts the beat")


func test_raft_waits_for_her_then_comes_back() -> void:
	assert_eq(Raft.next_cycle(0.0, 0.1, 8.0, false), 0.0, "empty raft waits at its bank:")
	assert_almost_eq(Raft.next_cycle(0.0, 0.1, 8.0, true), 0.1)
	assert_almost_eq(Raft.next_cycle(3.0, 0.1, 8.0, false), 3.1)
	assert_eq(Raft.next_cycle(7.95, 0.1, 8.0, false), 0.0, "back home, waits again:")


func test_rafts_are_calm() -> void:
	var level: Node = load(SCENE).instantiate()
	for raft in level.get_node("Rafts").get_children():
		var speed := Raft.top_speed(raft.travel.x, raft.period)
		assert_true(speed <= 170.0, "%s top speed %.0f px/s" % [raft.name, speed])
		assert_eq(raft.tiles, 3, "%s is 3 tiles wide:" % raft.name)
	level.free()


# --- Layout -----------------------------------------------------------------

## Columns a raft ever covers (a pit there may be wider than 3 tiles).
static func _raft_columns(level: Node) -> Dictionary:
	var cols := {}
	for raft in level.get_node("Rafts").get_children():
		var span: Vector2 = Raft.span_x(raft.position.x, raft.travel.x, raft.tiles * TILE)
		for c in range(int(floor(span.x / TILE)), int(ceil(span.y / TILE))):
			cols[c] = true
	return cols


## Top walkable row of a column (solid tile or the bridge), -1 for lava.
static func _top(ground: TileMapLayer, x: int, used: Rect2i) -> int:
	for y in range(used.position.y, used.end.y):
		var cell := Vector2i(x, y)
		if ground.get_cell_source_id(cell) == -1:
			continue
		if ground.get_cell_atlas_coords(cell).y == 2:
			continue # thin one-way platform
		return y
	return -1


## A thin platform within 4 columns before `x`, between the two heights.
static func _platform_helps(ground: TileMapLayer, x: int, from_row: int, to_row: int) -> bool:
	for dx in range(1, 5):
		for row in range(to_row, from_row):
			var cell := Vector2i(x - dx, row)
			if ground.get_cell_source_id(cell) != -1 and ground.get_cell_atlas_coords(cell).y == 2:
				return true
	return false


func test_layout_gaps_have_rafts_and_steps_are_small() -> void:
	var level: Node = load(SCENE).instantiate()
	var ground: TileMapLayer = level.get_node("Ground")
	var used := ground.get_used_rect()
	assert_true(used.size.x >= 210 and used.size.x <= 260, "~220 tiles long: %d" % used.size.x)
	var rafts := _raft_columns(level)
	var gap := 0
	var previous_top := -1
	for x in range(used.position.x, used.end.x):
		var top := _top(ground, x, used)
		if top == -1:
			gap += 1
			if not rafts.has(x):
				assert_true(gap <= MAX_GAP_TILES, "gap wider than %d tiles without a raft at column %d" % [MAX_GAP_TILES, x])
			continue
		gap = 0
		var in_chimney := x >= CHIMNEY_COLS.x and x <= CHIMNEY_COLS.y + 1
		if previous_top != -1 and not in_chimney and previous_top - top > MAX_STEP_UP_TILES:
			assert_true(_platform_helps(ground, x, previous_top, top), "step of %d tiles at column %d" % [previous_top - top, x])
		previous_top = top
	level.free()


func test_rafts_start_and_end_against_a_bank() -> void:
	var level: Node = load(SCENE).instantiate()
	var ground: TileMapLayer = level.get_node("Ground")
	var used := ground.get_used_rect()
	# Relay rafts meet in the middle: an end may touch another raft's end.
	var edges := {}
	for raft in level.get_node("Rafts").get_children():
		var half: float = raft.tiles * TILE / 2.0
		for end_x: float in [raft.position.x, raft.position.x + raft.travel.x]:
			edges[int(round((end_x - half) / TILE))] = true
			edges[int(round((end_x + half) / TILE))] = true
	for raft in level.get_node("Rafts").get_children():
		var half: float = raft.tiles * TILE / 2.0
		for end_x: float in [raft.position.x, raft.position.x + raft.travel.x]:
			var left := int(round((end_x - half) / TILE)) - 1
			var right := int(round((end_x + half) / TILE))
			var touches := _top(ground, left, used) == GY or _top(ground, right, used) == GY
			var relay := edges.has(left + 1) and edges.has(right) and \
					(_raft_meets(level, raft, left + 1) or _raft_meets(level, raft, right))
			assert_true(touches or relay, "%s end at x=%.0f touches a bank or a relay raft" % [raft.name, end_x])
	level.free()


## Another raft has an end edge on column `col`.
static func _raft_meets(level: Node, me: Node, col: int) -> bool:
	for raft in level.get_node("Rafts").get_children():
		if raft == me:
			continue
		var half: float = raft.tiles * TILE / 2.0
		for end_x: float in [raft.position.x, raft.position.x + raft.travel.x]:
			if int(round((end_x - half) / TILE)) == col or int(round((end_x + half) / TILE)) == col:
				return true
	return false


func test_the_chimney_climbs_thirty_rows_with_geyser_elevators() -> void:
	var level: Node = load(SCENE).instantiate()
	var ground: TileMapLayer = level.get_node("Ground")
	var used := ground.get_used_rect()
	assert_true(GY - used.position.y >= 30, "the level is at least 30 rows taller: %d" % (GY - used.position.y))
	var lifts := 0
	for geyser in level.get_node("Hazards").get_children():
		if not String(geyser.name).begins_with("Geyser"):
			continue
		var col := int(floor(geyser.position.x / TILE))
		if col >= 128 and col <= 145 and geyser.rhythm:
			lifts += 1
			# The ledge it lifts her to: a thin platform 4-6 rows above, over it.
			var row := int(floor(geyser.position.y / TILE))
			var found := false
			for dy in range(4, 7):
				var cell := Vector2i(col, row - dy)
				if ground.get_cell_source_id(cell) != -1:
					found = true
			assert_true(found, "%s lifts her onto a ledge" % geyser.name)
	assert_true(lifts >= 4, "geyser elevators in the chimney: %d" % lifts)
	level.free()


func test_every_act_has_the_mechanic_and_three_big_stars() -> void:
	var level: Node = load(SCENE).instantiate()
	var acts := [0, 0, 0, 0]
	var bounds := [59, 128, 153]
	var things: Array[Node] = []
	things.append_array(level.get_node("Rafts").get_children())
	for h in level.get_node("Hazards").get_children():
		if String(h.name).begins_with("Geyser"):
			things.append(h)
	for t in things:
		var col: float = (t as Node2D).position.x / TILE
		var act := 0
		while act < 3 and col >= bounds[act]:
			act += 1
		acts[act] += 1
	for i in 4:
		assert_true(acts[i] >= 1, "act %d has a raft or a geyser" % (i + 1))
	var big := 0
	var small := 0
	for child in level.get_node("Pickups").get_children():
		if child.name.begins_with("BigStar"):
			big += 1
			assert_eq(child.value, 5, "%s worth 5:" % child.name)
		elif child.name.begins_with("Star"):
			small += 1
	assert_eq(big, 3, "big stars:")
	assert_true(small >= 40 and small <= 60, "about 50 stars, got %d" % small)
	var entry: Dictionary = {}
	for e in GameProgress.LEVELS:
		if e["id"] == "volcan":
			entry = e
	assert_eq(entry["stars"], small + 5 * big, "world map max stars:")
	assert_true(level.get_node("Secrets").get_child_count() >= 1, "the cave behind the lava fall")
	assert_true(level.get_node("Signs").get_child_count() >= 2, "wordless hint signs")
	level.free()


func test_checkpoints_are_close_together() -> void:
	var level: Node = load(SCENE).instantiate()
	var xs: Array[float] = [(level.get_node("PlayerSpawn") as Node2D).position.x]
	for cp in level.get_node("Checkpoints").get_children():
		xs.append((cp as Node2D).position.x)
	xs.append((level.get_node("BossArena") as Node2D).position.x)
	xs.sort()
	for i in range(1, xs.size()):
		assert_true(xs[i] - xs[i - 1] <= 25 * TILE + 1, "flags %.0f and %.0f too far apart" % [xs[i - 1], xs[i]])
	level.free()


func test_content_and_links() -> void:
	var level: Node = load(SCENE).instantiate()
	assert_eq(level.get("level_id"), "volcan", "level id:")
	assert_true(level.get_node("EnemyMarkers").get_child_count() >= 6, "enough enemies")
	assert_true(level.get_node("Finish") != null, "finish flag")
	level.free()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	assert_eq(main.get("next_level"), SCENE, "level 1-1 leads to the volcano:")
	main.free()


# --- Multi-frame ------------------------------------------------------------

func test_raft_carries_her_across_the_lava() -> void:
	var level: Node = load(SCENE).instantiate()
	_tree.root.add_child(level)
	var player: CharacterBody2D = level.get_node("Player")
	var raft: Node2D = level.get_node("Rafts/Raft2")
	await _frames(3)
	player.global_position = raft.global_position + Vector2(0, -70)
	player.velocity = Vector2.ZERO
	var start_x := player.global_position.x
	await _frames(int(raft.period / 2.0 * TICKS_PER_SECOND))
	assert_false(player.is_respawning(), "still on the raft")
	assert_true(player.global_position.x - start_x > 5 * TILE, "carried to the far bank: moved %.0f" % (player.global_position.x - start_x))
	level.queue_free()
	await _tree.process_frame


func test_rhythmic_geyser_lifts_her_when_she_waits_on_it() -> void:
	var level: Node = load(SCENE).instantiate()
	_tree.root.add_child(level)
	var player: CharacterBody2D = level.get_node("Player")
	var geyser: Node2D = level.get_node("Hazards/Geyser3") # chimney floor
	await _frames(3)
	player.global_position = geyser.global_position + Vector2(0, -70)
	player.velocity = Vector2.ZERO
	var start_y := player.global_position.y
	var best := start_y
	for i in int(3.5 * TICKS_PER_SECOND):
		await _tree.physics_frame
		best = minf(best, player.global_position.y)
	assert_true(start_y - best > 4.5 * TILE, "lifted to the next ledge: %.0f px" % (start_y - best))
	level.queue_free()
	await _tree.process_frame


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
