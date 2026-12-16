extends "res://tests/test_case.gd"
## Multi-frame: pickups, fury gains, super fury and the HUD in the test level (scenes/levels/test_level.tscn).

const Actions := preload("res://scripts/autoload/input_setup.gd")
const Fury := preload("res://scripts/player/fury.gd")
const Health := preload("res://scripts/player/health.gd")

const TICKS_PER_SECOND := 120

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func _frames(n: int) -> void:
	for i in n:
		await _tree.physics_frame


func _spawn_main() -> Node:
	var main: Node = load("res://scenes/levels/test_level.tscn").instantiate()
	_tree.root.add_child(main)
	return main


func _cleanup(main: Node) -> void:
	main.queue_free()
	await _tree.process_frame


func test_level_has_pickups_and_hud() -> void:
	var main := _spawn_main()
	await _frames(2)
	var stars := 0
	var bolts := 0
	for child in main.get_children():
		if child.name.begins_with("Star"):
			stars += 1
			assert_true(child is Area2D, "pickups must not block movement")
		elif child.name.begins_with("Bolt"):
			bolts += 1
			assert_true(child is Area2D, "pickups must not block movement")
	assert_true(stars >= 3, "stars placed: %d" % stars)
	assert_true(bolts >= 1, "bolts placed: %d" % bolts)
	var hud := main.get_node_or_null("HUD")
	assert_true(hud is CanvasLayer, "HUD instanced")
	await _cleanup(main)


func test_star_and_bolt_are_collected() -> void:
	var main := _spawn_main()
	var player: CharacterBody2D = main.get_node("Player")
	var hud: Node = main.get_node("HUD")
	await _frames(5)
	var star: Node2D = main.get_node("Star0")
	# Standing on the ground (feet on y 600), overlapping the star.
	player.global_position = Vector2(star.global_position.x, 540)
	await _frames(4)
	assert_eq(player.stars, 1, "stars:")
	assert_eq(hud.star_count_text(), "1", "HUD star counter:")
	await _frames(40)
	assert_false(is_instance_valid(star) and star.is_inside_tree(), "star freed")
	var bolt: Node2D = main.get_node("Bolt0")
	player.global_position = Vector2(bolt.global_position.x, 540)
	await _frames(4)
	assert_eq(player.fury.value, Fury.GAIN_BOLT, "fury after a bolt:")
	assert_almost_eq(hud.get_node("Margin/Rows/Fury/Gauge").ratio, 0.2, 0.001, "gauge:")
	await _cleanup(main)


func test_fury_gains_from_hit_and_enemy() -> void:
	var main := _spawn_main()
	var player: CharacterBody2D = main.get_node("Player")
	await _frames(5)
	player.take_hit(player.global_position + Vector2(-40, 0))
	assert_eq(player.fury.value, Fury.GAIN_HIT, "fury after a hit:")
	player.on_enemy_popped(player.global_position)
	assert_eq(player.fury.value, Fury.GAIN_HIT + Fury.GAIN_ENEMY_POPPED, "fury after a pop:")
	await _cleanup(main)


func test_super_fury_with_power_button() -> void:
	var main := _spawn_main()
	var player: CharacterBody2D = main.get_node("Player")
	var hud: Node = main.get_node("HUD")
	var gauge: Control = hud.get_node("Margin/Rows/Fury/Gauge")
	var events: Array[String] = []
	player.super_fury_started.connect(func() -> void: events.append("start"))
	player.super_fury_ended.connect(func() -> void: events.append("end"))
	player.fury_full.connect(func() -> void: events.append("full"))
	await _frames(5)

	# Not full: POWER is a sonic scream (issue #11); RAGE needs a full meter.
	var screams := [0]
	player.screamed.connect(func() -> void: screams[0] += 1)
	Input.action_press(Actions.POWER)
	await _frames(2)
	Input.action_release(Actions.POWER)
	assert_false(player.is_super_furious(), "needs a full meter")
	assert_eq(screams[0], 1, "POWER with a non-full meter screams:")
	assert_false(gauge.is_wobbling(), "no 'not yet' wobble: the scream is the feedback")
	Input.action_press(Actions.RAGE)
	await _frames(2)
	Input.action_release(Actions.RAGE)
	assert_false(player.is_super_furious(), "rage needs a full meter")
	assert_true(gauge.is_wobbling(), "'not yet' wobble on RAGE")

	player.add_fury(Fury.MAX)
	player.add_fury(Fury.GAIN_BOLT)
	await _frames(2)
	assert_eq(events, ["full"] as Array[String], "fury_full once:")
	assert_true(gauge.full, "gauge flashes when full")
	Input.action_press(Actions.RAGE)
	await _frames(2)
	Input.action_release(Actions.RAGE)
	assert_true(player.is_super_furious(), "super fury started")
	assert_eq(events, ["full", "start"] as Array[String])
	var aura: Node2D = player.get_node("FuryAura")
	assert_true(aura.visible, "red aura shown")
	assert_true(aura.get_index() < player.get_node("Visual").get_index(), "aura behind the sprite")
	assert_true(player.powering, "power pose at super fury start")
	await _frames(int(player.POWER_POSE_TIME * TICKS_PER_SECOND) + 2)
	assert_false(player.powering, "power pose is short")
	assert_true(player.is_super_furious(), "still super furious after the pose")
	assert_true(gauge.ratio < 1.0 and gauge.ratio > 0.8, "gauge drains with the timer: %.2f" % gauge.ratio)

	# Invincible, and the spiky bush does not hurt.
	assert_false(player.take_hit(player.global_position), "invincible")
	var bush: Node2D = main.get_node("SpikyBush")
	player.global_position = bush.global_position + Vector2(20, -40)
	await _frames(10)
	assert_eq(player.health.current, Health.MAX_HEARTS, "bush harmless in super fury:")

	# Faster: runs at 1.3x speed (on open ground, clear of the low platforms).
	player.global_position = Vector2(1800, 540)
	Input.action_press(Actions.MOVE_RIGHT)
	await _frames(60)
	assert_almost_eq(player.velocity.x, player.RUN_SPEED * Fury.SUPER_SPEED_MULTIPLIER, 1.0, "speed:")
	Input.action_release(Actions.MOVE_RIGHT)

	await _frames(int(Fury.SUPER_TIME * TICKS_PER_SECOND))
	assert_false(player.is_super_furious(), "ends after 6 s")
	assert_eq(events, ["full", "start", "end"] as Array[String])
	assert_false(player.get_node("FuryAura").visible, "aura hidden")
	assert_false(gauge.super_active)
	await _cleanup(main)
