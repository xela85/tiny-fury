extends "res://tests/test_case.gd"
## Pony world boss: Diplo turns a long skipping rope (post on the left, the
## other end in his mouth). She jumps over it when it sweeps the grass: six
## jumps and he is dizzy. Caught: the rope tangles, he laughs, the jumps
## already won stay won. Never a heart lost.

const Diplo := preload("res://scripts/enemies/diplo_boss.gd")
const BossScene := preload("res://scenes/enemies/diplo_boss.tscn")

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_rope_rules() -> void:
	# On the grass in the middle at angle 0, high in the sky at PI.
	assert_almost_eq(Diplo.rope_y(0.5, 0.0, -210.0, -326.0), 0.0, 0.01, "flat on the grass")
	assert_true(Diplo.rope_y(0.5, PI, -210.0, -326.0) < -400.0, "arched up high")
	assert_almost_eq(Diplo.rope_y(0.0, 0.0, -210.0, -326.0), -210.0, 0.01, "tied to the post")
	assert_true(Diplo.passes_under(-0.1, 0.1), "it sweeps under her at 0")
	assert_true(Diplo.passes_under(TAU - 0.1, TAU + 0.1), "and every turn")
	assert_false(Diplo.passes_under(1.0, 2.0), "not up in the sky")
	assert_eq(Diplo.judge(0.0, 80.0), "jump", "in the air: over it")
	assert_eq(Diplo.judge(0.0, 0.0), "trip", "on the grass: caught")
	assert_eq(Diplo.judge(-150.0, 0.0), "", "near its ends the rope goes over her")
	assert_true(Diplo.period_for(0) > Diplo.period_for(4), "a little faster at the end")
	assert_true(Diplo.period_for(0) >= 2.5, "slow enough for a 6-year-old at first")


func _fight() -> Array:
	var arena := Node2D.new()
	arena.position = Vector2(0, 800)
	_tree.root.add_child(arena)
	var boss: Diplo = BossScene.instantiate()
	boss.position = Vector2(1650, 0)
	arena.add_child(boss)
	var pony := CharacterBody2D.new()
	pony.position = Vector2(700, 800 - 60)
	_tree.root.add_child(pony)
	boss.setup(pony, 120.0, 1800.0)
	await _tree.process_frame
	return [arena, boss, pony]


func test_six_jumps_and_he_is_dizzy() -> void:
	var parts := await _fight()
	var boss: Diplo = parts[1]
	var pony: CharacterBody2D = parts[2]
	var calm := [false]
	boss.calmed.connect(func() -> void: calm[0] = true)
	var trips := [0]
	boss.tripped.connect(func() -> void: trips[0] += 1)
	boss.start_fight()
	assert_true(boss.is_swinging())
	# First she stays on the grass: caught, but nothing is lost.
	for i in 600:
		await _tree.physics_frame
		if trips[0] > 0:
			break
	assert_eq(trips[0], 1, "caught by the rope")
	assert_eq(boss.jumps, 0)
	assert_true(boss.is_tripped(), "the rope lies tangled")
	# Now she is in the air each time it passes: six jumps.
	pony.position = Vector2(700, 800 - 60 - 120)
	for i in 60 * 30:
		pony.velocity = Vector2.ZERO
		await _tree.physics_frame
		if calm[0]:
			break
	assert_true(calm[0], "six jumps: he is dizzy")
	assert_eq(boss.jumps, Diplo.JUMPS)
	assert_eq(trips[0], 1, "never caught in the air")
	assert_false(boss.is_in_group(&"enemies"), "no longer an enemy")
	boss.hug()
	assert_true(boss.hugging)
	for n in parts:
		(n as Node).queue_free()
	await _tree.process_frame


func test_never_hurts() -> void:
	var parts := await _fight()
	var boss: Diplo = parts[1]
	assert_false(boss.take_hit(), "never hit")
	assert_false(boss.stun_now(), "never stunned")
	for n in parts:
		(n as Node).queue_free()
	await _tree.process_frame
