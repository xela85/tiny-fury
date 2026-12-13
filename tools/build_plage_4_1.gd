extends SceneTree
## Builds scenes/levels/plage_4_1.tscn (world 4, level 1: the beach) from the layout below.
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/build_plage_4_1.gd
## Re-run after editing the layout; the scene file is fully regenerated.
##
## Units: tile columns / rows of 64 px. The main ground surface is row GY
## (feet at y = GY * 64 + GRASS_TOP). Jump budget of the heroine: ~3.4 tiles
## high and ~5.8 tiles long, so every gap is <= 3 tiles and every step up
## is <= 2 tiles, with a wide safety margin for a 6-year-old.

## Gameplay scripts use the Fx autoload, which only exists once the tree is
## running: they are loaded in _build() (deferred), not preloaded.
const LEVEL_SCRIPT := "res://scripts/level/level.gd"
const CHECKPOINT_SCRIPT := "res://scripts/level/checkpoint.gd"
const FINISH_SCRIPT := "res://scripts/level/finish_flag.gd"
const SPIKY_BUSH_SCRIPT := "res://scripts/hazards/spiky_bush.gd"
const STAR_SCENE := "res://scenes/pickups/star.tscn"
const BOLT_SCENE := "res://scenes/pickups/bolt.tscn"
const TILESET := "res://assets/sprites/tiles/beach/beach_tileset.tres"

const OUT := "res://scenes/levels/plage_4_1.tscn"
const DIR := "res://assets/sprites/tiles/jungle/"
const SHELL_SCRIPT := "res://scripts/hazards/bouncy_shell.gd"
const NEXT_LEVEL := "res://scenes/levels/nuages_5_1.tscn"
const SEA_COLOR := Color("#3fb6d8")
const SEA_SHADER := "res://scripts/fx/sea.gdshader"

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

## Ground pieces: [first column, last column, surface row].
const GROUND: Array = [
	[0, 22, GY],        # A: long sandy start, sandcastle
	[23, 30, GY - 1],   # B: dune up (no gap)
	[31, 38, GY - 2],   # C: dune top, shell to the high platform
	[39, 46, GY - 1],   # D: dune down, checkpoint 1
	[49, 58, GY],       # E: after a 2-tile tide pool
	[61, 66, GY],       # F: stepping on the sand bar
	[67, 80, GY - 1],   # G: shell and rocks
	[83, 86, GY - 1],   # H: pier stones over the sea (2-tile gaps)
	[89, 92, GY - 1],
	[95, 98, GY - 1],
	[101, 112, GY],     # I: checkpoint, platform
	[113, 120, GY - 1],
	[121, 130, GY - 2], # J: high dune, second sandcastle
	[131, 140, GY - 1],
	[141, 146, GY],
	[150, 160, GY],     # K: after a 3-tile channel, shell
	[161, 168, GY - 1],
	[169, 183, GY],     # L: last crabs, runs into the arena
	[184, 213, GY],     # N: Crab King arena (one screen), finish flag
]
const PLATFORMS: Array = [
	[14, 16, GY - 3],
	[33, 35, GY - 5],
	[75, 77, GY - 5],
	[101, 103, GY - 3],
	[123, 125, GY - 5],
	[153, 156, GY - 4],
	[163, 165, GY - 4],
]
const BRIDGES: Array = []
const STONES: Array = [
	[8, GY - 1], [9, GY - 2], [10, GY - 1],
	[125, GY - 3], [126, GY - 4], [127, GY - 3],
]

