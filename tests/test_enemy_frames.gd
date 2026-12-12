extends "res://tests/test_case.gd"
## The dinosaur enemies' SpriteFrames (issue #8): every animation exists, has
## the expected number of frames, and every frame is a texture of the enemy's
## size (raptor 64 px, pterodactyl 72 px, T-Rex 256 px).

## path -> [size in px, { animation -> frame count }]
const ENEMIES := {
	"res://assets/sprites/enemies/raptor/raptor_frames.tres": [64, {&"walk": 2, &"squashed": 1}],
	"res://assets/sprites/enemies/pterodactyl/pterodactyl_frames.tres": [72, {&"fly": 2, &"squashed": 1}],
	"res://assets/sprites/enemies/trex/trex_frames.tres": [256, {
		&"idle": 1, &"walk": 2, &"roar": 1, &"dizzy": 1, &"hug": 1,
	}],
}


func _load(path: String) -> SpriteFrames:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as SpriteFrames


func test_frames_load() -> void:
	for path: String in ENEMIES:
		assert_true(_load(path) != null, "%s failed to load" % path)


func test_has_all_animations() -> void:
	for path: String in ENEMIES:
		var frames := _load(path)
		if frames == null:
			fail("%s failed to load" % path)
			return
		var anims: Dictionary = ENEMIES[path][1]
		for anim: StringName in anims:
			assert_true(frames.has_animation(anim), "%s: missing animation %s" % [path.get_file(), anim])


func test_frame_counts() -> void:
	for path: String in ENEMIES:
		var frames := _load(path)
		if frames == null:
			fail("%s failed to load" % path)
			return
		var anims: Dictionary = ENEMIES[path][1]
		for anim: StringName in anims:
			if frames.has_animation(anim):
				assert_eq(frames.get_frame_count(anim), anims[anim], "%s %s frames" % [path.get_file(), anim])


func test_frame_sizes() -> void:
	for path: String in ENEMIES:
		var frames := _load(path)
		if frames == null:
			fail("%s failed to load" % path)
			return
		var size: int = ENEMIES[path][0]
		var anims: Dictionary = ENEMIES[path][1]
		for anim: StringName in anims:
			if not frames.has_animation(anim):
				continue
			for i in frames.get_frame_count(anim):
				var tex := frames.get_frame_texture(anim, i)
				assert_true(tex != null, "%s %s[%d] has no texture" % [path.get_file(), anim, i])
				if tex != null:
					assert_eq(tex.get_height(), size, "%s %s[%d] height" % [path.get_file(), anim, i])
