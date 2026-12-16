extends SceneTree
## Builds scenes/levels/jardin_7_1.tscn (the 7th world added, played 5th on
## the map, between the beach and the candy factory: the Giant Garden).
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/build_jardin_7_1.gd
## Re-run after editing the layout; the scene file is fully regenerated.
##
## Units: tile columns / rows of 64 px; the bottom path is row GY. Jump budget
## of the heroine: ~3.4 tiles high, ~5.8 long. Every cliff too high to jump
## has a MAGIC SEED (stalk) at its foot, every wide pit a seed (bridge) a few
## tiles before it. Falling just puts her back on the last flag; grown plants
## stay grown.
##
## Signature mechanic: MAGIC SEEDS (docs/LEVEL_DESIGN.md, world 7), in 4 acts:
## Ki 0-46: a first stalk lifts her onto a high lawn (nothing to fall into),
## then a bridge over a safe trench. Sho 47-128: a bridge over a real pit, a
## stalk then a bridge high up. Ten 129-210: THE GREAT BEANSTALK, three stalks
## in a row up to the hanging garden (15 tiles up), a long bridge, and steps
## back down. Ketsu 211-235: the lawn to the molehill arena (236-265).

const PowerProps := preload("res://tools/power_props.gd")
const LEVEL_SCRIPT := "res://scripts/level/level.gd"
const CHECKPOINT_SCRIPT := "res://scripts/level/checkpoint.gd"
const FINISH_SCRIPT := "res://scripts/level/finish_flag.gd"
const SEED_SCRIPT := "res://scripts/level/magic_seed.gd"
const PROP_SCRIPT := "res://scripts/level/world_prop.gd"
const SIGN_SCRIPT := "res://scripts/level/hint_sign.gd"
const STAR_SCENE := "res://scenes/pickups/star.tscn"
const BOLT_SCENE := "res://scenes/pickups/bolt.tscn"
const TILESET := "res://assets/sprites/tiles/jardin/jardin_tileset.tres"
const OUT := "res://scenes/levels/jardin_7_1.tscn"
const LEVEL_NAME := "Jardin_7_1"
const LEVEL_ID := "jardin"
const MUSIC := &"jardin_loop"
## Purple garden raptors (jungle green + 0.5 turns).
const RAPTOR_HUE_SHIFT := 0.5
## Top colour of bg_1_sky.png: fills the sky above the painted backgrounds.
const SKY_TOP := Color("#8fd3ff")
const DRIFT_COLOR := Color(1.0, 0.92, 0.5, 0.75)

const TILE := 64
const GY := 12
const GRASS_TOP := 6

const GRASS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
const DIRT := [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]

