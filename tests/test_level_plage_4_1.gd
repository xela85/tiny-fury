extends "res://tests/test_case.gd"
## Plage 4-1, rebuilt around the TIDE: fair layout (gaps are bridged by
## buoys, high steps by thin steps), flags, secrets, content, and the tide /
## buoys in a real scene (plouf, buoys rising).

const Tide := preload("res://scripts/level/tide.gd")
const Buoy := preload("res://scripts/level/buoy.gd")
const TideShell := preload("res://scripts/level/tide_shell.gd")
const Progress := preload("res://scripts/progress.gd")

const SCENE := "res://scenes/levels/plage_4_1.tscn"
const MAX_GAP_TILES := 3
const MAX_STEP_UP_TILES := 2
const TILE := 64

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


# --- Pure rules -------------------------------------------------------------

func test_tide_rests_low_then_high() -> void:
	assert_eq(Tide.level_at(0.0, 10.0, 3.0), 0.0, "low rest:")
	assert_eq(Tide.level_at(2.9, 10.0, 3.0), 0.0, "still low:")
	assert_eq(Tide.level_at(5.5, 10.0, 3.0), 1.0, "high rest:")
	assert_eq(Tide.level_at(10.0, 10.0, 3.0), 0.0, "a new cycle:")
	var mid := Tide.level_at(4.0, 10.0, 3.0)
	assert_true(mid > 0.0 and mid < 1.0, "rising in between")
	assert_almost_eq(Tide.water_y_at(5.5, 944.0, 688.0, 10.0, 3.0), 688.0)
	assert_almost_eq(Tide.water_y_at(1.0, 944.0, 688.0, 10.0, 3.0), 944.0)


func test_tide_moves_smoothly_and_slowly() -> void:
	var last := Tide.water_y_at(0.0, 944.0, 688.0, 10.0, 3.0)
	var t := 0.0
	while t < 20.0:
		t += 1.0 / 120.0
		var y := Tide.water_y_at(t, 944.0, 688.0, 10.0, 3.0)
		assert_true(absf(y - last) < 3.0, "no jump at %.2f s" % t)
		last = y


func test_shells_warn_before_the_water_moves() -> void:
	assert_false(Tide.is_warning(0.5, 10.0, 3.0), "too early")
	assert_true(Tide.is_warning(1.5, 10.0, 3.0), "2 s before the rise")
	assert_false(Tide.is_warning(4.0, 10.0, 3.0), "not while it moves")
	assert_true(Tide.is_warning(7.5, 10.0, 3.0), "before the fall")
	assert_true(Tide.next_is_rise(1.5, 10.0, 3.0), "low rest: the next move is up")
	assert_false(Tide.next_is_rise(7.5, 10.0, 3.0), "high rest: the next move is down")
	assert_eq(TideShell.arrow_for(true), Vector2.UP)
	assert_almost_eq(Tide.seconds_to_turn(1.0, 10.0, 3.0), 2.0)
	assert_eq(Tide.seconds_to_turn(4.0, 10.0, 3.0), 0.0)
	assert_true(Tide.WARNING >= 1.0, "a window of at least 1 s")


func test_plouf_only_when_really_in_the_water() -> void:
	assert_false(Tide.is_plouf(700.0, 688.0), "paddling is fine")
	assert_true(Tide.is_plouf(780.0, 688.0), "under water = plouf")


func test_buoy_floats_or_rests_on_the_sand() -> void:
	assert_almost_eq(Buoy.top_y(688.0, 902.0), 688.0 - Buoy.FREEBOARD)
	assert_almost_eq(Buoy.top_y(944.0, 902.0), 902.0, 0.001, "rests on the bar:")
	assert_true(Buoy.is_floating(688.0, 902.0))
	assert_false(Buoy.is_floating(944.0, 902.0))


# --- Layout -----------------------------------------------------------------

func _buoy_columns(level: Node) -> Dictionary:
	var cols := {}
	for b in level.get_node("Buoys").get_children():
		var half := int(b.get(&"tiles")) * TILE / 2.0
		var x := (b as Node2D).position.x
		for c in range(int(floor((x - half) / TILE)), int(ceil((x + half) / TILE))):
			cols[c] = true
	return cols


## Water gaps are allowed only when buoys bridge them (sub-gaps <= 3 tiles);
## a step up > 2 tiles needs a thin step in between (the sea stairs).
func test_layout_is_fair_with_buoys_and_steps() -> void:
	var level: Node = load(SCENE).instantiate()
	var ground: TileMapLayer = level.get_node("Ground")
	var buoys := _buoy_columns(level)
	var used := ground.get_used_rect()
	var gap := 0
	var bare := 0
	var previous_top := -1
	var thin_rows: Array[int] = []
	for x in range(used.position.x, used.end.x):
		var top := -1
		for y in range(used.position.y, used.end.y):
			var cell := Vector2i(x, y)
			if ground.get_cell_source_id(cell) == -1:
				continue
			if ground.get_cell_atlas_coords(cell).y == 2:
				thin_rows.append(y)
				continue
			top = y
			break
		if top == -1:
			gap += 1
			bare = 0 if buoys.has(x) else bare + 1
			assert_true(bare <= MAX_GAP_TILES, "water gap without buoy at column %d" % x)
			continue
		if gap > MAX_GAP_TILES:
			assert_true(buoys.has(x - gap) or buoys.has(x - gap + 1), "buoys over the gap before column %d" % x)
		gap = 0
		bare = 0
		if previous_top != -1 and previous_top - top > MAX_STEP_UP_TILES:
			var stair := false
			for r in thin_rows:
				if r > top and r < previous_top and previous_top - r <= MAX_STEP_UP_TILES and r - top <= MAX_STEP_UP_TILES:
					stair = true
			assert_true(stair, "step too high at column %d" % x)
		if thin_rows.size() > 12:
			thin_rows = thin_rows.slice(thin_rows.size() - 12)
		previous_top = top
	level.free()


