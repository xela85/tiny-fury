extends "res://tests/test_case.gd"
## Ménage 13-1 (cleaning the flat): grime wiped by walking on it, rooms that
## brighten and give a big star, sliding sponges, vacuum hoses, and the
## Aspirosaure who sneezes socks.

const Grime := preload("res://scripts/level/menage/grime.gd")
const House := preload("res://scripts/level/menage/clean_house.gd")
const Tube := preload("res://scripts/level/menage/vacuum_tube.gd")
const Boss := preload("res://scripts/enemies/aspiro_boss.gd")
const DustBall := preload("res://scripts/enemies/aspiro/dust_ball.gd")
const Level := preload("res://scripts/level/level.gd")

const SCENE := "res://scenes/levels/menage_13_1.tscn"
const TILE := 64.0
const MAX_FLAG_SPACING := 25

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_on_the_map_between_clock_and_clouds() -> void:
	var i := GameProgress.level_index("menage")
	assert_true(i >= 0, "on the map")
	assert_eq(GameProgress.LEVELS[i - 1]["id"], "horloge", "after the Clock:")
	assert_eq(GameProgress.LEVELS[i + 1]["id"], "nuages", "the clouds stay the finale:")
	var level: Node = load(SCENE).instantiate()
	assert_eq(String(level.get(&"level_id")), "menage")
	assert_eq(level.get(&"music"), &"menage_loop", "own music:")
	assert_eq(level.get(&"next_level"), GameProgress.LEVELS[i + 1]["scene"], "leads to the clouds:")
	assert_eq(Level.critter_for("menage", Level.RaptorScene), "dust_sheep", "dust sheep walk")
	assert_eq(Level.critter_for("menage", Level.PterodactylScene), "moth", "moths fly")
	level.free()


func _solid(ground: TileMapLayer, p: Vector2) -> bool:
	return ground.get_cell_source_id(ground.local_to_map(p)) != -1


func test_stars_flags_and_grime_are_well_placed() -> void:
	var level: Node = load(SCENE).instantiate()
	var ground: TileMapLayer = level.get_node("Ground")
	var total := 0
	for s in level.get_node("Pickups").get_children():
		if s.get("value") != null:
			total += int(s.get("value"))
			assert_false(_solid(ground, (s as Node2D).position), "%s is in the open" % s.name)
	assert_eq(total, GameProgress.LEVELS[GameProgress.level_index("menage")]["stars"], "map star count matches:")
	var xs: Array[float] = [(level.get_node("PlayerSpawn") as Node2D).position.x]
	for cp in level.get_node("Checkpoints").get_children():
		xs.append((cp as Node2D).position.x)
		assert_true(_solid(ground, (cp as Node2D).position + Vector2(0, 10)), "%s stands on the floor" % cp.name)
	xs.append((level.get_node("BossArena") as Node2D).position.x)
	xs.sort()
	for i in range(1, xs.size()):
		assert_true(xs[i] - xs[i - 1] <= MAX_FLAG_SPACING * TILE, "flags %d and %d too far apart" % [i - 1, i])
	var blocks := level.get_node("Blocks").get_children()
	for g in level.get_node("Grime").get_children():
		if g.get(&"wall"):
			continue
		for c in int(g.get(&"tiles")):
			var at := (g as Node2D).position + Vector2((c + 0.5) * TILE, 10)
			var on_block := blocks.any(func(b: Node2D) -> bool:
				var size: Vector2 = Vector2(b.get(&"tiles")) * TILE
				return absf(at.x - b.position.x) <= size.x / 2.0 and absf(at.y - 10.0 - (b.position.y - size.y)) < 2.0)
			assert_true(on_block or _solid(ground, at), "%s cell %d lies on something" % [g.name, c])
	level.free()


func test_hoses_end_in_the_open_over_solid_ground() -> void:
	var level: Node = load(SCENE).instantiate()
	var ground: TileMapLayer = level.get_node("Ground")
	for t: Node2D in level.get_node("Cannons").get_children():
		var pts: PackedVector2Array = t.get(&"points")
		var out := t.position + pts[-1]
		assert_false(_solid(ground, out), "%s ends in the open" % t.name)
		var below := false
		for k in range(1, 6):
			below = below or _solid(ground, out + Vector2(60, k * TILE))
		assert_true(below, "%s drops her on solid ground" % t.name)
	level.free()


