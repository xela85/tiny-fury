extends "res://tests/test_case.gd"
## Lune 8-1 (the Moon): moon bubbles (low gravity), fair layout, secrets,
## place on the map just before the cloud finale.

const Bubble := preload("res://scripts/level/low_gravity.gd")
const Player := preload("res://scripts/player/player.gd")

const SCENE := "res://scenes/levels/lune_8_1.tscn"
const TILE := 64.0
const MAX_GAP_TILES := 3
const MAX_FLAG_SPACING := 25
## Without a bubble she jumps ~3.4 tiles high; in a bubble the main path
## asks for 4 at most (even a short tap makes it), craters of 8 at most.
const MAX_STEP_TILES := 3
const MAX_MOON_STEP := 4
const MAX_MOON_GAP := 8

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func _in_bubble(level: Node, col: int) -> bool:
	for b in level.get_node("Bubbles").get_children():
		var x0: float = (b as Node2D).position.x
		var size: Vector2 = b.get(&"size")
		if x0 <= col * TILE + 1.0 and x0 + size.x >= (col + 1) * TILE - 1.0:
			return true
	return false


func _top_row(ground: TileMapLayer, col: int) -> int:
	var used := ground.get_used_rect()
	for y in range(used.position.y, used.end.y):
		if ground.get_cell_source_id(Vector2i(col, y)) != -1:
			return y
	return -1


func test_on_the_map_before_the_clouds() -> void:
	var i := GameProgress.level_index("lune")
	assert_true(i >= 0, "on the map")
	assert_eq(GameProgress.LEVELS[i - 1]["id"], "bonbons", "after the candy factory:")
	assert_eq(GameProgress.LEVELS[i + 1]["id"], "musique", "the Music world comes next:")
	var level: Node = load(SCENE).instantiate()
	assert_eq(String(level.get(&"level_id")), "lune")
	assert_eq(level.get(&"music"), &"lune_loop", "own music:")
	assert_eq(level.get(&"next_level"), GameProgress.LEVELS[i + 1]["scene"], "leads to the Music world:")
	level.free()
	var bonbons: Node = load("res://scenes/levels/bonbons_6_1.tscn").instantiate()
	assert_eq(bonbons.get(&"next_level"), SCENE, "the candy factory leads here:")
	bonbons.free()


## Wide craters and high walls only where a moon bubble helps, and never
## too much for a short tap.
func test_craters_and_walls_are_fair() -> void:
	var level: Node = load(SCENE).instantiate()
	var ground: TileMapLayer = level.get_node("Ground")
	var used := ground.get_used_rect()
	var gap := 0
	for x in range(used.position.x, used.end.x):
		if _top_row(ground, x) != -1:
			gap = 0
			continue
		gap += 1
		var limit := MAX_MOON_GAP if _in_bubble(level, x) else MAX_GAP_TILES
		assert_true(gap <= limit, "crater too wide at column %d" % x)
	for x in range(used.position.x + 1, used.end.x):
		var a := _top_row(ground, x - 1)
		var b := _top_row(ground, x)
		if a == -1 or b == -1 or a - b <= MAX_STEP_TILES:
			continue
		assert_true(_in_bubble(level, x - 1), "wall at column %d needs a bubble" % x)
		assert_true(a - b <= MAX_MOON_STEP, "wall at column %d too high" % x)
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
	assert_eq(total, GameProgress.LEVELS[GameProgress.level_index("lune")]["stars"], "map star count matches:")
	level.free()


func test_bubble_rules() -> void:
	assert_almost_eq(Bubble.moon_velocity(100.0, 0.5, true), 100.0, 0.001, "nothing on the floor")
	var vy := Bubble.moon_velocity(0.0, 0.1, false) + Player.GRAVITY * 0.1
	assert_almost_eq(vy, Player.GRAVITY * Bubble.GRAVITY_SCALE * 0.1, 0.01, "weaker gravity")
	assert_true(Bubble.moon_velocity(2000.0, 0.1, false) <= Bubble.MAX_FALL, "gentle fall")
	var normal := 980.0 * 980.0 / (2.0 * Player.GRAVITY)
	assert_almost_eq(Bubble.jump_height(980.0) / normal, 1.0 / Bubble.GRAVITY_SCALE, 0.01, "2.5 times higher")


## In the real level: a jump in the first bubble goes much higher.
func test_moon_jump_in_the_first_bubble() -> void:
	var level: Node = load(SCENE).instantiate()
	_tree.root.add_child(level)
	await _tree.physics_frame
	var player: CharacterBody2D = level.get(&"player")
	var bubble: Node2D = level.get_node("Bubbles/Bubble1")
	var floor_y := (bubble.position.y + float(bubble.get(&"size").y)) - TILE + 6.0
	player.global_position = Vector2(bubble.position.x + 3 * TILE, floor_y - 61.0)
	for i in 10:
		await _tree.physics_frame
	var start_y := player.global_position.y
	player.velocity.y = Player.JUMP_VELOCITY
	var top := start_y
	for i in 120:
		await _tree.physics_frame
		top = minf(top, player.global_position.y)
	assert_true(start_y - top > 4.0 * TILE, "moon jump (%.0f px)" % (start_y - top))
	level.queue_free()
	await _tree.process_frame
