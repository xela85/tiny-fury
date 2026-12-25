extends "res://tests/test_case.gd"
## Volcano boss "le Bouchon": he plugs a lava vent, she tickles him (stomp or
## scream), the geyser blows him up, he lands on his back, she jumps on his
## belly. Three times and he is calm.

const Brain := preload("res://scripts/enemies/trex_brain.gd")
const Bouchon := preload("res://scripts/enemies/ankylosaure_boss.gd")
const PlayerScene := preload("res://scenes/player/player.tscn")
const BossScene := preload("res://scenes/enemies/ankylosaure_boss.tscn")

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_pick_vent_nearest_to_her_never_the_same() -> void:
	var xs: Array[float] = [100.0, 500.0, 900.0]
	assert_eq(Bouchon.pick_vent(xs, -1, 480.0), 1, "nearest:")
	assert_eq(Bouchon.pick_vent(xs, 1, 480.0), 0, "not the one he left:")
	assert_eq(Bouchon.pick_vent(xs, 0, 2000.0), 2, "far right:")


func test_cork_flight_and_swell() -> void:
	assert_eq(Bouchon.fly_height(0.0, 1.0, 500.0), 0.0, "starts on the ground:")
	assert_almost_eq(Bouchon.fly_height(0.5, 1.0, 500.0), 500.0, 0.01, "peak:")
	assert_eq(Bouchon.fly_height(1.0, 1.0, 500.0), 0.0, "lands:")
	assert_eq(Bouchon.swell_scale(0.0), Vector2.ONE, "thin at first:")
	assert_true(Bouchon.swell_scale(1.0).x > 1.2, "fat when about to blow")


func test_tickle_fly_belly_three_times_calm() -> void:
	var arena := Node2D.new()
	_tree.root.add_child(arena)
	var boss := BossScene.instantiate() as Bouchon
	arena.add_child(boss)
	boss.position = Vector2(1500, 0)
	boss.setup(null, 100.0, 1800.0)
	await _tree.process_frame
	assert_eq(boss.vents.size(), 3, "three vents:")
	boss.start_fight()
	for round in 3:
		# Walk to a vent and sit on it (harmless there).
		var guard := 0
		while boss.phase != Bouchon.Phase.SIT and guard < 900:
			guard += 1
			await _tree.physics_frame
		assert_eq(boss.phase, Bouchon.Phase.SIT, "sits on a vent:")
		assert_true(not boss.brain.is_dangerous(), "harmless while plugging")
		assert_true(not boss.take_hit() or boss.phase == Bouchon.Phase.FLY, "tickled -> flies")
		assert_eq(boss.brain.hits, round, "a tickle is not a hit:")
		guard = 0
		while boss.phase != Bouchon.Phase.BACK and guard < 300:
			guard += 1
			await _tree.physics_frame
		assert_true(boss.brain.is_vulnerable(), "on his back: vulnerable")
		assert_true(boss.take_hit(), "belly jump counts")
		assert_eq(boss.brain.hits, round + 1, "hits:")
	assert_true(boss.brain.is_calm(), "calm after three")
	arena.queue_free()
	await _wait_hitstop()


func test_waiting_too_long_is_harmless() -> void:
	var arena := Node2D.new()
	_tree.root.add_child(arena)
	var boss := BossScene.instantiate() as Bouchon
	arena.add_child(boss)
	boss.position = Vector2(1500, 0)
	boss.setup(null, 100.0, 1800.0)
	await _tree.process_frame
	boss.brain.state = Brain.State.IDLE
	boss._walk_to_next_vent()
	boss.brain.x = boss._target_x
	await _tree.physics_frame
	await _tree.physics_frame
	assert_eq(boss.phase, Bouchon.Phase.SIT, "sitting:")
	var first := boss.vent_index
	boss.phase_time = Bouchon.SIT_TIME
	await _tree.physics_frame
	assert_eq(boss.phase, Bouchon.Phase.WALK, "lets the steam out and walks on:")
	assert_true(boss.vent_index != first, "to another vent")
	assert_eq(boss.brain.hits, 0, "no hit:")
	arena.queue_free()
	await _tree.process_frame


