extends SceneTree
## Builds scenes/levels/banquise_3_1.tscn (world 3, level 1: the ice floe).
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/build_banquise_3_1.gd
## Same units and jump budget as build_volcan_2_1.gd (gaps <= 3 tiles, steps
## up <= 2). Own mechanic: ICE_PATCHES use the slippery ice tiles (atlas row 3,
## tile custom data "slippery"), where the heroine slides a little.
## To chain another level after this one, set NEXT_LEVEL and re-run.

const LEVEL_SCRIPT := "res://scripts/level/level.gd"
const CHECKPOINT_SCRIPT := "res://scripts/level/checkpoint.gd"
const FINISH_SCRIPT := "res://scripts/level/finish_flag.gd"
const SPIKY_BUSH_SCRIPT := "res://scripts/hazards/spiky_bush.gd"
const STAR_SCENE := "res://scenes/pickups/star.tscn"
const BOLT_SCENE := "res://scenes/pickups/bolt.tscn"
const TILESET := "res://assets/sprites/tiles/ice/ice_tileset.tres"
const OUT := "res://scenes/levels/banquise_3_1.tscn"
const BG_DIR := "res://assets/sprites/tiles/ice/painted/"
## Scene loaded after the finish flag (empty = the level restarts). Hook for level 4.
const NEXT_LEVEL := "res://scenes/levels/plage_4_1.tscn"
const WATER_COLOR := Color("#7ec8ec")
## Green jungle raptors turn icy blue.
const RAPTOR_HUE_SHIFT := 0.18
const COLD := Color(0.85, 0.95, 1.0)

const TILE := 64
const GY := 12
const BOTTOM := 15
const GRASS_TOP := 6

const GRASS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
const ICE := [Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3)]
const DIRT := [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]
const THIN := [Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)]

## Ground pieces: [first column, last column, surface row].
const GROUND: Array = [
	[0, 16, GY], [20, 34, GY], [37, 52, GY], [55, 66, GY - 1], [69, 84, GY],
	[88, 100, GY], [103, 118, GY - 1], [121, 136, GY], [139, 168, GY],
]
## Columns whose surface is slippery ice (snow elsewhere).
const ICE_PATCHES: Array = [[22, 32], [40, 50], [58, 64], [72, 82], [91, 98], [106, 116], [124, 134]]
const PLATFORMS: Array = [[26, 28, GY - 3], [45, 47, GY - 3], [75, 77, GY - 3], [112, 114, GY - 4]]
const SPAWN_COL := 3
const CHECKPOINT_COLS: Array = [[22, GY], [44, GY], [60, GY - 1], [91, GY], [110, GY - 1], [128, GY]]
const FINISH_COL := 165
const ARENA_COL := 139
const ARENA_TILES := 30
const ARENA_SCRIPT := "res://scripts/level/boss_arena.gd"
const BOSS_SCENE := "res://scenes/enemies/glacier_boss.tscn"
## Ice spikes (the spiky bush tinted blue).
const BUSH_COLS: Array = [[30, GY], [48, GY], [79, GY], [95, GY], [131, GY]]
const BOLTS: Array = [[14, GY, 60], [62, GY - 1, 60], [76, GY - 3, 60], [113, GY - 4, 60], [143, GY - 3, 60]]
const RAPTORS: Array = [[27, GY], [43, GY], [74, GY], [93, GY], [112, GY - 1], [126, GY]]
const PTERODACTYLS: Array = [[42, GY - 7], [96, GY - 7], [130, GY - 7]]
## [kind, column, surface row, flip]; kinds are painted sprites in BG_DIR.
const DECOR: Array = [
	["pine", 2.0, GY, false], ["rock", 12.0, GY, false], ["crystals", 24.0, GY, false], ["pine", 36.0, GY, true],
	["crystals", 40.0, GY, true], ["rock", 57.0, GY - 1, false], ["pine", 71.0, GY, false], ["crystals", 85.0, GY, false],
	["pine", 89.0, GY, true], ["rock", 105.0, GY - 1, true], ["crystals", 119.0, GY - 1, false], ["pine", 123.0, GY, false],
	["rock", 136.0, GY, true], ["pine", 142.0, GY, true], ["crystals", 150.0, GY, false], ["pine", 160.0, GY, false],
	["crystals", 164.0, GY, true],
]
const BACKGROUNDS: Array = [["bg_1_sky", 0.1], ["bg_2_hills", 0.35], ["bg_3_spires", 0.6]]


