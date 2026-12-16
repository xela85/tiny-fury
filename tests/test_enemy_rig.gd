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


func test_painted_moods() -> void:
	const Baby := preload("res://scripts/enemies/baby_art.gd")
	const Mole := preload("res://scripts/enemies/mole_art.gd")
	const Juice := preload("res://scripts/fx/sprite_juice.gd")
	assert_eq(Baby.anim_for(Baby.Mood.CRY), &"cry", "baby cries")
	assert_eq(Baby.anim_for(Baby.Mood.SLEEP), &"sleep", "baby sleeps")
	assert_eq(Baby.anim_for(Baby.Mood.CHEW), &"chew", "baby chews")
	assert_eq(Mole.anim_for(Mole.Mood.HAPPY), &"happy", "mole happy")
	assert_eq(Mole.anim_for(Mole.Mood.THROW), &"roar", "mole throws")
	assert_eq(Juice.motion_for(&"sleep"), Juice.Motion.IDLE, "sleep breathes")
	assert_eq(Juice.motion_for(&"chew"), Juice.Motion.HAPPY, "chew is happy")
	assert_eq(Juice.motion_for(&"happy"), Juice.Motion.HAPPY, "happy")


func test_critters_replace_dinosaurs() -> void:
	const Level := preload("res://scripts/level/level.gd")
	for world: String in Level.CRITTERS:
		for critter: String in Level.CRITTERS[world]:
			if critter != "":
				var path := "res://assets/ai/%s/%s_ai_frames.tres" % [critter, critter]
				assert_true(ResourceLoader.exists(path), path)
	assert_eq(Level.critter_for("jungle", Level.RaptorScene), "", "jungle keeps raptors")
	assert_eq(Level.critter_for("banquise", Level.RaptorScene), "penguin", "penguins on ice")
	assert_eq(Level.critter_for("banquise", Level.SpikedRaptorScene), "", "spiked stay")


func test_flying_critters_fly() -> void:
	for bird in ["owl", "bee", "bat", "songbird"]:
		assert_true(Rig.is_flyer(bird), "%s flies" % bird)
	assert_true(not Rig.is_flyer("penguin"), "penguin walks")
