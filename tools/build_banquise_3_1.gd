extends SceneTree
## Builds scenes/levels/banquise_3_1.tscn (world 3, level 1: the ice floe).
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/build_banquise_3_1.gd
## Same units and jump budget as build_jungle_1_1.gd (gaps <= 3 tiles, steps
## up <= 2). Signature mechanic: cracked ICE BLOCKS (scripts/level/ice_block.gd)
## and the big ICE SLIDE (scripts/level/ice_slide.gd). ICE_PATCHES use the
## slippery ice tiles (atlas row 3, tile custom data "slippery").
## To chain another level after this one, set NEXT_LEVEL and re-run.

const PowerProps := preload("res://tools/power_props.gd")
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

## Layout: 4 acts around the signature mechanic, CRACKED ICE BLOCKS that break
## with the scream (X) or a head bump from below (docs/LEVEL_DESIGN.md):
## Ki 0-62 (a first ice wall on flat ground, the igloo secret), Sho 63-128
## (a thick wall with a raptor behind, stars trapped in blocks up high, the
## giant snowman, the high shelf secret), Ten 129-200 (THE BIG SLIDE: up the
## mountain, then she rushes down icy stairs on her own, under the aurora;
## jumping off at the right time lands on a secret ledge),
## Ketsu 200-235 (victory lap, last wall), then the Glacier arena 236-265.
## Ground pieces: [first column, last column, surface row].
const GROUND: Array = [
	[0, 24, GY],        # Ki: gentle start, first raptor alone
	[27, 62, GY],       # Ki: first ice wall, igloo up on the shelf
	[65, 84, GY],       # Sho: thick wall, trapped stars
	[87, 105, GY - 1],  # Sho: the giant snowman, high shelf secret
	[108, 140, GY],     # Sho/Ten: rest
	[141, 144, GY - 2], # Ten: up the mountain
	[145, 150, GY - 4],
	[151, 157, GY - 6], # Ten: top of the mountain, start of the slide
	[158, 162, GY - 5], # Ten: the big slide, one step down every 5 columns
	[163, 167, GY - 4],
	[168, 172, GY - 3],
	[173, 177, GY - 2],
	[178, 182, GY - 1],
	[183, 265, GY],     # Ten/Ketsu: snow to stop, victory lap, arena
]
## Columns whose surface is slippery ice (snow elsewhere). The whole slide.
const ICE_PATCHES: Array = [[8, 16], [55, 61], [67, 71], [112, 124], [151, 182], [205, 216]]
## Thin one-way platforms: [first column, last column, row].
const PLATFORMS: Array = [
	[40, 42, GY - 2], [44, 51, GY - 4], # Ki: up to the igloo (door: ice wall)
	[100, 102, GY - 3], [104, 112, GY - 6],                # Sho: the high shelf
	[180, 184, GY - 5],                                    # Ten: jump off the slide at the right time (secret 3)
]
## Ice blocks: [column, top row, bottom row, chain]. A column of blocks from
## top to bottom row; blocks with the same chain (> 0) break together.
const ICE_WALLS: Array = [
	[33, GY - 4, GY - 1, 1],                          # Ki: first wall (too high to jump)
	[49, GY - 8, GY - 5, 2],                          # Ki: the igloo's door (secret 1)
	[72, GY - 4, GY - 1, 3], [73, GY - 4, GY - 1, 3], # Sho: thick wall, raptor behind
	[78, GY - 4, GY - 4, 0], [80, GY - 4, GY - 4, 0], [82, GY - 4, GY - 4, 0], # trapped stars
	[100, GY - 6, GY - 6, 4], [101, GY - 6, GY - 6, 4], [102, GY - 6, GY - 6, 4], # ceiling over the shelf path
	[208, GY - 4, GY - 4, 0], [210, GY - 4, GY - 4, 0], [212, GY - 4, GY - 4, 0], # Ketsu: trapped stars
	[222, GY - 4, GY - 1, 5], [223, GY - 4, GY - 1, 5], # Ketsu: last wall, sprint to the arena
]
## The big slide zone: [first column, last column] (rows GY - 9 .. GY).
const SLIDE: Array = [152, 182]
const SLIDE_SCRIPT := "res://scripts/level/ice_slide.gd"
const ICE_BLOCK_SCRIPT := "res://scripts/level/ice_block.gd"
const SIGN_SCRIPT := "res://scripts/level/hint_sign.gd"
const SPAWN_COL := 3
## A flag at the start of each act and before each new idea (<= 25 columns).
const CHECKPOINT_COLS: Array = [[22, GY], [29, GY], [53, GY], [66, GY], [89, GY - 1], [109, GY],
		[129, GY], [142, GY - 2], [153, GY - 6], [170, GY - 3], [186, GY], [201, GY], [218, GY]]
