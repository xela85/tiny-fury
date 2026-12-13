extends "res://tests/test_case.gd"
## Heroine scene and animations: the pure animation-state rule, the scene
## layout (sprite feet on the collision bottom), and jump/land signals,
## squash & stretch and facing flip in a short scripted run.

const Actions := preload("res://scripts/autoload/input_setup.gd")
const Player := preload("res://scripts/player/player.gd")
const PLAYER_SCENE := "res://scenes/player/player.tscn"

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_idle_when_still_on_floor() -> void:
	assert_eq(Player.animation_for(true, Vector2.ZERO, false), &"idle")
	assert_eq(Player.animation_for(true, Vector2(Player.RUN_ANIM_MIN_SPEED * 0.5, 0), false), &"idle")


func test_run_when_moving_on_floor() -> void:
	assert_eq(Player.animation_for(true, Vector2(Player.RUN_SPEED, 0), false), &"run")
	assert_eq(Player.animation_for(true, Vector2(-Player.RUN_SPEED, 0), false), &"run")


func test_jump_rising_fall_descending() -> void:
	assert_eq(Player.animation_for(false, Vector2(0, -500), false), &"jump")
	assert_eq(Player.animation_for(false, Vector2(200, 300), false), &"fall")


func test_hurt_wins_over_everything() -> void:
	assert_eq(Player.animation_for(false, Vector2(0, -500), true, true), &"hurt")
	assert_eq(Player.animation_for(true, Vector2(Player.RUN_SPEED, 0), true), &"hurt")


func test_power_pose() -> void:
	assert_eq(Player.animation_for(true, Vector2.ZERO, false, true), &"power")
	assert_eq(Player.animation_for(false, Vector2(0, 300), false, true), &"power")


func test_scene_layout() -> void:
	var packed: PackedScene = load(PLAYER_SCENE)
	assert_true(packed != null, "player.tscn failed to load")
	if packed == null:
		return
	var player := packed.instantiate()
	assert_true(player is CharacterBody2D, "root is a CharacterBody2D")
	var collision := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	assert_true(collision != null and collision.shape is RectangleShape2D, "rectangle collision")
	if collision != null and collision.shape is RectangleShape2D:
		assert_eq((collision.shape as RectangleShape2D).size, Player.SIZE, "collision size")
	var visual := player.get_node_or_null("Visual") as Node2D
	var sprite := player.get_node_or_null("Visual/AnimatedSprite2D") as AnimatedSprite2D
	assert_true(visual != null and sprite != null, "Visual/AnimatedSprite2D present")
	if visual != null and sprite != null:
		assert_true(sprite.sprite_frames != null, "sprite has frames")
		# Feet (bottom of the frame) on the bottom of the collision box.
		var half_h := sprite.sprite_frames.get_frame_texture(&"idle", 0).get_height() / 2.0
		var feet_y := visual.position.y + (sprite.offset.y + half_h) * sprite.scale.y
		assert_almost_eq(feet_y, Player.SIZE.y / 2.0, 3.0, "feet y:")
	player.free()


func test_jump_and_land_signals_squash_and_flip() -> void:
	Actions.register_actions()
	var main: Node = load("res://scenes/levels/test_level.tscn").instantiate()
	_tree.root.add_child(main)
	var player: CharacterBody2D = main.get_node("Player")
	var sprite: AnimatedSprite2D = player.get_node("Visual/AnimatedSprite2D")
	var visual: Node2D = player.get_node("Visual")
	var events: Array[String] = []
	var landings: Array[float] = []
	player.jumped.connect(func() -> void: events.append("jumped"))
	player.landed.connect(func(speed: float) -> void:
		events.append("landed")
		landings.append(speed))
	player.hurt.connect(func() -> void: events.append("hurt"))

	# Settle on the floor.
	for i in 90:
		await _tree.physics_frame
	assert_true(player.is_on_floor(), "on the floor after spawning")
	assert_eq(sprite.animation, &"idle", "idle on the floor:")
	events.clear()
	landings.clear()

	# Jump: stretch and "jump" pose while rising.
	Input.action_press(Actions.JUMP)
	var saw_jump_anim := false
	var max_stretch := 1.0
	var saw_fall_anim := false
	for i in 20:
		await _tree.physics_frame
		saw_jump_anim = saw_jump_anim or sprite.animation == &"jump"
		max_stretch = maxf(max_stretch, visual.scale.y)
	Input.action_release(Actions.JUMP)
	assert_true(events.has("jumped"), "jumped emitted")
	assert_true(saw_jump_anim, "jump animation while rising")
	assert_true(max_stretch > 1.1, "stretched at jump (max scale.y %.2f)" % max_stretch)
	assert_almost_eq(player.scale.y, 1.0, 0.001, "body itself never scaled:")

	# Land: squash and landed(fall_speed).
	var min_squash := 1.0
	for i in 150:
		await _tree.physics_frame
		saw_fall_anim = saw_fall_anim or sprite.animation == &"fall"
		if events.has("landed"):
			min_squash = minf(min_squash, visual.scale.y)
	assert_true(saw_fall_anim, "fall animation while descending")
	assert_true(events.has("landed"), "landed emitted")
	if not landings.is_empty():
		assert_true(landings[0] > 0.0, "landed with a downward speed, got %.0f" % landings[0])
	assert_true(min_squash < 0.9, "squashed at landing (min scale.y %.2f)" % min_squash)
	assert_almost_eq(visual.scale.y, 1.0, 0.01, "back to normal scale:")

	# Run left: run animation, sprite flipped.
	Input.action_press(Actions.MOVE_LEFT)
	for i in 30:
		await _tree.physics_frame
	assert_eq(sprite.animation, &"run", "run animation:")
	assert_true(sprite.flip_h, "flipped when facing left")
	Input.action_release(Actions.MOVE_LEFT)
	Input.action_press(Actions.MOVE_RIGHT)
	for i in 10:
		await _tree.physics_frame
	assert_false(sprite.flip_h, "not flipped when facing right")
	Input.action_release(Actions.MOVE_RIGHT)

	# Hit: hurt signal and pose.
	player.take_hit(player.global_position + Vector2(40, 0))
	await _tree.physics_frame
	assert_true(events.has("hurt"), "hurt emitted")
	assert_eq(sprite.animation, &"hurt", "hurt animation:")

	main.queue_free()
	await _tree.process_frame
