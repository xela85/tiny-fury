extends "res://tests/test_case.gd"
## Banquise mechanics: cracked ice blocks (scream or head bump, chains) and
## the big ice slide.

const IceBlock := preload("res://scripts/level/ice_block.gd")
const IceSlide := preload("res://scripts/level/ice_slide.gd")
const Scream := preload("res://scripts/player/scream.gd")
const PlayerScene := preload("res://scenes/player/player.tscn")

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_scream_reaches_blocks_in_front_only() -> void:
	var origin := Vector2(100, 700)
	assert_true(IceBlock.hit_by_scream(origin, 1, Vector2(250, 700), Scream.RANGE), "block ahead")
	assert_true(IceBlock.hit_by_scream(origin, 1, Vector2(100 + Scream.RANGE + 20, 700), Scream.RANGE),
			"its near edge counts")
	assert_false(IceBlock.hit_by_scream(origin, 1, Vector2(-100, 700), Scream.RANGE), "block behind")
	assert_true(IceBlock.hit_by_scream(origin, -1, Vector2(-50, 700), Scream.RANGE), "facing left")
	assert_false(IceBlock.hit_by_scream(origin, 1, Vector2(250, 450), Scream.RANGE), "too high up")


func test_bump_only_from_below() -> void:
	assert_true(IceBlock.is_bump_from_below(700.0, 640.0), "her centre under the block")
	assert_false(IceBlock.is_bump_from_below(600.0, 640.0), "standing beside or on top")


func test_slide_pushes_but_never_slows() -> void:
	assert_eq(IceSlide.slide_velocity(0.0, 600.0), 600.0, "carried from a stop:")
	assert_eq(IceSlide.slide_velocity(-300.0, 600.0), 600.0, "can't go back up:")
	assert_eq(IceSlide.slide_velocity(800.0, 600.0), 800.0, "never slows her down:")


func _block(parent: Node, pos: Vector2, chain: int) -> StaticBody2D:
	var block := StaticBody2D.new()
	block.set_script(IceBlock)
	block.position = pos
	block.set(&"chain", chain)
	parent.add_child(block)
	return block


func test_a_wall_shatters_all_at_once_but_not_other_walls() -> void:
	var root := Node2D.new()
	_tree.root.add_child(root)
	var a := _block(root, Vector2(0, 0), 7)
	var b := _block(root, Vector2(0, 64), 7)
	var c := _block(root, Vector2(0, 128), 7)
	var other := _block(root, Vector2(64, 0), 8)
	var single := _block(root, Vector2(128, 0), 0)
	await _tree.physics_frame
	a.shatter()
	assert_true(a.broken, "hit block breaks")
	for i in 30:
		await _tree.physics_frame
	assert_true(b.broken and c.broken, "the whole wall follows")
	assert_true((c.get_node("CollisionShape2D") as CollisionShape2D).disabled, "no longer solid")
	assert_false(other.broken, "another wall stays")
	assert_false(single.broken, "a lone block stays")
	root.queue_free()
	await _tree.process_frame


func test_scream_breaks_a_block_in_front_of_her() -> void:
	var root := Node2D.new()
	_tree.root.add_child(root)
	var floor_body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = WorldBoundaryShape2D.new()
	floor_body.position = Vector2(0, 800)
	floor_body.add_child(shape)
	root.add_child(floor_body)
	var player: CharacterBody2D = PlayerScene.instantiate()
	player.position = Vector2(100, 740)
	root.add_child(player)
	var block := _block(root, Vector2(200, 736), 0)
	var behind := _block(root, Vector2(-200, 736), 0)
	await _tree.physics_frame
	assert_true(player.start_scream(), "she screams")
	for i in 10:
		await _tree.physics_frame
	assert_true(block.broken, "the block in front shatters")
	assert_false(behind.broken, "the block behind her stays")
	root.queue_free()
	await _tree.process_frame


func test_head_bump_from_below_breaks_a_block() -> void:
	var root := Node2D.new()
	_tree.root.add_child(root)
	var player: CharacterBody2D = PlayerScene.instantiate()
	player.position = Vector2(232, 700)
	root.add_child(player)
	var block := _block(root, Vector2(200, 500), 0)
	await _tree.physics_frame
	player.velocity = Vector2(0, -900)
	for i in 30:
		await _tree.physics_frame
		if block.broken:
			break
	assert_true(block.broken, "her head breaks it")
	root.queue_free()
	await _tree.process_frame
