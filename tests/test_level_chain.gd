extends "res://tests/test_case.gd"
## Level chaining: finishing a level must be saved, then the world map must
## open on the next level, unlocked. A missing or ignored level_id (e.g. written
## before `script =` in the .tscn) makes the child loop on the same level.

const WorldMapScene := preload("res://scenes/ui/world_map.tscn")

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_each_map_level_scene_has_its_level_id() -> void:
	for level in GameProgress.LEVELS:
		var root: Node = load(level["scene"]).instantiate()
		assert_eq(String(root.get(&"level_id")), String(level["id"]), "level_id of %s" % level["scene"])
		root.free()


func test_main_scene_is_the_jungle() -> void:
	var root: Node = load("res://scenes/main.tscn").instantiate()
	assert_eq(String(root.get(&"level_id")), "jungle")
	root.free()


func test_finishing_a_level_unlocks_and_selects_the_next() -> void:
	GameProgress.reset_all()
	for i in GameProgress.LEVELS.size() - 1:
		GameProgress.bank_level(GameProgress.LEVELS[i]["id"], 0, true)
		var done := GameProgress.done_map()
		assert_true(GameProgress.is_unlocked(i + 1, done), "level %d unlocked" % (i + 1))
		assert_eq(GameProgress.current_index(done), i + 1, "map starts on level %d" % (i + 1))
	GameProgress.reset_all()


## The real flow, level by level: reach the finish flag, the level is marked
## done, and a fresh world map selects the next level and lets it be played.
func test_finish_flag_then_map_goes_to_next_level() -> void:
	GameProgress.reset_all()
	for i in GameProgress.LEVELS.size() - 1:
		var level_def: Dictionary = GameProgress.LEVELS[i]
		var level: Node = load(level_def["scene"]).instantiate()
		_tree.root.add_child(level)
		await _tree.process_frame
		level.call(&"_on_finish_reached", level.get(&"player"))
		assert_true(GameProgress.is_done(level_def["id"]), "%s saved as done" % level_def["id"])
		assert_eq(GameProgress.just_finished, i, "%s just finished" % level_def["id"])
		level.free()
		var map: Node = WorldMapScene.instantiate()
		_tree.root.add_child(map)
		await _tree.process_frame
		assert_eq(int(map.get(&"selected")), i + 1, "map after %s selects the next level" % level_def["id"])
		var chosen := [-1]
		map.connect(&"level_chosen", func(index: int) -> void: chosen[0] = index)
		map.call(&"play_selected")
		assert_eq(chosen[0], i + 1, "map plays the next level after %s" % level_def["id"])
		map.free()
	GameProgress.reset_all()
