extends "res://tests/test_case.gd"
## Music world boss: the Maestro. A musical battle like "Simon": he plays
## three notes on four coloured drums, she repeats them by landing on the
## drums. Wrong or waiting: he plays them again (never a punishment). Three
## series repeated and he bows.

const Maestro := preload("res://scripts/enemies/maestro_boss.gd")
const Pad := preload("res://scripts/enemies/maestro/music_pad.gd")
const BossScene := preload("res://scenes/enemies/maestro_boss.tscn")

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_series_rules() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	assert_eq(Maestro.make_series(0, 3, rng), [0, 1, 2] as Array[int], "the first series goes left to right")
	for round_index in range(1, 30):
		var s := Maestro.make_series(round_index, 3, rng)
		assert_eq(s.size(), 3, "three notes, as asked")
		for i in s.size():
			assert_true(s[i] >= 0 and s[i] < 4, "a real drum")
			if i > 0:
				assert_true(s[i] != s[i - 1], "never the same drum twice in a row")
	var series: Array[int] = [2, 0, 3]
	assert_true(Maestro.is_right(series, 0, 2))
	assert_false(Maestro.is_right(series, 0, 0))
	assert_true(Maestro.is_right(series, 2, 3))
	assert_false(Maestro.is_right(series, 3, 3), "nothing after the last note")
	# Four drums, four colours, four shapes, four notes.
	assert_eq(Pad.COLORS.size(), 4)
	assert_eq(Pad.SHAPES.size(), 4)
	assert_eq(Pad.DEGREES.size(), 4)


func _wait_listening(boss: Maestro) -> void:
	for i in 1200:
		await _tree.physics_frame
		if boss.is_listening():
			return


func test_repeat_three_series_and_he_bows() -> void:
	var arena := Node2D.new()
	_tree.root.add_child(arena)
	var boss: Maestro = BossScene.instantiate()
	boss.position = Vector2(1720, 600)
	arena.add_child(boss)
	boss.setup(null, 120.0, 1800.0)
	await _tree.process_frame
	assert_eq(boss.pads.size(), 4, "four drums on the stage")
	var calm := [false]
	boss.calmed.connect(func() -> void: calm[0] = true)
	boss.start_fight()
	assert_true(boss.is_showing(), "he plays first")
	assert_false(boss.pads[0].awake, "drums asleep while he plays")
	# A wrong drum: a soft "oops", no hit, he plays the same series again.
	await _wait_listening(boss)
	assert_true(boss.is_listening(), "then it is her turn")
	var first: Array[int] = boss.series.duplicate()
	var wrong: int = (first[0] + 1) % 4
	boss.pads[wrong].press()
	assert_eq(boss.brain.hits, 0, "a wrong note is never a hit")
	assert_false(boss.is_listening(), "he answers")
	await _wait_listening(boss)
	assert_eq(boss.series, first, "the same series again")
	for n in 3:
		await _wait_listening(boss)
		assert_true(boss.is_listening(), "her turn, series %d" % (n + 1))
		for d in boss.series.duplicate():
			boss.pads[d].press()
		assert_eq(boss.brain.hits, n + 1, "series %d repeated" % (n + 1))
	for i in 600:
		await _tree.physics_frame
		if calm[0]:
			break
	assert_true(calm[0], "he bows after three series")
	assert_false(boss.take_hit(), "never hit directly")
	assert_false(boss.is_alive(), "the fight is over")
	arena.queue_free()
	await _tree.process_frame


## Waiting is fine too: he simply plays the series again.
func test_waiting_replays_the_series() -> void:
	var arena := Node2D.new()
	_tree.root.add_child(arena)
	var boss: Maestro = BossScene.instantiate()
	boss.position = Vector2(1720, 600)
	arena.add_child(boss)
	boss.setup(null, 120.0, 1800.0)
	boss.start_fight()
	await _wait_listening(boss)
	var replayed := false
	for i in int((Maestro.IDLE_REPLAY + 1.0) * Engine.physics_ticks_per_second):
		await _tree.physics_frame
		if boss.is_showing():
			replayed = true
			break
	assert_true(replayed, "he plays it again")
	arena.queue_free()
	await _tree.process_frame


func test_the_music_world_ends_with_the_maestro() -> void:
	var level: Node = load("res://scenes/levels/musique_9_1.tscn").instantiate()
	var arena: Node = level.get_node("BossArena")
	assert_eq((arena.get(&"boss_scene") as PackedScene).resource_path, "res://scenes/enemies/maestro_boss.tscn")
	assert_eq(arena.get(&"fight_music"), "", "silence: the notes must be heard")
	level.free()
