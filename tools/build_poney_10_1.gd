extends SceneTree
## Builds scenes/levels/poney_10_1.tscn (the 10th world, played just before
## the cloud finale: the Pony world, the riding school).
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/build_poney_10_1.gd
## Re-run after editing the layout; the scene file is fully regenerated.
##
## Units: tile columns / rows of 64 px; the bottom path is row GY. She rides
## her pony all level (Level.pony): ~8.9 tiles/s, a jump ~4 tiles high and
## ~8 tiles long.
##
## Signature mechanic: SHOW JUMPING (docs/LEVEL_DESIGN.md, world 10). Bars,
## hedges, oxers and little walls (scripts/level/poney/jump_obstacle.gd)
## never block: over = a star and a "ding", through = the bar falls (ride
## back and it stands up again). Hay bales (hay_bale.gd) are solid steps,
## little streams (water_ditch.gd) make a splash.
## Ki 0-47: two low bars, a hedge, a first bale. Sho 48-127: an oxer, a
## stream, a pit, a high bale stack (secret star above), a plateau with a bar
## and a hedge. Ten 128-200: a triple combination, a wall, a bar just before
## a stream, a bale tower (secret star), a pit. Ketsu 201-239: the grand
## course in front of the tribune, then Diplo's skipping rope (240-269).

const PowerProps := preload("res://tools/power_props.gd")
const LEVEL_SCRIPT := "res://scripts/level/level.gd"
const CHECKPOINT_SCRIPT := "res://scripts/level/checkpoint.gd"
const FINISH_SCRIPT := "res://scripts/level/finish_flag.gd"
const OBSTACLE_SCRIPT := "res://scripts/level/poney/jump_obstacle.gd"
const HAY_SCRIPT := "res://scripts/level/poney/hay_bale.gd"
const WATER_SCRIPT := "res://scripts/level/poney/water_ditch.gd"
const PROP_SCRIPT := "res://scripts/level/poney/poney_prop.gd"
const ANIMAL_SCRIPT := "res://scripts/level/music/music_animal.gd"
const SIGN_SCRIPT := "res://scripts/level/hint_sign.gd"
const STAR_SCENE := "res://scenes/pickups/star.tscn"
const BOLT_SCENE := "res://scenes/pickups/bolt.tscn"
const TILESET := "res://assets/sprites/tiles/poney/poney_tileset.tres"
const OUT := "res://scenes/levels/poney_10_1.tscn"
const LEVEL_NAME := "Poney_10_1"
const LEVEL_ID := "poney"
const MUSIC := &"poney_loop"
## Sandy orange raptors (jungle green + 0.75 turns).
const RAPTOR_HUE_SHIFT := 0.75
## Top colour of bg_1_sky.png: fills the sky above the painted backgrounds.
const SKY_TOP := Color("#6cc0ff")

const TILE := 64
const GY := 12
const GRASS_TOP := 6

const GRASS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
const DIRT := [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]

