extends "res://tests/test_case.gd"
## Ambient shaders: background sway (level.gd), wind zones (gust / updraft).

const Level := preload("res://scripts/level/level.gd")
const Gust := preload("res://scripts/level/gust.gd")

var _tree: SceneTree


func setup(tree: SceneTree) -> void:
	_tree = tree


func test_far_layers_sway_less_than_near_ones() -> void:
	assert_almost_eq(Level.sway_amount(0, 3, 1.0), 5.0 / 3.0)
	assert_almost_eq(Level.sway_amount(2, 3, 1.0), 5.0)
	assert_true(Level.sway_amount(0, 3, 1.0) < Level.sway_amount(1, 3, 1.0))


func test_no_sway_without_wind() -> void:
	assert_almost_eq(Level.sway_amount(1, 3, 0.0), 0.0)
	assert_almost_eq(Level.sway_amount(0, 0, 1.0), 0.0)


func test_gust_has_a_visible_wind_rect() -> void:
	var g := Gust.new()
	g.size = Vector2(320, 134)
	_tree.root.add_child(g)
	var wind := g.get_node(^"Wind") as ColorRect
	assert_true(wind != null)
	assert_eq(wind.size, Vector2(320, 134))
	assert_true(wind.material is ShaderMaterial)
	g.free()
