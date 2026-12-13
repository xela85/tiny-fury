extends "res://tests/test_case.gd"
## World enemies added after M1: beach bodybuilder (walks, stops to flex),
## volcano sausage dog (barks, dashes, pants) and the Krakoukass of the clouds
## (bouncy flight, "KRA-KOU-KASS!"). Pure rules, scenes, levels and stomps.

const Bodybuilder := preload("res://scripts/enemies/bodybuilder.gd")
const SausageDog := preload("res://scripts/enemies/sausage_dog.gd")
const Krakoukass := preload("res://scripts/enemies/krakoukass.gd")
const Player := preload("res://scripts/player/player.gd")
const PlayerScene := preload("res://scenes/player/player.tscn")
const SCENES := {
	"res://scenes/enemies/bodybuilder.tscn": [&"walk", &"flex", &"squashed"],
	"res://scenes/enemies/sausage_dog.tscn": [&"walk", &"bark", &"squashed"],
	"res://scenes/enemies/krakoukass.tscn": [&"fly", &"cry", &"squashed"],
}
const LEVEL_MARKERS := {
	"res://scenes/levels/plage_4_1.tscn": "Bodybuilder",
	"res://scenes/levels/volcan_2_1.tscn": "SausageDog",
	"res://scenes/levels/nuages_5_1.tscn": "Krakoukass",
}
const TICKS_PER_SECOND := 120
const FLOOR_Y := 600.0

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_bodybuilder_flexes_part_of_each_cycle() -> void:
	assert_false(Bodybuilder.is_flexing_at(0.0), "walks first")
	assert_true(Bodybuilder.is_flexing_at(Bodybuilder.FLEX_EVERY - 0.1), "flexes at the end of the cycle")
	assert_false(Bodybuilder.is_flexing_at(Bodybuilder.FLEX_EVERY + 0.1), "walks again")
	var flexing := 0
	for i in 360:
		if Bodybuilder.is_flexing_at(i * Bodybuilder.FLEX_EVERY / 360.0):
			flexing += 1
	assert_almost_eq(flexing / 360.0, Bodybuilder.FLEX_TIME / Bodybuilder.FLEX_EVERY, 0.01, "flex share:")


func test_sausage_dog_states() -> void:
	assert_true(SausageDog.sees(-1, Vector2(500, 600), Vector2(300, 600)), "sees her ahead")
	assert_false(SausageDog.sees(-1, Vector2(500, 600), Vector2(700, 600)), "not behind")
	assert_false(SausageDog.sees(-1, Vector2(500, 600), Vector2(450, 400)), "not far above")
	assert_false(SausageDog.sees(1, Vector2(0, 0), Vector2(SausageDog.SEE_RANGE + 10.0, 0)), "not too far")
	var S := SausageDog.State
	assert_eq(SausageDog.next_state(S.TROT, 5.0, false), S.TROT, "trots alone:")
	assert_eq(SausageDog.next_state(S.TROT, 0.0, true), S.BARK, "barks first:")
	assert_eq(SausageDog.next_state(S.BARK, SausageDog.BARK_TIME, true), S.DASH, "then dashes:")
	assert_eq(SausageDog.next_state(S.DASH, SausageDog.DASH_TIME, true), S.PANT, "then pants:")
	assert_eq(SausageDog.next_state(S.PANT, SausageDog.PANT_TIME, true), S.TROT, "then trots:")
	assert_eq(SausageDog.speed_in(S.BARK), 0.0, "still while barking:")
	assert_eq(SausageDog.speed_in(S.PANT), 0.0, "still while panting:")
	assert_true(SausageDog.speed_in(S.DASH) > SausageDog.speed_in(S.TROT), "dash is faster")
	# A short, fair dash: less than 3 tiles.
	assert_true(SausageDog.DASH_SPEED * SausageDog.DASH_TIME < 192.0, "short dash")