const FINISH_COL := 262
const ARENA_COL := 236
const ARENA_TILES := 30
const ARENA_SCRIPT := "res://scripts/level/boss_arena.gd"
const BOSS_SCENE := "res://scenes/enemies/glacier_boss.tscn"
## Ice spikes (the spiky bush tinted blue).
const BUSH_COLS: Array = [[46, GY], [119, GY], [193, GY]]
## Wordless hint signs: [column, surface row, button, arrow].
const SIGNS: Array = [
	[5, GY, "A", "up"], [29, GY, "X", "right"], [76, GY, "A", "up"], [154, GY - 6, "A", "upright"],
]
## Star arcs: [centre column (float), surface row under the arc, count,
## width in tiles, height in px].
const STAR_ARCS: Array = [
	[10.0, GY, 3, 4.0, 40.0],       # first steps on the ice
	[25.5, GY, 3, 2.0, 150.0],      # over gap 1
	[36.5, GY, 3, 3.0, 20.0],       # behind the first wall
	[41.0, GY - 2, 2, 1.5, 20.0],   # up to the igloo
	[46.0, GY - 4, 3, 3.0, 30.0],
	[63.5, GY, 3, 2.0, 150.0],      # over gap 2
	[85.5, GY - 1, 3, 2.0, 150.0],  # over gap 3
	[108.0, GY - 6, 4, 6.0, 30.0],  # the high shelf (secret 2)
	[106.5, GY, 3, 2.0, 150.0],     # over gap 4
	[116.0, GY, 3, 6.0, 40.0],
	[147.5, GY - 4, 3, 3.0, 30.0],  # up the mountain
	[160.0, GY - 5, 3, 4.0, 200.0], # the slide: jump for them!
	[170.0, GY - 3, 3, 4.0, 200.0],
	[177.0, GY - 2, 3, 3.0, 170.0], # trail that leads up to secret 3
	[203.0, GY, 3, 4.0, 60.0],      # victory lap
	[228.0, GY, 4, 8.0, 30.0],      # sprint to the arena
]
## Stars trapped inside ice blocks: [column, row] of the block.
const TRAPPED_STARS: Array = [[78, GY - 4], [80, GY - 4], [82, GY - 4], [208, GY - 4], [210, GY - 4], [212, GY - 4]]
## Big stars (worth 5), one per secret: [x column (float), y row (float)].
const BIG_STARS: Array = [
	[51.0, GY - 5.2],  # secret 1: inside the igloo, behind its ice door
	[111.0, GY - 7.0], # secret 2: end of the high shelf, over the ice ceiling
	[183.0, GY - 6.0], # secret 3: high ledge over the end of the slide
]
const BOLTS: Array = [[12, GY, 60], [47, GY - 4, 60], [96, GY - 1, 60], [196, GY, 60], [214, GY, 60]]
const RAPTORS: Array = [[18, GY], [58, GY], [76, GY], [80, GY], [115, GY], [126, GY], [198, GY], [228, GY]]
const PTERODACTYLS: Array = [[60, GY - 7], [125, GY - 7], [210, GY - 8]]
## [kind, column, surface row, flip]; kinds are painted sprites in BG_DIR.
const DECOR: Array = [
	["pine", 2.0, GY, false], ["rock", 12.0, GY, false], ["crystals", 20.0, GY, false], ["pine", 28.0, GY, true],
	["crystals", 38.0, GY, true], ["rock", 57.0, GY, false], ["pine", 67.0, GY, false], ["crystals", 84.0, GY, false],
	["pine", 90.0, GY - 1, true], ["rock", 104.0, GY - 1, true], ["crystals", 113.0, GY, false], ["pine", 122.0, GY, false],
	["rock", 132.0, GY, true], ["pine", 138.0, GY, true], ["pine", 156.0, GY - 6, false], ["pine", 185.0, GY, false],
	["crystals", 200.0, GY, true], ["rock", 219.0, GY, false], ["pine", 233.0, GY, true], ["crystals", 250.0, GY, false],
	["pine", 258.0, GY, false], ["crystals", 264.0, GY, true],
]
## AI-painted layers (assets/ai/background, 2084x960), scaled to 1080 px high.
const BACKGROUNDS: Array = [
	["bg_1_sky", 0.1, "res://assets/ai/background/banquise_far.jpg"],
	["bg_2_hills", 0.35, "res://assets/ai/background/banquise_mid.png"],
	["bg_3_spires", 0.6, "res://assets/ai/background/banquise_near.png"],
]
const BG_SCALE := 1080.0 / 960.0
## Landmarks (one per act, drawn in code): the igloo (Ki), the giant snowman
## (Sho), the aurora (Ten). [column (float), surface row].
const IGLOO: Array = [51.0, GY - 4]
const SNOWMAN: Array = [97.0, GY - 1]
const LEVEL_END := 266


