extends "res://tests/test_case.gd"
## Scripted playthrough of volcano 2-1 with a simple "child-like" bot: it holds
## right and jumps (full jump) only when blocked by a wall, at the edge of a
## pit, in front of a spiky bush or when a raptor comes (to stomp it). It
## waits before a jump while a pterodactyl or a raptor is where she would
## fly / land, and backs away from a raptor that is too close (like a careful
## child). It must reach the T-Rex arena at the end (the fight starts)
## without ever falling into a pit or being hurt, which proves every jump is
## doable and every enemy is fair. Volcano mechanics: at a lava pit it waits
## for the raft to touch the bank, steps on, and steps off when the raft
## touches the far bank; in the chimney it waits on each geyser pad until it
## erupts, then steers to the next ledge (and takes the optional big star). The fight is covered by test_trex_boss.gd.

const Actions := preload("res://scripts/autoload/input_setup.gd")
const PowerBot := preload("res://tools/power_bot.gd")
const Geyser := preload("res://scripts/hazards/geyser.gd")

const SCENE := "res://scenes/levels/volcan_2_1.tscn"
const TICKS_PER_SECOND := 120
const MAX_SECONDS := 300.0
## How far ahead of her front edge the bot looks for a pit (px).
const PIT_LOOKAHEAD := 40.0
## Jump when a bush is this far ahead of her centre (px).
const BUSH_JUMP_MIN := 40.0
const BUSH_JUMP_MAX := 220.0
const BUSH_JUMP_MAX_FROM_ABOVE := 300.0
const JUMP_HOLD_FRAMES := 30
const STOMP_HOLD_FRAMES := 100
## Jump at a raptor when she would come down on it STOMP_TIME s later
## (but never closer than RAPTOR_JUMP_MIN px).
const RAPTOR_JUMP_MIN := 100.0
const STOMP_TIME := 0.8
## Lowest point of a pterodactyl's hurtbox below its flight centre (wave +
## half hurtbox).
const PTERO_LOWEST := 65.0
## Closer than this (px, horizontally) during a jump = bump.
const PTERO_MISS_DISTANCE := 130.0
## Chimney columns (px) and how close to a pad / ledge she aims (px).
const CHIMNEY_X0 := 140.0 * 64.0
const CHIMNEY_X1 := 150.0 * 64.0
const AIM_TOLERANCE := 12.0
## Steps on a raft when its edge is this close to hers (px).
const RAFT_BOARD_DISTANCE := 48.0
## Waits before a pit / wall jump while a raptor is this close ahead (px).
const LANDING_CLEAR := 450.0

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


## Why the bot wants to jump now: &"" (no jump), &"wall", &"pit", &"bush"
## or &"raptor" (to stomp it).
func _jump_reason(level: Node, player: CharacterBody2D, ground: TileMapLayer) -> StringName:
	if not player.is_on_floor():
		return &""
	if player.is_on_wall():
		return &"wall"
	var feet := player.global_position + Vector2(0, player.SIZE.y / 2.0)
	var local_feet := ground.to_local(feet)
	var feet_row := int(floor((local_feet.y + 8.0) / 64.0))
	var ahead_column := int(floor((local_feet.x + player.SIZE.x / 2.0 + PIT_LOOKAHEAD) / 64.0))
	if not has_ground(ground, ahead_column, feet_row):
		return &"pit"
	for bush in level.get_node("Hazards").get_children():
		var dx: float = (bush as Node2D).global_position.x - player.global_position.x
		# From a platform above it, she would walk off right onto it: jump earlier.
		var high: bool = feet.y < (bush as Node2D).global_position.y - 32.0
		var jump_max := BUSH_JUMP_MAX_FROM_ABOVE if high else BUSH_JUMP_MAX
		if dx >= BUSH_JUMP_MIN and dx <= jump_max:
			return &"bush"
	for enemy in _live_enemies(level, "Raptor", false):
		var dx := enemy.global_position.x - player.global_position.x
		# Same level, or a bit lower (coming down stairs).
		var dy := enemy.global_position.y - feet.y
		# Aim the jump so she comes down on it: it walks at 90 px/s, toward
		# her or away from her.
		var closing: float = player.velocity.x - float(enemy.get(&"direction")) * 90.0
		if dx >= RAPTOR_JUMP_MIN and dx <= closing * STOMP_TIME and dy > -40.0 and dy < 150.0:
			return &"raptor"
	return &""