## Reported bug: "the sprite flies". The painted dino (not the empty margin of
## the picture) must touch the ground in every pose, whatever moves the sprite.
func test_dino_touches_the_ground_in_every_pose() -> void:
	var boss := await _boss_on_vent()
	var arena := boss.get_parent()
	assert_true(absf(_art_bottom(boss)) < 12.0, "sitting astride the vent: %s" % _art_bottom(boss))
	boss.take_hit()
	var guard := 0
	while boss.phase != Bouchon.Phase.BACK and guard < 300:
		guard += 1
		await _tree.physics_frame
	for i in 30:
		await _tree.physics_frame
		await _tree.process_frame
		assert_true(absf(_art_bottom(boss)) < 12.0, "lying on his back: %s" % _art_bottom(boss))
	arena.queue_free()
	await _wait_hitstop()


## Reported bug: collisions. The box follows the drawing, also when he swells.
func test_contact_box_matches_the_drawing() -> void:
	var boss := await _boss_on_vent()
	var shape := boss.get_node("Hurtbox/CollisionShape2D") as CollisionShape2D
	for pressure_time: float in [0.5, Bouchon.SIT_TIME - 0.1]:
		boss.phase_time = pressure_time
		await _tree.physics_frame
		await _tree.physics_frame
		var art := Bouchon.ART_SIZE * Bouchon.swell_scale(Bouchon.pressure_at(boss.phase_time))
		var box := (shape.shape as RectangleShape2D).size
		assert_true(box.x <= art.x and box.x > art.x * 0.8, "width %s / %s" % [box, art])
		assert_true(box.y <= art.y and box.y > art.y * 0.9, "height %s / %s" % [box, art])
		assert_almost_eq(shape.position.y, -box.y / 2.0, 0.1, "box stands on his feet:")
	boss.get_parent().queue_free()
	await _tree.process_frame


## Reported bug: collisions. He gets up and walks off through her: no heart
## lost until she has been clear of him; then touching his middle hurts.
func test_walking_off_against_her_does_not_hurt() -> void:
	var boss := await _boss_on_vent()
	var her := PlayerScene.instantiate() as CharacterBody2D
	boss.get_parent().add_child(her)
	her.set_physics_process(false)
	boss._player = her
	her.global_position = boss.global_position + Vector2(40, -60)
	boss._walk_to_next_vent()
	boss._target_x = boss.brain.x # stays against her
	boss.set_physics_process(false)
	for i in 3:
		await _tree.physics_frame
	var full: int = her.health.current
	boss._check_player_contact()
	assert_eq(her.health.current, full, "against him when he starts: safe:")
	her.global_position.x += 400.0
	boss._check_player_contact()
	her.global_position.x -= 400.0
	boss._check_player_contact()
	assert_eq(her.health.current, full - 1, "came back to him: ouch:")
	boss.get_parent().queue_free()
	await _wait_hitstop()


func test_only_his_middle_hurts() -> void:
	assert_true(Bouchon.touches_middle(1050.0, 1000.0), "against his belly")
	assert_true(not Bouchon.touches_middle(1110.0, 1000.0), "brushing his nose or tail")


func _boss_on_vent() -> Bouchon:
	var arena := Node2D.new()
	_tree.root.add_child(arena)
	var boss := BossScene.instantiate() as Bouchon
	arena.add_child(boss)
	boss.position = Vector2(1500, 0)
	boss.setup(null, 100.0, 1800.0)
	await _tree.process_frame
	boss.brain.state = Brain.State.IDLE
	boss._walk_to_next_vent()
	boss.brain.x = boss._target_x
	await _tree.physics_frame
	await _tree.physics_frame
	assert_eq(boss.phase, Bouchon.Phase.SIT, "sitting:")
	return boss


## Lowest point (px below the ground, negative = floating) of the painted dino,
## from the opaque pixels of the picture and the real transforms.
func _art_bottom(boss: Bouchon) -> float:
	var sprite := boss.get_node("Visual/AnimatedSprite2D") as AnimatedSprite2D
	var tex := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	var image := tex.get_image()
	if image.is_compressed():
		image.decompress()
	var used := Rect2(image.get_used_rect())
	used.position += sprite.offset - tex.get_size() / 2.0
	var bottom := -INF
	for corner: Vector2 in [used.position, used.end]:
		# Middle of the top or bottom edge: ignores the small wiggle.
		bottom = maxf(bottom, (sprite.global_transform * Vector2(used.get_center().x, corner.y)).y)
	return bottom


func _wait_hitstop() -> void:
	for i in 600:
		if not Fx.is_hitstop_active():
			return
		await _tree.process_frame
