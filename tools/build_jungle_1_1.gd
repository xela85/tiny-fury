extends SceneTree
## Builds scenes/levels/jungle_1_1.tscn (world 1, level 1) from the layout below.
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/build_jungle_1_1.gd
## Re-run after editing the layout; the scene file is fully regenerated.
##
## Units: tile columns / rows of 64 px. The main ground surface is row GY
## (feet at y = GY * 64 + GRASS_TOP). Jump budget of the heroine: ~3.4 tiles
## high and ~5.8 tiles long, so every gap is <= 3 tiles and every step up
## is <= 2 tiles, with a wide safety margin for a 6-year-old.

## Gameplay scripts use the Fx autoload, which only exists once the tree is
## running: they are loaded in _build() (deferred), not preloaded.
const PowerProps := preload("res://tools/power_props.gd")
const LEVEL_SCRIPT := "res://scripts/level/level.gd"
const CHECKPOINT_SCRIPT := "res://scripts/level/checkpoint.gd"
const FINISH_SCRIPT := "res://scripts/level/finish_flag.gd"
const SPIKY_BUSH_SCRIPT := "res://scripts/hazards/spiky_bush.gd"
const STAR_SCENE := "res://scenes/pickups/star.tscn"
const BOLT_SCENE := "res://scenes/pickups/bolt.tscn"
const TILESET := "res://assets/sprites/tiles/jungle/jungle_tileset.tres"

const OUT := "res://scenes/levels/jungle_1_1.tscn"
const DIR := "res://assets/sprites/tiles/jungle/"

const TILE := 64
## Main ground row and the deepest dirt row (the level is 16 rows = 1024 px
## tall, a bit less than the screen: the camera never scrolls vertically and
## the ground sits in the lower quarter of the screen).
const GY := 12
const BOTTOM := 15
## Collision top of grass tiles inside the tile (see build_jungle_tileset.gd).
const GRASS_TOP := 6

const GRASS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
const DIRT := [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]
const STONE := Vector2i(3, 0)
const BRIDGE := Vector2i(3, 1)
const THIN := [Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)]

## Layout: 4 acts around the signature mechanic, the swinging VINES
## (docs/LEVEL_DESIGN.md): Ki 0-62 (meet the vine over safe ground), Sho 63-130
## (vines over 5-tile pits, two in a row), Ten 131-200 (a big vine up to the
## canopy, then a chain of vines back down), Ketsu 200-229 (victory lap),
## then the T-Rex arena 230-259. Pits wider than 3 tiles always have a vine
## (see VINES); the layout test skips those columns.
## Ground pieces: [first column, last column, surface row].
const GROUND: Array = [
	[0, 20, GY],       # Ki: gentle start, first raptor alone
	[23, 44, GY],      # Ki: first vine over safe ground
	[48, 72, GY],      # Ki/Sho: bush, raptor, checkpoint
	[78, 92, GY],      # Sho: after the first vine pit; hidden cellar at 82-87
	[98, 106, GY],     # Sho: after the second vine pit
	[112, 114, GY - 1], # Sho: little island between two vines
	[120, 140, GY],    # Sho/Ten: rest, checkpoint, the big vine
	[145, 160, GY - 3], # Ten: the canopy (only reached with the big vine)
	[168, 171, GY],    # Ten: island in the vine chain (pit 172-174 = 3 tiles: jumpable without the vine, #91)
	[175, 259, GY],    # Ten/Ketsu: rest, victory lap, T-Rex arena (230-259)
]
## Hidden cellar (secret 2): [first column, last column, floor row]. Its two
## rows are dug out of the ground and covered by fake ground (a Foreground
## layer without collision): she drops in, finds a big star, hops out (2 rows).
const CELLAR: Array = [82, 87, GY + 2]
## Thin one-way platforms: [first column, last column, row].
const PLATFORMS: Array = [
	[13, 15, GY - 2],
	[50, 52, GY - 2],
	[124, 126, GY - 2],
	[150, 152, GY - 5], # canopy look-out, above the canopy floor
	[186, 188, GY - 2],
]
const BRIDGES: Array = []
## Stone blocks: [column, top row] (stacked down to the ground).
const STONES: Array = [
	[100, GY - 1], [101, GY - 2], [102, GY - 2], [103, GY - 1],
]
## Swinging vines: [hook column (float), hook row, length px, phase 0..1].
const VINES: Array = [
	[33.5, GY - 7, 224.0, 0.0],   # Ki: over safe ground
	[75.0, GY - 7, 224.0, 0.25],  # Sho: pit 73-77
	[95.0, GY - 7, 224.0, 0.5],   # Sho: pit 93-97
	[109.0, GY - 7, 224.0, 0.0],  # Sho: two in a row
	[117.0, GY - 7, 224.0, 0.5],
	[142.5, GY - 9, 288.0, 0.25], # Ten: the big vine up to the canopy
	[164.0, GY - 8, 224.0, 0.0],  # Ten: chain back down
	[173.0, GY - 7, 224.0, 0.5],
	[210.5, GY - 7, 224.0, 0.0],  # Ketsu: victory lap, over safe ground
]

