extends SceneTree
## Builds scenes/levels/bonbons_6_1.tscn (the 6th world added, played 5th on
## the map, just before the cloud finale: the candy factory).
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/build_bonbons_6_1.gd
## Re-run after editing the layout; the scene file is fully regenerated.
##
## Units: tile columns / rows of 64 px; the bottom path is row GY. Jump budget
## of the heroine: ~3.4 tiles high, ~5.8 long. Every pit is bridged by a
## CONVEYOR BELT; belts are slower than her run, so even a belt going the
## wrong way can be walked across. Falling just puts her back on the last flag.
##
## Signature mechanic: CONVEYOR BELTS + LOLLIPOP LEVERS (docs/LEVEL_DESIGN.md,
## world 6), in 4 acts:
## Ki 0-54: belts over safe trenches (one helps, one goes against her), then a
## first belt over a real pit. Sho 55-120: lollipop levers (scream X, or bump
## them) turn the belts around; two belts on one lever. Ten 121-185: the big
## machine, a staircase of belts up to the cake plateau, then the EXPRESS: a
## long fast belt over a huge pit that goes the wrong way until she pulls the
## lever. Ketsu 186-205: the way down to the high-chair arena (206-235).

const PowerProps := preload("res://tools/power_props.gd")
const LEVEL_SCRIPT := "res://scripts/level/level.gd"
const CHECKPOINT_SCRIPT := "res://scripts/level/checkpoint.gd"
const FINISH_SCRIPT := "res://scripts/level/finish_flag.gd"
const BELT_SCRIPT := "res://scripts/level/conveyor_belt.gd"
const LEVER_SCRIPT := "res://scripts/level/candy_lever.gd"
const PROP_SCRIPT := "res://scripts/level/candy_prop.gd"
const SIGN_SCRIPT := "res://scripts/level/hint_sign.gd"
const STAR_SCENE := "res://scenes/pickups/star.tscn"
const BOLT_SCENE := "res://scenes/pickups/bolt.tscn"
const TILESET := "res://assets/sprites/tiles/bonbons/bonbons_tileset.tres"
const OUT := "res://scenes/levels/bonbons_6_1.tscn"
## Strawberry-red gummy raptors (jungle green + 0.62 turns).
const RAPTOR_HUE_SHIFT := 0.62
## Top colour of bg_1_sky.png: fills the sky above the painted backgrounds.
const SKY_TOP := Color("#ff9fcf")

const TILE := 64
const GY := 12
const GRASS_TOP := 6

const GRASS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
const DIRT := [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]

