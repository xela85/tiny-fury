extends "res://tests/test_case.gd"
## Dinosaur enemies (issues #9 and #13): stomp rule, raptor patrol,
## pterodactyl altitude rule, contact with the heroine and the pop contract
## (group "enemies", pop / push / is_alive) used by the heroine's powers.

const Enemy := preload("res://scripts/enemies/enemy.gd")
const Raptor := preload("res://scripts/enemies/raptor.gd")
const Pterodactyl := preload("res://scripts/enemies/pterodactyl.gd")
const Player := preload("res://scripts/player/player.gd")
const RaptorScene := preload("res://scenes/enemies/raptor.tscn")
const PterodactylScene := preload("res://scenes/enemies/pterodactyl.tscn")
const PlayerScene := preload("res://scenes/player/player.tscn")
const Health := preload("res://scripts/player/health.gd")
const Fury := preload("res://scripts/player/fury.gd")

const TICKS_PER_SECOND := 120
## Top of the test floor.
const FLOOR_Y := 600.0

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


## A world with a floor from x = `left` to `right` (top at FLOOR_Y).
func _world(left := 0.0, right := 1200.0) -> Node2D:
	var world := Node2D.new()
	var floor_body := StaticBody2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(right - left, 64)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = Vector2((left + right) / 2.0, FLOOR_Y + 32.0)
	floor_body.add_child(collision)
	world.add_child(floor_body)
	_tree.root.add_child(world)
	return world


func _add_raptor(world: Node2D, feet: Vector2, dir := -1) -> Raptor:
	var raptor := RaptorScene.instantiate() as Raptor
	raptor.direction = dir
	raptor.position = feet
	world.add_child(raptor)
	return raptor


func _add_player(world: Node2D, centre: Vector2) -> Player:
	var player := PlayerScene.instantiate() as Player
	player.position = centre
	world.add_child(player)
	return player


func _frames(n: int) -> void:
	for i in n:
		await _tree.physics_frame


## Waits until the 60 ms pop hitstop is over (it freezes time, not frames).
func _wait_hitstop() -> void:
	for i in 600:
		if not Fx.is_hitstop_active():
			return
		await _tree.process_frame


func _cleanup(world: Node) -> void:
	await _wait_hitstop()
	world.queue_free()
	await _tree.process_frame


# --- Pure rules -----------------------------------------------------------------

func test_is_stomp_needs_falling_and_feet_above_the_line() -> void:
	var enemy := Vector2(500, 600)
	var line := Raptor.STOMP_LINE
	var half := Player.SIZE.y / 2.0
	var above := Vector2(500, 600 + line - half - 10.0) # feet 10 px above the line
	assert_true(Enemy.is_stomp(above, 400.0, enemy, line), "falling, feet above = stomp")
	assert_false(Enemy.is_stomp(above, -400.0, enemy, line), "going up = no stomp")
	assert_false(Enemy.is_stomp(above, 0.0, enemy, line), "not falling = no stomp")
	var side := Vector2(460, 600 - half) # standing next to it
	assert_false(Enemy.is_stomp(side, 0.0, enemy, line), "side contact = no stomp")
	assert_false(Enemy.is_stomp(side, 300.0, enemy, line), "feet below the line = no stomp")
	var on_line := Vector2(500, 600 + line - half)
	assert_true(Enemy.is_stomp(on_line, 10.0, enemy, line), "feet exactly on the line = stomp")


func test_raptor_next_direction() -> void:
	assert_eq(Raptor.next_direction(-1, true, false, true), -1, "keeps walking:")
	assert_eq(Raptor.next_direction(-1, true, true, true), 1, "turns at a wall:")
	assert_eq(Raptor.next_direction(1, true, false, false), -1, "turns at a ledge:")
	assert_eq(Raptor.next_direction(1, false, false, false), 1, "no turn mid-air:")
	var bush: Array[Vector2] = [Vector2(140, 600)]
	assert_true(Raptor.hazard_ahead(1, Vector2(100, 600), bush), "bush just ahead")
	assert_false(Raptor.hazard_ahead(-1, Vector2(100, 600), bush), "bush behind")


