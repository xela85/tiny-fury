extends "res://tests/test_case.gd"
## CI replays only the worlds a change touches: never one too few.

const Changed := preload("res://tools/changed_worlds.gd")
const Runner := preload("res://tests/run_tests.gd")


func _of(files: Array) -> String:
	return Changed.answer(PackedStringArray(files))


func test_common_code_plays_every_world() -> void:
	for file: String in ["scripts/player/player.gd", "scripts/level/level.gd", "scripts/autoload/fx.gd",
			"scripts/progress.gd", "project.godot", "tools/bot_run.gd", "tests/test_case.gd", ".github/workflows/ci.yml", "never/seen.png"]:
		assert_eq(_of([file]), "all", file)
	assert_eq(_of(["docs/ROADMAP.md", "scripts/player/player.gd"]), "all")


func test_a_world_alone() -> void:
	for level in GameProgress.LEVELS:
		assert_eq(_of([(level["scene"] as String).trim_prefix("res://")]), level["id"])
	assert_eq(_of(["assets/ai/background/volcan_far.jpg.import"]), "volcan")
	assert_eq(_of(["tests/test_level_plage_4_1.gd"]), "plage")


func test_a_shared_mechanic_plays_each_world_that_uses_it() -> void:
	assert_eq(_of(["scripts/level/cirque/cannon.gd"]), "cirque,menage")


func test_notes_play_nothing() -> void:
	assert_eq(_of(["docs/ROADMAP.md", "CLAUDE.md"]), "none")


func test_level_tests_of_the_other_worlds_are_skipped() -> void:
	assert_true(Runner.skips_world("test_level_plage_4_1.gd", "jungle"))
	assert_false(Runner.skips_world("test_level_plage_4_1.gd", "jungle,plage"))
	assert_false(Runner.skips_world("test_level_plage_4_1.gd", "all"))
	assert_false(Runner.skips_world("test_level_chain.gd", "none"), "common tests always run")