## Landed right in front of a raptor: back away first (then jump on it).
func _raptor_too_close(level: Node, player: CharacterBody2D) -> bool:
	if not player.is_on_floor():
		return false
	for enemy in _live_enemies(level, "Raptor"):
		var dx := enemy.global_position.x - player.global_position.x
		var dy := enemy.global_position.y - player.global_position.y
		if dx >= 0.0 and dx < RAPTOR_JUMP_MIN and dy > 0.0 and dy < 150.0:
			return true
	return false


## Before jumping a pit or a step, a careful child waits while a raptor walks
## right where she would land.
func _raptor_on_landing(level: Node, player: CharacterBody2D) -> bool:
	for enemy in _live_enemies(level, "Raptor"):
		var dx := enemy.global_position.x - player.global_position.x
		var dy := absf(enemy.global_position.y - player.global_position.y)
		var clear := LANDING_CLEAR
		if float(enemy.get(&"direction")) < 0.0:
			clear *= 2.0 # coming toward her
		if dx >= 0.0 and dx <= clear and dy < 200.0:
			return true
	return false


## A pterodactyl would be right where she flies during the jump: wait (like a
## careful child) until it has flown on. Predicts both over the jump (0.1 s
## steps), with the pterodactyl at the lowest point of its wave.
func _ptero_in_the_way(level: Node, player: CharacterBody2D) -> bool:
	var top_y: float = player.global_position.y - player.SIZE.y / 2.0
	for enemy in _live_enemies(level, "Pterodactyl"):
		var dir := float(enemy.get(&"direction"))
		var home: Vector2 = enemy.get(&"home")
		var bottom := home.y + PTERO_LOWEST
		for i in range(1, 10):
			var t := i * 0.1
			var her_top := top_y - (980.0 * t - 1100.0 * t * t)
			var ptero_x := enemy.global_position.x + dir * 60.0 * t
			var her_x := player.global_position.x + 420.0 * t
			if her_top < bottom and absf(ptero_x - her_x) < PTERO_MISS_DISTANCE:
				return true
	return false


## What the volcano asks of her right now: &"" (nothing special), &"wait"
## (stand still), &"go" (walk right, no jump) or &"aim" (steer to chimney["x"]).
func _volcano_plan(level: Node, player: CharacterBody2D, ground: TileMapLayer, chimney: Dictionary) -> StringName:
	var feet := player.global_position + Vector2(0, player.SIZE.y / 2.0)
	var rafts: Array[Node] = []
	for raft in level.get_node("Rafts").get_children():
		if raft.name != &"SecretRaft":
			rafts.append(raft)
	# Riding a raft: wait until it touches the far bank, then walk off.
	if player.is_on_floor():
		for raft: Node2D in rafts:
			var half := float(raft.get(&"tiles")) * 32.0
			if absf(player.global_position.x - raft.global_position.x) <= half + 40.0 \
					and absf(feet.y - raft.global_position.y) < 12.0:
				var col := int(floor((raft.global_position.x + half + 8.0) / 64.0))
				var row := int(floor((raft.global_position.y + 8.0) / 64.0))
				if ground.get_cell_source_id(Vector2i(col, row)) != -1:
					return &"go"
				# Step in to the middle of the raft, then wait there.
				return &"go" if player.global_position.x < raft.global_position.x - 20.0 else &"wait"
		# At the edge of a pit with a raft: wait for it, then step on.
		var front: float = player.global_position.x + player.SIZE.x / 2.0
		var feet_row := int(floor((feet.y + 8.0) / 64.0))
		if not has_ground(ground, int(floor((front + PIT_LOOKAHEAD) / 64.0)), feet_row):
			for raft: Node2D in rafts:
				var half := float(raft.get(&"tiles")) * 32.0
				var edge := raft.global_position.x - half
				if absf(feet.y - raft.global_position.y) < 12.0 and edge >= front - 4.0 \
						and edge - front < RAFT_BOARD_DISTANCE:
					return &"go"
			for raft: Node2D in rafts:
				if absf(feet.y - raft.global_position.y) < 12.0 and raft.global_position.x > player.global_position.x - 64.0 \
						and raft.global_position.x - player.global_position.x < 15.0 * 64.0:
					return &"wait"
	# The chimney: wait on a geyser pad, then fly to the pad of the next ledge.
	var x := player.global_position.x
	if x < CHIMNEY_X0 or x > CHIMNEY_X1:
		chimney["target"] = null
		return &""
	var pads: Array[Node2D] = []
	for g in level.get_node("Hazards").get_children():
		if String(g.name).begins_with("Geyser") and (g as Node2D).global_position.x > CHIMNEY_X0 \
				and (g as Node2D).global_position.x < CHIMNEY_X1:
			pads.append(g)
	pads.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.y > b.global_position.y)
	if player.is_on_floor():
		chimney["target"] = null
		for i in pads.size():
			if absf(pads[i].global_position.y - feet.y) < 40.0 and i + 1 < pads.size():
				chimney["target"] = pads[i + 1]
				chimney["x"] = pads[i].global_position.x
				return &"aim" if absf(chimney["x"] - x) > AIM_TOLERANCE else &"wait"
		return &""
	var target: Node2D = chimney["target"]
	if target == null:
		return &""
	chimney["x"] = target.global_position.x
	return &"aim"


