extends "res://tests/test_case.gd"
## Watercolor post-process: stays under the HUD, pure helpers.

const WatercolorScript := preload("res://scripts/fx/watercolor.gd")
const HudScene := preload("res://scenes/ui/hud.tscn")

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_filter_is_below_hud_so_hud_stays_crisp() -> void:
	var hud := HudScene.instantiate() as CanvasLayer
	assert_true(WatercolorScript.FILTER_LAYER < hud.layer, "watercolor must not paint over the HUD")
	hud.free()


func test_filter_builds_full_screen_rect_with_shader() -> void:
	var filter: CanvasLayer = WatercolorScript.new()
	_tree.root.add_child(filter)
	var rect := filter.get_node("Filter") as ColorRect
	assert_true(rect != null, "filter rect exists")
	assert_eq(rect.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	var mat := rect.material as ShaderMaterial
	assert_true(mat != null and mat.shader != null, "shader material set")
	filter.set_intensity(3.0)
	assert_almost_eq(float(mat.get_shader_parameter("intensity")), 1.0)
	filter.set_enabled(false)
	assert_false(filter.is_enabled())
	filter.free()


func test_clamp_intensity() -> void:
	assert_almost_eq(WatercolorScript.clamp_intensity(-1.0), 0.0)
	assert_almost_eq(WatercolorScript.clamp_intensity(0.4), 0.4)
	assert_almost_eq(WatercolorScript.clamp_intensity(2.0), 1.0)


func test_world_scale_follows_camera_zoom() -> void:
	assert_almost_eq(WatercolorScript.world_scale_of(Transform2D.IDENTITY), 1.0)
	assert_almost_eq(WatercolorScript.world_scale_of(Transform2D(0.0, Vector2(2.0, 2.0), 0.0, Vector2(50, 0))), 2.0)
	assert_almost_eq(WatercolorScript.world_scale_of(Transform2D(Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)), 1.0)


func test_every_world_with_lights_has_a_mood() -> void:
	for world: String in ["jungle", "volcan", "banquise", "plage", "bonbons", "jardin", "lune", "musique", "poney", "horloge", "cirque", "menage", "nuages"]:
		assert_true(WatercolorScript.MOODS.has(world), "mood for %s" % world)
	assert_almost_eq(float(WatercolorScript.mood_for("title")["shafts"]), 0.0)


func test_set_world_feeds_the_shader() -> void:
	var filter: CanvasLayer = WatercolorScript.new()
	_tree.root.add_child(filter)
	filter.set_world("horloge")
	var mat := (filter.get_node("Filter") as ColorRect).material as ShaderMaterial
	assert_almost_eq(float(mat.get_shader_parameter("shafts")), float(WatercolorScript.MOODS["horloge"]["shafts"]))
	filter.free()