func test_krakoukass_bounce_stays_in_the_safe_band() -> void:
	var lo := INF
	var hi := -INF
	for i in 200:
		var y := Krakoukass.bounce_offset(i * 0.011)
		lo = minf(lo, y)
		hi = maxf(hi, y)
	assert_true(hi <= Krakoukass.AMPLITUDE + 0.001 and lo >= -Krakoukass.AMPLITUDE - 0.001, "within ±AMPLITUDE")
	assert_almost_eq(Krakoukass.bounce_offset(0.0), Krakoukass.AMPLITUDE, 0.001, "bottom of a bounce:")
	assert_almost_eq(Krakoukass.bounce_offset(Krakoukass.BOUNCE_PERIOD / 2.0), -Krakoukass.AMPLITUDE, 0.001, "top:")


func test_scenes_and_animations() -> void:
	for path: String in SCENES:
		var enemy: Node = load(path).instantiate()
		var sprite := enemy.get_node("Visual/AnimatedSprite2D") as AnimatedSprite2D
		assert_true(enemy.get_node_or_null("Hurtbox") != null, "%s hurtbox" % path)
		for anim: StringName in SCENES[path]:
			assert_true(sprite.sprite_frames.has_animation(anim), "%s has %s" % [path, anim])
		enemy.free()


func test_levels_place_the_new_enemies() -> void:
	for path: String in LEVEL_MARKERS:
		var level: Node = load(path).instantiate()
		var count := 0
		for m in level.get_node("EnemyMarkers").get_children():
			if String(m.name).begins_with(LEVEL_MARKERS[path]):
				count += 1
		assert_true(count >= 3, "%s: at least 3 %s (got %d)" % [path, LEVEL_MARKERS[path], count])
		assert_true(String(level.get(&"level_id")) != "", "%s keeps its level_id" % path)
		level.free()


func test_each_new_enemy_pops_when_stomped() -> void:
	for path: String in SCENES:
		var world := _world()
		var enemy := load(path).instantiate() as Node2D
		var flying := path.contains("krakoukass")
		enemy.position = Vector2(600, FLOOR_Y - (300.0 if flying else 1.0))
		world.add_child(enemy)
		await _tree.physics_frame
		var player := PlayerScene.instantiate() as Player
		player.position = enemy.global_position + Vector2(0, -200)
		world.add_child(player)
		for i in 2 * TICKS_PER_SECOND:
			await _tree.physics_frame
			if not enemy.call(&"is_alive"):
				break
			# Keep her right above it whatever it does.
			player.global_position.x = enemy.global_position.x
		assert_false(enemy.call(&"is_alive"), "%s popped by a stomp" % path)
		await _cleanup(world)


func test_sausage_dog_barks_then_dashes_at_her() -> void:
	var world := _world()
	var dog := load("res://scenes/enemies/sausage_dog.tscn").instantiate() as SausageDog
	dog.position = Vector2(700, FLOOR_Y - 1.0)
	world.add_child(dog)
	var player := PlayerScene.instantiate() as Player
	player.position = Vector2(450, FLOOR_Y - 60.0)
	world.add_child(player)
	var seen: Array = []
	for i in 2 * TICKS_PER_SECOND:
		await _tree.physics_frame
		if seen.is_empty() or seen.back() != dog.state:
			seen.append(dog.state)
		if not dog.is_alive():
			break
	assert_true(seen.has(SausageDog.State.BARK), "barked")
	assert_true(seen.has(SausageDog.State.DASH) or not dog.is_alive(), "dashed")
	await _cleanup(world)


func _world() -> Node2D:
	var world := Node2D.new()
	var floor_body := StaticBody2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(1200, 64)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = Vector2(600, FLOOR_Y + 32.0)
	floor_body.add_child(collision)
	world.add_child(floor_body)
	_tree.root.add_child(world)
	return world


func _cleanup(world: Node) -> void:
	for i in 600:
		if not Fx.is_hitstop_active():
			break
		await _tree.process_frame
	world.queue_free()
	await _tree.process_frame