func test_pterodactyl_altitude_rule() -> void:
	var ground := 774.0
	var lowest := ground - Pterodactyl.MIN_GROUND_CLEARANCE - Pterodactyl.HURTBOX_HEIGHT / 2.0
	assert_almost_eq(Pterodactyl.clamp_altitude(700.0, ground, true), lowest, 0.001, "raised:")
	assert_almost_eq(Pterodactyl.clamp_altitude(300.0, ground, true), 300.0, 0.001, "high enough:")
	assert_almost_eq(Pterodactyl.clamp_altitude(700.0, ground, false), 700.0, 0.001, "over a pit:")
	# Sine wave: 40 px, one cycle every 2 s.
	assert_almost_eq(Pterodactyl.wave_offset(0.5), Pterodactyl.AMPLITUDE, 0.001, "top of the wave:")
	assert_almost_eq(Pterodactyl.wave_offset(1.5), -Pterodactyl.AMPLITUDE, 0.001, "bottom of the wave:")
	assert_almost_eq(Pterodactyl.wave_offset(2.0), 0.0, 0.001, "one cycle in 2 s:")
	var step := Pterodactyl.patrol_step(Pterodactyl.PATROL_RANGE - 0.1, 1, 0.1)
	assert_eq(step[1], -1, "turns at the end of its patrol:")


func test_push_velocity_points_away() -> void:
	var v := Enemy.push_velocity(Vector2(0, 0), Vector2(100, 0), 500.0)
	assert_almost_eq(v.x, 500.0, 0.001, "pushed right:")
	assert_almost_eq(Enemy.push_velocity(Vector2(5, 5), Vector2(5, 5), 300.0).length(), 300.0, 0.001,
			"same spot still pushes:")


# --- In the world -------------------------------------------------------------

func test_raptor_walks_and_turns_at_a_ledge() -> void:
	var world := _world(0.0, 400.0)
	var raptor := _add_raptor(world, Vector2(300, FLOOR_Y - 1.0), 1)
	assert_true(raptor.is_in_group(&"enemies"), "in the enemies group")
	await _frames(20)
	var x0 := raptor.global_position.x
	await _frames(TICKS_PER_SECOND / 2)
	var walked := raptor.global_position.x - x0
	assert_almost_eq(walked, Raptor.SPEED / 2.0, 6.0, "90 px/s:")
	var turned := false
	for i in 3 * TICKS_PER_SECOND:
		await _tree.physics_frame
		turned = turned or raptor.direction == -1
	assert_true(turned, "turned at the ledge")
	assert_true(raptor.global_position.y < FLOOR_Y + 1.0, "never fell off (y=%.0f)" % raptor.global_position.y)
	assert_true(raptor.global_position.x < 400.0, "still on the platform")
	await _cleanup(world)


## Raptors stay off rafts (AnimatableBody2D) flush with their platform: a stomp
## there would send her into the lava (quality round 3).
func test_raptor_turns_before_a_raft() -> void:
	var world := _world(0.0, 400.0)
	var raft := AnimatableBody2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(192, 24)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = Vector2(496, FLOOR_Y + 12.0)
	raft.add_child(collision)
	world.add_child(raft)
	var raptor := _add_raptor(world, Vector2(300, FLOOR_Y - 1.0), 1)
	for i in 3 * TICKS_PER_SECOND:
		await _tree.physics_frame
	assert_true(raptor.global_position.x < 400.0, "stayed on its ground (x=%.0f)" % raptor.global_position.x)
	await _cleanup(world)


