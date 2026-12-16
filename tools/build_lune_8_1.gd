extends SceneTree
## Builds scenes/levels/lune_8_1.tscn (the 8th world added, played 7th on
## the map, just before the cloud finale: the Moon).
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/build_lune_8_1.gd
## Re-run after editing the layout; the scene file is fully regenerated.
##
## Units: tile columns / rows of 64 px; the bottom path is row GY. Jump budget
## of the heroine: ~3.4 tiles high, ~5.8 long; inside a MOON BUBBLE about 2.5
## times higher and floaty. Main path inside bubbles: walls of 4 tiles and
## craters of 8 at most (a short tap still makes it); holding A goes much
## higher, to the big stars.
##
## Signature mechanic: MOON BUBBLES (low gravity, docs/LEVEL_DESIGN.md,
## world 8), in 4 acts:
## Ki 0-55: a bubble over flat ground (big star high up for a long jump),
## a wall only a moon jump climbs, a first crater. Sho 56-128: pillars and
## twin craters in bubbles. Ten 129-186: THE ROCKET, a tall bubble with walls
## up to the launch pad (16 tiles up), a crater leap at the top. Ketsu
## 187-235: the long gentle float down, then the saucer arena (236-265).

const PowerProps := preload("res://tools/power_props.gd")
const LEVEL_SCRIPT := "res://scripts/level/level.gd"
const CHECKPOINT_SCRIPT := "res://scripts/level/checkpoint.gd"
const FINISH_SCRIPT := "res://scripts/level/finish_flag.gd"
const BUBBLE_SCRIPT := "res://scripts/level/low_gravity.gd"
const PROP_SCRIPT := "res://scripts/level/world_prop.gd"
const SIGN_SCRIPT := "res://scripts/level/hint_sign.gd"
const STAR_SCENE := "res://scenes/pickups/star.tscn"
const BOLT_SCENE := "res://scenes/pickups/bolt.tscn"
const TILESET := "res://assets/sprites/tiles/lune/lune_tileset.tres"
const OUT := "res://scenes/levels/lune_8_1.tscn"
const LEVEL_NAME := "Lune_8_1"
const LEVEL_ID := "lune"
const MUSIC := &"lune_loop"
## Blue moon raptors (jungle green + 0.25 turns).
const RAPTOR_HUE_SHIFT := 0.25
## Top colour of bg_1_sky.png: fills the sky above the painted backgrounds.
const SKY_TOP := Color("#1b1440")
const DRIFT_COLOR := Color(1.0, 1.0, 0.9, 0.6)

const TILE := 64
const GY := 12
const GRASS_TOP := 6

const GRASS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
const DIRT := [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]

## Ground pieces: [first column, last column, surface row, thickness].
const GROUND: Array = [
	[0, 20, GY, 3],          # Ki: start, first bubble over flat ground
	[21, 30, GY - 4, 7],     # Ki: a wall only a moon jump climbs
	[31, 43, GY, 3],
	[52, 66, GY, 3],         # Ki: after the first crater (44-51)
	[67, 70, GY - 4, 7],     # Sho: pillars in a bubble
	[77, 82, GY - 6, 9],
	[83, 98, GY, 3],
	[106, 108, GY - 1, 4],   # Sho: island between twin craters
	[116, 134, GY, 3],
	[135, 140, GY - 4, 7],   # Ten: the rocket, walls up to the launch pad
	[141, 146, GY - 8, 11],
	[147, 152, GY - 12, 15],
	[153, 170, GY - 16, 19], # Ten: the launch pad (rocket)
	[177, 186, GY - 16, 19], # Ten: after the crater leap (171-176)
	[187, 267, GY, 3],       # Ketsu: the float down + arena (236-265)
]
## Moon bubbles: [first column, top row, last column, bottom row] (tiles).
const BUBBLES: Array = [
	[14, GY - 10, 24, GY],
	[40, GY - 9, 55, GY + 2],
	[64, GY - 11, 84, GY + 2],
	[96, GY - 10, 118, GY + 2],
	[131, GY - 22, 156, GY],
	[158, GY - 27, 166, GY - 17], # secret: a bubble above the launch pad
	[166, GY - 24, 182, GY - 13],
	[186, GY - 18, 200, GY],      # the long gentle float down
]
## Props (one big landmark per act + decor): [kind, column (float), row of foot, size].
const PROPS: Array = [
	["flag", 4.0, GY, 0.9], ["crater", 10.0, GY, 0.8], ["antenna", 34.0, GY, 1.0],
	["crater", 60.0, GY, 1.0], ["crystal", 88.0, GY, 1.0], ["crater", 120.0, GY, 1.1],
	["rocket", 161.0, GY - 16, 1.3], ["crystal", 155.0, GY - 16, 0.7], ["flag", 184.0, GY - 16, 0.8],
	["antenna", 205.0, GY, 0.9], ["crystal", 228.0, GY, 1.1],
]
## Decor drawn in front of the rock of tall cliffs: [kind, column (float), row (float), size].
const UNDERGROUND: Array = [
	["gem", 25.0, GY - 2.0, 0.9], ["gem", 79.0, GY - 3.0, 0.8], ["gem", 143.0, GY - 5.0, 1.0],
	["gem", 150.0, GY - 9.0, 1.1], ["gem", 158.0, GY - 12.0, 1.2], ["gem", 165.0, GY - 6.0, 1.0],
	["gem", 182.0, GY - 10.0, 1.1], ["gem", 184.0, GY - 4.0, 0.9], ["gem", 162.0, GY - 2.0, 1.3],
]