## Ground pieces: [first column, last column, surface row, thickness].
const GROUND: Array = [
	[0, 13, GY, 3],        # Ki: start
	[14, 21, GY + 2, 1],   # Ki: safe trench under belt 1 (hidden big star)
	[22, 32, GY, 3],       # Ki: first gummy raptor
	[33, 40, GY + 2, 1],   # Ki: safe trench under belt 2 (goes against her)
	[41, 45, GY, 3],
	[53, 62, GY, 3],       # Sho: first lollipop lever
	[72, 80, GY, 3],       # Sho: marshmallow pterodactyl
	[94, 106, GY - 2, 5],  # Sho: after the belt steps, second lever
	[121, 135, GY, 3],     # Ten: foot of the cake staircase
	[136, 140, GY - 2, 5], # Ten: cake steps, each topped by a belt
	[141, 145, GY - 4, 7],
	[146, 150, GY - 6, 9],
	[151, 156, GY - 8, 11],
	[157, 165, GY - 8, 11], # Ten: the cake plateau (third lever)
	[186, 196, GY - 6, 9], # Ketsu: way down
	[197, 237, GY, 3],     # Ketsu + arena (206-235)
]
## Conveyor belts: [first column, last column, surface row, direction, speed,
## chain, set into the ground (optional: replaces the surface tiles)].
const BELTS: Array = [
	[14, 21, GY, 1, 170.0, 0],     # Ki: helps her along
	[33, 40, GY, -1, 170.0, 0],    # Ki: goes against her (walk or jump it)
	[46, 52, GY, 1, 170.0, 0],     # Ki: first belt over a real pit
	[63, 71, GY, -1, 170.0, 1],    # Sho: lever 1 turns it around
	[81, 86, GY, 1, 170.0, 0],     # Sho: belt steps over a pit
	[88, 92, GY - 2, 1, 170.0, 0],
	[107, 112, GY - 2, -1, 170.0, 2], # Sho: two belts, one lever
	[114, 120, GY - 2, -1, 170.0, 2],
	[136, 140, GY - 2, 1, 170.0, 0, true], # Ten: belts set into the cake steps
	[141, 145, GY - 4, 1, 170.0, 0, true],
	[146, 150, GY - 6, 1, 170.0, 0, true],
	[151, 156, GY - 8, 1, 170.0, 0, true],
	[166, 185, GY - 8, -1, 300.0, 3], # Ten: the EXPRESS (lever 3)
]
## Lollipop levers: [column, surface row, chain].
const LEVERS: Array = [[60, GY, 1], [104, GY - 2, 2], [162, GY - 8, 3]]
## Candy props (one big landmark per act + decor): [kind, column (float), row of foot, size].
const PROPS: Array = [
	["lollipop", 5.0, GY, 1.0], ["cupcake", 27.0, GY, 0.8], ["cane", 58.0, GY, 1.0],
	["gumdrop", 76.0, GY, 0.9], ["lollipop", 100.0, GY - 2, 0.9], ["cupcake", 128.0, GY, 1.2],
	["cane", 160.0, GY - 8, 0.9], ["gumdrop", 191.0, GY - 6, 1.0], ["lollipop", 201.0, GY, 1.1],
]

const SPAWN_COL := 3
## A flag at the start of each act and before each new idea (<= 25 columns).
const CHECKPOINT_COLS: Array = [[24, GY], [43, GY], [55, GY], [73, GY], [97, GY - 2],
		[122, GY], [134, GY], [146, GY - 6], [163, GY - 8], [187, GY - 6], [199, GY]]
const FINISH_COL := 232
const ARENA_COL := 206
const ARENA_TILES := 30
const ARENA_SCRIPT := "res://scripts/level/boss_arena.gd"
const BOSS_SCENE := "res://scenes/enemies/baby_boss.tscn"
const NEXT_LEVEL := "res://scenes/levels/lune_8_1.tscn"
## Wordless hint signs: [column, surface row, button, arrow].
const SIGNS: Array = [[8, GY, "A", "right"], [57, GY, "X", "right"], [126, GY, "A", "upright"]]