func test_stomp_pops_and_bounces() -> void:
	var world := _world()
	var raptor := _add_raptor(world, Vector2(600, FLOOR_Y - 1.0))
	raptor.set_physics_process(false) # stands still for the test
	var player := _add_player(world, Vector2(600, FLOOR_Y - 220.0))
	var pops: Array[Vector2] = []
	player.enemy_popped.connect(func(at: Vector2) -> void: pops.append(at))
	await _tree.physics_frame
	raptor.set_physics_process(true)
	var bounced := false
	for i in TICKS_PER_SECOND:
		await _tree.physics_frame
		if not raptor.is_alive():
			bounced = player.velocity.y < -600.0
			break
	assert_false(raptor.is_alive(), "stomped raptor popped")
	assert_true(bounced, "she bounced up (vy=%.0f)" % player.velocity.y)
	assert_eq(pops.size(), 1, "enemy_popped once:")
	assert_eq(player.health.current, Health.MAX_HEARTS, "a stomp never hurts:")
	assert_eq(player.fury.value, Fury.GAIN_ENEMY_POPPED, "+10 fury:")
	assert_false(raptor.is_in_group(&"enemies"), "left the enemies group")
	await _wait_hitstop()
	await _frames(int((Enemy.POP_FREE_DELAY + 0.1) * TICKS_PER_SECOND))
	assert_false(is_instance_valid(raptor), "freed after the pop")
	await _cleanup(world)


func test_stomp_bounce_is_higher_with_jump_held() -> void:
	assert_eq(Player.stomp_bounce_velocity(false), -750.0)
	assert_eq(Player.stomp_bounce_velocity(true), -1000.0)
	var world := _world()
	var player := _add_player(world, Vector2(300, FLOOR_Y - 200.0))
	await _tree.physics_frame
	player.stomp_bounce(true)
	assert_eq(player.velocity.y, -1000.0)
	player.stomp_bounce(false)
	assert_eq(player.velocity.y, -750.0)
	assert_true(player.is_in_group(&"player"), "player group")
	await _cleanup(world)


func test_side_contact_hurts() -> void:
	var world := _world()
	var player := _add_player(world, Vector2(500, FLOOR_Y - Player.SIZE.y / 2.0))
	var raptor := _add_raptor(world, Vector2(600, FLOOR_Y - 1.0), -1)
	for i in 2 * TICKS_PER_SECOND:
		await _tree.physics_frame
		if player.health.current < Health.MAX_HEARTS:
			break
	assert_eq(player.health.current, Health.MAX_HEARTS - 1, "one heart lost:")
	assert_true(raptor.is_alive(), "the raptor is still there")
	assert_true(player.velocity.x < 0.0, "knocked back away from it")
	await _cleanup(world)


func test_super_fury_pops_on_contact() -> void:
	var world := _world()
	var player := _add_player(world, Vector2(500, FLOOR_Y - Player.SIZE.y / 2.0))
	var raptor := _add_raptor(world, Vector2(600, FLOOR_Y - 1.0), -1)
	await _tree.physics_frame
	player.add_fury(Fury.MAX)
	assert_true(player.start_super_fury(), "super fury started")
	for i in 2 * TICKS_PER_SECOND:
		await _tree.physics_frame
		if not raptor.is_alive():
			break
	assert_false(raptor.is_alive(), "touching it in super fury pops it")
	assert_eq(player.health.current, Health.MAX_HEARTS, "no heart lost:")
	await _cleanup(world)


func test_pop_is_idempotent() -> void:
	var world := _world()
	var player := _add_player(world, Vector2(100, FLOOR_Y - Player.SIZE.y / 2.0))
	var ptero := PterodactylScene.instantiate() as Pterodactyl
	ptero.position = Vector2(700, 200)
	world.add_child(ptero)
	var pops: Array[Vector2] = []
	player.enemy_popped.connect(func(at: Vector2) -> void: pops.append(at))
	await _tree.physics_frame
	assert_true(ptero.is_alive())
	ptero.pop(player.global_position)
	ptero.pop(player.global_position)
	assert_false(ptero.is_alive(), "popped")
	assert_eq(pops.size(), 1, "the heroine is told once:")
	assert_eq(player.fury.value, Fury.GAIN_ENEMY_POPPED, "fury given once:")
	ptero.push(Vector2.ZERO, 500.0) # no effect once popped
	await _wait_hitstop()
	await _frames(int((Enemy.POP_FREE_DELAY + 0.1) * TICKS_PER_SECOND))
	assert_false(is_instance_valid(ptero), "freed after the pop")
	await _cleanup(world)