const SPAWN_COL := 3
## A flag at the start of each act and before each new idea (<= 25 columns).
const CHECKPOINT_COLS: Array = [[12, GY], [26, GY - 4], [38, GY], [58, GY], [79, GY - 6], [86, GY],
		[107, GY - 1], [119, GY], [131, GY], [143, GY - 8], [155, GY - 16], [168, GY - 16],
		[182, GY - 16], [196, GY], [215, GY]]
const FINISH_COL := 262
const ARENA_COL := 236
const ARENA_TILES := 30
const ARENA_SCRIPT := "res://scripts/level/boss_arena.gd"
const BOSS_SCENE := "res://scenes/enemies/saucer_boss.tscn"
const NEXT_LEVEL := "res://scenes/levels/musique_9_1.tscn"
## Wordless hint signs: [column, surface row, button, arrow].
const SIGNS: Array = [[7, GY, "A", "up"], [133, GY, "A", "upright"]]

## Star arcs: [centre column (float), surface row under the arc, count,
## width in tiles, height in px].
const STAR_ARCS: Array = [
	[17.0, GY, 5, 4.0, 300.0],      # a moon jump in the first bubble
	[26.0, GY - 4, 3, 4.0, 60.0],
	[47.5, GY, 6, 9.0, 220.0],      # over the first crater
	[73.5, GY - 4, 5, 6.0, 200.0],  # pillar to pillar
	[102.0, GY, 4, 6.0, 200.0],     # twin craters
	[112.0, GY, 4, 6.0, 200.0],
	[143.5, GY - 4, 4, 9.0, 260.0], # up the rocket walls
	[150.0, GY - 12, 3, 4.0, 120.0],
	[173.5, GY - 16, 6, 6.0, 240.0], # the crater leap at the top
	[193.0, GY - 6, 5, 6.0, 120.0],  # the float down
	[222.0, GY, 4, 6.0, 120.0],
]
## Single stars: [column (float), row (float)].
const STAR_POINTS: Array = [[190.0, GY - 13.0], [191.0, GY - 11.0], [192.0, GY - 9.0]]
## Big stars (worth 5), one per secret: [column (float), row (float)].
const BIG_STARS: Array = [
	[18.0, GY - 9.0],   # secret 1: a full moon jump in the first bubble
	[162.0, GY - 25.5], # secret 2: in the secret bubble above the rocket
	[198.0, GY - 15.0], # secret 3: float right while coming down
]
const BOLTS: Array = [[10, GY, 60], [88, GY, 60], [137, GY, 60], [184, GY - 16, 60]]
## Enemy markers. Ground walkers: [column, surface row] (at their feet).
## Flyers: [column, row] (centre of flight), always walkable under.
const RAPTORS: Array = [[36, GY], [91, GY], [124, GY], [159, GY - 16], [208, GY], [224, GY]]
const FLYERS: Array = [[61, GY - 7], [124, GY - 8], [214, GY - 7]]
const FLYER_PREFIX := "Pterodactyl"
## Painted layers (tools/paint/lune.py), 1920x1080, tile horizontally.
const BACKGROUNDS: Array = [
	["bg_1_sky", 0.1, "res://assets/sprites/tiles/lune/painted/bg_1_sky.png"],
	["bg_2_craters", 0.3, "res://assets/sprites/tiles/lune/painted/bg_2_craters.png"],
	["bg_3_rocks", 0.55, "res://assets/sprites/tiles/lune/painted/bg_3_rocks.png"],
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

	# Stardust drifting down.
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

	var bubbles := _add(root, root, Node2D.new(), "Bubbles")
	for i in BUBBLES.size():
		var bb: Array = BUBBLES[i]
		var bubble := Area2D.new()
		bubble.set_script(load(BUBBLE_SCRIPT))
		bubble.position = Vector2(int(bb[0]) * TILE, int(bb[1]) * TILE)
		bubble.set(&"size", Vector2((int(bb[2]) - int(bb[0]) + 1) * TILE, (int(bb[3]) - int(bb[1]) + 1) * TILE))
		bubble.z_index = 0
		_add(root, bubbles, bubble, "Bubble%d" % (i + 1))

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
