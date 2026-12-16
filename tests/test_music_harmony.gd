extends "res://tests/test_case.gd"
## Les mélodies ne doivent jamais frotter (demi-ton) contre les accords.

func test_no_melody_clash() -> void:
	var out: Array = []
	var code := OS.execute("python3", [ProjectSettings.globalize_path("res://tools/music/check_harmony.py")], out, true)
	if code == 127 or code == -1 or "ModuleNotFoundError" in str(out):
		return # python/numpy absents : test ignoré
	assert_eq(code, 0, "music clashes: " + str(out))
