extends "res://tests/test_case.gd"
## Banquise boss: the sled race. Break his ice blocks -> he comes closer ->
## caught after 3 blocks -> jump on his head. Three hits and he is calm.

const Brain := preload("res://scripts/enemies/trex_brain.gd")
const Yeti := preload("res://scripts/enemies/glacier_boss.gd")
const SledBlock := preload("res://scripts/enemies/sled_block.gd")
const SledTrack := preload("res://scripts/fx/sled_track.gd")
const BossScene := preload("res://scenes/enemies/glacier_boss.tscn")

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_distance_and_depth() -> void:
	assert_eq(Yeti.distance_for(0, 3), 1.0, "far at first:")
	assert_almost_eq(Yeti.distance_for(2, 3), 1.0 / 3.0, 0.001, "closer:")
	assert_eq(Yeti.distance_for(5, 3), 0.0, "caught:")
	assert_true(Yeti.depth_scale(1.0) < 0.8, "smaller when far")
	assert_eq(Yeti.depth_rise(0.0), 0.0, "on the ground when caught:")


func test_block_flight_and_stomp() -> void:
	assert_eq(SledBlock.fly_pos(Vector2.ZERO, Vector2(100, 0), SledBlock.FLY_TIME), Vector2(100, 0), "lands:")
	assert_true(SledBlock.fly_pos(Vector2.ZERO, Vector2(100, 0), SledBlock.FLY_TIME / 2.0).y < 0.0, "arcs up")
	assert_almost_eq(SledBlock.fly_scale(0.0), SledBlock.FAR_SCALE, 0.001, "small when thrown:")
	assert_true(SledBlock.is_stomp(-60.0, 100.0, 0.0), "landing on top")
	assert_true(not SledBlock.is_stomp(-10.0, 100.0, 0.0), "from the side")
	assert_true(SledTrack.scroll_x(0, 4, 1.0, 100.0, 1000.0) >= 0.0, "wraps")


func test_break_blocks_catch_him_three_times() -> void:
	var arena := Node2D.new()
	_tree.root.add_child(arena)
	var boss := BossScene.instantiate() as Yeti
	arena.add_child(boss)
	boss.position = Vector2(1500, 0)
	boss.setup(null, 100.0, 1800.0)
	boss.start_fight()
	for round in 3:
		var guard := 0
		while boss.phase == Yeti.Phase.CAUGHT and guard < 300:
			guard += 1
			await _tree.physics_frame
		guard = 0
		while boss.phase != Yeti.Phase.CAUGHT and guard < 2000:
			guard += 1
			await _tree.physics_frame
			for b in _tree.get_nodes_in_group(&"enemies"):
				if b is SledBlock and (b as SledBlock).is_alive():
					(b as SledBlock).pop()
		assert_eq(boss.phase, Yeti.Phase.CAUGHT, "caught after breaking blocks:")
		assert_true(boss.scale.x > 0.99, "full size when caught")
		assert_true(boss.brain.is_vulnerable(), "dizzy when caught")
		assert_true(boss.take_hit(), "head stomp counts")
		assert_eq(boss.brain.hits, round + 1, "hits:")
	assert_true(boss.brain.is_calm(), "calm after three")
	arena.queue_free()
	for i in 600:
		if not Fx.is_hitstop_active():
			break
		await _tree.process_frame


func test_far_away_he_cannot_be_hit() -> void:
	var arena := Node2D.new()
	_tree.root.add_child(arena)
	var boss := BossScene.instantiate() as Yeti
	arena.add_child(boss)
	boss.position = Vector2(1500, 0)
	boss.setup(null, 100.0, 1800.0)
	boss.brain.state = Brain.State.IDLE
	boss._leave()
	assert_true(not boss.take_hit(), "out of reach")
	assert_eq(boss.brain.hits, 0, "no hit:")
	arena.queue_free()
	await _tree.process_frame


func test_on_skis_she_glides_never_walks() -> void:
	const Rig := preload("res://scripts/player/heroine_rig.gd")
	assert_eq(Rig.posed_anim(&"run", true), &"ski", "running becomes gliding:")
	assert_eq(Rig.posed_anim(&"idle", true), &"ski", "standing still too:")
	assert_eq(Rig.posed_anim(&"jump", true), &"jump", "jumps stay jumps:")
	assert_eq(Rig.posed_anim(&"run", false), &"run", "normal elsewhere:")
	assert_eq(Rig.view_for(&"ski"), Rig.View.SIDE, "profile on skis:")
	var pts := SledTrack.ski_points(-1.0)
	assert_true(pts[pts.size() - 1].x < 0.0 and pts[pts.size() - 1].y < 0.0, "tip curled up in front")
