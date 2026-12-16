extends "res://tests/test_case.gd"
## Circus world boss: Triclown walks a high wire; she fires herself from a
## ring cannon when he is above it: three bonks and he falls into the net,
## dizzy. Never a heart lost, he is never stomped or hit otherwise.

const Triclown := preload("res://scripts/enemies/triclown_boss.gd")
const BossScene := preload("res://scenes/enemies/triclown_boss.tscn")
const Cannon := preload("res://scripts/level/cirque/cannon.gd")

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_rules() -> void:
	assert_true(Triclown.speed_for(0) < Triclown.speed_for(2), "a little faster after each bonk")
	assert_true(Triclown.speed_for(0) <= 160.0, "slow enough for a 6-year-old at first")
	assert_true(Triclown.bonks_at(Vector2(100, 0), Vector2(0, 0)), "generous hit")
	assert_false(Triclown.bonks_at(Vector2(400, 0), Vector2(0, 0)), "but not anywhere")
	# A ring cannon shot reaches him: her apex is close to his body.
	var apex := Vector2(0, -560.0 - Cannon.HALF_HEIGHT)
	assert_true(Triclown.bonks_at(apex, Vector2(0, Triclown.WIRE_Y + Triclown.BODY_UP)), "the ring cannons reach the wire")
	# A pony jump does not (~4 tiles).
	var jump := Vector2(0, -60.0 - 1060.0 * 1060.0 / (2.0 * 2200.0))
	assert_false(Triclown.bonks_at(jump, Vector2(0, Triclown.WIRE_Y + Triclown.BODY_UP)), "only the cannon gets up there")


func _fake_player() -> CharacterBody2D:
	var s := GDScript.new()
	s.source_code = "extends CharacterBody2D\nvar hanging_on: Node = null\nvar controls_enabled := true\nvar facing := 1\n"
	s.reload()
	var p := CharacterBody2D.new()
	p.set_script(s)
	p.add_to_group(&"player")
	return p


func test_three_bonks_and_he_falls_into_the_net() -> void:
	var arena := Node2D.new()
	arena.position = Vector2(0, 800)
	_tree.root.add_child(arena)
	var boss: Triclown = BossScene.instantiate()
	boss.position = Vector2(960, 0)
	arena.add_child(boss)
	var cannon: Cannon = Cannon.new()
	cannon.position = Vector2(864, 800)
	cannon.target = Vector2(0, -560)
	cannon.arc_height = 1.0
	cannon.auto_fire = false
	_tree.root.add_child(cannon)
	var p := _fake_player()
	p.position = Vector2(864, 740)
	_tree.root.add_child(p)
	boss.setup(p, 120.0, 1800.0)
	await _tree.process_frame
	var calm := [false]
	boss.calmed.connect(func() -> void: calm[0] = true)
	boss.start_fight()
	assert_true(boss.is_walking())
	for i in 60 * 60:
		await _tree.physics_frame
		if calm[0]:
			break
		if cannon.is_loaded() and boss.is_walking():
			var f := Cannon.flight(cannon.mouth(), cannon.landing(), 1.0)
			var ahead: float = boss.global_position.x + boss.velocity_x() * f.z
			if absf(ahead - cannon.global_position.x) < 80.0:
				cannon.fire()
		if p.get(&"hanging_on") == null:
			# Out of the cannon, then back into it (as if she rode out and in).
			p.global_position = Vector2(864, 740) if p.global_position.x > 1500.0 else Vector2(2000, 740)
			p.velocity = Vector2.ZERO
	assert_true(calm[0], "three bonks: he falls into the net")
	assert_eq(boss.bonks, Triclown.HITS)
	assert_almost_eq(boss.feet_y, 0.0, 0.1, "he sits in the net, on the ring floor")
	assert_false(boss.is_in_group(&"enemies"), "no longer an enemy")
	assert_false(boss.take_hit(), "never hit otherwise")
	assert_false(boss.stun_now(), "never stunned")
	boss.hug()
	assert_true(boss.hugging)
	for n in [arena, cannon, p]:
		(n as Node).queue_free()
	await _tree.process_frame