## Ground pieces: [first column, last column, surface row, thickness].
const GROUND: Array = [
	[0, 62, GY, 3],          # Ki + Sho: start, bars, hedge, bale, oxer
	[63, 65, GY + 1, 2],     # Sho: the first stream (a dip one step deep)
	[66, 81, GY, 3],         # pit 82-85
	[86, 107, GY, 3],
	[108, 125, GY - 2, 5],   # Sho: the plateau
	[126, 165, GY, 3],       # Ten: the triple combination, the wall
	[166, 168, GY + 1, 2],   # Ten: the second stream, a bar just before it
	[169, 196, GY, 3],       # Ten: the bale tower; pit 197-200
	[201, 271, GY, 3],       # Ketsu: the grand course + Diplo's arena (240-269)
]
## Show-jumping obstacles: [kind, centre column (float), height px, width px].
const OBSTACLES: Array = [
	["bar", 14.5, 70.0, 120.0], ["bar", 22.5, 80.0, 120.0], ["hedge", 30.5, 90.0, 140.0],
	["oxer", 51.5, 90.0, 110.0], ["bar", 74.5, 95.0, 120.0], ["wall", 92.5, 90.0, 120.0],
	["bar", 113.5, 90.0, 120.0], ["hedge", 120.5, 95.0, 140.0],
	["bar", 136.5, 80.0, 120.0], ["bar", 143.5, 90.0, 120.0], ["oxer", 150.5, 90.0, 110.0],
	["wall", 158.5, 100.0, 120.0], ["bar", 164.0, 90.0, 110.0], ["bar", 190.5, 100.0, 120.0],
	["hedge", 206.5, 90.0, 140.0], ["bar", 213.5, 100.0, 120.0], ["wall", 220.5, 100.0, 120.0],
	["oxer", 227.5, 95.0, 110.0], ["bar", 234.5, 110.0, 120.0],
]
## Hay bale stacks (solid): [centre column (float), surface row, columns, rows].
const HAY: Array = [[38.0, GY, 2, 1], [100.0, GY, 2, 2], [180.5, GY, 2, 1], [184.5, GY, 2, 3]]
## Little streams: [first column of the dip, column count].
const WATERS: Array = [[63, 3], [166, 3]]
## Decor: [kind, column (float), row of foot, size (tiles for fence/flags)].
const PROPS: Array = [
	["barn", 5.0, GY, 1.0], ["fence", 10.0, GY, 3.0], ["flags", 18.5, GY, 4.0], ["tree", 26.0, GY, 0.9],
	["rosette", 34.0, GY, 0.9], ["fence", 44.0, GY, 4.0], ["tree", 58.0, GY, 1.0], ["flags", 70.0, GY, 3.0],
	["fence", 79.0, GY, 3.0], ["tree", 89.0, GY, 0.8], ["flags", 96.0, GY, 3.0], ["tribune", 116.5, GY - 2, 1.0],
	["tree", 131.0, GY, 1.1], ["flags", 143.5, GY, 6.0], ["fence", 154.0, GY, 3.0], ["rosette", 172.0, GY, 1.0],
	["tree", 177.0, GY, 0.9], ["barn", 193.0, GY, 0.8], ["fence", 203.5, GY, 3.0], ["tribune", 217.0, GY, 1.2],
	["flags", 224.0, GY, 6.0], ["rosette", 238.0, GY, 1.1], ["tree", 245.0, GY, 1.0], ["fence", 262.0, GY, 4.0],
]
## Spectators (music_animal.gd): [kind, column (float), row of foot, size, faces left, beat delay].
const ANIMALS: Array = [
	["hamster", 114.8, GY - 4.5, 0.9, false, 0.0], ["bunny", 116.5, GY - 4.5, 0.9, false, 0.25],
	["hamster", 118.2, GY - 4.5, 0.9, true, 0.5], ["bird", 10.5, GY - 1, 0.9, false, 0.0],
	["hamster", 214.8, GY - 2.5, 1.0, false, 0.0], ["hamster", 216.4, GY - 2.5, 1.0, false, 0.25],
	["frog", 218.0, GY - 2.5, 1.0, true, 0.5], ["bunny", 219.6, GY - 2.5, 1.0, true, 0.75],
	["bird", 154.0, GY - 1, 0.9, true, 0.0], ["hamster", 241.0, GY, 1.0, false, 0.0],
]

const SPAWN_COL := 3
## A flag at the start of each act and before each new idea (<= 25 columns).
const CHECKPOINT_COLS: Array = [[12, GY], [27, GY], [47, GY], [60, GY], [78, GY], [88, GY], [110, GY - 2],
		[128, GY], [140, GY], [161, GY], [173, GY], [188, GY], [203, GY], [224, GY], [238, GY]]
const FINISH_COL := 266
const ARENA_COL := 240
const ARENA_TILES := 30
const ARENA_SCRIPT := "res://scripts/level/boss_arena.gd"
const BOSS_SCENE := "res://scenes/enemies/diplo_boss.tscn"
## Diplo stands on the right of his arena, the rope's post on the left.
const BOSS_START := 1650.0
const NEXT_LEVEL := "res://scenes/levels/cirque_11_1.tscn"
## Wordless hint signs: [column, surface row, button, arrow].
const SIGNS: Array = [[8, GY, "A", "up"], [236, GY, "A", "up"]]