func test_flags_close_together_and_always_dry() -> void:
	var level: Node = load(SCENE).instantiate()
	var tide: Node2D = level.get_node("Tide")
	var high: float = tide.get(&"high_y")
	var xs: Array[float] = [(level.get_node("PlayerSpawn") as Node2D).position.x]
	for cp in level.get_node("Checkpoints").get_children():
		xs.append((cp as Node2D).position.x)
		assert_true((cp as Node2D).position.y < high, "%s above high tide" % cp.name)
	xs.append((level.get_node("BossArena") as Node2D).position.x)
	xs.sort()
	for i in range(1, xs.size()):
		assert_true(xs[i] - xs[i - 1] <= 25 * TILE + 1, "flags %.0f and %.0f too far apart" % [xs[i - 1], xs[i]])
	level.free()


func test_content_and_secrets() -> void:
	var level: Node = load(SCENE).instantiate()
	var stars := 0
	var big := 0
	var total := 0
	for child in level.get_node("Pickups").get_children():
		if String(child.name).begins_with("BigStar"):
			big += 1
			total += int(child.get(&"value"))
		elif String(child.name).begins_with("Star"):
			stars += 1
			total += int(child.get(&"value"))
	assert_true(stars >= 35 and stars <= 55, "about 45 stars, got %d" % stars)
	assert_eq(big, 3, "three big stars:")
	assert_eq(Progress.LEVELS[Progress.level_index("plage")]["stars"], total, "map counter matches the level:")
	assert_eq(level.get_node("Secrets").get_child_count(), 2, "cave + cabin rooms:")
	assert_true(level.get_node("Buoys").get_child_count() >= 8, "lots of buoys")
	assert_true(level.get_node("TideShells").get_child_count() >= 4, "tide shells in every act")
	assert_true(level.get_node("Signs").get_child_count() >= 2, "wordless signs")
	var bodybuilders := 0
	for m in level.get_node("EnemyMarkers").get_children():
		if String(m.name).begins_with("Bodybuilder"):
			bodybuilders += 1
	assert_true(bodybuilders >= 5, "bodybuilders, got %d" % bodybuilders)
	assert_true(level.get_node("Finish") != null, "finish flag")
	level.free()


func test_ice_floe_leads_to_the_beach() -> void:
	var ice: Node = load("res://scenes/levels/banquise_3_1.tscn").instantiate()
	assert_eq(ice.get("next_level"), SCENE, "the ice floe leads to the beach:")
	ice.free()


# --- In a real scene ----------------------------------------------------------

func test_beach_ends_with_the_champion_arena() -> void:
	var level: Node = load(SCENE).instantiate()
	_tree.root.add_child(level)
	var arena: Node2D = level.get_node("BossArena")
	assert_eq(arena.boss.name, "BodybuilderBoss", "the beach boss:")
	var finish: Node = level.get_node("Finish")
	assert_true(finish.global_position.x > arena.global_position.x, "flag inside the arena")
	assert_true(finish.global_position.x < arena.global_position.x + arena.width, "flag inside the arena")
	assert_eq(level.get(&"music"), &"beach_loop", "beach music")
	level.queue_free()
	await _tree.process_frame


func test_buoys_rise_with_the_tide() -> void:
	var level: Node = load(SCENE).instantiate()
	_tree.root.add_child(level)
	var tide: Node2D = level.get_node("Tide")
	var deep: Node2D = level.get_node("Buoys/Buoy4")
	await _tree.physics_frame
	var low_top := deep.global_position.y
	tide.set(&"time", 5.5)
	await _tree.physics_frame
	await _tree.physics_frame
	assert_true(deep.global_position.y < low_top - 200.0, "the buoy came up: %.0f -> %.0f" % [low_top, deep.global_position.y])
	var dry_feet: float = (level.get_node("Checkpoints/Checkpoint1") as Node2D).global_position.y
	assert_true(deep.global_position.y - dry_feet < 64.0, "level with the sand at high tide")
	level.queue_free()
	await _tree.process_frame


func test_falling_in_the_sea_is_a_plouf() -> void:
	var level: Node = load(SCENE).instantiate()
	_tree.root.add_child(level)
	await _tree.physics_frame
	var player: CharacterBody2D = level.get(&"player")
	var falls := [0]
	player.fell.connect(func() -> void: falls[0] += 1)
	# Deep water between the Sho buoys, under the low-tide water line.
	player.global_position = Vector2(92 * TILE + 32, 1000.0)
	for i in 4:
		await _tree.physics_frame
	assert_eq(falls[0], 1, "one plouf:")
	assert_true(player.is_respawning(), "back to the last flag")
	level.queue_free()
	await _tree.process_frame
