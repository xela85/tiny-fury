extends "res://tests/test_case.gd"
## Les mélodies ne doivent jamais frotter (demi-ton) contre les accords.

func test_no_melody_clash() -> void:
	var out: Array = []
	var code := OS.execute("python3", [ProjectSettings.globalize_path("res://tools/music/check_harmony.py")], out, true)
	if code == 127 or code == -1 or "ModuleNotFoundError" in str(out):
		return # python/numpy absents : test ignoré
	assert_eq(code, 0, "music clashes: " + str(out))


func test_tonal_sfx_follow_the_music_key() -> void:
	var sfx: Script = load("res://scripts/audio/sfx.gd")
	assert_true(absf(sfx.tonal_pitch(0, 0) - 1.0) < 0.0001, "same key:")
	assert_true(absf(sfx.tonal_pitch(0, 5) - pow(2.0, 5.0 / 12.0)) < 0.0001, "up a fourth:")
	assert_true(absf(sfx.tonal_pitch(0, 9) - pow(2.0, -3.0 / 12.0)) < 0.0001, "down a minor third:")
	for track in sfx.MUSIC_KEYS:
		assert_true(sfx.MUSIC.has(track) or track == "boss_loop", "known track " + track)