const SPAWN_COL := 3
## A flag every ~30 columns: a fall never costs more than a few seconds.
const CHECKPOINT_COLS: Array = [[20, GY], [42, GY - 1], [70, GY - 1], [102, GY], [128, GY - 2], [158, GY]]
const FINISH_COL := 210
const ARENA_COL := 184
const ARENA_TILES := 30
const ARENA_SCRIPT := "res://scripts/level/boss_arena.gd"
const BOSS_SCENE := "res://scenes/enemies/bodybuilder_boss.tscn"
const BUSH_SCALE := 1.3
const BUSH_COLS: Array = [[18, GY], [26, GY - 1], [118, GY - 1], [138, GY - 1], [165, GY - 1]]
## Bouncy shells (trampolines): [column, surface row]. All gaps stay jumpable
## without them; shells only give access to high stars.
const SHELL_COLS: Array = [[36, GY - 2], [74, GY - 1], [107, GY], [124, GY - 2], [154, GY]]

const STAR_ARCS: Array = [
	[6.0, GY, 5, 5.0, 40.0],
	[19.0, GY, 3, 3.0, 150.0],
	[28.0, GY - 1, 3, 3.0, 150.0],
	[34.0, GY - 5, 3, 2.4, 30.0],
	[36.0, GY - 2, 3, 1.0, 330.0],
	[43.0, GY - 1, 3, 3.0, 150.0],
	[48.0, GY - 1, 3, 3.0, 150.0],
	[55.0, GY, 3, 3.0, 150.0],
	[60.0, GY - 1, 3, 3.0, 150.0],
	[64.0, GY, 3, 3.0, 150.0],
	[76.0, GY - 5, 3, 2.4, 30.0],
	[74.0, GY - 1, 3, 1.0, 330.0],
	[81.5, GY - 1, 3, 2.4, 150.0],
	[87.5, GY - 1, 3, 2.4, 150.0],
	[93.5, GY - 1, 3, 2.4, 150.0],
	[102.0, GY - 3, 3, 2.4, 30.0],
	[108.0, GY, 3, 3.0, 150.0],
	[117.0, GY - 1, 3, 3.0, 150.0],
	[124.0, GY - 5, 3, 2.4, 30.0],
	[135.0, GY - 1, 3, 3.0, 150.0],
	[147.5, GY, 3, 3.0, 150.0],
	[154.5, GY - 4, 4, 3.0, 30.0],
	[164.0, GY - 4, 3, 2.4, 30.0],
	[174.0, GY, 3, 3.0, 150.0],
	[181.0, GY, 3, 3.0, 150.0],
]
const BOLTS: Array = [
	[12, GY, 60], [26, GY - 1, 60], [34, GY - 5, 60], [76, GY - 5, 60], [102, GY - 3, 60],
	[124, GY - 5, 60], [155, GY - 4, 60],
]
const CRABS: Array = [[29, GY - 1], [40, GY - 1], [56, GY], [78, GY - 1], [110, GY], [134, GY - 1], [157, GY], [172, GY], [178, GY]]
const PTERODACTYLS: Array = [[62, GY - 7], [116, GY - 8], [145, GY - 7]]
## Friendly bodybuilders: walk, then stop to flex (easy to stomp).
const BODYBUILDERS: Array = [[52, GY], [115, GY - 1], [143, GY], [162, GY - 1]]
## Decorations: [texture name, column (float), surface row, flip].
const DECOR: Array = [
	["rock", 2.0, GY, false], ["bush", 5.0, GY, false], ["rock", 13.0, GY, true],
	["bush", 21.0, GY, false], ["rock", 25.0, GY - 1, true], ["bush", 32.0, GY - 2, false],
	["rock", 42.0, GY - 1, true], ["bush", 51.0, GY, false], ["rock", 64.0, GY, true],
	["bush", 70.0, GY - 1, false], ["rock", 79.0, GY - 1, true], ["bush", 85.0, GY - 1, false],
	["rock", 96.0, GY - 1, true], ["bush", 106.0, GY, false], ["rock", 114.0, GY - 1, false],
	["bush", 122.0, GY - 2, false], ["rock", 129.0, GY - 2, true], ["bush", 136.0, GY - 1, true],
	["rock", 144.0, GY, false], ["bush", 152.0, GY, false], ["rock", 163.0, GY - 1, true],
	["bush", 172.0, GY, true], ["rock", 181.0, GY, false],
	["bush", 196.0, GY, false], ["rock", 203.0, GY, true],
]
const BACKGROUNDS: Array = [["bg_1_sky", 0.1], ["bg_2_islands", 0.35]]
const BG_DIR := "res://assets/sprites/tiles/beach/painted/"


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	var StarScene: PackedScene = load(STAR_SCENE)
	var BoltScene: PackedScene = load(BOLT_SCENE)
	var root := Node2D.new()
	root.name = "Plage_4_1"
	root.set_script(load(LEVEL_SCRIPT))
	root.set(&"level_id", "plage")
	root.set(&"music", &"beach_loop")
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

	var sea := ColorRect.new()
	sea.color = SEA_COLOR
	sea.position = Vector2(-64, GY * TILE + 40)
	sea.size = Vector2(240 * TILE, 6 * TILE)
	var sea_material := ShaderMaterial.new()
	sea_material.shader = load(SEA_SHADER)
	sea_material.set_shader_parameter(&"rect_size", sea.size)
	sea.material = sea_material
	_add(root, root, sea, "Sea")
	var spray := CPUParticles2D.new()
	spray.amount = 120
	spray.lifetime = 2.0
	spray.preprocess = 2.0
	spray.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	spray.emission_rect_extents = Vector2(120 * TILE, 20)
	spray.position = Vector2(120 * TILE, GY * TILE + 40)
	spray.direction = Vector2.UP
	spray.spread = 25.0
	spray.initial_velocity_min = 60.0
	spray.initial_velocity_max = 180.0
	spray.gravity = Vector2(0, 200)
	spray.scale_amount_min = 3.0
	spray.scale_amount_max = 6.0
	spray.color = Color(1, 1, 1, 0.8)
	_add(root, root, spray, "Spray")

	var ground := TileMapLayer.new()
	ground.tile_set = load(TILESET)
	_paint(ground)
	_add(root, root, ground, "Ground")

	var arena := Node2D.new()
	arena.set_script(load(ARENA_SCRIPT))
	arena.position = Vector2(ARENA_COL * TILE, _feet_y(GY))
	arena.set(&"width", float(ARENA_TILES * TILE))
	arena.set(&"boss_scene", load(BOSS_SCENE))
	_add(root, root, arena, "BossArena")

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

	var hazards := _add(root, root, Node2D.new(), "Hazards")
	for i in BUSH_COLS.size():
		var bush := Area2D.new()
		bush.set_script(load(SPIKY_BUSH_SCRIPT))
		bush.position = _feet(BUSH_COLS[i][0], BUSH_COLS[i][1])
		bush.scale = Vector2(BUSH_SCALE, BUSH_SCALE)
		bush.add_to_group(&"hazards", true)
		_add(root, hazards, bush, "SpikyBush%d" % (i + 1))

	var shells := _add(root, root, Node2D.new(), "Shells")
	for i in SHELL_COLS.size():
		var shell := Area2D.new()
		shell.set_script(load(SHELL_SCRIPT))
		shell.position = _feet(SHELL_COLS[i][0], SHELL_COLS[i][1])
		_add(root, shells, shell, "Shell%d" % (i + 1))

	var pickups := _add(root, root, Node2D.new(), "Pickups")
	var star_index := 0
	for arc: Array in STAR_ARCS:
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
	for i in CRABS.size():
		var m := Marker2D.new()
		m.position = _feet(CRABS[i][0], CRABS[i][1])
		_add(root, markers, m, "Crab%d" % (i + 1))
	for i in BODYBUILDERS.size():
		var m := Marker2D.new()
		m.position = _feet(BODYBUILDERS[i][0], BODYBUILDERS[i][1])
		_add(root, markers, m, "Bodybuilder%d" % (i + 1))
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


## Painted decor (PR 37) when it exists, else the SVG.
static func _decor_path(decor_name: String) -> String:
	var painted := DIR + "painted/%s.png" % decor_name
	return painted if ResourceLoader.exists(painted) else DIR + "decor/%s.svg" % decor_name