const SPAWN_COL := 3
## A flag at the start of each act and before each new idea (<= 25 columns).
const CHECKPOINT_COLS: Array = [[18, GY], [25, GY], [49, GY], [70, GY], [79, GY], [100, GY],
		[121, GY], [137, GY], [147, GY - 3], [169, GY], [178, GY], [200, GY], [222, GY]]
## The finish flag is locked (hidden) until the T-Rex boss is calm.
const FINISH_COL := 256
## Boss arena (issue #14): left edge column and width in tiles (one screen).
const ARENA_COL := 230
const ARENA_TILES := 30
const ARENA_SCRIPT := "res://scripts/level/boss_arena.gd"
const VINE_SCRIPT := "res://scripts/level/vine.gd"
const SECRET_SCRIPT := "res://scripts/level/secret_area.gd"
const SIGN_SCRIPT := "res://scripts/level/hint_sign.gd"
## Spiky bushes are drawn a bit bigger than default so they are easy to spot.
const BUSH_SCALE := 1.3
const BUSH_COLS: Array = [[40, GY], [56, GY], [194, GY]]
## Wordless hint signs: [column, surface row, button, arrow].
const SIGNS: Array = [
	[6, GY, "A", "up"], [29, GY, "A", "upright"], [53, GY, "X", "right"], [138, GY, "A", "upright"],
]

