extends "res://tests/test_case.gd"
## The enemies' cutout skeletons: pieces exist, poses move the right joints.

const Rig := preload("res://scripts/fx/enemy_rig.gd")
const Data := preload("res://scripts/enemies/rig_data.gd")


func test_pieces_exist() -> void:
	for character: String in Data.DATA:
		for piece: Array in Data.DATA[character]["pieces"]:
			var path := "res://assets/ai/%s/rig/%s.png" % [character, piece[0]]
			assert_true(ResourceLoader.exists(path), path)


func test_frames_folder_gives_the_rig() -> void:
	var frames := load("res://assets/ai/raptor/raptor_ai_frames.tres") as SpriteFrames
	assert_eq(Rig.character_for(frames), "raptor", "raptor rig")
	assert_eq(Rig.character_for(SpriteFrames.new()), "", "no rig")


func test_painted_poses_stay_pictures() -> void:
	for anim: StringName in [&"dizzy", &"hug", &"cry", &"squashed"]:
		assert_eq(Rig.mode_for(anim), Rig.Mode.NONE, "%s is a picture" % anim)
	assert_eq(Rig.mode_for(&"walk"), Rig.Mode.WALK, "walk")
	assert_eq(Rig.mode_for(&"roar"), Rig.Mode.ATTACK, "roar attacks")


func test_attack_winds_up_then_strikes() -> void:
	var wind := Rig.pose("trex", Rig.Mode.ATTACK, 0.42, &"root", 0, 400.0)
	var strike := Rig.pose("trex", Rig.Mode.ATTACK, 0.6, &"root", 0, 400.0)
	assert_true(wind[1] > 0.0, "pulls back (he faces left)")
	assert_true(strike[1] < 0.0, "then lunges forward")
	assert_true(wind[4] < 1.0, "crouches before")


func test_joint_turns_around_its_pivot() -> void:
	var pivot := Vector2(10, 20)
	var xf := Rig.joint(pivot, [90.0, 0.0, 0.0, 1.0, 1.0] as Array[float])
	assert_true((xf * pivot).is_equal_approx(pivot), "pivot stays")
	assert_true((xf * (pivot + Vector2(5, 0))).is_equal_approx(pivot + Vector2(0, 5)), "clockwise")


func test_loops_close() -> void:
	for mode: Rig.Mode in [Rig.Mode.JUMP, Rig.Mode.ATTACK]:
		for role: StringName in [&"root", &"body", &"leg", &"arm", &"head", &"tail"]:
			var first := Rig.pose("raptor", mode, 0.0, role, 0, 400.0)
			var last := Rig.pose("raptor", mode, 1.0, role, 0, 400.0)
			assert_eq(first, last, "%s %s ends where it starts" % [mode, role])