func _initialize() -> void:
	_build.call_deferred()


## Stars: an arc over each ground piece and a high arc over each gap.
func _star_arcs() -> Array:
	var arcs: Array = []
	for i in GROUND.size():
		var g: Array = GROUND[i]
		if g[1] - g[0] >= 6:
			arcs.append([(g[0] + g[1]) / 2.0, g[2], 5, 5.0, 40.0])
		if i + 1 < GROUND.size():
			var next: Array = GROUND[i + 1]
			arcs.append([(g[1] + next[0]) / 2.0 + 0.0, mini(g[2], next[2]), 3, 3.0, 150.0])
	for p: Array in PLATFORMS:
		arcs.append([(p[0] + p[1]) / 2.0, p[2], 3, 2.4, 30.0])
	return arcs


func _build() -> void:
	var StarScene: PackedScene = load(STAR_SCENE)
	var BoltScene: PackedScene = load(BOLT_SCENE)
	var root := Node2D.new()
	root.name = "Banquise_3_1"
	root.set_script(load(LEVEL_SCRIPT))
	root.set(&"music", &"ice_loop")
	root.set(&"raptor_hue_shift", RAPTOR_HUE_SHIFT)
	root.set(&"level_id", "banquise")
	root.set(&"next_level", NEXT_LEVEL)

	var background := _add(root, root, Node2D.new(), "Background")
	for layer: Array in BACKGROUNDS:
		var parallax := Parallax2D.new()
		parallax.scroll_scale = Vector2(layer[1], 1.0)
		parallax.repeat_size = Vector2(1920, 0)
		parallax.repeat_times = 3
		_add(root, background, parallax, String(layer[0]).to_pascal_case())
		var sprite := Sprite2D.new()
		sprite.texture = load(BG_DIR + "%s.png" % layer[0])
		sprite.centered = false
		sprite.position = Vector2(0, (BOTTOM + 1) * TILE - 1080)
		_add(root, parallax, sprite, "Sprite2D")

	var decor := _add(root, root, Node2D.new(), "Decor")
	for i in DECOR.size():
		var d: Array = DECOR[i]
		var sprite := Sprite2D.new()
		sprite.texture = load(BG_DIR + "%s.png" % d[0])
		sprite.centered = false
		sprite.offset = Vector2(-sprite.texture.get_width() / 2.0, -sprite.texture.get_height())
		sprite.position = Vector2(float(d[1]) * TILE + TILE / 2.0, _feet_y(d[2]) + 10)
		sprite.flip_h = d[3]
		_add(root, decor, sprite, "%s%d" % [String(d[0]).to_pascal_case(), i])

	var water := ColorRect.new()
	water.color = WATER_COLOR
	water.position = Vector2(-64, GY * TILE + 40)
	water.size = Vector2(176 * TILE, 6 * TILE)
	_add(root, root, water, "Water")

	var snow := CPUParticles2D.new()
	snow.amount = 600
	snow.lifetime = 7.0
	snow.preprocess = 7.0
	snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	snow.emission_rect_extents = Vector2(88 * TILE, 10)
	snow.position = Vector2(88 * TILE, -40)
	snow.direction = Vector2(0.3, 1.0)
	snow.spread = 15.0
	snow.initial_velocity_min = 120.0
	snow.initial_velocity_max = 200.0
	snow.gravity = Vector2.ZERO
	snow.scale_amount_min = 2.0
	snow.scale_amount_max = 5.0
	snow.color = Color(1, 1, 1, 0.9)
	_add(root, root, snow, "Snowfall")

	var ground := TileMapLayer.new()
	ground.tile_set = load(TILESET)
	_paint(ground)
	ground.self_modulate = COLD
	_add(root, root, ground, "Ground")

	var spawn := Marker2D.new()
	spawn.position = _feet(SPAWN_COL, GY)
	_add(root, root, spawn, "PlayerSpawn")

	var checkpoints := _add(root, root, Node2D.new(), "Checkpoints")
	for i in CHECKPOINT_COLS.size():
		var cp := Area2D.new()
		cp.set_script(load(CHECKPOINT_SCRIPT))
		cp.position = _feet(CHECKPOINT_COLS[i][0], CHECKPOINT_COLS[i][1])
		_add(root, checkpoints, cp, "Checkpoint%d" % (i + 1))

	var finish := Area2D.new()
	finish.set_script(load(FINISH_SCRIPT))
	finish.position = _feet(FINISH_COL, GY)
	_add(root, root, finish, "Finish")

	var arena := Node2D.new()
	arena.set_script(load(ARENA_SCRIPT))
	arena.position = Vector2(ARENA_COL * TILE, _feet_y(GY))
	arena.set(&"width", float(ARENA_TILES * TILE))
	arena.set(&"boss_scene", load(BOSS_SCENE))
	_add(root, root, arena, "BossArena")

	var hazards := _add(root, root, Node2D.new(), "Hazards")
	for i in BUSH_COLS.size():
		var bush := Area2D.new()
		bush.set_script(load(SPIKY_BUSH_SCRIPT))
		bush.position = _feet(BUSH_COLS[i][0], BUSH_COLS[i][1])
		bush.scale = Vector2(1.3, 1.3)
		bush.modulate = Color(0.6, 0.8, 1.5)
		bush.add_to_group(&"hazards", true)
		_add(root, hazards, bush, "IceSpikes%d" % (i + 1))

	var pickups := _add(root, root, Node2D.new(), "Pickups")
	var star_index := 0
	for arc: Array in _star_arcs():
		for pos in _arc(arc):
			var star := StarScene.instantiate()
			star.position = pos
			_add(root, pickups, star, "Star%d" % star_index)
			star_index += 1
	for i in BOLTS.size():
		var bolt := BoltScene.instantiate()
		bolt.position = _feet(BOLTS[i][0], BOLTS[i][1]) + Vector2(0, -float(BOLTS[i][2]))
		_add(root, pickups, bolt, "Bolt%d" % i)

	var markers := _add(root, root, Node2D.new(), "EnemyMarkers")
	for i in RAPTORS.size():
		var m := Marker2D.new()
		m.position = _feet(RAPTORS[i][0], RAPTORS[i][1])
		_add(root, markers, m, "Raptor%d" % (i + 1))
	for i in PTERODACTYLS.size():
		var m := Marker2D.new()
		m.position = Vector2(PTERODACTYLS[i][0] * TILE + TILE / 2.0, PTERODACTYLS[i][1] * TILE)
		_add(root, markers, m, "Pterodactyl%d" % (i + 1))

	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err == OK:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
		err = ResourceSaver.save(packed, OUT)
	print("saved %s (%s): %d stars, %d bolts" % [OUT, error_string(err), star_index, BOLTS.size()])
	root.free()
	quit(0 if err == OK else 1)


