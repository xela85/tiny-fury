extends "res://tests/test_case.gd"
## Structural budgets for the light effects (the frame-time gate itself is tools/frame_budget.gd).

const Lights := preload("res://scripts/fx/ambient_lights.gd")


func test_screen_reads_have_no_mipmaps() -> void:
	# A mipmapped hint_screen_texture regenerates every mip level of the whole screen each
	# frame (~30 % of the frame in PR 199). Blur with a few linear taps instead.
	for path in _shaders("res://scripts"):
		var src := FileAccess.get_file_as_string(path)
		for line in src.split("\n"):
			if line.contains("hint_screen_texture"):
				assert_false(line.contains("mipmap"), "%s: no mipmaps on the screen texture" % path)


func test_screen_reads_per_pixel_stay_few() -> void:
	# Each screen read in the full-screen filter costs on every pixel: keep it bounded.
	var src := FileAccess.get_file_as_string("res://scripts/fx/watercolor.gdshader")
	var reads := src.count("texture(screen_tex") + src.count("textureLod(screen_tex")
	assert_true(reads <= 20, "watercolor shader has %d screen reads (max 20)" % reads)


func test_ambient_lights_stay_cheap() -> void:
	for w in Lights.PRESETS:
		var p: Dictionary = Lights.PRESETS[w]
		assert_true(int(p["n"]) <= 40, "%s: at most 40 lights" % w)
		var sizes: Array = p["size"]
		assert_true(float(sizes[1]) <= 120.0, "%s: halos stay small (fill rate)" % w)


func _shaders(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gdshader"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_shaders(dir.path_join(d)))
	return out
