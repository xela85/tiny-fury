extends "res://tests/test_case.gd"
## Cirque 11-1 (the circus, on her pony): confetti cannons carry her over
## pits too wide and towers too tall to jump. Every cannon lands on solid
## ground or in the next cannon, no arc goes through the ground, flags close
## together, three secrets, place on the map just before the cloud finale.

const Cannon := preload("res://scripts/level/cirque/cannon.gd")
const Seal := preload("res://scripts/enemies/seal_enemy.gd")

const SCENE := "res://scenes/levels/cirque_11_1.tscn"
const TILE := 64.0
const MAX_FLAG_SPACING := 25

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_on_the_map_before_the_clouds() -> void:
	var i := GameProgress.level_index("cirque")
	assert_true(i >= 0, "on the map")
	assert_eq(GameProgress.LEVELS[i - 1]["id"], "poney", "after the Pony world:")
	assert_eq(GameProgress.LEVELS[i + 1]["id"], "nuages", "the clouds stay the finale:")
	var level: Node = load(SCENE).instantiate()
	assert_eq(String(level.get(&"level_id")), "cirque")
	assert_eq(level.get(&"music"), &"cirque_loop", "own music:")
	assert_true(level.get(&"pony"), "she rides her pony here")
	assert_eq(level.get(&"next_level"), GameProgress.LEVELS[i + 1]["scene"], "leads to the clouds:")
	level.free()


func _solid(ground: TileMapLayer, p: Vector2) -> bool:
	return ground.get_cell_source_id(ground.local_to_map(ground.to_local(p))) != -1


func test_every_cannon_lands_safely() -> void:
	var level: Node = load(SCENE).instantiate()
	var ground: TileMapLayer = level.get_node("Ground")
	var cannons: Array[Cannon] = []
	for c in level.get_node("Cannons").get_children():
		cannons.append(c as Cannon)
	assert_true(cannons.size() >= 8, "cannons everywhere")
	for c in cannons:
		for alt in ([false, true] if c.has_alt() else [false]):
			var tgt: Vector2 = c.position + (c.alt_target if alt else c.target)
			var land := tgt + Vector2(0, -Cannon.HALF_HEIGHT)
			var in_cannon := false
			for other in cannons:
				if other != c and other.style == "air" and other.position.distance_to(land) < 4.0:
					in_cannon = true
			if not in_cannon and c.auto_fire: # ring cannons shoot straight up at the wire
				assert_true(_solid(ground, tgt + Vector2(0, 20)), "%s lands on ground (alt %s)" % [c.name, alt])
				assert_false(_solid(ground, tgt + Vector2(0, -20)), "%s lands on top, not inside (alt %s)" % [c.name, alt])
			# The arc never goes through the ground (her body ~ 50 px wide).
			var piv := c.position + (Vector2.ZERO if c.style == "air" else Cannon.PIVOT_GROUND)
			var h: float = c.alt_arc_height if alt else c.arc_height
			var f0 := Cannon.flight(piv, land, h)
			var start := piv + Vector2(f0.x, f0.y).normalized() * Cannon.BARREL_LENGTH
			var f := Cannon.flight(start, land, h)
			for k in 40:
				var p := Cannon.arc_point(start, f, f.z * k / 40.0)
				assert_false(_solid(ground, p + Vector2(0, 30)), "%s arc hits the ground at %s" % [c.name, p])
	level.free()


func test_no_star_inside_the_ground() -> void:
	var level: Node = load(SCENE).instantiate()
	var ground: TileMapLayer = level.get_node("Ground")
	for s in level.get_node("Pickups").get_children():
		if s.get("value") != null:
			assert_false(_solid(ground, (s as Node2D).position), "%s is in the open (not inside a block)" % s.name)
	level.free()


func test_pits_only_under_cannons_and_flags_close() -> void:
	var level: Node = load(SCENE).instantiate()
	var ground: TileMapLayer = level.get_node("Ground")
	var used := ground.get_used_rect()
	var spans: Array[Vector2] = []
	for c in level.get_node("Cannons").get_children():
		var a: float = (c as Node2D).position.x
		spans.append(Vector2(a, a + (c as Cannon).target.x))
	var gap := 0
	for x in range(used.position.x, used.end.x):
		var solid := false
		for y in range(used.position.y, used.end.y):
			solid = solid or ground.get_cell_source_id(Vector2i(x, y)) != -1
		gap = 0 if solid else gap + 1
		if gap > 4:
			var cx := x * TILE
			var flown := false
			for s in spans:
				flown = flown or (cx > s.x and cx < s.y)
			assert_true(flown, "pit too wide at column %d without a cannon" % x)
	var xs: Array[float] = [(level.get_node("PlayerSpawn") as Node2D).position.x]
	for cp in level.get_node("Checkpoints").get_children():
		xs.append((cp as Node2D).position.x)
	xs.append((level.get_node("BossArena") as Node2D).position.x)
	xs.sort()
	for i in range(1, xs.size()):
		var mid := (xs[i] + xs[i - 1]) / 2.0
		var flown := false
		for s in spans:
			flown = flown or (mid > s.x and mid < s.y)
		if not flown:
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
	assert_eq(big, 3, "big stars:")
	assert_eq(total, GameProgress.LEVELS[GameProgress.level_index("cirque")]["stars"], "map star count matches:")
	level.free()


func test_seals_and_ring_cannons() -> void:
	var level: Node = load(SCENE).instantiate()
	_tree.root.add_child(level)
	await _tree.process_frame
	var seals := level.get_node("Seals").get_children()
	assert_true(seals.size() >= 3, "performing seals")
	for s in seals:
		assert_true(s is Seal and s.is_in_group(&"enemies"), "a seal is a (gentle) enemy")
	var ring := 0
	for c in level.get_node("Cannons").get_children():
		if String(c.name).begins_with("RingCannon"):
			ring += 1
			assert_false((c as Cannon).auto_fire, "she picks her moment in the ring")
	assert_eq(ring, 3, "three cannons in the boss ring")
	level.queue_free()
	await _tree.process_frame
