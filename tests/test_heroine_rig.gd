extends "res://tests/test_case.gd"
## The heroine's cutout rig: every pose comes from one picture cut in pieces,
## poses blend smoothly, and hats follow her head.

const Rig := preload("res://scripts/player/heroine_rig.gd")
const Juice := preload("res://scripts/fx/sprite_juice.gd")
const ANIMS: Array[StringName] = [&"idle", &"run", &"jump", &"fall", &"power", &"hurt"]

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_pieces_exist() -> void:
	for v in Rig.PIECES.size():
		for piece: StringName in Rig.PIECES[v]:
			assert_true(ResourceLoader.exists(Rig.DIRS[v] + String(piece) + ".png"), "piece %s %s" % [v, piece])


func test_runs_in_profile() -> void:
	for anim: StringName in [&"run", &"jump", &"fall"]:
		assert_eq(Rig.view_for(anim), Rig.View.SIDE, "%s seen from the side" % anim)
	for anim: StringName in [&"idle", &"power", &"hurt"]:
		assert_eq(Rig.view_for(anim), Rig.View.FRONT, "%s seen from the front" % anim)


func test_turn_squeeze() -> void:
	assert_eq(Rig.turn_squeeze(0.0), 1.0, "no turn")
	assert_true(Rig.turn_squeeze(Rig.TURN_TIME / 2.0) < 0.01, "a line at the middle")
	assert_true(is_equal_approx(Rig.turn_squeeze(Rig.TURN_TIME), 1.0), "full at the start")


func test_every_pose_has_every_key() -> void:
	for anim in ANIMS:
		var p := Rig.pose_for(anim, 0.37)
		for k: StringName in Rig.KEYS:
			assert_true(p.has(k), "%s: %s" % [anim, k])


func test_run_legs_alternate() -> void:
	var a := Rig.pose_for(&"run", 0.25 / Rig.RUN_RATE)
	var b := Rig.pose_for(&"run", 0.75 / Rig.RUN_RATE)
	assert_true(a[&"leg_f"] < 0.0 and b[&"leg_f"] > 0.0 or a[&"leg_f"] > 0.0 and b[&"leg_f"] < 0.0, "front leg swings")
	assert_true(is_equal_approx(a[&"leg_f"], -a[&"leg_b"]), "legs opposite")


func test_poses_are_continuous() -> void:
	# A tiny step in time never makes a big jump: no break in the animation.
	for anim in ANIMS:
		if anim == &"power":
			continue # the shout shakes on purpose
		var p := Rig.pose_for(anim, 1.0)
		var q := Rig.pose_for(anim, 1.0 + 1.0 / 60.0)
		for k: StringName in Rig.KEYS:
			var limit := 1.0 if k in [&"bob_x", &"bob_y"] else 0.15
			assert_true(absf(float(p[k]) - float(q[k])) < limit, "%s %s jumps" % [anim, k])


func test_blend() -> void:
	var a := Rig.rest_pose()
	var b := Rig.pose_for(&"jump", 0.0)
	assert_eq(Rig.blend(a, b, 0.0)[&"leg_f"], a[&"leg_f"], "w=0 keeps")
	assert_eq(Rig.blend(a, b, 1.0)[&"leg_f"], b[&"leg_f"], "w=1 reaches")
	assert_true(is_equal_approx(Rig.blend(a, b, 0.5)[&"leg_f"], b[&"leg_f"] * 0.5), "w=0.5 halfway")


func test_juice_pop_fades() -> void:
	assert_eq(Juice.pop_scale(0.0), Vector2.ONE, "no pop")
	assert_true(Juice.pop_scale(0.5).x > 1.0, "pop squashes wide")


func test_player_rig() -> void:
	var player: Node = load("res://scenes/player/player.tscn").instantiate()
	_tree.root.add_child(player)
	await _tree.process_frame
	var rig: Node2D = player.get_node("Visual/Rig")
	var sprite: AnimatedSprite2D = player.get_node("Visual/AnimatedSprite2D")
	assert_true(not sprite.visible, "painted single picture hidden")
	assert_true(rig.hat_anchor != null, "hat anchor")
	# The hat anchor is near the top of her head (~150 px tall heroine).
	var y: float = rig.to_local(rig.hat_anchor.global_position).y
	assert_true(y < -120.0 and y > -170.0, "hat anchor height %s" % y)
	sprite.flip_h = true
	await _tree.process_frame
	assert_true(rig.scale.x < 0.0, "rig flips with her (%s)" % rig.scale.x)
	player.queue_free()
	await _tree.process_frame
