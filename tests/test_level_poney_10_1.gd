extends "res://tests/test_case.gd"
## Poney 10-1 (the riding school): she rides her pony all level and jumps
## show-jumping obstacles. Obstacles block (solid) but never hurt (over = a star,
## through = the bar falls and stands up again when she rides back). Fair
## layout, secrets, place on the map just before the cloud finale.

const Player := preload("res://scripts/player/player.gd")
const Pony := preload("res://scripts/player/pony.gd")
const Rig := preload("res://scripts/player/heroine_rig.gd")
const Obstacle := preload("res://scripts/level/poney/jump_obstacle.gd")
const Hay := preload("res://scripts/level/poney/hay_bale.gd")
const Water := preload("res://scripts/level/poney/water_ditch.gd")

const SCENE := "res://scenes/levels/poney_10_1.tscn"
const TILE := 64.0
const MAX_FLAG_SPACING := 25

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func _top_row(ground: TileMapLayer, col: int) -> int:
	var used := ground.get_used_rect()
	for y in range(used.position.y, used.end.y):
		if ground.get_cell_source_id(Vector2i(col, y)) != -1:
			return y
	return -1


func test_on_the_map_before_the_clouds() -> void:
	var i := GameProgress.level_index("poney")
	assert_true(i >= 0, "on the map")
	assert_eq(GameProgress.LEVELS[i - 1]["id"], "musique", "after the Music world:")
	assert_eq(GameProgress.LEVELS[i + 1]["id"], "nuages", "the clouds stay the finale:")
	var level: Node = load(SCENE).instantiate()
	assert_eq(String(level.get(&"level_id")), "poney")
	assert_eq(level.get(&"music"), &"poney_loop", "own music:")
	assert_true(level.get(&"pony"), "she rides her pony here")
	assert_eq(level.get(&"next_level"), GameProgress.LEVELS[i + 1]["scene"], "leads to the clouds:")
	level.free()
	var music: Node = load("res://scenes/levels/musique_9_1.tscn").instantiate()
	assert_eq(music.get(&"next_level"), SCENE, "the Music world leads here:")
	music.free()


func test_pony_rules() -> void:
	assert_true(Player.speed_scale_for(true) > 1.2, "the pony gallops faster than she runs")
	assert_almost_eq(Player.speed_scale_for(false), 1.0, 0.001, "on foot: unchanged")
	assert_true(Player.jump_velocity_for(true) < Player.JUMP_VELOCITY, "the pony jumps higher")
	assert_eq(Player.jump_velocity_for(false), Player.JUMP_VELOCITY, "on foot: unchanged")
	var v := Player.jump_velocity_for(true)
	assert_true(v * v / (2.0 * Player.GRAVITY) > 3.5 * TILE, "a pony jump is ~4 tiles high")
	# In the air the pony tucks its front legs (forward = negative), on the
	# grass it stands still when she stops.
	var air := Pony.pose_for(0.0, 0.0, 1.0, false, true)
	assert_true(float(air[&"legs"][1]) < -0.5 and float(air[&"legs"][3]) < -0.5, "front legs folded over the bar")
	var still := Pony.pose_for(1.3, 0.0, 0.0, true, false)
	for a in still[&"legs"]:
		assert_almost_eq(float(a), 0.0, 0.001, "standing still")
	# On the pony she always sits on the saddle, seen from the side.
	for anim in [&"idle", &"run", &"hurt", &"power"]:
		assert_eq(Rig.posed_anim(anim, false, true), &"ride")
	assert_eq(Rig.posed_anim(&"jump", false, true), &"ride_jump")
	assert_eq(Rig.view_for(&"ride"), Rig.View.SIDE)
	assert_eq(Rig.posed_anim(&"idle", false, false), &"idle", "on foot: unchanged")


func test_obstacle_rules() -> void:
	assert_true(Obstacle.crossed(90.0, 101.0, 100.0), "passed it going right")
	assert_false(Obstacle.crossed(101.0, 90.0, 100.0), "going back left does not count")
	assert_true(Obstacle.is_over(400.0, 410.0), "hooves above the bar")
	assert_true(Obstacle.is_over(420.0, 410.0), "a little below still counts (the pony is long)")
	assert_false(Obstacle.is_over(500.0, 410.0), "through it")
	assert_true(Obstacle.is_bumping(Vector2(95, 500), Vector2(100, 500), 90.0), "pressed against it")
	assert_false(Obstacle.is_bumping(Vector2(95, 380), Vector2(100, 500), 90.0), "above it")
	assert_false(Obstacle.is_bumping(Vector2(400, 500), Vector2(100, 500), 90.0), "far away")
	assert_true(Water.in_water(Vector2(50, -10), 192.0, 52.0))
	assert_false(Water.in_water(Vector2(50, -80), 192.0, 52.0), "jumped over it")
	assert_false(Water.in_water(Vector2(250, -10), 192.0, 52.0), "past it")


