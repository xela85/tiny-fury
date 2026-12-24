extends "res://tests/test_case.gd"

const Lights := preload("res://scripts/fx/ambient_lights.gd")
const Spot := preload("res://scripts/fx/boss_spotlight.gd")


func test_world_comes_from_the_scene_name() -> void:
	assert_eq(Lights.world_of("res://scenes/levels/volcan_2_1.tscn"), "volcan")
	assert_eq(Lights.world_of("res://scenes/levels/cirque_11_1.tscn"), "cirque")


func test_every_world_has_lights() -> void:
	for w in ["jungle", "volcan", "banquise", "plage", "bonbons", "jardin", "lune", "musique", "poney", "cirque", "horloge", "menage", "nuages"]:
		assert_true(Lights.PRESETS.has(w), w)


func test_flicker_is_soft_and_never_dark() -> void:
	for i in 200:
		var f := Lights.flicker(i * 0.1, 0.3, 1.0)
		assert_true(f >= 0.25 and f <= 1.0, "flicker in range")


func test_wrap_keeps_lights_in_view() -> void:
	for x in [-5000.0, -1.0, 0.0, 1999.0, 12345.0]:
		var w := Lights.wrap_into(x, 100.0, 2000.0)
		assert_true(w >= 100.0 and w < 2100.0)


func test_lights_add_to_level_and_draw() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var holder := Node2D.new()
	tree.root.add_child(holder)
	var n: Node2D = Lights.new()
	n.world = "volcan"
	holder.add_child(n)
	assert_eq(n.get("_lights").size(), 30)
	n._process(0.016)
	holder.free()


func test_spotlight_soft_edge() -> void:
	assert_eq(Spot.light_at(0.0, 500.0), 1.0)
	assert_eq(Spot.light_at(500.0, 500.0), 0.0)
	var mid := Spot.light_at(300.0, 500.0)
	assert_true(mid > 0.0 and mid < 1.0, "smooth between")


func test_spotlight_only_at_the_circus() -> void:
	var Arena := load("res://scripts/level/boss_arena.gd")
	assert_true(Arena.spotlight_wanted("res://scenes/levels/cirque_11_1.tscn"))
	assert_false(Arena.spotlight_wanted("res://scenes/levels/jungle_1_1.tscn"))
	assert_false(Arena.spotlight_wanted(""))