## Star arcs: [centre column (float), surface row under the arc, count,
## width in tiles, height in px].
const STAR_ARCS: Array = [
	[9.0, GY, 3, 4.0, 40.0],      # first steps
	[14.0, GY - 2, 3, 2.4, 30.0], # first platform
	[21.5, GY, 3, 2.0, 150.0],    # over gap 1
	[33.5, GY - 2, 5, 5.0, 60.0], # along the first vine's swing
	[46.0, GY, 3, 3.0, 150.0],    # over gap 2
	[75.0, GY - 2, 3, 3.0, 60.0], # vine pit 1
	[95.0, GY - 2, 3, 3.0, 60.0], # vine pit 2
	[113.0, GY - 3, 3, 6.0, 80.0], # two vines in a row
	[148.0, GY - 3, 4, 4.0, 40.0], # canopy floor
	[164.0, GY - 2, 3, 3.0, 60.0], # chain down
	[185.0, GY, 3, 4.0, 40.0],    # rest
	[210.5, GY - 2, 4, 5.0, 60.0], # victory-lap vine
	[218.0, GY, 3, 6.0, 30.0],    # sprint to the arena
]
## Big stars (worth 5), one per secret: [x column (float), y row (float)].
const BIG_STARS: Array = [
	[35.5, GY - 5.5], # secret 1: high above the first vine (star trail leads up)
	[85.0, GY + 1.0], # secret 2: hidden cellar under the fake ground
	[146.0, GY - 4.0], # secret 3: behind the canopy leaves
]
## Bolts: [column, surface row, height above the ground in px].
const BOLTS: Array = [
	[12, GY, 60], [60, GY, 60], [102, GY, 60], [151, GY - 5, 60], [196, GY, 60],
]
## Enemy markers. Raptors: [column, surface row] (marker on the ground, at
## their feet). Pterodactyls: [column, row] (marker at the centre of flight).
## First raptor alone on flat ground, walking towards her.
const RAPTORS: Array = [[16, GY], [64, GY], [80, GY], [126, GY], [182, GY], [192, GY], [238, GY]]
## All fly 7 rows up: a jump from the ground or a raptor stomp bounce never
## bumps into them. None near a vine.
const PTERODACTYLS: Array = [[60, GY - 7], [186, GY - 8], [236, GY - 7]]
## Decorations: [texture name, column (float), surface row, flip].
const DECOR: Array = [
	["flower_pink", 1.5, GY, false], ["bush", 5.0, GY, false], ["flower_yellow", 11.0, GY, false],
	["rock", 17.5, GY, false], ["flower_yellow", 24.0, GY, true], ["dino_bones", 27.0, GY, false],
	["flower_pink", 38.5, GY, false], ["rock", 42.0, GY, true], ["bush", 49.5, GY, true],
	["flower_yellow", 66.0, GY, false], ["flower_pink", 80.0, GY, true], ["rock", 99.0, GY, false],
	["dino_bones", 104.0, GY, true], ["flower_yellow", 122.0, GY, false], ["bush", 134.0, GY, true],
	["flower_pink", 152.0, GY - 3, false], ["flower_yellow", 158.0, GY - 3, true], ["rock", 169.0, GY, false],
	["flower_yellow", 180.0, GY, false], ["dino_bones", 198.0, GY, true], ["bush", 205.0, GY, false],
	["flower_pink", 214.0, GY, true], ["rock", 226.0, GY, false], ["flower_yellow", 233.0, GY, false],
	["flower_pink", 243.0, GY, true], ["bush", 246.5, GY, false], ["flower_yellow", 249.0, GY, true],
	["rock", 250.5, GY, false], ["dino_bones", 253.0, GY, true], ["flower_pink", 258.0, GY, false],
]
## Leaves that hide secret 3 (big bushes in front): [column (float), surface row].
const CANOPY_COVER: Array = [[145.6, GY - 3], [146.6, GY - 3]]
## AI-painted layers (assets/ai/background, 2084x960), scaled to 1080 px high.
const BACKGROUNDS: Array = [
	["bg_1_sky", 0.1, "res://assets/ai/background/jungle_far.jpg"],
	["bg_2_hills", 0.35, "res://assets/ai/background/jungle_mid.jpg"],
	["bg_3_palms", 0.6, "res://assets/ai/background/jungle_near.png"],
]
const BG_SCALE := 1080.0 / 960.0


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	var StarScene: PackedScene = load(STAR_SCENE)
	var BoltScene: PackedScene = load(BOLT_SCENE)
	var root := Node2D.new()
	root.name = "Jungle_1_1"
	root.set_script(load(LEVEL_SCRIPT))
	root.set(&"level_id", "jungle")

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
		# Bottom of the picture on the bottom of the level.
		sprite.position = Vector2(0, (BOTTOM + 1) * TILE - 1080)
		_add(root, parallax, sprite, "Sprite2D")

	var decor := _add(root, root, Node2D.new(), "Decor")
	for i in DECOR.size():
		var d: Array = DECOR[i]
		var sprite := Sprite2D.new()
		sprite.texture = load(_decor_path(d[0]))
		sprite.centered = false
		sprite.offset = Vector2(-sprite.texture.get_width() / 2.0, -sprite.texture.get_height())
		# Tucked a few px behind the grass so it looks planted.
		sprite.position = Vector2(float(d[1]) * TILE + TILE / 2.0, _feet_y(d[2]) + 10)
		sprite.flip_h = d[3]
		_add(root, decor, sprite, "%s%d" % [String(d[0]).to_pascal_case(), i])

	var ground := TileMapLayer.new()
	ground.tile_set = load(TILESET)
	_paint(ground)
	_add(root, root, ground, "Ground")

	# Fake ground over the hidden cellar: drawn in front, no collision.
	var cover := TileMapLayer.new()
	cover.tile_set = ground.tile_set
	cover.collision_enabled = false
	cover.z_index = 5
	for c in range(CELLAR[0], CELLAR[1] + 1):
		var side := 0 if c == CELLAR[0] else (2 if c == CELLAR[1] else 1)
		cover.set_cell(Vector2i(c, GY), 0, GRASS[side])
		for r in range(GY + 1, CELLAR[2]):
			cover.set_cell(Vector2i(c, r), 0, DIRT[side])
	_add(root, root, cover, "Foreground")

	var vines := _add(root, root, Node2D.new(), "Vines")
	for i in VINES.size():
		var v: Array = VINES[i]
		var vine := Node2D.new()
		vine.set_script(load(VINE_SCRIPT))
		vine.position = Vector2(float(v[0]) * TILE + TILE / 2.0, int(v[1]) * TILE)
		vine.set(&"length", float(v[2]))
		vine.set(&"phase", float(v[3]))
		_add(root, vines, vine, "Vine%d" % (i + 1))

	var signs := _add(root, root, Node2D.new(), "Signs")
	for i in SIGNS.size():
		var sg: Array = SIGNS[i]
		var sign_node := Node2D.new()
		sign_node.set_script(load(SIGN_SCRIPT))
		sign_node.position = _feet(sg[0], sg[1])
		sign_node.set(&"button", sg[2])
		sign_node.set(&"arrow", sg[3])
		_add(root, signs, sign_node, "HintSign%d" % (i + 1))

	var leaves := _add(root, root, Node2D.new(), "CanopyCover")
	leaves.z_index = 5
	for i in CANOPY_COVER.size():
		var sprite := Sprite2D.new()
		sprite.texture = load(_decor_path("bush"))
		sprite.scale = Vector2(2.2, 2.2)
		sprite.position = Vector2(float(CANOPY_COVER[i][0]) * TILE + TILE / 2.0, _feet_y(CANOPY_COVER[i][1]) + 10)
		sprite.offset = Vector2(0, -sprite.texture.get_height() / 2.0)
		_add(root, leaves, sprite, "Leaves%d" % (i + 1))

	var secrets := _add(root, root, Node2D.new(), "Secrets")
	var cellar_zone := Area2D.new()
	cellar_zone.set_script(load(SECRET_SCRIPT))
	cellar_zone.position = Vector2(CELLAR[0] * TILE, GY * TILE)
	cellar_zone.set(&"size", Vector2((CELLAR[1] - CELLAR[0] + 1) * TILE, (CELLAR[2] - GY) * TILE))
	_add(root, secrets, cellar_zone, "Cellar")
	cellar_zone.set(&"cover_path", cellar_zone.get_path_to(cover))
	var canopy_zone := Area2D.new()
	canopy_zone.set_script(load(SECRET_SCRIPT))
	canopy_zone.position = Vector2(145 * TILE, (GY - 6) * TILE)
	canopy_zone.set(&"size", Vector2(3 * TILE, 3 * TILE))
	_add(root, secrets, canopy_zone, "CanopyLeaves")
	canopy_zone.set(&"cover_path", canopy_zone.get_path_to(leaves))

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
	_add(root, root, arena, "BossArena")

	var hazards := _add(root, root, Node2D.new(), "Hazards")
	for i in BUSH_COLS.size():
		var bush := Area2D.new()
		bush.set_script(load(SPIKY_BUSH_SCRIPT))
		bush.position = _feet(BUSH_COLS[i][0], BUSH_COLS[i][1])
		bush.scale = Vector2(BUSH_SCALE, BUSH_SCALE)
		bush.add_to_group(&"hazards", true)
		_add(root, hazards, bush, "SpikyBush%d" % (i + 1))

	var pickups := _add(root, root, Node2D.new(), "Pickups")
	var star_index := 0
	for arc: Array in STAR_ARCS:
		for pos in _arc(arc):
			var star := StarScene.instantiate()
			star.position = pos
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
	print("saved %s (%s): %d stars + %d big stars (max %d), %d bolts" % [OUT, error_string(err),
			star_index, BIG_STARS.size(), star_index + 5 * BIG_STARS.size(), BOLTS.size()])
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
			layer.set_cell(Vector2i(c, top), 0, GRASS[side])
			for r in range(top + 1, BOTTOM + 1):
				layer.set_cell(Vector2i(c, r), 0, DIRT[side])
	for p: Array in PLATFORMS:
		for c in range(p[0], p[1] + 1):
			var side := 0 if c == p[0] else (2 if c == p[1] else 1)
			layer.set_cell(Vector2i(c, p[2]), 0, THIN[side])
	for b: Array in BRIDGES:
		for c in range(b[0], b[1] + 1):
			layer.set_cell(Vector2i(c, b[2]), 0, BRIDGE)
	for s: Array in STONES:
		for r in range(s[1], GY):
			layer.set_cell(Vector2i(s[0], r), 0, STONE)
	for c in range(CELLAR[0], CELLAR[1] + 1):
		for r in range(GY, CELLAR[2]):
			layer.erase_cell(Vector2i(c, r))
		layer.set_cell(Vector2i(c, CELLAR[2]), 0, GRASS[1])


## Painted decor (PR 37) when it exists, else the SVG.
static func _decor_path(decor_name: String) -> String:
	var painted := DIR + "painted/%s.png" % decor_name
	return painted if ResourceLoader.exists(painted) else DIR + "decor/%s.svg" % decor_name
