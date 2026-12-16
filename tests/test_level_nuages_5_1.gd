extends "res://tests/test_case.gd"
## Nuages 5-1 (the wind): fair layout, wind currents, gusts, secrets, finale.

const Updraft := preload("res://scripts/level/updraft.gd")
const Gust := preload("res://scripts/level/gust.gd")
const CarriedStar := preload("res://scripts/level/carried_star.gd")
const MovingCloud := preload("res://scripts/level/moving_cloud.gd")
const Player := preload("res://scripts/player/player.gd")

const SCENE := "res://scenes/levels/nuages_5_1.tscn"
const TILE := 64.0
const GY := 12
const MAX_GAP_TILES := 3
const MAX_STEP_UP_TILES := 2
const MAX_FLAG_SPACING := 25

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


## True when a wind current covers column `col`.
func _in_updraft(level: Node, col: int) -> bool:
	for u in level.get_node("Updrafts").get_children():
		var x0 := (u as Node2D).position.x
		var x1 := x0 + (u.get("size") as Vector2).x
		if x0 <= col * TILE + 1.0 and x1 >= (col + 1) * TILE - 1.0:
			return true
	return false


func _on_moving_cloud(level: Node, col: int) -> bool:
	for cloud in level.get_node("MovingClouds").get_children():
		var span := MovingCloud.span_x((cloud as Node2D).position.x, (cloud.get("travel") as Vector2).x, float(cloud.get("tiles")) * TILE)
		if span.x <= col * TILE + 1.0 and span.y >= (col + 1) * TILE - 1.0:
			return true
	return false


## Along the main path (lowest surface of each column, ignoring thin
## platforms): pits <= 3 tiles unless a current or a moving cloud fills them,
## steps up <= 2 tiles unless a current lifts her right before.
func test_gaps_and_steps_are_small_or_windy() -> void:
	var level: Node = load(SCENE).instantiate()
	var ground: TileMapLayer = level.get_node("Ground")
	var used := ground.get_used_rect()
	const NONE := -9999
	var gap := 0
	var previous_top := NONE
	for x in range(used.position.x, used.end.x):
		if _in_updraft(level, x):
			gap = 0
			previous_top = NONE
			continue
		var top := NONE
		for y in range(used.end.y - 1, used.position.y - 1, -1):
			var cell := Vector2i(x, y)
			if ground.get_cell_source_id(cell) == -1 or ground.get_cell_atlas_coords(cell).y == 2:
				if top != NONE:
					break
				continue
			top = y
		if top == NONE:
			gap += 1
			assert_true(gap <= MAX_GAP_TILES or _on_moving_cloud(level, x), "wide gap without wind at column %d" % x)
			continue
		gap = 0
		if previous_top != NONE:
			assert_true(previous_top - top <= MAX_STEP_UP_TILES, "step too high at column %d" % x)
		previous_top = top
	level.free()


func test_four_acts_of_wind_and_a_medley_finale() -> void:
	var level: Node = load(SCENE).instantiate()
	var cols: Array[float] = []
	for u in level.get_node("Updrafts").get_children():
		cols.append((u as Node2D).position.x / TILE)
	for act: Vector2 in [Vector2(0, 58), Vector2(59, 128), Vector2(129, 171)]:
		var count := cols.filter(func(c: float) -> bool: return c >= act.x and c <= act.y).size()
		assert_true(count >= 2, "wind currents in act %s" % act)
	assert_true(level.get_node("Gusts").get_child_count() >= 3, "helpful gusts in the tower")
	assert_true(level.get_node("Vines").get_child_count() >= 1, "medley: a jungle vine")
	assert_true(level.get_node("Medley/Geyser1") != null, "medley: a volcano geyser")
	assert_true(level.get_node("Medley/Buoy1") != null, "medley: a beach buoy")
	assert_true((level.get_node("Ice") as TileMapLayer).get_used_cells().size() >= 4, "medley: an ice slab")
	var markers := level.get_node("EnemyMarkers")
	for prefix in ["Raptor", "Krakoukass", "SausageDog", "Bodybuilder"]:
		var found := markers.get_children().any(func(m: Node) -> bool: return String(m.name).begins_with(prefix))
		assert_true(found, "%s in the level" % prefix)
	assert_eq(level.get("next_level"), "res://scenes/ui/ending.tscn", "the clouds end the game:")
	level.free()


func test_the_tower_goes_up() -> void:
	var level: Node = load(SCENE).instantiate()
	var used := (level.get_node("Ground") as TileMapLayer).get_used_rect()
	assert_true(GY - used.position.y >= 18, "the sky tower is 18+ rows tall")
	level.free()


func test_flags_are_close_together() -> void:
	var level: Node = load(SCENE).instantiate()
	var xs: Array[float] = [(level.get_node("PlayerSpawn") as Node2D).position.x]
	for cp in level.get_node("Checkpoints").get_children():
		xs.append((cp as Node2D).position.x)
	xs.append((level.get_node("BossArena") as Node2D).position.x)
	xs.sort()
	for i in range(1, xs.size()):
		assert_true(xs[i] - xs[i - 1] <= MAX_FLAG_SPACING * TILE, "flags %d and %d too far apart" % [i - 1, i])
	level.free()