func _add(root: Node, parent: Node, node: Node, node_name: String) -> Node:
	node.name = node_name
	parent.add_child(node)
	node.owner = root
	return node


func _feet_y(row: int) -> float:
	return row * TILE + GRASS_TOP


## Ground point (feet) at the centre of column `col` on surface row `row`.
func _feet(col: int, row: int) -> Vector2:
	return Vector2(col * TILE + TILE / 2.0, _feet_y(row))


func _arc(arc: Array) -> Array[Vector2]:
	var points: Array[Vector2] = []
	var count: int = arc[2]
	var centre_x: float = float(arc[0]) * TILE + TILE / 2.0
	var base_y := _feet_y(arc[1]) - 60.0
	for i in count:
		var t := 0.5 if count == 1 else float(i) / (count - 1)
		var x := centre_x + (t - 0.5) * float(arc[3]) * TILE
		var y := base_y - float(arc[4]) * sin(PI * t)
		points.append(Vector2(x, y))
	return points


func _paint(layer: TileMapLayer) -> void:
	for g: Array in GROUND:
		var c0: int = g[0]
		var c1: int = g[1]
		var top: int = g[2]
		for c in range(c0, c1 + 1):
			var side := 0 if c == c0 else (2 if c == c1 else 1)
			layer.set_cell(Vector2i(c, top), 0, (ICE if _is_ice(c) else GRASS)[side])
			for r in range(top + 1, BOTTOM + 1):
				layer.set_cell(Vector2i(c, r), 0, DIRT[side])
	for p: Array in PLATFORMS:
		for c in range(p[0], p[1] + 1):
			var side := 0 if c == p[0] else (2 if c == p[1] else 1)
			layer.set_cell(Vector2i(c, p[2]), 0, THIN[side])


func _is_ice(col: int) -> bool:
	for r: Array in ICE_PATCHES:
		if col >= r[0] and col <= r[1]:
			return true
	return false
