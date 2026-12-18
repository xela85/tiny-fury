extends "res://tests/test_case.gd"
## Web warm-up of the effect shaders and the music decoded ahead on the map.

const Warmup := preload("res://scripts/fx/shader_warmup.gd")
const SfxScript := preload("res://scripts/audio/sfx.gd")


func test_every_warmed_shader_exists() -> void:
	for name in Warmup.SHADERS:
		assert_true(ResourceLoader.exists(Warmup.DIR + name + ".gdshader"), "shader %s" % name)


func test_every_world_has_its_music() -> void:
	for level: Dictionary in GameProgress.LEVELS:
		var track: String = SfxScript.WORLD_MUSIC.get(level["id"], "")
		assert_true(track != "", "music of %s" % level["id"])
		assert_true(SfxScript.load_stream(SfxScript.MUSIC_DIR, track) != null, "file of %s" % track)