func _initialize() -> void:
	_build.call_deferred()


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
		parallax.repeat_size = Vector2(2344, 0)
		parallax.repeat_times = 3
		_add(root, background, parallax, String(layer[0]).to_pascal_case())
		var sprite := Sprite2D.new()
		sprite.texture = load(layer[2])
		sprite.scale = Vector2(BG_SCALE, BG_SCALE)
		sprite.centered = false
		sprite.position = Vector2(0, (BOTTOM + 1) * TILE - 1080)
		_add(root, parallax, sprite, "Sprite2D")

	_add(root, root, _aurora(), "Aurora")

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

	var landmarks := _add(root, root, Node2D.new(), "Landmarks")
	var igloo := _igloo()
	igloo.position = Vector2(float(IGLOO[0]) * TILE + TILE / 2.0, _feet_y(IGLOO[1]))
	_add(root, landmarks, igloo, "Igloo")
	var snowman := _snowman()
	snowman.position = Vector2(float(SNOWMAN[0]) * TILE + TILE / 2.0, _feet_y(SNOWMAN[1]) + 8)
	_add(root, landmarks, snowman, "Snowman")

	var water := ColorRect.new()
	water.color = WATER_COLOR
	water.position = Vector2(-64, GY * TILE + 40)
	water.size = Vector2((LEVEL_END + 2) * TILE, 6 * TILE)
	_add(root, root, water, "Water")

	var snow := CPUParticles2D.new()
	snow.amount = 900
	snow.lifetime = 7.0
	snow.preprocess = 7.0
	snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	snow.emission_rect_extents = Vector2(LEVEL_END * TILE / 2.0, 10)
	snow.position = Vector2(LEVEL_END * TILE / 2.0, -40)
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

	var blocks := _add(root, root, Node2D.new(), "IceBlocks")
	var block_index := 0
	for w: Array in ICE_WALLS:
		for r in range(w[1], w[2] + 1):
			var block := StaticBody2D.new()
			block.set_script(load(ICE_BLOCK_SCRIPT))
			block.position = Vector2(int(w[0]) * TILE, r * TILE)
			block.set(&"chain", w[3])
			block_index += 1
			_add(root, blocks, block, "IceBlock%d" % block_index)

	var slide := Area2D.new()
	slide.set_script(load(SLIDE_SCRIPT))
	slide.position = Vector2(SLIDE[0] * TILE, (GY - 9) * TILE)
	slide.set(&"size", Vector2((SLIDE[1] - SLIDE[0] + 1) * TILE, 10 * TILE))
	_add(root, root, slide, "IceSlide")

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
	for arc: Array in STAR_ARCS:
		for pos in _arc(arc):
			var star := StarScene.instantiate()
			star.position = pos
			_add(root, pickups, star, "Star%d" % star_index)
			star_index += 1
	for t: Array in TRAPPED_STARS:
		var star := StarScene.instantiate()
		star.position = Vector2(int(t[0]) * TILE + TILE / 2.0, int(t[1]) * TILE + TILE / 2.0)
		_add(root, pickups, star, "Star%d" % star_index)
		star_index += 1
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
		var m := Marker2D.new()
		m.position = _feet(RAPTORS[i][0], RAPTORS[i][1])
		_add(root, markers, m, "Raptor%d" % (i + 1))
	for i in PTERODACTYLS.size():
		var m := Marker2D.new()
		m.position = Vector2(PTERODACTYLS[i][0] * TILE + TILE / 2.0, PTERODACTYLS[i][1] * TILE)
		_add(root, markers, m, "Pterodactyl%d" % (i + 1))

	PowerProps.apply(root)
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err == OK:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
		err = ResourceSaver.save(packed, OUT)
	print("saved %s (%s): %d stars + %d big stars (max %d), %d ice blocks, %d bolts" % [OUT,
			error_string(err), star_index, BIG_STARS.size(), star_index + 5 * BIG_STARS.size(),
			block_index, BOLTS.size()])
	root.free()
	quit(0 if err == OK else 1)


