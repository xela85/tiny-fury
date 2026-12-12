extends SceneTree
## Rebuilds assets/sprites/tiles/jungle/jungle_tileset.tres from jungle_atlas.svg.
##   python3 tools/jungle_svg.py
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/build_jungle_tileset.gd
## Volcano tileset (same layout, recoloured atlas from tools/paint/volcano_tiles.py):
##   godot --headless --path . -s res://tools/build_jungle_tileset.gd -- --volcano
##
## One atlas source (id 0), 64x64 tiles, one physics layer (collision layer 1).
## Solid tiles get a full square; thin platforms and the bridge get a one-way
## strip at the top so the heroine can jump up through them.

const DIR := "res://assets/sprites/tiles/jungle/"
const ATLAS := DIR + "painted/jungle_atlas.png"
var _materials := {}


## Painted ground material; soil_top = local y where soil (with pebbles) starts, -1 = none.
func _ground_material(soil_top: float) -> ShaderMaterial:
	if not _materials.has(soil_top):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scripts/fx/painted_ground.gdshader")
		mat.set_shader_parameter("soil_top", soil_top)
		_materials[soil_top] = mat
	return _materials[soil_top]
const OUT := DIR + "jungle_tileset.tres"
const VOLCANO_ATLAS := "res://assets/sprites/tiles/volcano/painted/volcano_atlas.png"
const VOLCANO_OUT := "res://assets/sprites/tiles/volcano/volcano_tileset.tres"
const NUAGES_ATLAS := "res://assets/sprites/tiles/nuages/painted/nuages_atlas.png"
const NUAGES_OUT := "res://assets/sprites/tiles/nuages/nuages_tileset.tres"
const TILE := 64
const SOURCE_ID := 0

## Atlas layout, kept in sync with TILES in tools/jungle_svg.py.
const SOLID: Dictionary[String, Vector2i] = {
	"grass_left": Vector2i(0, 0),
	"grass_mid": Vector2i(1, 0),
	"grass_right": Vector2i(2, 0),
	"stone": Vector2i(3, 0),
	"dirt_left": Vector2i(0, 1),
	"dirt_mid": Vector2i(1, 1),
	"dirt_right": Vector2i(2, 1),
}
## name -> [atlas coords, top y of the walkable surface inside the tile (px)].
const ONE_WAY: Dictionary[String, Array] = {
	"bridge": [Vector2i(3, 1), 6],
	"platform_left": [Vector2i(0, 2), 6],
	"platform_mid": [Vector2i(1, 2), 6],
	"platform_right": [Vector2i(2, 2), 6],
}
const ONE_WAY_THICKNESS := 16
## Solid tiles whose visible top sits lower than the tile edge: the grass is
## drawn from y = 5 px (black outline), so the collision starts at 6 px and the
## heroine's feet touch the grass instead of floating above it. The bridge
## (planks drawn from ~8 px) uses the same 6 px, so walking from the grass onto
## the bridge and back is perfectly flat (no tiny ledge to get stuck on).
const SOLID_TOP_INSET: Dictionary[String, int] = {
	"grass_left": 6,
	"grass_mid": 6,
	"grass_right": 6,
}


func _init() -> void:
	var atlas := ATLAS
	var out := OUT
	if "--volcano" in OS.get_cmdline_user_args():
		atlas = VOLCANO_ATLAS
		out = VOLCANO_OUT
	elif "--nuages" in OS.get_cmdline_user_args():
		atlas = NUAGES_ATLAS
		out = NUAGES_OUT
	var tex: Texture2D = load(atlas)
	if tex == null:
		push_error("missing atlas %s (run the import first)" % atlas)
		quit(1)
		return
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(TILE, TILE)
	tile_set.add_physics_layer()
	tile_set.set_physics_layer_collision_layer(0, 1)
	tile_set.set_physics_layer_collision_mask(0, 0)

	var source := TileSetAtlasSource.new()
	source.texture = tex
	source.texture_region_size = Vector2i(TILE, TILE)
	source.use_texture_padding = true
	tile_set.add_source(source, SOURCE_ID)

	var half := TILE / 2.0
	for tile_name: String in SOLID:
		var inset: int = SOLID_TOP_INSET.get(tile_name, 0)
		_add_tile(source, SOLID[tile_name], Rect2(-half, -half + inset, TILE, TILE - inset), false)
	for tile_name: String in ONE_WAY:
		var spec: Array = ONE_WAY[tile_name]
		var top := float(spec[1]) - half
		_add_tile(source, spec[0], Rect2(-half, top, TILE, ONE_WAY_THICKNESS), true)

	var err := ResourceSaver.save(tile_set, out)
	print("saved %s (%s)" % [out, error_string(err)])
	quit(0 if err == OK else 1)


func _add_tile(source: TileSetAtlasSource, coords: Vector2i, rect: Rect2, one_way: bool) -> void:
	source.create_tile(coords)
	var data := source.get_tile_data(coords, 0)
	data.add_collision_polygon(0)
	data.set_collision_polygon_points(0, 0, PackedVector2Array([
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
	]))
	data.set_collision_polygon_one_way(0, 0, one_way)
	# Painted look: world-space pigment blotches hide the 64px repetition.
	data.material = _ground_material(26.0 if coords.y == 0 and coords.x < 3 else (0.0 if coords.y == 1 and coords.x < 3 else -1.0))