func test_floor_shader_rooms_match_the_doors() -> void:
	var level: Node = load(SCENE).instantiate()
	var edges: PackedFloat32Array = level.get_node("CleanHouse").get(&"edges")
	var ground: TileMapLayer = level.get_node("Ground")
	var mat := ground.get_cell_tile_data(Vector2i(3, 12)).material as ShaderMaterial
	assert_eq(mat.get_shader_parameter(&"room_edges"), Vector3(edges[0], edges[1], edges[2]), "painted floors change at the doors:")
	level.free()


func test_grime_rules() -> void:
	assert_true(Grime.wipes(Vector2(32, 0), 0), "walking on it")
	assert_false(Grime.wipes(Vector2(32, -120), 0), "not from high above")
	assert_false(Grime.wipes(Vector2(320, 0), 0), "not from afar")
	assert_true(Grime.touches_stain(Vector2(40, 50)), "a jump touches the stain")
	assert_eq(House.room_at(10.0, PackedFloat32Array([100.0, 200.0])), 0)
	assert_eq(House.room_at(150.0, PackedFloat32Array([100.0, 200.0])), 1)
	assert_eq(House.room_at(900.0, PackedFloat32Array([100.0, 200.0])), 2)
	assert_almost_eq(House.brightness(House.ENOUGH), 1.0)


func test_clean_room_gives_its_star_and_hose_carries_her() -> void:
	GameProgress.persist = false
	var level: Node = load(SCENE).instantiate()
	level.restart_delay = 1000.0
	_tree.root.add_child(level)
	for i in 5:
		await _tree.physics_frame
	var player: CharacterBody2D = level.get("player")
	var house: House = level.get_node("CleanHouse")
	var star: Area2D = level.get_node("Pickups/RoomStar1")
	assert_false(star.visible, "hidden while dirty")
	for g in level.get_node("Grime").get_children():
		if (g as Node2D).position.x < house.edges[0]:
			for c in int(g.call(&"cells")):
				g.call(&"wipe", c)
	assert_true(house.done[0], "first room done")
	assert_false(house.done[1], "not the second")
	for i in 720:
		await _tree.physics_frame
	assert_true(player.stars >= 5, "the big star flew to her")
	var tube: Tube = level.get_node("Cannons/Tube1")
	player.global_position = tube.global_position + Vector2(0, -80)
	player.reset_physics_interpolation()
	await _tree.physics_frame
	await _tree.physics_frame
	assert_true(player.hanging_on == tube, "swallowed")
	assert_false(player.take_hit(Vector2.ZERO), "untouchable inside")
	for i in 400:
		await _tree.physics_frame
		if player.hanging_on == null and player.is_on_floor():
			break
	assert_true(player.global_position.x > tube.way_out().x - 40.0, "carried to the other end")
	assert_true(player.is_on_floor(), "standing")
	level.queue_free()
	await _tree.process_frame


func test_boss_sneezes_even_if_she_does_nothing() -> void:
	assert_true(Boss.PULL < 300.0, "the wind is weaker than her run")
	assert_true(Boss.drag_speed(40.0) > Boss.drag_speed(400.0), "sucked faster near the mouth")
	assert_true(DustBall.touches(Vector2.ZERO, Vector2(30, 0)))
	assert_false(DustBall.touches(Vector2.ZERO, Vector2(30, -140)), "jumped over")
	var level: Node = load(SCENE).instantiate()
	level.restart_delay = 1000.0
	_tree.root.add_child(level)
	await _tree.physics_frame
	var player: CharacterBody2D = level.get("player")
	var arena: Node2D = level.get_node("BossArena")
	player.global_position = arena.global_position + Vector2(400, -62)
	player.reset_physics_interpolation()
	for i in 120 * 25:
		await _tree.physics_frame
		if arena.boss.brain.hits >= 1:
			break
	assert_true(arena.boss.brain.hits >= 1, "the wind brings her and the sock by itself")
	assert_eq(player.health.current, player.health.max_hearts, "never hurt by the nozzle:")
	assert_true(arena.boss.said >= 2, "he says \"serre canne\" again and again")
	level.queue_free()
	await _tree.process_frame
