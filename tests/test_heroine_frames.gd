extends "res://tests/test_case.gd"
## The heroine's SpriteFrames: every animation exists and every frame is a
## 96 px tall texture.

const FRAMES_PATH := "res://assets/sprites/heroine/heroine_frames.tres"
const ANIMATIONS: Array[StringName] = [&"idle", &"run", &"jump", &"fall", &"hurt", &"power"]


func test_has_all_animations() -> void:
	var frames: SpriteFrames = load(FRAMES_PATH)
	assert_true(frames != null, "heroine_frames.tres failed to load")
	if frames == null:
		return
	for anim in ANIMATIONS:
		assert_true(frames.has_animation(anim), "missing animation %s" % anim)


func test_frame_counts() -> void:
	var frames: SpriteFrames = load(FRAMES_PATH)
	assert_eq(frames.get_frame_count(&"idle"), 2, "idle frames")
	assert_eq(frames.get_frame_count(&"run"), 4, "run frames")


func test_frames_are_96px_tall() -> void:
	var frames: SpriteFrames = load(FRAMES_PATH)
	for anim in ANIMATIONS:
		for i in frames.get_frame_count(anim):
			var tex := frames.get_frame_texture(anim, i)
			assert_true(tex != null, "%s[%d] has no texture" % [anim, i])
			if tex != null:
				assert_eq(tex.get_height(), 96, "%s[%d] height" % [anim, i])
