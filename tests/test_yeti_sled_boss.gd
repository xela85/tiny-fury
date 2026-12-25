extends "res://tests/test_case.gd"
## Banquise boss: the sled race. Ramps and his own ice blocks (sent back)
## close the gap; once caught she jumps on his head. Three hits, he is calm.

const Brain := preload("res://scripts/enemies/trex_brain.gd")
const Yeti := preload("res://scripts/enemies/glacier_boss.gd")
const SledBlock := preload("res://scripts/enemies/sled_block.gd")
const SledTrack := preload("res://scripts/fx/sled_track.gd")
const Snowman := preload("res://scripts/enemies/glacier/race_snowman.gd")
const BossScene := preload("res://scenes/enemies/glacier_boss.tscn")

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func _boss(arena: Node2D) -> Yeti:
	_tree.root.add_child(arena)
	var boss := BossScene.instantiate() as Yeti
	arena.add_child(boss)
	boss.position = Vector2(1500, 0)
	boss.setup(null, 120.0, 1800.0)
	return boss


func test_snow_shapes() -> void:
	assert_eq(SledTrack.bump_height(0.0), SledTrack.BUMP_HEIGHT, "top of a bump:")
	assert_eq(SledTrack.bump_height(SledTrack.BUMP_HALF), 0.0, "flat after it:")
	assert_almost_eq(SledTrack.ramp_height(0.0), SledTrack.RAMP_HEIGHT, 0.01, "lip of the ramp:")
	assert_eq(SledTrack.ramp_height(-SledTrack.RAMP_LENGTH), 0.0, "starts from the ground:")
	assert_eq(SledTrack.ramp_height(SledTrack.RAMP_DROP), 0.0, "drops after the lip:")
	var last := 0.0
	for i in 34:
		var h := SledTrack.ramp_height(-SledTrack.RAMP_LENGTH + i * 10.0)
		assert_true(h >= last and h - last < 12.0, "a smooth climb")
		last = h
	assert_true(SledTrack.scroll_x(0, 4, 100.0, 1000.0) >= 0.0, "wraps")


func test_gap_and_courses() -> void:
	assert_eq(Yeti.ride_x(0.0), Yeti.NEAR_X, "caught:")
	assert_eq(Yeti.ride_x(1.0), Yeti.FAR_X, "far:")
	assert_true(Yeti.NEAR_X > SledTrack.RACE_LIMIT + 150.0, "he never rides on top of her")
	assert_eq(Yeti.item_for(0, 0), Yeti.Item.RAMP, "ramps are taught first:")
	assert_eq(Yeti.item_for(9, 6), Yeti.item_for(2, 0), "loops:")
	for course: Array in Yeti.COURSES:
		assert_true(course.has(Yeti.Item.RAMP), "every course can be won with ramps alone")


func test_block_contact_and_arc() -> void:
	assert_eq(SledBlock.arc_point(Vector2.ZERO, Vector2(100, 0), 1.0, 50.0), Vector2(100, 0), "lands:")
	assert_eq(SledBlock.arc_point(Vector2.ZERO, Vector2(100, 0), 0.5, 50.0), Vector2(50, -50), "arcs up:")
	assert_true(SledBlock.is_stomp(-60.0, 100.0, 0.0), "landing on top")
	assert_true(not SledBlock.is_stomp(-10.0, 100.0, 0.0), "from the side")
	assert_true(SledBlock.touches(Vector2(60, 0), Vector2.ZERO), "side touch")
	assert_true(not SledBlock.touches(Vector2(60, -120), Vector2.ZERO), "jumping over it")
	assert_true(Snowman.touches(Vector2(40, 0), Vector2.ZERO), "bumps the snowman")
	assert_true(not Snowman.touches(Vector2(0, -150), Vector2.ZERO), "over the snowman")


func test_his_box_follows_the_drawing() -> void:
	var boss := BossScene.instantiate() as Yeti
	var shape := boss.get_node("Hurtbox/CollisionShape2D") as CollisionShape2D
	var sprite := boss.get_node("Visual/AnimatedSprite2D") as AnimatedSprite2D
	var image := sprite.sprite_frames.get_frame_texture(&"dizzy", 0).get_image()
	if image.is_compressed():
		image.decompress()
	var used := image.get_used_rect()
	var top := (sprite.offset.y - image.get_height() / 2.0 + used.position.y) * sprite.scale.y
	var box := (shape.shape as RectangleShape2D).size
	assert_almost_eq(shape.position.y - box.y / 2.0, top, 25.0, "she bounces on his hat, not inside it:")
	assert_almost_eq(box.x, used.size.x * sprite.scale.x, 25.0, "as wide as he is:")
	boss.free()


func test_send_blocks_back_and_catch_him_three_times() -> void:
	var arena := Node2D.new()
	var boss := _boss(arena)
	boss.start_fight()
	for round_index in 3:
		var guard := 0
		while boss.phase == Yeti.Phase.CAUGHT and guard < 300:
			guard += 1
			await _tree.physics_frame
		guard = 0
		while boss.phase != Yeti.Phase.CAUGHT and guard < 4000:
			guard += 1
			await _tree.physics_frame
			for b in _tree.get_nodes_in_group(&"enemies"):
				if b is SledBlock and (b as SledBlock).is_alive():
					(b as SledBlock).pop()
			if round_index == 0 and guard % 60 == 0:
				boss._track.ramp_taken.emit() # no heroine here to ride the ramps
			if boss.phase == Yeti.Phase.RACE and not boss._in_air:
				var snow := -boss._track.height_at(boss.global_position.x)
				if absf(boss.global_position.y - snow) > 12.0:
					fail("he floats: %.1f px off the snow" % (boss.global_position.y - snow))
					guard = 9999
		assert_eq(boss.phase, Yeti.Phase.CAUGHT, "caught:")
		assert_true(boss.brain.is_vulnerable(), "dizzy when caught")
		assert_true(boss.take_hit(), "head stomp counts")
		assert_eq(boss.brain.hits, round_index + 1, "hits:")
	assert_true(boss.returned >= 4, "his blocks went back to him")
	assert_true(boss.brain.is_calm(), "calm after three")
	for i in 400:
		await _tree.physics_frame
	assert_true(not is_instance_valid(boss._track), "the snow run is gone")
	assert_almost_eq(boss.global_position.y, 0.0, 0.5, "he rests on the ground:")
	arena.queue_free()
	for i in 600:
		if not Fx.is_hitstop_active():
			break
		await _tree.process_frame


func test_only_hit_when_caught_and_snowman_slows() -> void:
	var arena := Node2D.new()
	var boss := _boss(arena)
	boss._race(0.5)
	assert_true(not boss.take_hit(), "out of reach while he races")
	assert_eq(boss.brain.hits, 0, "no hit:")
	boss._on_snowman_bumped()
	assert_true(boss.gap > 0.5, "a snowman lets him get away a little")
	boss._on_ramp_taken()
	boss._on_ramp_taken()
	assert_eq(boss.gap, 0.0, "ramps close the gap:")
	assert_true(not boss.brain.is_dangerous(), "never dangerous")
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
