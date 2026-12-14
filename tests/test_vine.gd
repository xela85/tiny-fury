extends "res://tests/test_case.gd"
## Swinging vine (world 1's signature mechanic), big stars, secret rooms and
## hint signs: pure rules, then a grab / release in a tiny scene.

const Vine := preload("res://scripts/level/vine.gd")
const Star := preload("res://scripts/pickups/star.gd")
const HintSign := preload("res://scripts/level/hint_sign.gd")
const Actions := preload("res://scripts/autoload/input_setup.gd")
const PlayerScene := preload("res://scenes/player/player.tscn")

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_swing_angle_and_speed() -> void:
	var amp := deg_to_rad(35.0)
	assert_almost_eq(Vine.swing_angle(0.0, amp, 2.4, 0.0), 0.0)
	assert_almost_eq(Vine.swing_angle(0.6, amp, 2.4, 0.0), amp, 0.001)
	assert_true(Vine.swing_speed(0.0, amp, 2.4, 0.0) > 0.0, "swings right at the start")
	assert_almost_eq(Vine.swing_speed(0.6, amp, 2.4, 0.0), 0.0, 0.001)


func test_rope_point_hangs_down_and_swings_right() -> void:
	assert_eq(Vine.rope_point(0.0, 100.0), Vector2(0, 100))
	assert_true(Vine.rope_point(0.5, 100.0).x > 0.0, "positive angle = right")


func test_release_always_pushes_forward_and_up() -> void:
	var back := Vine.release_velocity(Vector2(-400, 0), 1)
	assert_almost_eq(back.x, Vine.MIN_RELEASE_SPEED, 0.01)
	assert_true(back.y < 0.0, "goes up")
	var fast := Vine.release_velocity(Vector2(400, 0), 1)
	assert_true(fast.x > 400.0, "a good swing gives more speed")
	assert_true(Vine.release_velocity(Vector2(400, 0), -1).x < 0.0, "facing left goes left")


func test_grab_only_near_the_lower_rope() -> void:
	assert_true(Vine.grab_distance(Vector2(10, 200), 0.0, 224.0) > 0.0, "next to the tip")
	assert_eq(Vine.grab_distance(Vector2(300, 200), 0.0, 224.0), -1.0, "too far")
	assert_eq(Vine.grab_distance(Vector2(0, 10), 0.0, 224.0), -1.0, "near the hook = too high")


func test_good_release_for_bots() -> void:
	assert_true(Vine.is_good_release(0.2, 1.0))
	assert_false(Vine.is_good_release(-0.2, 1.0))
	assert_false(Vine.is_good_release(0.2, -1.0))


func test_auto_release_when_holding_forward() -> void:
	var amp := deg_to_rad(35.0)
	assert_false(Vine.should_auto_release(0.0, 5.0, amp, 0.1, amp), "stick released: keeps hanging")
	assert_false(Vine.should_auto_release(1.0, 0.1, amp, 0.1, amp), "just grabbed: not yet")
	assert_true(Vine.should_auto_release(1.0, 1.0, amp * 0.7, 0.5, amp), "forward end, still going forward")
	assert_false(Vine.should_auto_release(1.0, 1.0, amp * 0.7, -0.5, amp), "coming back: waits")
	assert_false(Vine.should_auto_release(1.0, 1.0, -amp * 0.7, 0.5, amp), "back end: waits")
	assert_true(Vine.should_auto_release(-1.0, 1.0, -amp * 0.7, -0.5, amp), "works to the left too")


func test_hint_sign_glyphs() -> void:
	assert_true(HintSign.button_color("A") != HintSign.button_color("X"), "A and X differ")
	assert_eq(HintSign.arrow_vector("right"), Vector2.RIGHT)
	assert_eq(HintSign.arrow_vector(""), Vector2.ZERO)


func test_big_star_is_worth_five() -> void:
	var star: Node = load("res://scenes/pickups/star.tscn").instantiate()
	assert_eq(star.value, Star.STAR_VALUE, "default star:")
	assert_false(star.is_big())
	star.value = Star.BIG_STAR_VALUE
	assert_true(star.is_big())
	star.free()


func test_grab_then_release_in_a_scene() -> void:
	Actions.register_actions()
	var root := Node2D.new()
	_tree.root.add_child(root)
	var vine: Node2D = Vine.new()
	vine.position = Vector2(500, 0)
	root.add_child(vine)
	var player: CharacterBody2D = PlayerScene.instantiate()
	# Hand right next to the hanging tip, in the air (no floor anywhere).
	player.position = Vector2(500, 224 + Vine.HANG_OFFSET)
	root.add_child(player)
	for i in 3:
		await _tree.physics_frame
	assert_eq(player.hanging_on, vine, "grabbed the vine:")
	var start_y := player.global_position.y
	for i in 30:
		await _tree.physics_frame
	assert_true(absf(player.global_position.y - start_y) < 80.0, "carried, not falling")
	player.facing = 1
	Input.action_press(Actions.JUMP)
	await _tree.physics_frame
	await _tree.physics_frame
	Input.action_release(Actions.JUMP)
	assert_eq(player.hanging_on, null, "let go with A:")
	assert_true(player.velocity.x > 0.0 and player.velocity.y < 0.0, "pushed forward and up: %s" % player.velocity)
	root.queue_free()
	await _tree.process_frame


func test_holding_right_lets_go_forward_within_one_swing() -> void:
	Actions.register_actions()
	var root := Node2D.new()
	_tree.root.add_child(root)
	var vine: Node2D = Vine.new()
	vine.position = Vector2(500, 0)
	root.add_child(vine)
	var player: CharacterBody2D = PlayerScene.instantiate()
	player.position = Vector2(500, 224 + Vine.HANG_OFFSET)
	root.add_child(player)
	for i in 3:
		await _tree.physics_frame
	assert_eq(player.hanging_on, vine, "grabbed the vine:")
	Input.action_press(Actions.MOVE_RIGHT)
	var let_go := false
	var frames := int((Vine.AUTO_RELEASE_MIN_HANG + vine.period * 1.1) * Engine.physics_ticks_per_second)
	for i in frames:
		await _tree.physics_frame
		if player.hanging_on == null:
			let_go = true
			break
	Input.action_release(Actions.MOVE_RIGHT)
	assert_true(let_go, "let go by itself while holding right")
	assert_true(player.velocity.x > 0.0 and player.velocity.y < 0.0, "launched forward and up: %s" % player.velocity)
	root.queue_free()
	await _tree.process_frame
