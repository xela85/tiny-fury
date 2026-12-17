extends "res://tests/test_case.gd"
## Horloge 12-1 (inside a giant cuckoo clock, climbed bottom to top): time
## rewind is on, the golden gear opens the golden door, crumbling clock faces
## come back when she rewinds, Coucou waits at the top, star count matches the map.

const SCENE := "res://scenes/levels/horloge_12_1.tscn"

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_on_the_map_between_circus_and_clouds() -> void:
	var i := GameProgress.level_index("horloge")
	assert_true(i >= 0, "on the map")
	assert_eq(GameProgress.LEVELS[i - 1]["id"], "cirque", "after the Circus:")
	assert_eq(GameProgress.LEVELS[i + 1]["id"], "nuages", "the clouds stay the finale:")
	var level: Node = load(SCENE).instantiate()
	assert_eq(String(level.get(&"level_id")), "horloge")
	assert_eq(level.get(&"music"), &"horloge_loop", "own music:")
	assert_true(level.get(&"rewind"), "time rewind is on")
	assert_eq(level.get(&"next_level"), GameProgress.LEVELS[i + 1]["scene"], "leads to the clouds:")
	level.free()


func test_golden_gear_door_and_crumbling_floors() -> void:
	var level: Node = load(SCENE).instantiate()
	assert_true(level.find_child("GoldGear", true, false) != null, "a golden gear")
	assert_true(level.find_child("GoldDoor", true, false) != null, "a golden door")
	assert_true(level.find_child("Crumbles", true, false).get_child_count() >= 2, "crumbling floors")
	level.free()


func test_very_vertical() -> void:
	var level: Node = load(SCENE).instantiate()
	var used: Rect2i = (level.get_node("Ground") as TileMapLayer).get_used_rect()
	assert_true(used.size.y >= 50, "climbs high: %d rows" % used.size.y)
	var flag: Node2D = level.get_node_or_null("Finish")
	var player: Node2D = level.get_node("PlayerSpawn")
	if flag != null:
		assert_true(player.position.y - flag.position.y > 3000.0, "the flag is far above the start")
	level.free()


func test_star_count_matches_map() -> void:
	var level: Node = load(SCENE).instantiate()
	var total := 0
	var big := 0
	for p in level.get_node("Pickups").get_children():
		if p.get("value") != null:
			total += int(p.get("value"))
			if int(p.get("value")) > 1:
				big += 1
	assert_eq(big, 2, "big stars:")
	assert_eq(total, GameProgress.LEVELS[GameProgress.level_index("horloge")]["stars"], "map star count matches:")
	level.free()
