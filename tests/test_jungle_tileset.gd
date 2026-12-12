extends "res://tests/test_case.gd"
## World 1 jungle TileSet: loads, 64 px tiles, one physics layer, solid tiles
## are full squares and thin platforms are one-way. Also checks the parallax
## layers and decorations import.

const TILESET_PATH := "res://assets/sprites/tiles/jungle/jungle_tileset.tres"
const DIR := "res://assets/sprites/tiles/jungle/"
const SOLID: Array[Vector2i] = [
	Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0),
	Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),
]
const ONE_WAY: Array[Vector2i] = [Vector2i(3, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)]
const DECOR: Array[String] = [
	"flower_pink", "flower_yellow", "rock", "bush", "dino_bones",
	"checkpoint_down", "checkpoint_up", "finish_flag",
]


func _atlas() -> TileSetAtlasSource:
	var tile_set: TileSet = load(TILESET_PATH)
	if tile_set == null or not tile_set.has_source(0):
		return null
	return tile_set.get_source(0) as TileSetAtlasSource


func test_tileset_loads_with_physics_layer() -> void:
	var tile_set: TileSet = load(TILESET_PATH)
	assert_true(tile_set != null, "jungle_tileset.tres failed to load")
	if tile_set == null:
		return
	assert_eq(tile_set.tile_size, Vector2i(64, 64), "tile size")
	assert_eq(tile_set.get_physics_layers_count(), 1, "physics layers")
	assert_eq(tile_set.get_physics_layer_collision_layer(0), 1, "collision layer")
	var atlas := _atlas()
	assert_true(atlas != null and atlas.texture != null, "atlas source with texture")


func test_solid_tiles_collide() -> void:
	var atlas := _atlas()
	if atlas == null:
		fail("no atlas")
		return
	for coords in SOLID:
		assert_true(atlas.has_tile(coords), "missing solid tile %s" % coords)
		var data := atlas.get_tile_data(coords, 0)
		assert_eq(data.get_collision_polygons_count(0), 1, "polygon on %s" % coords)
		assert_false(data.is_collision_polygon_one_way(0, 0), "%s should be solid" % coords)


func test_thin_platforms_are_one_way() -> void:
	var atlas := _atlas()
	if atlas == null:
		fail("no atlas")
		return
	for coords in ONE_WAY:
		assert_true(atlas.has_tile(coords), "missing platform tile %s" % coords)
		var data := atlas.get_tile_data(coords, 0)
		assert_eq(data.get_collision_polygons_count(0), 1, "polygon on %s" % coords)
		assert_true(data.is_collision_polygon_one_way(0, 0), "%s should be one-way" % coords)


func test_parallax_layers_are_1920_wide() -> void:
	for layer in ["bg_1_sky", "bg_2_hills", "bg_3_palms"]:
		var tex: Texture2D = load(DIR + "bg/" + layer + ".svg")
		assert_true(tex != null, "missing layer %s" % layer)
		if tex != null:
			assert_eq(tex.get_width(), 1920, "%s width" % layer)


func test_decorations_load() -> void:
	for decor in DECOR:
		assert_true(load(DIR + "decor/" + decor + ".svg") != null, "missing decor %s" % decor)
