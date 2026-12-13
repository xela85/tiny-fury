extends "res://tests/test_case.gd"
## Every world-map level must carry its own level_id, otherwise finishing it is
## never saved and the map sends the child back to the same level.


func test_each_map_level_scene_has_its_level_id() -> void:
	for level in GameProgress.LEVELS:
		var packed: PackedScene = load(level["scene"])
		var root := packed.instantiate()
		assert_eq(String(root.get(&"level_id")), String(level["id"]), "level_id of %s" % level["scene"])
		root.free()


func test_finishing_a_level_unlocks_and_selects_the_next() -> void:
	GameProgress.persist = false
	GameProgress.reset_all()
	for i in GameProgress.LEVELS.size() - 1:
		GameProgress.bank_level(GameProgress.LEVELS[i]["id"], 0, true)
		var done := GameProgress.done_map()
		assert_true(GameProgress.is_unlocked(i + 1, done), "level %d unlocked" % (i + 1))
		assert_eq(GameProgress.current_index(done), i + 1, "map starts on level %d" % (i + 1))
	GameProgress.reset_all()