func test_every_obstacle_can_be_jumped() -> void:
	var level: Node = load(SCENE).instantiate()
	var v := Player.jump_velocity_for(true)
	var reach := v * v / (2.0 * Player.GRAVITY)
	var count := 0
	for node in level.get_node("Course").get_children():
		if node.get_script() == Obstacle:
			count += 1
			assert_true(float(node.get(&"height")) < reach * 0.6, "%s is easy to jump" % node.name)
		elif node.get_script() == Hay:
			assert_true(Hay.stack_height(int(node.get(&"rows"))) < reach * 0.6, "%s can be climbed" % node.name)
	assert_true(count >= 15, "a real show-jumping course (%d obstacles)" % count)
	level.free()


func test_pits_are_short_and_flags_close() -> void:
	var level: Node = load(SCENE).instantiate()
	var ground: TileMapLayer = level.get_node("Ground")
	var used := ground.get_used_rect()
	var gap := 0
	for x in range(used.position.x, used.end.x):
		gap = 0 if _top_row(ground, x) != -1 else gap + 1
		assert_true(gap <= 4, "pit too wide at column %d" % x)
	var xs: Array[float] = [(level.get_node("PlayerSpawn") as Node2D).position.x]
	for cp in level.get_node("Checkpoints").get_children():
		xs.append((cp as Node2D).position.x)
	xs.append((level.get_node("BossArena") as Node2D).position.x)
	xs.sort()
	for i in range(1, xs.size()):
		assert_true(xs[i] - xs[i - 1] <= MAX_FLAG_SPACING * TILE, "flags %d and %d too far apart" % [i - 1, i])
	level.free()


func test_three_big_secret_stars_and_map_count() -> void:
	var level: Node = load(SCENE).instantiate()
	var big := 0
	var total := 0
	for p in level.get_node("Pickups").get_children():
		if p.get("value") != null:
			total += int(p.get("value"))
			if int(p.get("value")) > 1:
				big += 1
	for node in level.get_node("Course").get_children():
		if node.get_script() == Obstacle:
			total += Obstacle.STAR_VALUE
	assert_eq(big, 3, "big stars:")
	assert_eq(total, GameProgress.LEVELS[GameProgress.level_index("poney")]["stars"], "map star count matches:")
	level.free()


## In the real level: she is on her pony; through the first bar it falls
## (no star, no heart lost), riding back stands it up, jumping it gives a star.
func test_knock_then_clear_the_first_bar() -> void:
	var level: Node = load(SCENE).instantiate()
	_tree.root.add_child(level)
	await _tree.physics_frame
	var player: CharacterBody2D = level.get(&"player")
	assert_true(player.call(&"is_riding"), "on her pony")
	assert_true(player.get_node("Visual/Pony") != null, "the pony is drawn under her")
	var bar: Node2D = level.get_node("Course/Bar1")
	var hearts: int = player.health.current
	player.global_position = Vector2(bar.global_position.x - 300.0, player.global_position.y)
	player.reset_physics_interpolation()
	await _tree.physics_frame
	Input.action_press(&"move_right")
	for i in 150:
		await _tree.physics_frame
	Input.action_release(&"move_right")
	assert_true(player.global_position.x < bar.global_position.x, "galloping into it: stopped, solid")
	assert_eq(int(bar.get(&"state")), Obstacle.State.UP, "not cleared")
	assert_eq(player.health.current, hearts, "no heart lost")
	var stars: int = player.stars
	# Now jump it.
	player.global_position = Vector2(bar.global_position.x - 260.0, player.global_position.y)
	player.velocity = Vector2.ZERO
	player.reset_physics_interpolation()
	await _tree.physics_frame
	await _tree.physics_frame
	Input.action_press(&"move_right")
	for i in 20:
		await _tree.physics_frame
	Input.action_press(&"jump")
	for i in 90:
		await _tree.physics_frame
		if int(bar.get(&"state")) != Obstacle.State.UP:
			break
	Input.action_release(&"jump")
	Input.action_release(&"move_right")
	assert_eq(int(bar.get(&"state")), Obstacle.State.CLEARED, "over the bar")
	assert_true(player.stars > stars, "a star for a clear jump")
	level.queue_free()
	await _tree.process_frame