## Ground pieces: [first column, last column, surface row, thickness].
const GROUND: Array = [
	[0, 23, GY, 3],          # Ki: start, first seed at the foot of the lawn
	[24, 33, GY - 5, 8],     # Ki: the high lawn
	[34, 46, GY, 3],
	[47, 54, GY + 2, 1],     # Ki: safe trench under the first bridge (big star)
	[55, 66, GY, 3],
	[75, 83, GY, 3],         # Sho: after the first real pit
	[84, 93, GY - 4, 7],     # Sho: a stalk up, then a bridge up high
	[103, 110, GY - 4, 7],
	[111, 137, GY, 3],
	[138, 145, GY - 5, 8],   # Ten: the great beanstalk, three stalks
	[146, 153, GY - 10, 13],
	[154, 170, GY - 15, 18], # Ten: the hanging garden
	[183, 190, GY - 15, 18], # Ten: after the long bridge
	[191, 195, GY - 12, 15], # Ten: steps back down
	[196, 200, GY - 9, 12],
	[201, 205, GY - 6, 9],
	[206, 210, GY - 3, 6],
	[211, 267, GY, 3],       # Ketsu + arena (236-265)
]
## Magic seeds: [kind, column, surface row, size in tiles]. "stalk": grows
## `size` tiles up (the seed sits at the foot of the cliff). "bridge": the
## bridge covers the pit of `size` tiles that starts at column `pit`.
const SEEDS: Array = [
	["stalk", 23, GY, 5],
	["bridge", 44, GY, 8, 47],
	["bridge", 63, GY, 8, 67],
	["stalk", 83, GY, 4],
	["bridge", 90, GY - 4, 9, 94],
	["stalk", 137, GY, 5],
	["stalk", 145, GY - 5, 5],
	["stalk", 153, GY - 10, 5],
	["stalk", 160, GY - 15, 6],  # secret: a stalk to a big star high above
	["bridge", 167, GY - 15, 12, 171],
	["stalk", 218, GY, 6],       # secret: a stalk to a big star above the lawn
]
## Props (one big landmark per act + decor): [kind, column (float), row of foot, size].
const PROPS: Array = [
	["sunflower", 6.0, GY, 0.9], ["fence", 14.0, GY, 0.8], ["mushroom", 29.0, GY - 5, 0.7],
	["watering_can", 60.0, GY, 0.8], ["snail", 78.0, GY, 0.8], ["fence", 107.0, GY - 4, 0.7],
	["mushroom", 124.0, GY, 1.0], ["sunflower", 133.0, GY, 1.3], ["sunflower", 164.0, GY - 15, 1.0],
	["snail", 187.0, GY - 15, 0.7], ["watering_can", 214.0, GY, 0.9], ["mushroom", 230.0, GY, 0.8],
]
## Underground decor drawn in front of the soil of tall cliffs (so they are
## fun to look at): [kind, column (float), row (float, top of the prop), size].
const UNDERGROUND: Array = [
	["carrot", 28.0, GY - 3.6, 0.8], ["worm", 31.0, GY - 1.0, 0.8], ["roots", 88.0, GY - 3.4, 0.8],
	["gem", 141.0, GY - 2.0, 1.0], ["carrot", 150.0, GY - 8.6, 1.0], ["worm", 148.0, GY - 3.0, 1.0],
	["roots", 158.0, GY - 13.4, 1.0], ["carrot", 163.0, GY - 9.0, 1.3], ["gem", 167.0, GY - 4.0, 1.2],
	["worm", 160.0, GY - 6.0, 1.2], ["carrot", 186.0, GY - 13.6, 1.0], ["gem", 188.0, GY - 7.0, 0.9],
	["roots", 193.0, GY - 10.4, 0.8], ["worm", 198.0, GY - 4.0, 0.9], ["carrot", 203.0, GY - 4.6, 0.7],
]

const SPAWN_COL := 3
## A flag at the start of each act and before each new idea (<= 25 columns).
const CHECKPOINT_COLS: Array = [[19, GY], [30, GY - 5], [40, GY], [57, GY], [77, GY], [87, GY - 4],
		[105, GY - 4], [114, GY], [131, GY], [141, GY - 5], [149, GY - 10], [157, GY - 15],
		[165, GY - 15], [186, GY - 15], [207, GY - 3], [213, GY]]
const FINISH_COL := 262
const ARENA_COL := 236
const ARENA_TILES := 30
const ARENA_SCRIPT := "res://scripts/level/boss_arena.gd"
const BOSS_SCENE := "res://scenes/enemies/mole_boss.tscn"
const NEXT_LEVEL := "res://scenes/levels/bonbons_6_1.tscn"
## Wordless hint signs: [column, surface row, button, arrow].
const SIGNS: Array = [[8, GY, "A", "right"], [126, GY, "X", "upright"]]

