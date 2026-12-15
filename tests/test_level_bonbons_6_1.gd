extends "res://tests/test_case.gd"
## Bonbons 6-1 (candy factory): conveyor belts and lollipop levers, fair
## layout, secrets, place on the map just before the cloud finale.

const Belt := preload("res://scripts/level/conveyor_belt.gd")
const Lever := preload("res://scripts/level/candy_lever.gd")
const Player := preload("res://scripts/player/player.gd")

const SCENE := "res://scenes/levels/bonbons_6_1.tscn"
const TILE := 64.0
const MAX_GAP_TILES := 3
const MAX_FLAG_SPACING := 25

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func _on_belt(level: Node, col: int) -> bool:
	for b in level.get_node("Belts").get_children():
		var half := float(b.get("tiles")) * TILE / 2.0
		var x := (b as Node2D).position.x
		if x - half <= col * TILE + 1.0 and x + half >= (col + 1) * TILE - 1.0:
			return true
	return false


func test_on_the_map_before_the_clouds() -> void:
	var i := GameProgress.level_index("bonbons")
	assert_true(i >= 0, "on the map")
	assert_eq(GameProgress.LEVELS[i + 1]["id"], "nuages", "the clouds stay the finale:")
	var level: Node = load(SCENE).instantiate()
	assert_eq(String(level.get(&"level_id")), "bonbons")
	assert_eq(level.get(&"music"), &"bonbons_loop", "own music:")
	assert_eq(level.get(&"next_level"), GameProgress.LEVELS[i + 1]["scene"], "leads to the clouds:")
	assert_true(level.get(&"jelly_enemies"), "gummy enemies")
	level.free()
	var jardin: Node = load("res://scenes/levels/jardin_7_1.tscn").instantiate()
	assert_eq(jardin.get(&"next_level"), SCENE, "the garden leads here:")
	jardin.free()


## Every pit is narrow or bridged by a belt.
func test_pits_are_small_or_have_a_belt() -> void:
	var level: Node = load(SCENE).instantiate()
	var ground: TileMapLayer = level.get_node("Ground")
	var used := ground.get_used_rect()
	var gap := 0
	for x in range(used.position.x, used.end.x):
		var solid := false
		for y in range(used.position.y, used.end.y):
			if ground.get_cell_source_id(Vector2i(x, y)) != -1:
				solid = true
				break
		if solid or _on_belt(level, x):
			gap = 0
			continue
		gap += 1
		assert_true(gap <= MAX_GAP_TILES, "wide gap without a belt at column %d" % x)
	level.free()


func test_belts_are_slower_than_her_run_and_levers_have_belts() -> void:
	var level: Node = load(SCENE).instantiate()
	var chains := {}
	for b in level.get_node("Belts").get_children():
		assert_true(float(b.get("speed")) < Player.RUN_SPEED * 0.8, "%s walkable against" % b.name)
		chains[int(b.get("chain"))] = true
	var levers := level.get_node("Levers").get_children()
	assert_true(levers.size() >= 3, "three lollipop levers")
	for lv in levers:
		assert_true(chains.has(int(lv.get("chain"))), "%s moves some belts" % lv.name)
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
	assert_eq(total, GameProgress.LEVELS[GameProgress.level_index("bonbons")]["stars"], "map star count matches:")
	level.free()


func test_belt_rules() -> void:
	var top := Vector2(500, 300)
	assert_true(Belt.is_riding(Vector2(500, 302), 28.0, top, 384.0, true), "standing in the middle")
	assert_true(Belt.is_riding(Vector2(300, 300), 28.0, top, 384.0, true), "a foot on the edge")
	assert_false(Belt.is_riding(Vector2(500, 300), 28.0, top, 384.0, false), "jumping")
	assert_false(Belt.is_riding(Vector2(500, 250), 28.0, top, 384.0, true), "on something higher")
	assert_false(Belt.is_riding(Vector2(800, 300), 28.0, top, 384.0, true), "beside it")
	assert_almost_eq(Belt.carry(-1, 170.0, 0.5), -85.0)


func test_lever_rules() -> void:
	var foot := Vector2(0, 0)
	var head := Vector2(0, -Lever.HEIGHT)
	assert_true(Lever.is_touch(Vector2(10, -60), head, foot), "walks into the stick")
	assert_false(Lever.is_touch(Vector2(200, -60), head, foot), "far away")
	assert_true(Lever.hit_by_scream(Vector2(-200, -150), 1, head, 220.0), "scream towards it")
	assert_false(Lever.hit_by_scream(Vector2(-200, -150), -1, head, 220.0), "scream the other way")


## In the real level: she stands on a belt and is carried; pulling the lever
## turns its belts around.
func test_belt_carries_her_and_lever_flips_its_chain() -> void:
	var level: Node = load(SCENE).instantiate()
	_tree.root.add_child(level)
	await _tree.physics_frame
	var player: CharacterBody2D = level.get(&"player")
	var belt: Node2D = level.get_node("Belts/Belt1")
	player.global_position = belt.global_position + Vector2(-100, -Belt.PLAYER_FEET - 4)
	player.velocity = Vector2.ZERO
	for i in 20:
		await _tree.physics_frame
	var x0 := player.global_position.x
	for i in 30:
		await _tree.physics_frame
	assert_true(player.global_position.x - x0 > 40.0, "carried right by belt 1 (%.0f px)" % (player.global_position.x - x0))
	var lever: Node = level.get_node("Levers/Lever1")
	var chained: Array[Node] = lever.call(&"belts_of_chain")
	assert_true(chained.size() >= 1, "lever 1 has belts")
	var before := int(chained[0].get(&"direction"))
	lever.call(&"pull")
	assert_eq(int(chained[0].get(&"direction")), -before, "belt turned around:")
	level.queue_free()
	await _tree.process_frame