func _live_enemies(level: Node, prefix: String, with_spiked := true) -> Array[Node2D]:
	var found: Array[Node2D] = []
	for enemy in level.get_node("Enemies").get_children():
		var named := String(enemy.name).begins_with(prefix) \
				or (prefix == "Raptor" and String(enemy.name).begins_with("SausageDog"))
		if named and enemy.call(&"is_alive") and (with_spiked or not PowerBot.is_spiked(enemy)):
			found.append(enemy)
	return found


func test_bot_reaches_the_boss_arena() -> void:
	Actions.register_actions()
	var level: Node = load(SCENE).instantiate()
	level.restart_delay = 100.0 # stay at the flag for the asserts
	_tree.root.add_child(level)
	var player: CharacterBody2D = level.get_node("Player")
	var ground: TileMapLayer = level.get_node("Ground")
	# Lambdas capture locals by value: count events in a shared dictionary.
	var events := {"falls": 0, "hits": 0, "pops": 0, "finished_frame": -1}
	var jumps := 0
	var chimney := {"x": 0.0, "target": null}
	player.fell.connect(func() -> void:
		events["falls"] += 1
		print("     bot fell at %s" % player.global_position))
	player.hurt.connect(func() -> void:
		events["hits"] += 1
		print("     frame ", Engine.get_physics_frames(), " bot hurt at %s" % player.global_position)
		for e in level.get_node("Enemies").get_children():
			if (e as Node2D).global_position.distance_to(player.global_position) < 200.0:
				print("       near %s at %s alive=%s spiked=%s" % [e.name, e.global_position, e.is_alive(), PowerBot.is_spiked(e)]))
	player.enemy_popped.connect(func(_at: Vector2) -> void: events["pops"] += 1)
	level.get_node("BossArena").fight_started.connect(func() -> void:
		events["finished_frame"] = Engine.get_physics_frames())
	var start_frame := Engine.get_physics_frames()
	var hold := 0
	var furthest_x := player.global_position.x
	var powers := PowerBot.new()
	for frame in int(MAX_SECONDS * TICKS_PER_SECOND):
		await _tree.physics_frame
		powers.tick(player, _tree)
		if events["finished_frame"] != -1:
			break
		var plan := _volcano_plan(level, player, ground, chimney)
		if plan != &"":
			# Raft or chimney: no jumping, just walk, wait or steer.
			if Input.is_action_pressed(Actions.JUMP):
				Input.action_release(Actions.JUMP)
			hold = 0
			var steer := 0.0
			if plan == &"go":
				steer = 1.0
			elif plan == &"aim" and absf(chimney["x"] - player.global_position.x) > AIM_TOLERANCE:
				steer = signf(chimney["x"] - player.global_position.x)
			if steer > 0.0:
				Input.action_release(Actions.MOVE_LEFT)
				Input.action_press(Actions.MOVE_RIGHT)
			elif steer < 0.0:
				Input.action_release(Actions.MOVE_RIGHT)
				Input.action_press(Actions.MOVE_LEFT)
			else:
				Input.action_release(Actions.MOVE_RIGHT)
				Input.action_release(Actions.MOVE_LEFT)
			furthest_x = maxf(furthest_x, player.global_position.x)
			continue
		var reason := _jump_reason(level, player, ground) if hold == 0 else &""
		var wants_jump := reason != &""
		var waiting := wants_jump and (_ptero_in_the_way(level, player)
				or (reason in [&"pit", &"wall"] and _raptor_on_landing(level, player)))
		if (waiting and reason == &"raptor") or (hold == 0 and _raptor_too_close(level, player)):
			# A raptor is too close, or comes while a pterodactyl is in the
			# way: step back a little.
			Input.action_release(Actions.MOVE_RIGHT)
			Input.action_press(Actions.MOVE_LEFT)
		elif waiting:
			Input.action_release(Actions.MOVE_RIGHT)
			Input.action_release(Actions.MOVE_LEFT)
		else:
			Input.action_release(Actions.MOVE_LEFT)
			Input.action_press(Actions.MOVE_RIGHT)
		if hold > 0:
			hold -= 1
			if hold == 0:
				Input.action_release(Actions.JUMP)
		elif wants_jump and not waiting:
			Input.action_press(Actions.JUMP)
			# Keeps A held over a raptor: the stomp bounce is the big one.
			hold = STOMP_HOLD_FRAMES if reason == &"raptor" else JUMP_HOLD_FRAMES
			jumps += 1
		furthest_x = maxf(furthest_x, player.global_position.x)
	Input.action_release(Actions.MOVE_RIGHT)
	Input.action_release(Actions.MOVE_LEFT)
	Input.action_release(Actions.JUMP)

	var finished_frame: int = events["finished_frame"]
	assert_true(finished_frame != -1, "boss arena not reached (furthest x=%.0f, falls=%d)"
			% [furthest_x, events["falls"]])
	assert_eq(events["falls"], 0, "fell into a pit / respawned:")
	assert_eq(events["hits"], 0, "hurt by a bush or an enemy:")
	assert_true(player.stars >= 12, "collected only %d stars on the way" % player.stars)
	var seconds := float(finished_frame - start_frame) / TICKS_PER_SECOND
	# A child goes slower and explores: ~2 minutes. The bot just runs through.
	assert_true(seconds > 15.0 and seconds < MAX_SECONDS, "bot run took %.1f s" % seconds)
	print("     volcano 2-1 bot: %.1f s, %d jumps, %d stars, %d enemies popped"
			% [seconds, jumps, player.stars, events["pops"]])
	level.queue_free()
	await _tree.process_frame
	# Raptors shooed out of the arena popped with a hitstop: let it end so the
	# next suites run at normal speed.
	var fx := _tree.root.get_node_or_null(^"Fx")
	while fx != null and fx.is_hitstop_active():
		await _tree.process_frame


## The optional geyser on top of the chimney lifts her to the big star.
func test_summit_geyser_reaches_the_big_star() -> void:
	Actions.register_actions()
	var level: Node = load(SCENE).instantiate()
	_tree.root.add_child(level)
	var player: CharacterBody2D = level.get_node("Player")
	var pad: Node2D = level.get_node("Hazards/Geyser9")
	var star: Node2D = level.get_node("Pickups/BigStar2")
	assert_true(star.position.y < pad.position.y - 250.0, "the star is high above the pad")
	await _tree.physics_frame
	var before: int = player.stars
	player.global_position = pad.global_position + Vector2(0, -60)
	player.velocity = Vector2.ZERO
	for frame in 4 * TICKS_PER_SECOND:
		await _tree.physics_frame
		if not is_instance_valid(star) or star.is_queued_for_deletion():
			break
	assert_true(player.stars >= before + 5, "big star taken, stars %d -> %d" % [before, player.stars])
	level.queue_free()
	await _tree.process_frame
