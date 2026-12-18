extends "res://tests/test_case.gd"
## Web build cut into packs per world (scripts/world_packs_data.gd, autoload
## WorldPacks, addons/world_packs). The complete check runs in CI
## (tools/check_packs.sh); here, the cheap invariants.

const Data := preload("res://scripts/world_packs_data.gd")
const Map := preload("res://scripts/ui/world_map.gd")


func test_every_world_but_the_first_has_a_pack_preset() -> void:
	var cfg := FileAccess.get_file_as_string("res://export_presets.cfg")
	for i in GameProgress.LEVELS.size():
		var id: String = GameProgress.LEVELS[i]["id"]
		var has := cfg.contains("name=\"Pack %s\"" % id) and cfg.contains("custom_features=\"pack_%s\"" % id)
		assert_eq(has, i > 0, "preset of %s:" % id)


func test_levels_belong_to_their_own_pack() -> void:
	var owners := Data.compute_owners()
	for i in GameProgress.LEVELS.size():
		var level: Dictionary = GameProgress.LEVELS[i]
		var owner: String = owners.get(level["scene"], "")
		assert_eq(owner, "" if i == 0 else level["id"], "owner of %s:" % level["id"])


func test_first_download_keeps_what_every_world_needs() -> void:
	var owners := Data.compute_owners()
	for path in ["res://scenes/ui/title.tscn", "res://scenes/ui/world_map.tscn", "res://scenes/player/player.tscn",
			"res://scripts/level/level.gd", "res://assets/audio/sfx/jump.wav"]:
		if FileAccess.file_exists(path):
			assert_eq(owners.get(path, ""), "", "%s stays in the first download:" % path)


func test_map_has_a_preview_of_every_world() -> void:
	for i in range(1, GameProgress.LEVELS.size()):  # the first world's art is in the first download
		var level: Dictionary = GameProgress.LEVELS[i]
		for layer in 3:
			assert_true(ResourceLoader.exists(Map.PREVIEW_PATH % [level["id"], layer]), "preview %s %d" % [level["id"], layer])


func test_everything_is_ready_outside_the_web() -> void:
	var packs: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("WorldPacks")
	assert_true(packs != null, "autoload")
	if packs == null:
		return
	for level in GameProgress.LEVELS:
		assert_true(packs.is_ready(level["id"]), "%s ready:" % level["id"])
		assert_almost_eq(packs.progress(level["id"]), 1.0, 0.0001)


func test_a_world_with_no_failure_reports_none() -> void:
	var packs: Node = (load("res://scripts/autoload/world_packs.gd") as GDScript).new()
	assert_eq(packs.failure_of("volcan"), 0, "no failure before any download")
	packs.free()

func test_packs_are_only_installed_outside_levels() -> void:
	var packs := load("res://scripts/autoload/world_packs.gd") as GDScript
	assert_true(packs.should_defer("res://scenes/levels/jungle_1_1.tscn", false), "in a level: wait")
	assert_false(packs.should_defer("res://scenes/levels/jungle_1_1.tscn", true), "paused level: go")
	assert_false(packs.should_defer("res://scenes/ui/world_map.tscn", false), "map: go")
	assert_false(packs.should_defer("res://scenes/ui/title.tscn", false), "title: go")
	assert_false(packs.should_defer("", false), "no scene: go")