## Star arcs: [centre column (float), surface row under the arc, count,
## width in tiles, height in px].
const STAR_ARCS: Array = [
	[10.0, GY, 3, 4.0, 60.0],
	[28.5, GY - 5, 5, 7.0, 60.0],   # the high lawn
	[50.5, GY, 5, 8.0, 50.0],       # along the first bridge
	[70.5, GY, 6, 8.0, 70.0],       # over the first real pit
	[98.0, GY - 4, 6, 9.0, 70.0],   # bridge up high
	[118.0, GY, 4, 6.0, 120.0],
	[141.5, GY - 5, 3, 5.0, 40.0],
	[149.5, GY - 10, 3, 5.0, 40.0],
	[176.5, GY - 15, 8, 12.0, 80.0], # the long bridge
	[198.0, GY - 9, 4, 12.0, 120.0], # the steps down
	[224.0, GY, 4, 6.0, 120.0],
]
## Single stars: [column (float), row (float)].
const STAR_POINTS: Array = [[23.0, GY - 2.5], [23.0, GY - 4.0], [23.0, GY - 5.5]]
## Big stars (worth 5), one per secret: [column (float), row (float)].
const BIG_STARS: Array = [
	[51.0, GY + 1.0],   # secret 1: in the trench under the first bridge
	[160.0, GY - 22.5], # secret 2: on top of the secret stalk of the hanging garden
	[218.0, GY - 7.5],  # secret 3: on top of the secret stalk before the arena
]
const BOLTS: Array = [[12, GY, 60], [80, GY, 60], [134, GY, 60], [189, GY - 15, 60]]
## Enemy markers. Ground walkers: [column, surface row] (at their feet).
## Flyers: [column, row] (centre of flight), always walkable under.
const RAPTORS: Array = [[15, GY], [38, GY], [79, GY], [121, GY], [168, GY - 15], [226, GY]]
const FLYERS: Array = [[60, GY - 6], [106, GY - 10], [194, GY - 18]]
const FLYER_PREFIX := "Krakoukass"
## Painted layers (tools/paint/jardin.py), 1920x1080, tile horizontally.
const BACKGROUNDS: Array = [
	["bg_1_sky", 0.1, "res://assets/sprites/tiles/jardin/painted/bg_1_sky.png"],
	["bg_2_hedges", 0.3, "res://assets/sprites/tiles/jardin/painted/bg_2_hedges.png"],
	["bg_3_flowers", 0.55, "res://assets/sprites/tiles/jardin/painted/bg_3_flowers.png"],
]


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	var StarScene: PackedScene = load(STAR_SCENE)
	var BoltScene: PackedScene = load(BOLT_SCENE)
	var root := Node2D.new()
	root.name = LEVEL_NAME
	root.set_script(load(LEVEL_SCRIPT))
	root.set(&"raptor_hue_shift", RAPTOR_HUE_SHIFT)
	root.set(&"level_id", LEVEL_ID)
	root.set(&"music", MUSIC)
	root.set(&"next_level", NEXT_LEVEL)

	var sky_layer := CanvasLayer.new()
	sky_layer.layer = -100
	_add(root, root, sky_layer, "Sky")
	var sky := ColorRect.new()
	sky.color = SKY_TOP
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(root, sky_layer, sky, "SkyColor")

	var background := _add(root, root, Node2D.new(), "Background")
	for layer: Array in BACKGROUNDS:
		var parallax := Parallax2D.new()
		parallax.scroll_scale = Vector2(layer[1], 1.0)
		parallax.repeat_size = Vector2(1920, 0)
		parallax.repeat_times = 3
		_add(root, background, parallax, String(layer[0]).to_pascal_case())
		var sprite := Sprite2D.new()
		sprite.texture = load(layer[2])
		sprite.centered = false
		sprite.position = Vector2(0, (GY + 3) * TILE - 1080)
		_add(root, parallax, sprite, "Sprite2D")

	var props := _add(root, root, Node2D.new(), "Props")
	for i in PROPS.size():
		var pr: Array = PROPS[i]
		var prop := Node2D.new()
		prop.set_script(load(PROP_SCRIPT))
		prop.position = Vector2(float(pr[1]) * TILE + TILE / 2.0, _feet_y(pr[2]) + 8)
		prop.set(&"kind", pr[0])
		prop.set(&"size", float(pr[3]))
		prop.z_index = -1
		_add(root, props, prop, "%s%d" % [String(pr[0]).to_pascal_case(), i + 1])

	for i in UNDERGROUND.size():
		var ug: Array = UNDERGROUND[i]
		var deco := Node2D.new()
		deco.set_script(load(PROP_SCRIPT))
		deco.position = Vector2(float(ug[1]) * TILE + TILE / 2.0, float(ug[2]) * TILE)
		deco.set(&"kind", ug[0])
		deco.set(&"size", float(ug[3]))
		deco.z_index = 1
		_add(root, props, deco, "Under%s%d" % [String(ug[0]).to_pascal_case(), i + 1])

	# Pollen and petals drifting down.
	var drift := CPUParticles2D.new()
	drift.amount = 260
	drift.lifetime = 22.0
	drift.preprocess = 22.0
	drift.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	drift.emission_rect_extents = Vector2(134 * TILE, 4 * TILE)
	drift.position = Vector2(134 * TILE, (GY - 22) * TILE)
	drift.direction = Vector2.DOWN
	drift.spread = 25.0
	drift.initial_velocity_min = 40.0
	drift.initial_velocity_max = 90.0
	drift.gravity = Vector2.ZERO
	drift.scale_amount_min = 3.0
	drift.scale_amount_max = 6.0
	drift.color = DRIFT_COLOR
	_add(root, root, drift, "Drift")

	var ground := TileMapLayer.new()
	ground.tile_set = load(TILESET)
	_paint(ground)
	_add(root, root, ground, "Ground")

	var seeds := _add(root, root, Node2D.new(), "Seeds")
	for i in SEEDS.size():
		var sd: Array = SEEDS[i]
		var seed_node := Node2D.new()
		seed_node.set_script(load(SEED_SCRIPT))
		seed_node.position = _feet(sd[1], sd[2])
		if sd[0] == "stalk":
			seed_node.set(&"mode", 0)
			seed_node.set(&"height", float(sd[3]) * TILE)
		else:
			seed_node.set(&"mode", 1)
			seed_node.set(&"bridge_from", float(int(sd[4]) * TILE) - seed_node.position.x)
			seed_node.set(&"length", float(sd[3]) * TILE)
		_add(root, seeds, seed_node, "Seed%d" % (i + 1))

	var signs := _add(root, root, Node2D.new(), "Signs")
	for i in SIGNS.size():
		var sg: Array = SIGNS[i]
		var sign_node := Node2D.new()
		sign_node.set_script(load(SIGN_SCRIPT))
		sign_node.position = _feet(sg[0], sg[1])
		sign_node.set(&"button", sg[2])
		sign_node.set(&"arrow", sg[3])
		_add(root, signs, sign_node, "HintSign%d" % (i + 1))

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

	var pickups := _add(root, root, Node2D.new(), "Pickups")
	var points: Array[Vector2] = []
	for arc: Array in STAR_ARCS:
		points.append_array(_arc(arc))
	for p: Array in STAR_POINTS:
		points.append(Vector2(float(p[0]) * TILE + TILE / 2.0, float(p[1]) * TILE))
	for i in points.size():
		var star := StarScene.instantiate()
		star.position = points[i]
		_add(root, pickups, star, "Star%d" % i)
	for i in BIG_STARS.size():
		var big := StarScene.instantiate()
		big.set(&"value", 5)
		big.position = Vector2(float(BIG_STARS[i][0]) * TILE + TILE / 2.0, float(BIG_STARS[i][1]) * TILE)
		_add(root, pickups, big, "BigStar%d" % (i + 1))
	for i in BOLTS.size():
		var bolt := BoltScene.instantiate()
		bolt.position = _feet(BOLTS[i][0], BOLTS[i][1]) + Vector2(0, -float(BOLTS[i][2]))
		_add(root, pickups, bolt, "Bolt%d" % i)

	var markers := _add(root, root, Node2D.new(), "EnemyMarkers")
	for i in RAPTORS.size():
		_marker(root, markers, "Raptor%d" % (i + 1), _feet(RAPTORS[i][0], RAPTORS[i][1]))
	for i in FLYERS.size():
		_marker(root, markers, "%s%d" % [FLYER_PREFIX, i + 1],
				Vector2(FLYERS[i][0] * TILE + TILE / 2.0, FLYERS[i][1] * TILE))

	PowerProps.apply(root)
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, OUT)
	print("saved %s (%s): %d stars + %d big stars (max %d), %d bolts" % [OUT, error_string(err),
			points.size(), BIG_STARS.size(), points.size() + 5 * BIG_STARS.size(), BOLTS.size()])
	root.free()
	quit(0 if err == OK else 1)


func _add(root: Node, parent: Node, node: Node, node_name: String) -> Node:
	node.name = node_name
	parent.add_child(node)
	node.owner = root
	return node


func _marker(root: Node, parent: Node, marker_name: String, pos: Vector2) -> void:
	var m := Marker2D.new()
	m.position = pos
	_add(root, parent, m, marker_name)


func _feet_y(row: int) -> float:
	return row * TILE + GRASS_TOP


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
			layer.set_cell(Vector2i(c, top), 0, GRASS[side])
			for r in range(top + 1, top + int(g[3])):
				layer.set_cell(Vector2i(c, r), 0, DIRT[side])
