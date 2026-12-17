extends "res://tests/test_case.gd"
## Circus world signature mechanic: the confetti cannon. Its arc always lands
## where it should; walking in loads her, A (or waiting) fires her, she is
## untouchable while inside or flying, and she lands on the target.

const Cannon := preload("res://scripts/level/cirque/cannon.gd")
const Player := preload("res://scripts/player/player.gd")

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_arc_lands_on_target() -> void:
	for pair: Array in [[Vector2(0, 0), Vector2(1280, 0)], [Vector2(0, 0), Vector2(600, -512)],
			[Vector2(100, -300), Vector2(900, 200)], [Vector2(0, 0), Vector2(0, -560)]]:
		var from: Vector2 = pair[0]
		var to: Vector2 = pair[1]
		var f := Cannon.flight(from, to, 220.0)
		assert_true(f.z > 0.0, "a flight takes time")
		assert_true(f.y < 0.0, "it goes up first")
		var end := Cannon.arc_point(from, f, f.z)
		assert_almost_eq(end.x, to.x, 0.5, "lands on x")
		assert_almost_eq(end.y, to.y, 0.5, "lands on y")
		var top := Cannon.arc_point(from, f, -f.y / Cannon.FLIGHT_GRAVITY)
		assert_almost_eq(top.y, minf(from.y, to.y) - 220.0, 0.5, "rises arc_height above the higher end")


func test_jumping_over_a_ground_cannon_still_loads() -> void:
	assert_true(Cannon.catches(Vector2(10, -300), true), "hopping over the barrel: caught")
	assert_false(Cannon.catches(Vector2(10, -300), false), "an air cannon only catches close to it")
	assert_false(Cannon.catches(Vector2(200, -100), true), "not from far away")


func _fake_player() -> CharacterBody2D:
	var s := GDScript.new()
	s.source_code = "extends CharacterBody2D\nvar hanging_on: Node = null\nvar controls_enabled := true\nvar facing := 1\n"
	s.reload()
	var p := CharacterBody2D.new()
	p.set_script(s)
	p.add_to_group(&"player")
	return p


func test_load_fire_and_land() -> void:
	var cannon: Cannon = Cannon.new()
	cannon.position = Vector2(200, 600)
	cannon.target = Vector2(900, -200)
	_tree.root.add_child(cannon)
	var p := _fake_player()
	p.position = Vector2(120, 540)
	_tree.root.add_child(p)
	await _tree.physics_frame
	await _tree.physics_frame
	assert_eq(p.get(&"hanging_on"), cannon, "walking in loads her")
	assert_true(cannon.is_loaded())
	# Nobody presses A: it fires by itself.
	var fired := [false]
	cannon.fired.connect(func() -> void: fired[0] = true)
	for i in int(Cannon.AUTO_FIRE * 130) + 20: # physics runs at 120 Hz
		await _tree.physics_frame
		if fired[0]:
			break
	assert_true(fired[0], "auto-fire: never stuck in a cannon")
	for i in 240:
		await _tree.physics_frame
		if p.get(&"hanging_on") == null:
			break
	assert_eq(p.get(&"hanging_on"), null, "she lands")
	var feet := p.global_position + Vector2(0, Cannon.HALF_HEIGHT)
	assert_almost_eq(feet.x, 1100.0, 30.0, "on the target x")
	assert_almost_eq(feet.y, 400.0, 30.0, "on the target y")
	p.queue_free()
	cannon.queue_free()
	await _tree.process_frame


func test_swinging_cannon_keeps_swinging_and_fires_nearest_aim() -> void:
	var cannon: Cannon = Cannon.new()
	cannon.position = Vector2(200, 600)
	cannon.target = Vector2(900, 0)
	cannon.alt_target = Vector2(500, -300)
	_tree.root.add_child(cannon)
	var p := _fake_player()
	p.position = Vector2(120, 540)
	_tree.root.add_child(p)
	await _tree.physics_frame
	await _tree.physics_frame
	assert_true(cannon.is_loaded(), "loaded")
	var seen := {}
	for i in 330: # a bit over 2.6 s at 120 Hz: the barrel moves while she waits
		await _tree.physics_frame
		seen[snappedf(cannon.aim, 0.05)] = true
		if cannon.flying:
			break
	assert_true(seen.size() > 3, "the barrel swings while loaded")
	var landed_main: bool = cannon.flying and not cannon._use_alt
	assert_true(landed_main, "no input: fired on the main (safe) aim")
	p.queue_free()
	cannon.queue_free()
	await _tree.process_frame


func test_ring_cannon_waits_for_a() -> void:
	var cannon: Cannon = Cannon.new()
	cannon.position = Vector2(200, 600)
	cannon.target = Vector2(0, -560)
	cannon.arc_height = 1.0
	cannon.auto_fire = false
	_tree.root.add_child(cannon)
	var p := _fake_player()
	p.position = Vector2(200, 540)
	_tree.root.add_child(p)
	for i in int(Cannon.AUTO_FIRE * 130) + 30:
		await _tree.physics_frame
	assert_true(cannon.is_loaded(), "in the boss ring she picks her moment")
	cannon.ride_out(1)
	assert_eq(p.get(&"hanging_on"), null, "she can ride out of it")
	assert_true(p.velocity.x > 0.0, "the way she holds")
	cannon.set(&"_resting", false)
	p.global_position = cannon.pivot()
	await _tree.physics_frame
	await _tree.physics_frame
	assert_true(cannon.is_loaded(), "and back in")
	cannon.fire()
	assert_true(cannon.flying)
	p.queue_free()
	cannon.queue_free()
	await _tree.process_frame


func test_untouchable_in_a_cannon() -> void:
	var src: String = (Player as Script).source_code
	assert_true(src.contains("is_in_group(&\"cannons\")"), "take_hit ignores hits while in a cannon")
