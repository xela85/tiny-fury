extends "res://tests/test_case.gd"
## Ground dressing: soil map flags and per-world surface decorations.

const GroundDressing := preload("res://scripts/fx/ground_dressing.gd")

const LEVELS := [
	"res://scenes/levels/jungle_1_1.tscn", "res://scenes/levels/volcan_2_1.tscn",
	"res://scenes/levels/banquise_3_1.tscn", "res://scenes/levels/plage_4_1.tscn",
	"res://scenes/levels/nuages_5_1.tscn", "res://scenes/levels/bonbons_6_1.tscn",
	"res://scenes/levels/jardin_7_1.tscn", "res://scenes/levels/lune_8_1.tscn",
]


func test_style_follows_tileset_folder() -> void:
	assert_eq(GroundDressing.style_for_path("res://assets/sprites/tiles/volcano/volcano_tileset.tres"), 2)
	assert_eq(GroundDressing.style_for_path("res://assets/sprites/tiles/nuages/nuages_tileset.tres"), 7)
	assert_eq(GroundDressing.style_for_path("res://somewhere/else.tres"), 0)


func test_every_world_has_its_own_ground_style() -> void:
	var seen := {}
	for folder in ["jungle", "jardin", "volcano", "ice", "beach", "bonbons", "lune", "nuages", "musique", "poney", "cirque", "horloge", "menage"]:
		var style := GroundDressing.style_for_path("res://assets/sprites/tiles/%s/x_tileset.tres" % folder)
		assert_false(seen.has(style), "%s shares its ground style %d" % [folder, style])
		seen[style] = true


func test_cell_info_counts_depth_and_open_sides() -> void:
	# a 2-wide, 3-deep chunk of soil with a stone block on its top-right
	var soil := {}
	for x in 2:
		for y in 3:
			soil[Vector2i(x, y)] = true
	var occupied := soil.duplicate()
	occupied[Vector2i(1, -1)] = true
	var top_left := GroundDressing.cell_info(Vector2i(0, 0), soil, occupied)
	assert_eq(top_left.x, 0)
	assert_eq(top_left.y, GroundDressing.SOIL | GroundDressing.LEFT | GroundDressing.UP)
	var bottom_right := GroundDressing.cell_info(Vector2i(1, 2), soil, occupied)
	assert_eq(bottom_right.x, 2)
	assert_eq(bottom_right.y, GroundDressing.SOIL | GroundDressing.RIGHT | GroundDressing.DOWN)
	assert_eq(GroundDressing.cell_info(Vector2i(1, 0), soil, occupied).y & GroundDressing.UP, 0)
	assert_eq(GroundDressing.cell_info(Vector2i(5, 5), soil, occupied), Vector2i.ZERO)


func test_every_world_gets_surface_decorations() -> void:
	for path: String in LEVELS:
		var level: Node = load(path).instantiate()
		var ground: TileMapLayer = level.get_node("Ground")
		var node: Node2D = GroundDressing.new()
		level.add_child(node)
		node.call(&"setup", ground.tile_set, [ground])
		assert_true((node.get("surface") as Array).size() > 10, "%s: decorated surface cells" % path)
		level.free()


## Performance: decorations are a few culled meshes, not thousands of draw commands
## (drawing them in _draw cost ~2000 draw calls per frame in WebGL).
func test_decorations_are_built_as_a_few_meshes() -> void:
	for path: String in LEVELS:
		var level: Node = load(path).instantiate()
		var ground: TileMapLayer = level.get_node("Ground")
		var node: Node2D = GroundDressing.new()
		level.add_child(node)
		node.call(&"setup", ground.tile_set, [ground])
		var meshes := 0
		for child in node.get_children():
			if child is MeshInstance2D and (child as MeshInstance2D).mesh != null:
				meshes += 1
		assert_true(meshes > 0 and meshes < 40, "%s: %d decoration meshes" % [path, meshes])
		level.free()