## Star arcs: [centre column (float), surface row under the arc, count,
## width in tiles, height in px]. One over each obstacle (on the jump).
const STAR_ARCS: Array = [
	[14.0, GY, 3, 3.0, 110.0], [22.0, GY, 3, 3.0, 110.0], [30.0, GY, 3, 3.0, 120.0],
	[51.0, GY, 3, 3.0, 120.0], [74.0, GY, 3, 3.0, 120.0], [83.0, GY, 4, 5.0, 130.0],
	[113.0, GY - 2, 3, 3.0, 120.0], [143.0, GY, 5, 14.0, 110.0], [158.0, GY, 3, 3.0, 130.0],
	[198.5, GY, 4, 5.0, 130.0], [220.0, GY, 5, 14.0, 120.0],
]
## Single stars: [column (float), row (float)].
const STAR_POINTS: Array = [
	[38.0, GY - 2.5], [100.0, GY - 3.2], [180.5, GY - 2.2], [184.5, GY - 4.0],
	[59.5, GY - 1.2], [61.0, GY - 1.2], [130.0, GY - 1.2], [131.5, GY - 1.2],
]
## Big stars (worth 5), one per secret: [column (float), row (float)].
const BIG_STARS: Array = [
	[64.5, GY + 0.2],    # secret 1: splash into the first stream
	[100.0, GY - 6.0],   # secret 2: jump from the top of the high bale stack
	[184.5, GY - 7.0],   # secret 3: jump from the top of the bale tower
]
const BOLTS: Array = [[33, GY, 60], [118, GY - 2, 60], [175, GY, 60], [230, GY, 60]]
## Enemy markers. Ground walkers: [column, surface row] (at their feet).
const RAPTORS: Array = [[44, GY], [131, GY], [176, GY]]
## Painted layers (tools/paint/poney.py), 1920x1080, tile horizontally.
const BACKGROUNDS: Array = [
	["bg_1_sky", 0.1, "res://assets/sprites/tiles/poney/painted/bg_1_sky.png"],
	["bg_2_hills", 0.3, "res://assets/sprites/tiles/poney/painted/bg_2_hills.png"],
	["bg_3_fence", 0.55, "res://assets/sprites/tiles/poney/painted/bg_3_fence.png"],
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
	root.set(&"pony", true)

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

	var birds := Node2D.new()
	birds.set_script(load("res://scripts/level/sky_birds.gd"))
	_add(root, root, birds, "SkyBirds")

	# Clouds on three depths, hot-air balloons and kites (#152).
	var sky_life := Node2D.new()
	sky_life.set_script(load("res://scripts/level/sky_life.gd"))
	_add(root, root, sky_life, "SkyLife")

	var props := _add(root, root, Node2D.new(), "Props")
	for i in PROPS.size():
		var pr: Array = PROPS[i]
		var prop := Node2D.new()
		prop.set_script(load(PROP_SCRIPT))
		prop.position = Vector2(float(pr[1]) * TILE + TILE / 2.0, _feet_y(pr[2]) + 4)
		prop.set(&"kind", pr[0])
		prop.set(&"size", float(pr[3]))
		# z 0: in front of the opaque painted sky (z -1 hides it), behind her.
		prop.z_index = 0
		_add(root, props, prop, "%s%d" % [String(pr[0]).to_pascal_case(), i + 1])

	var animals := _add(root, root, Node2D.new(), "Animals")
	for i in ANIMALS.size():
		var an: Array = ANIMALS[i]
		var animal := Node2D.new()
		animal.set_script(load(ANIMAL_SCRIPT))
		animal.position = Vector2(float(an[1]) * TILE + TILE / 2.0, float(an[2]) * TILE + GRASS_TOP)
		animal.set(&"kind", an[0])
		animal.set(&"size", float(an[3]))
		animal.set(&"flip", bool(an[4]))
		animal.set(&"delay", float(an[5]))
		_add(root, animals, animal, "%s%d" % [String(an[0]).to_pascal_case(), i + 1])

	# Petals and dandelion seeds floating over the meadow.
	var drift := CPUParticles2D.new()
	drift.amount = 90
	drift.lifetime = 18.0
	drift.preprocess = 18.0
	drift.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	drift.emission_rect_extents = Vector2(134 * TILE, 3 * TILE)
	drift.position = Vector2(134 * TILE, (GY + 1) * TILE)
	drift.direction = Vector2.UP
	drift.spread = 20.0
	drift.initial_velocity_min = 30.0
	drift.initial_velocity_max = 70.0
	drift.gravity = Vector2.ZERO
	drift.scale_amount_min = 3.0
	drift.scale_amount_max = 6.0
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	ramp.colors = PackedColorArray([Color("#ffffff"), Color("#ffd6ea"), Color("#fff3b0"), Color("#ffffff"), Color("#ffc2df")])
	drift.color_initial_ramp = ramp
	_add(root, root, drift, "Drift")

	var ground := TileMapLayer.new()
	ground.tile_set = load(TILESET)
	_paint(ground)
	_add(root, root, ground, "Ground")

	var course := _add(root, root, Node2D.new(), "Course")
	for i in WATERS.size():
		var wt: Array = WATERS[i]
		var water := Node2D.new()
		water.set_script(load(WATER_SCRIPT))
		water.position = Vector2(int(wt[0]) * TILE, _feet_y(GY + 1))
		water.set(&"width", float(int(wt[1]) * TILE))
		_add(root, course, water, "Stream%d" % (i + 1))
	for i in HAY.size():
		var hy: Array = HAY[i]
		var hay := StaticBody2D.new()
		hay.set_script(load(HAY_SCRIPT))
		hay.position = Vector2(float(hy[0]) * TILE, _feet_y(hy[1]))
		hay.set(&"columns", int(hy[2]))
		hay.set(&"rows", int(hy[3]))
		_add(root, course, hay, "HayBales%d" % (i + 1))
	for i in OBSTACLES.size():
		var ob: Array = OBSTACLES[i]
		var obstacle := StaticBody2D.new()
		obstacle.set_script(load(OBSTACLE_SCRIPT))
		obstacle.position = Vector2(float(ob[1]) * TILE, _feet_y(_surface_at(int(ob[1]))))
		obstacle.set(&"kind", ob[0])
		obstacle.set(&"height", float(ob[2]))
		obstacle.set(&"width", float(ob[3]))
		_add(root, course, obstacle, "%s%d" % [String(ob[0]).to_pascal_case(), i + 1])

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
	arena.set(&"boss_start", BOSS_START)
	_add(root, root, arena, "BossArena")

	var pickups := _add(root, root, Node2D.new(), "Pickups")
	var points: Array[Vector2] = []
	for arc: Array in STAR_ARCS:
		points.append_array(_arc(arc))
	for p: Array in STAR_POINTS:
		points.append(Vector2(float(p[0]) * TILE, float(p[1]) * TILE))
	for i in points.size():
		var star := StarScene.instantiate()
		star.position = points[i]
		_add(root, pickups, star, "Star%d" % i)
	for i in BIG_STARS.size():
		var big := StarScene.instantiate()
		big.set(&"value", 5)
		big.position = Vector2(float(BIG_STARS[i][0]) * TILE, float(BIG_STARS[i][1]) * TILE)
		_add(root, pickups, big, "BigStar%d" % (i + 1))
	for i in BOLTS.size():
		var bolt := BoltScene.instantiate()
		bolt.position = _feet(BOLTS[i][0], BOLTS[i][1]) + Vector2(0, -float(BOLTS[i][2]))
		_add(root, pickups, bolt, "Bolt%d" % i)

	var markers := _add(root, root, Node2D.new(), "EnemyMarkers")
	for i in RAPTORS.size():
		_marker(root, markers, "Raptor%d" % (i + 1), _feet(RAPTORS[i][0], RAPTORS[i][1]))

	PowerProps.apply(root)
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, OUT)
	print("saved %s (%s): %d stars + %d obstacles + %d big stars (max %d), %d bolts" % [OUT, error_string(err),
			points.size(), OBSTACLES.size(), BIG_STARS.size(), points.size() + OBSTACLES.size() + 5 * BIG_STARS.size(),
			BOLTS.size()])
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


## Surface row of the ground at column `col` (GY if none).
func _surface_at(col: int) -> int:
	for g: Array in GROUND:
		if col >= int(g[0]) and col <= int(g[1]):
			return int(g[2])
	return GY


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
	# Edge tiles (atlas x 0 / 2) only on a side open to the sky, otherwise the
	# sky shows in stripes between two pieces of ground.
	var cells := {}
	for g: Array in GROUND:
		for c in range(int(g[0]), int(g[1]) + 1):
			for r in range(int(g[2]), int(g[2]) + int(g[3])):
				cells[Vector2i(c, r)] = int(g[2])
	for cell: Vector2i in cells:
		var open_left := not cells.has(cell + Vector2i.LEFT)
		var open_right := not cells.has(cell + Vector2i.RIGHT)
		var side := 0 if open_left and not open_right else (2 if open_right and not open_left else 1)
		var is_top := not cells.has(cell + Vector2i.UP)
		layer.set_cell(cell, 0, GRASS[side] if is_top else DIRT[side])
