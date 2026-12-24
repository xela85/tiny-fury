extends "res://tests/test_case.gd"
## Horloge 12-1 (inside a giant cuckoo clock, climbed bottom to top): time
## rewind is on, the golden gear opens the golden door, crumbling clock faces
## come back when she rewinds, Coucou waits at the top, star count matches the map.

const SCENE := "res://scenes/levels/horloge_12_1.tscn"

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_on_the_map_between_circus_and_clouds() -> void:
	var i := GameProgress.level_index("horloge")
	assert_true(i >= 0, "on the map")
	assert_eq(GameProgress.LEVELS[i - 1]["id"], "cirque", "after the Circus:")
	assert_eq(GameProgress.LEVELS[i + 1]["id"], "menage", "the flat to clean comes next:")
	var level: Node = load(SCENE).instantiate()
	assert_eq(String(level.get(&"level_id")), "horloge")
	assert_eq(level.get(&"music"), &"horloge_loop", "own music:")
	assert_true(level.get(&"rewind"), "time rewind is on")
	assert_eq(level.get(&"next_level"), GameProgress.LEVELS[i + 1]["scene"], "leads to the flat:")
	level.free()


func test_golden_gear_door_and_crumbling_floors() -> void:
	var level: Node = load(SCENE).instantiate()
	assert_true(level.find_child("GoldGear", true, false) != null, "a golden gear")
	assert_true(level.find_child("GoldDoor", true, false) != null, "a golden door")
	assert_true(level.find_child("Crumbles", true, false).get_child_count() >= 2, "crumbling floors")
	level.free()


func test_very_vertical() -> void:
	var level: Node = load(SCENE).instantiate()
	var used: Rect2i = (level.get_node("Ground") as TileMapLayer).get_used_rect()
	assert_true(used.size.y >= 50, "climbs high: %d rows" % used.size.y)
	var flag: Node2D = level.get_node_or_null("Finish")
	var player: Node2D = level.get_node("PlayerSpawn")
	if flag != null:
		assert_true(player.position.y - flag.position.y > 3000.0, "the flag is far above the start")
	level.free()


func test_star_count_matches_map() -> void:
	var level: Node = load(SCENE).instantiate()
	var total := 0
	var big := 0
	for p in level.get_node("Pickups").get_children():
		if p.get("value") != null:
			total += int(p.get("value"))
			if int(p.get("value")) > 1:
				big += 1
	assert_eq(big, 2, "big stars:")
	assert_eq(total, GameProgress.LEVELS[GameProgress.level_index("horloge")]["stars"], "map star count matches:")
	level.free()


func test_rewind_lesson_bridge_pit_and_assist() -> void:
	# The first bridge gives way under her; stuck in the pit, the rewind
	# starts on its own after a while; the bridge comes back for good.
	var Lesson := preload("res://scripts/level/horloge/rewind_lesson.gd")
	assert_true(not Lesson.should_assist(2.0, false))
	assert_true(Lesson.should_assist(Lesson.ASSIST_AFTER, false))
	assert_true(not Lesson.should_assist(99.0, true), "never once mended")
	var level: Node = load(SCENE).instantiate()
	_tree.root.add_child(level)
	for i in 20:
		await _tree.physics_frame
	var lesson: Node2D = level.get_node("RewindLesson")
	var bridge: Node = level.get_node(NodePath("RewindLesson")).get_node(lesson.get(&"bridge_path"))
	var pit: Rect2 = lesson.get(&"pit")
	var player: CharacterBody2D = level.get_node("Player")
	player.global_position = Vector2(pit.get_center().x, pit.position.y - 64.0 - 70.0)
	player.reset_physics_interpolation()
	var fell := false
	for i in 240:
		await _tree.physics_frame
		if Lesson.in_pit(player.global_position + Vector2(0, 60), pit):
			fell = true
			break
	assert_true(fell, "the bridge gave way, she is in the pit")
	var back := false
	for i in int((Lesson.ASSIST_AFTER + 6.0) * Engine.physics_ticks_per_second):
		await _tree.physics_frame
		if bool(bridge.get(&"mended")):
			back = true
			break
	assert_true(back, "rewound (by herself or helped): the bridge is mended")
	for i in 30:
		await _tree.physics_frame
	assert_true(player.global_position.y < pit.position.y, "she is back up")
	level.queue_free()
	await _tree.process_frame


func test_lesson_pit_never_forgets_the_bridge() -> void:
	# She can wait in the pit as long as she likes: no snapshot is recorded
	# there, so rewinding always reaches the moment before the fall.
	var level: Node = load(SCENE).instantiate()
	_tree.root.add_child(level)
	for i in 20:
		await _tree.physics_frame
	var lesson: Node2D = level.get_node("RewindLesson")
	var pit: Rect2 = lesson.get(&"pit")
	var tr: Node = level.get_node("TimeRewind")
	var player: CharacterBody2D = level.get_node("Player")
	player.global_position = Vector2(pit.get_center().x, pit.end.y - 70.0)
	player.reset_physics_interpolation()
	for i in 30:
		await _tree.physics_frame
	var n: int = tr.history.size()
	for i in 120:
		await _tree.physics_frame
	assert_true(bool(tr.hold_history), "memory held in the pit")
	assert_eq(tr.history.size(), n, "no new snapshots while she waits")
	level.queue_free()
	await _tree.process_frame


func test_clock_enemies() -> void:
	const Level := preload("res://scripts/level/level.gd")
	const Raptor := preload("res://scripts/enemies/raptor.gd")
	assert_eq(Level.critter_for("horloge", Level.RaptorScene), "alarm_clock", "alarm clocks walk")
	assert_eq(Level.critter_for("horloge", Level.SpikedRaptorScene), "", "spiked stay")
	assert_eq(Raptor.scurry_speed(0.1), 0.0, "the mouse winds up first")
	assert_true(Raptor.scurry_speed(1.0) > Raptor.SPEED, "then dashes")
	var level: Node = load(SCENE).instantiate()
	_tree.root.add_child(level)
	await _tree.physics_frame
	var mouse: Node = level.get_node("Enemies/Raptor3")
	assert_true(mouse.get(&"scurry"), "wind-up mouse scurries")
	var frames: SpriteFrames = mouse.get_node("Visual/AnimatedSprite2D").sprite_frames
	assert_eq(frames.resource_path, "res://assets/ai/windup_mouse/windup_mouse_ai_frames.tres")
	level.queue_free()
	await _tree.process_frame