## The igloo (landmark of act 1, secret 1): a snow dome with ice bricks and a
## dark round door. Origin at the ground, centre.
func _igloo() -> Node2D:
	var node := Node2D.new()
	node.add_child(_poly(_half_disc(Vector2.ZERO, 112.0, 96.0), Color("#eaf6ff")))
	node.add_child(_poly(_half_disc(Vector2(-30, 0), 36.0, 52.0), Color("#3a5f80")))
	for row in 3:
		var y := -26.0 - row * 26.0
		var half := 112.0 * sqrt(maxf(1.0 - (y / 96.0) * (y / 96.0), 0.0))
		var line := Line2D.new()
		line.points = PackedVector2Array([Vector2(-half, y), Vector2(half, y)])
		line.width = 3.0
		line.default_color = Color("#a9d2ee")
		node.add_child(line)
	return node


## The giant snowman (landmark of act 2): three snowballs, coal eyes, a
## carrot nose and a red scarf. Origin at the ground, centre.
func _snowman() -> Node2D:
	var node := Node2D.new()
	var white := Color("#f4fbff")
	node.add_child(_poly(_disc(Vector2(0, -90), 90.0), white))
	node.add_child(_poly(_disc(Vector2(0, -232), 68.0), white))
	node.add_child(_poly(_disc(Vector2(0, -340), 50.0), white))
	node.add_child(_poly(PackedVector2Array([Vector2(-56, -292), Vector2(56, -292), Vector2(60, -272),
			Vector2(-60, -272)]), Color("#e8443a")))
	node.add_child(_poly(PackedVector2Array([Vector2(30, -292), Vector2(52, -292), Vector2(62, -220),
			Vector2(40, -222)]), Color("#e8443a")))
	for x in [-18.0, 18.0]:
		node.add_child(_poly(_disc(Vector2(x, -352), 7.0), Color("#2b2b33")))
	node.add_child(_poly(PackedVector2Array([Vector2(-4, -342), Vector2(4, -334), Vector2(48, -332)]),
			Color("#ff9a2e")))
	for y in [-210.0, -240.0, -120.0, -80.0]:
		node.add_child(_poly(_disc(Vector2(0, y), 7.0), Color("#2b2b33")))
	# Stick arms waving hello.
	for side in [-1.0, 1.0]:
		var arm := Line2D.new()
		arm.points = PackedVector2Array([Vector2(side * 60, -240), Vector2(side * 130, -300),
				Vector2(side * 150, -330)])
		arm.width = 8.0
		arm.default_color = Color("#7a4a26")
		node.add_child(arm)
	return node


## The aurora (landmark of act 3): soft green and violet curtains in the sky
## over the slide.
func _aurora() -> Node2D:
	var node := Node2D.new()
	var bands := [[Color(0.3, 1.0, 0.6, 0.45), 40.0, 170.0], [Color(0.75, 0.4, 1.0, 0.4), 130.0, 120.0],
			[Color(0.3, 0.95, 0.9, 0.35), 220.0, 100.0]]
	var x0 := 132.0 * TILE
	var x1 := 205.0 * TILE
	for b: Array in bands:
		var top := PackedVector2Array()
		var bottom := PackedVector2Array()
		var steps := 48
		for i in steps + 1:
			var x := lerpf(x0, x1, float(i) / steps)
			var y := float(b[1]) + sin(x / 300.0 + float(b[1])) * 40.0
			top.append(Vector2(x, y))
			bottom.append(Vector2(x, y + float(b[2]) * (0.6 + 0.4 * sin(x / 170.0))))
		bottom.reverse()
		top.append_array(bottom)
		node.add_child(_poly(top, b[0]))
	return node


func _poly(points: PackedVector2Array, color: Color) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = points
	p.color = color
	p.antialiased = true
	return p


func _disc(centre: Vector2, radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 32:
		pts.append(centre + Vector2.from_angle(TAU * i / 32.0) * radius)
	return pts


## Upper half of an ellipse standing on y = centre.y.
func _half_disc(centre: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 25:
		var a := PI + PI * i / 24.0
		pts.append(centre + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _add(root: Node, parent: Node, node: Node, node_name: String) -> Node:
	node.name = node_name
	parent.add_child(node)
	node.owner = root
	# Drawn landmarks are built with their parts: save those too.
	# (Instanced scenes keep their own children: only unowned parts.)
	for child in node.find_children("*", "", true, false):
		if child.owner == null:
			child.owner = root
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
