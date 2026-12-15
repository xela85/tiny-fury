extends "res://tests/test_case.gd"
## Jardin 7-1 (Giant Garden): magic seeds (stalks and bridges), fair layout,
## secrets, place on the map between the beach and the candy factory.

const Seed := preload("res://scripts/level/magic_seed.gd")
const Player := preload("res://scripts/player/player.gd")

const SCENE := "res://scenes/levels/jardin_7_1.tscn"
const TILE := 64.0
const MAX_GAP_TILES := 3
const MAX_FLAG_SPACING := 25
## She jumps ~3.4 tiles: any higher step needs a stalk.
const MAX_STEP_TILES := 3

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func _bridged(level: Node, col: int) -> bool:
	for s in level.get_node("Seeds").get_children():
		if int(s.get(&"mode")) != Seed.Mode.BRIDGE:
			continue
		var x0: float = (s as Node2D).position.x + float(s.get(&"bridge_from"))
		var x1: float = x0 + float(s.get(&"length"))
		if x0 <= col * TILE + 1.0 and x1 >= (col + 1) * TILE - 1.0:
			return true
	return false


func _top_row(ground: TileMapLayer, col: int) -> int:
	var used := ground.get_used_rect()
	for y in range(used.position.y, used.end.y):
		if ground.get_cell_source_id(Vector2i(col, y)) != -1:
			return y
	return -1


func test_on_the_map_between_beach_and_candy() -> void:
	var i := GameProgress.level_index("jardin")
	assert_true(i >= 0, "on the map")
	assert_eq(GameProgress.LEVELS[i - 1]["id"], "plage", "after the beach:")
	assert_eq(GameProgress.LEVELS[i + 1]["id"], "bonbons", "before the candy factory:")
	var level: Node = load(SCENE).instantiate()
	assert_eq(String(level.get(&"level_id")), "jardin")
	assert_eq(level.get(&"music"), &"jardin_loop", "own music:")
	assert_eq(level.get(&"next_level"), GameProgress.LEVELS[i + 1]["scene"], "leads to the candy factory:")
	level.free()
	var plage: Node = load("res://scenes/levels/plage_4_1.tscn").instantiate()
	assert_eq(plage.get(&"next_level"), SCENE, "the beach leads here:")
	plage.free()


## Every pit is narrow or bridged by a seed's vine.
func test_pits_are_small_or_bridged() -> void:
	var level: Node = load(SCENE).instantiate()
	var ground: TileMapLayer = level.get_node("Ground")
	var used := ground.get_used_rect()
	var gap := 0
	for x in range(used.position.x, used.end.x):
		if _top_row(ground, x) != -1 or _bridged(level, x):
			gap = 0
			continue
		gap += 1
		assert_true(gap <= MAX_GAP_TILES, "wide gap without a bridge at column %d" % x)
	level.free()


## Every step up too high to jump has a stalk seed right before it.
func test_high_cliffs_have_a_stalk() -> void:
	var level: Node = load(SCENE).instantiate()
	var ground: TileMapLayer = level.get_node("Ground")
	var stalks := {}
	for s in level.get_node("Seeds").get_children():
		if int(s.get(&"mode")) == Seed.Mode.STALK:
			stalks[int((s as Node2D).position.x / TILE)] = float(s.get(&"height"))
	var used := ground.get_used_rect()
	for x in range(used.position.x + 1, used.end.x):
		var a := _top_row(ground, x - 1)
		var b := _top_row(ground, x)
		if a == -1 or b == -1 or a - b <= MAX_STEP_TILES:
			continue
		assert_true(stalks.has(x - 1), "cliff at column %d needs a stalk" % x)
		if stalks.has(x - 1):
			assert_almost_eq(stalks[x - 1], (a - b) * TILE, 0.5, "stalk %d flush with the top:" % x)
	level.free()


func test_flags_are_close_together() -> void:
	var level: Node = load(SCENE).instantiate()
	var xs: Array[float] = [(level.get_node("PlayerSpawn") as Node2D).position.x]
	for cp in level.get_node("Checkpoints").get_children():
		xs.append((cp as Node2D).position.x)
	xs.append((level.get_node("BossArena") as Node2D).position.x)
	xs.sort()
	for i in range(1, xs.size()):
		assert_true(xs[i] - xs[i - 1] <= MAX_FLAG_SPACING * TILE, "flags %d and %d too far apart" % [i - 1, i])
	level.free()


func test_three_big_secret_stars_and_map_count() -> void:
	var level: Node = load(SCENE).instantiate()
	var big := 0
	var total := 0
	for p in level.get_node("Pickups").get_children():
		if p.get("value") != null:
			total += int(p.get("value"))
			if int(p.get("value")) > 1:
				big += 1
	assert_eq(big, 3, "big stars:")
	assert_eq(total, GameProgress.LEVELS[GameProgress.level_index("jardin")]["stars"], "map star count matches:")
	level.free()


func test_seed_rules() -> void:
	assert_true(Seed.is_touch(Vector2(30, 0), Vector2.ZERO), "standing on it")
	assert_false(Seed.is_touch(Vector2(200, 0), Vector2.ZERO), "beside it")
	assert_false(Seed.is_touch(Vector2(0, -200), Vector2.ZERO), "jumping high over it")
	assert_almost_eq(Seed.eased(0.5), 0.5, 0.001)
	assert_almost_eq(Seed.step_growth(0.9, 1.0, true, 0.0), 1.0, 0.001, "never past full")
	assert_true(Seed.step_growth(0.0, 0.1, false, 512.0) > Seed.step_growth(0.0, 0.1, true, 0.0), "bridges roll out fast")
	var leaves := Seed.leaf_heights(320.0)
	assert_true(leaves.size() >= 1, "a ladder of leaves")
	for i in leaves.size():
		var below := 0.0 if i == 0 else leaves[i - 1]
		assert_true(leaves[i] - below < 3.4 * TILE, "each leaf within a jump")


## In the real level: walking onto the first seed grows the stalk, which
## lifts her onto the high lawn.
func test_first_stalk_lifts_her() -> void:
	var level: Node = load(SCENE).instantiate()
	_tree.root.add_child(level)
	await _tree.physics_frame
	var player: CharacterBody2D = level.get(&"player")
	var seed_node: Node2D = level.get_node("Seeds/Seed1")
	player.global_position = seed_node.global_position + Vector2(0, -61)
	player.velocity = Vector2.ZERO
	for i in 260:
		await _tree.physics_frame
	assert_true(seed_node.get(&"grown"), "sprouted")
	var lifted: float = seed_node.global_position.y - (player.global_position.y + 60.0)
	assert_true(lifted > 300.0, "lifted onto the lawn (%.0f px)" % lifted)
	level.queue_free()
	await _tree.process_frame