func test_push_moves_the_enemy_away() -> void:
	var world := _world()
	var raptor := _add_raptor(world, Vector2(600, FLOOR_Y - 1.0), -1)
	await _frames(5)
	var x0 := raptor.global_position.x
	raptor.push(Vector2(400, FLOOR_Y - 40.0), 800.0)
	await _frames(TICKS_PER_SECOND / 4)
	assert_true(raptor.global_position.x > x0 + 20.0, "pushed right, away from the source (dx=%.0f)"
			% (raptor.global_position.x - x0))
	await _cleanup(world)


func test_pterodactyl_flies_a_wave_and_respects_the_ground() -> void:
	var world := _world(0.0, 2000.0)
	var ptero := PterodactylScene.instantiate() as Pterodactyl
	# Spawned far too low: the altitude rule lifts it.
	ptero.position = Vector2(800, FLOOR_Y - 60.0)
	world.add_child(ptero)
	# The ground can only be probed from the first physics frame on.
	await _tree.physics_frame
	var lowest_allowed := FLOOR_Y - Pterodactyl.MIN_GROUND_CLEARANCE - Pterodactyl.HURTBOX_HEIGHT / 2.0
	var min_y := INF
	var max_y := -INF
	for i in 4 * TICKS_PER_SECOND:
		await _tree.physics_frame
		max_y = maxf(max_y, ptero.global_position.y)
		min_y = minf(min_y, ptero.global_position.y)
	assert_true(max_y <= lowest_allowed + 0.5, "never below 2 tiles above the ground (y=%.0f)" % max_y)
	assert_almost_eq(max_y - min_y, 2.0 * Pterodactyl.AMPLITUDE, 4.0, "still waves once lifted:")
	assert_true(ptero.is_in_group(&"enemies"), "in the enemies group")
	ptero.free()
	# High enough: a full 80 px wave, moving at 60 px/s.
	ptero = PterodactylScene.instantiate() as Pterodactyl
	ptero.position = Vector2(800, 200)
	world.add_child(ptero)
	min_y = INF
	max_y = -INF
	var x0 := ptero.global_position.x
	# One full period of the wave.
	for i in int(Pterodactyl.PERIOD * TICKS_PER_SECOND):
		await _tree.physics_frame
		max_y = maxf(max_y, ptero.global_position.y)
		min_y = minf(min_y, ptero.global_position.y)
	assert_almost_eq(max_y - min_y, 2.0 * Pterodactyl.AMPLITUDE, 4.0, "wave height:")
	assert_almost_eq(absf(ptero.global_position.x - x0), Pterodactyl.SPEED * Pterodactyl.PERIOD, 4.0, "60 px/s:")
	await _cleanup(world)


func test_level_spawns_one_enemy_per_marker() -> void:
	var level: Node = load("res://scenes/levels/jungle_1_1.tscn").instantiate()
	_tree.root.add_child(level)
	await _tree.physics_frame
	var raptors := 0
	var pteros := 0
	for enemy in level.get_node("Enemies").get_children():
		if enemy is Raptor:
			raptors += 1
		elif enemy is Pterodactyl:
			pteros += 1
	assert_eq(raptors, level.enemy_markers("Raptor").size(), "raptors:")
	assert_eq(pteros, level.enemy_markers("Pterodactyl").size(), "pterodactyls:")
	# + 1: the T-Rex boss of the arena is in the group too (the scream hits him).
	assert_eq(_tree.get_nodes_in_group(&"enemies").size(), raptors + pteros + 1, "all in the group:")
	level.queue_free()
	await _tree.process_frame
