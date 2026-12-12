extends "res://tests/test_case.gd"
## Scripted playthrough of jungle 1-1 with a simple "child-like" bot: it holds
## right and jumps (full jump) only when blocked by a wall, at the edge of a
## pit, or in front of a spiky bush. It must reach the T-Rex arena at the end
## (the fight starts) without ever falling into a pit, which proves every jump
## is doable. The fight itself is covered by tests/test_trex_boss.gd.

const Actions := preload("res://scripts/autoload/input_setup.gd")

const SCENE := "res://scenes/levels/jungle_1_1.tscn"
const TICKS_PER_SECOND := 120
const MAX_SECONDS := 60.0
## How far ahead of her front edge the bot looks for a pit (px).
const PIT_LOOKAHEAD := 40.0
## Jump when a bush is this far ahead of her centre (px).
const BUSH_JUMP_MIN := 40.0
const BUSH_JUMP_MAX := 170.0
const JUMP_HOLD_FRAMES := 30

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


## Pure: is there anything to stand on in `column`, from the row under her
## feet down to two rows below (steps down are fine, pits are not)?
static func has_ground(ground: TileMapLayer, column: int, feet_row: int) -> bool:
	for row in range(feet_row, feet_row + 3):
		if ground.get_cell_source_id(Vector2i(column, row)) != -1:
			return true
	return false


func _should_jump(level: Node, player: CharacterBody2D, ground: TileMapLayer) -> bool:
	if not player.is_on_floor():
		return false
	if player.is_on_wall():
		return true
	var feet := player.global_position + Vector2(0, player.SIZE.y / 2.0)
	var local_feet := ground.to_local(feet)
	var feet_row := int(floor((local_feet.y + 8.0) / 64.0))
	var ahead_column := int(floor((local_feet.x + player.SIZE.x / 2.0 + PIT_LOOKAHEAD) / 64.0))
	if not has_ground(ground, ahead_column, feet_row):
		return true
	for bush in level.get_node("Hazards").get_children():
		var dx: float = (bush as Node2D).global_position.x - player.global_position.x
		if dx >= BUSH_JUMP_MIN and dx <= BUSH_JUMP_MAX:
			return true
	return false


func test_bot_reaches_the_boss_arena() -> void:
	Actions.register_actions()
	var level: Node = load(SCENE).instantiate()
	level.restart_delay = 100.0 # stay at the flag for the asserts
	_tree.root.add_child(level)
	var player: CharacterBody2D = level.get_node("Player")
	var ground: TileMapLayer = level.get_node("Ground")
	# Lambdas capture locals by value: count events in a shared dictionary.
	var events := {"falls": 0, "hits": 0, "finished_frame": -1}
	var jumps := 0
	player.respawned.connect(func() -> void: events["falls"] += 1)
	player.hurt.connect(func() -> void:
		events["hits"] += 1
		print("     bot hurt at %s" % player.global_position))
	level.get_node("BossArena").fight_started.connect(func() -> void:
		events["finished_frame"] = Engine.get_physics_frames())
	var start_frame := Engine.get_physics_frames()
	var hold := 0
	var furthest_x := player.global_position.x
	for frame in int(MAX_SECONDS * TICKS_PER_SECOND):
		await _tree.physics_frame
		if events["finished_frame"] != -1:
			break
		Input.action_press(Actions.MOVE_RIGHT)
		if hold > 0:
			hold -= 1
			if hold == 0:
				Input.action_release(Actions.JUMP)
		elif _should_jump(level, player, ground):
			Input.action_press(Actions.JUMP)
			hold = JUMP_HOLD_FRAMES
			jumps += 1
		furthest_x = maxf(furthest_x, player.global_position.x)
	Input.action_release(Actions.MOVE_RIGHT)
	Input.action_release(Actions.JUMP)

	var finished_frame: int = events["finished_frame"]
	assert_true(finished_frame != -1, "boss arena not reached (furthest x=%.0f, falls=%d)"
			% [furthest_x, events["falls"]])
	assert_eq(events["falls"], 0, "fell into a pit / respawned:")
	assert_eq(events["hits"], 0, "hurt by a bush:")
	assert_true(player.stars >= 15, "collected only %d stars on the way" % player.stars)
	var seconds := float(finished_frame - start_frame) / TICKS_PER_SECOND
	# A child goes slower and explores: ~2 minutes. The bot just runs through.
	assert_true(seconds > 15.0 and seconds < MAX_SECONDS, "bot run took %.1f s" % seconds)
	print("     jungle 1-1 bot: %.1f s, %d jumps, %d stars" % [seconds, jumps, player.stars])
	level.queue_free()
	await _tree.process_frame