## Star arcs: [centre column (float), surface row under the arc, count,
## width in tiles, height in px].
const STAR_ARCS: Array = [
	[17.5, GY, 4, 6.0, 40.0],    # along belt 1
	[36.5, GY, 4, 6.0, 120.0],   # jump over belt 2
	[49.0, GY, 4, 5.0, 60.0],    # belt over the pit
	[67.0, GY, 5, 7.0, 50.0],    # lever belt
	[84.0, GY, 3, 4.0, 40.0],
	[90.0, GY - 2, 3, 4.0, 40.0],
	[113.5, GY - 2, 5, 11.0, 70.0],
	[140.5, GY - 2, 3, 2.0, 60.0], # hops up the staircase
	[145.5, GY - 4, 3, 2.0, 60.0],
	[150.5, GY - 6, 3, 2.0, 60.0],
	[175.5, GY - 8, 9, 18.0, 90.0], # the express ride
	[202.0, GY, 3, 4.0, 120.0],
]
## Single stars: [column (float), row (float)] (a trail into the trench).
const STAR_POINTS: Array = [[13.6, GY - 1.0], [14.6, GY + 0.6]]
## Big stars (worth 5), one per secret: [column (float), row (float)].
const BIG_STARS: Array = [
	[19.0, GY + 1.0],  # secret 1: in the trench under the helping belt
	[153.0, GY - 11.5], # secret 2: high above the top of the staircase
	[180.0, GY - 11.0], # secret 3: jump while the express carries her
]
const BOLTS: Array = [[10, GY, 60], [75, GY, 60], [130, GY, 60], [190, GY - 6, 60]]
## Enemy markers. Ground walkers: [column, surface row] (at their feet).
## Flyers: [column, row] (centre of flight), always walkable under.
const RAPTORS: Array = [[29, GY], [100, GY - 2], [130, GY], [200, GY]]
const PTERODACTYLS: Array = [[77, GY - 6], [163, GY - 13], [193, GY - 11]]
## Painted layers (tools/paint/bonbons.py), 1920x1080, tile horizontally.
const BACKGROUNDS: Array = [
	["bg_1_sky", 0.1, "res://assets/sprites/tiles/bonbons/painted/bg_1_sky.png"],
	["bg_2_hills", 0.3, "res://assets/sprites/tiles/bonbons/painted/bg_2_hills.png"],
	["bg_3_lollipops", 0.55, "res://assets/sprites/tiles/bonbons/painted/bg_3_lollipops.png"],
]


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	var StarScene: PackedScene = load(STAR_SCENE)
	var BoltScene: PackedScene = load(BOLT_SCENE)
	var root := Node2D.new()
	root.name = "Bonbons_6_1"
	root.set_script(load(LEVEL_SCRIPT))
	root.set(&"raptor_hue_shift", RAPTOR_HUE_SHIFT)
	root.set(&"jelly_enemies", true)
	root.set(&"level_id", "bonbons")
	root.set(&"music", &"bonbons_loop")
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

	# Sugar sparkles drifting down.
	var drift := CPUParticles2D.new()
	drift.amount = 90
	drift.lifetime = 6.0
	drift.preprocess = 6.0
	drift.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	drift.emission_rect_extents = Vector2(119 * TILE, 2 * TILE)
	drift.position = Vector2(119 * TILE, (GY - 16) * TILE)
	drift.direction = Vector2.DOWN
	drift.spread = 25.0
	drift.initial_velocity_min = 40.0
	drift.initial_velocity_max = 90.0
	drift.gravity = Vector2.ZERO
	drift.scale_amount_min = 3.0
	drift.scale_amount_max = 6.0
	drift.color = Color(1, 0.95, 0.98, 0.7)
	_add(root, root, drift, "Sprinkles")

	var ground := TileMapLayer.new()
	ground.tile_set = load(TILESET)
	_paint(ground)
	_add(root, root, ground, "Ground")

	var belts := _add(root, root, Node2D.new(), "Belts")
	for i in BELTS.size():
		var b: Array = BELTS[i]
		var belt := StaticBody2D.new()
		belt.set_script(load(BELT_SCRIPT))
		var tiles: int = int(b[1]) - int(b[0]) + 1
		belt.position = Vector2((int(b[0]) + tiles / 2.0) * TILE, _feet_y(b[2]))
		belt.set(&"tiles", tiles)
		belt.set(&"direction", int(b[3]))
		belt.set(&"speed", float(b[4]))
		belt.set(&"chain", int(b[5]))
		if b.size() > 6 and b[6]:
			belt.set(&"depth", float(TILE) - GRASS_TOP)
			for c in range(int(b[0]), int(b[1]) + 1):
				ground.erase_cell(Vector2i(c, int(b[2])))
		_add(root, belts, belt, "Belt%d" % (i + 1))

	var levers := _add(root, root, Node2D.new(), "Levers")
	for i in LEVERS.size():
		var lv: Array = LEVERS[i]
		var lever := Node2D.new()
		lever.set_script(load(LEVER_SCRIPT))
		lever.position = _feet(lv[0], lv[1])
		lever.set(&"chain", int(lv[2]))
		_add(root, levers, lever, "Lever%d" % (i + 1))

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
	for i in PTERODACTYLS.size():
		_marker(root, markers, "Pterodactyl%d" % (i + 1),
				Vector2(PTERODACTYLS[i][0] * TILE + TILE / 2.0, PTERODACTYLS[i][1] * TILE))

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