func test_three_big_secret_stars() -> void:
	var level: Node = load(SCENE).instantiate()
	var big := 0
	var total := 0
	for p in level.get_node("Pickups").get_children():
		if p.get("value") != null:
			total += int(p.get("value"))
			if int(p.get("value")) > 1:
				big += 1
	assert_eq(big, 3, "big stars:")
	assert_eq(total, GameProgress.LEVELS[GameProgress.level_index("nuages")]["stars"], "map star count matches:")
	assert_true(level.get_node("Secrets/CloudRoom") != null, "a room hidden in a cloud")
	assert_true(level.get_node("StarCarrier") != null, "a krakoukass carries a big star")
	var faint := level.get_node("Updrafts").get_children().filter(func(u: Node) -> bool: return u.get("faint"))
	assert_eq(faint.size(), 1, "one faint (secret) current:")
	level.free()


func test_updraft_lifts_then_hovers_at_the_top() -> void:
	var vy := 0.0
	var depth := 400.0
	var dt := 1.0 / 120.0
	for i in 240:
		vy = Updraft.lift_velocity(vy, depth, dt)
		vy = Player.apply_gravity(vy, dt) # what the player script adds next
		depth += vy * dt
	assert_true(absf(depth) < 12.0, "hovers at the top (depth %.1f)" % depth)
	assert_true(absf(vy) < 20.0, "almost still at the top")
	assert_true(Updraft.lift_velocity(0.0, 1000.0, 1.0) < -Updraft.UP_SPEED, "lifts at full speed deep inside")


func test_updraft_catches_a_fall() -> void:
	var vy := Player.MAX_FALL_SPEED
	var depth := 0.0
	var dt := 1.0 / 120.0
	var lowest := 0.0
	for i in 240:
		vy = Player.apply_gravity(Updraft.lift_velocity(vy, depth, dt), dt)
		depth += vy * dt
		lowest = maxf(lowest, depth)
	assert_true(lowest < 6.0 * TILE, "a fall is caught within 6 tiles (%.0f px)" % lowest)
	assert_true(vy <= 0.0 or depth < 2.0 * TILE, "and she goes back up")


func test_updraft_slows_her_sideways_and_floats_down() -> void:
	assert_eq(Updraft.drift_velocity(Player.RUN_SPEED), Updraft.MAX_DRIFT, "capped drift:")
	assert_eq(Updraft.drift_velocity(-Player.RUN_SPEED), -Updraft.MAX_DRIFT, "both ways:")
	assert_eq(Updraft.drift_velocity(50.0), 50.0, "slow drift untouched:")
	assert_eq(Updraft.float_velocity(900.0), Updraft.FLOAT_FALL, "gentle float after leaving:")
	assert_eq(Updraft.float_velocity(-300.0), -300.0, "rising is untouched:")


func test_gust_cycle_and_warning() -> void:
	assert_true(Gust.is_blowing(0.5), "blows at the start")
	assert_true(not Gust.is_blowing(Gust.ACTIVE + 0.5), "rests after")
	assert_true(not Gust.is_warning(Gust.ACTIVE + 0.5), "no streaks while resting")
	assert_true(Gust.is_warning(Gust.ACTIVE + Gust.REST - 0.5), "streaks 1 s before it blows")
	assert_true(Gust.PUSH < Player.RUN_SPEED * 0.5, "weak enough to walk against")


func test_carried_star_lands_on_the_ground() -> void:
	assert_eq(CarriedStar.landing_point(Vector2(10, 100), 500.0, true), Vector2(10, 500.0 - CarriedStar.REST_HEIGHT), "rests above the ground:")
	assert_eq(CarriedStar.landing_point(Vector2(10, 100), 0.0, false), Vector2(10, 100), "no ground: stays:")


func test_level_loads_and_the_carried_star_waits() -> void:
	var level: Node = load(SCENE).instantiate()
	_tree.root.add_child(level)
	await _tree.physics_frame
	await _tree.physics_frame
	assert_true(level.get("player") != null, "heroine spawned")
	var carrier: Node = level.get_node("StarCarrier")
	assert_true(carrier.get("enemy") != null, "the carrier found its krakoukass")
	var star: Area2D = carrier.get("star")
	assert_true(not star.monitoring, "can't be taken while carried")
	(carrier.get("enemy") as Node).call(&"pop")
	for i in 240:
		await _tree.physics_frame
	assert_true(star.monitoring, "can be taken once dropped")
	level.queue_free()
	await _tree.process_frame


func test_circus_world_leads_to_the_clouds() -> void:
	var circus: Node = load("res://scenes/levels/cirque_11_1.tscn").instantiate()
	assert_eq(circus.get("next_level"), SCENE, "the Circus world leads to the clouds:")
	circus.free()
