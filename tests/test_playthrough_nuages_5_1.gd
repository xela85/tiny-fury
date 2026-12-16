extends "res://tests/test_case.gd"
## Scripted playthrough of nuages 5-1 with a simple "child-like" bot: it holds
## right the whole time, jumps at walls, at pit edges and at raptors (to stomp
## them), and lets go of the finale vine when it swings forward. It never
## steers in the wind: holding right must be enough to ride every current up
## the sky tower. It must reach the Nuagosaure arena without ever falling.

const Actions := preload("res://scripts/autoload/input_setup.gd")
const PowerBot := preload("res://tools/power_bot.gd")
const Vine := preload("res://scripts/level/vine.gd")

const SCENE := "res://scenes/levels/nuages_5_1.tscn"
const TICKS_PER_SECOND := 120
const MAX_SECONDS := 150.0
## Debug: BOT_TRACE=1 prints her position twice a second.
const PIT_LOOKAHEAD := 40.0
const JUMP_HOLD_FRAMES := 30
## Jump at a walking enemy this far ahead (px), to come down on it.
const STOMP_MIN := 120.0
const STOMP_MAX := 330.0

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


static func _has_ground(ground: TileMapLayer, column: int, feet_row: int) -> bool:
	for row in range(feet_row, feet_row + 3):
		if ground.get_cell_source_id(Vector2i(column, row)) != -1:
			return true
	return false


func _wants_jump(level: Node, player: CharacterBody2D, ground: TileMapLayer) -> bool:
	if not player.is_on_floor():
		return false
	if player.is_on_wall():
		return true
	var feet := player.global_position + Vector2(0, player.SIZE.y / 2.0)
	var local_feet := ground.to_local(feet)
	var feet_row := int(floor((local_feet.y + 8.0) / 64.0))
	var ahead := int(floor((local_feet.x + player.SIZE.x / 2.0 + PIT_LOOKAHEAD) / 64.0))
	var ice: TileMapLayer = level.get_node("Ice")
	if not _has_ground(ground, ahead, feet_row) and not _has_ground(ice, ahead, feet_row):
		return true
	for enemy in level.get_node("Enemies").get_children():
		if not enemy.call(&"is_alive") or String(enemy.name).begins_with("Krakoukass"):
			continue
		var dx := (enemy as Node2D).global_position.x - player.global_position.x
		var dy := (enemy as Node2D).global_position.y - feet.y
		if dx >= STOMP_MIN and dx <= STOMP_MAX and absf(dy) < 80.0:
			return true
	return false


func test_bot_rides_the_wind_to_the_boss() -> void:
	Actions.register_actions()
	var level: Node = load(SCENE).instantiate()
	_tree.root.add_child(level)
	var player: CharacterBody2D = level.get_node("Player")
	var ground: TileMapLayer = level.get_node("Ground")
	var events := {"falls": 0, "hits": 0, "fight": false, "top": INF}
	player.fell.connect(func() -> void:
		events["falls"] += 1
		print("     bot fell at %s" % player.global_position))
	player.hurt.connect(func() -> void:
		events["hits"] += 1
		print("     bot hurt at %s" % player.global_position))
	level.get_node("BossArena").fight_started.connect(func() -> void: events["fight"] = true)
	var hold := 0
	var frames := 0
	var powers := PowerBot.new()
	for frame in int(MAX_SECONDS * TICKS_PER_SECOND):
		await _tree.physics_frame
		powers.tick(player, _tree)
		frames = frame
		if events["fight"]:
			break
		events["top"] = minf(events["top"], player.global_position.y)
		if OS.has_environment("BOT_TRACE") and frame % 30 == 0:
			print("     t=%.2f pos=%s vel=%s floor=%s" % [frame / 120.0, player.global_position, player.velocity, player.is_on_floor()])
		Input.action_press(Actions.MOVE_RIGHT)
		var vine: Node2D = player.get(&"hanging_on")
		if vine != null:
			if Input.is_action_pressed(Actions.JUMP):
				Input.action_release(Actions.JUMP)
			elif Vine.is_good_release(vine.angle, vine.omega):
				Input.action_press(Actions.JUMP)
			hold = JUMP_HOLD_FRAMES
			continue
		if hold > 0:
			hold -= 1
			if hold == 0:
				Input.action_release(Actions.JUMP)
		elif _wants_jump(level, player, ground):
			Input.action_press(Actions.JUMP)
			hold = JUMP_HOLD_FRAMES
	Input.action_release(Actions.MOVE_RIGHT)
	Input.action_release(Actions.JUMP)
	print("     bot: %.1f s, %d falls, %d hits, highest y %d, x %d" % [frames / float(TICKS_PER_SECOND),
			events["falls"], events["hits"], events["top"], player.global_position.x])
	assert_true(events["fight"], "the bot reaches the Nuagosaure arena")
	assert_eq(events["falls"], 0, "never falls out:")
	assert_true(events["top"] < (12 - 18) * 64.0, "she rode the wind up to the summit")
	level.queue_free()
	await _tree.process_frame
