extends SceneTree
## Builds scenes/levels/volcan_2_1.tscn (world 1, level 1) from the layout below.
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/build_volcan_2_1.gd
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
const TILESET := "res://assets/sprites/tiles/volcano/volcano_tileset.tres"

const OUT := "res://scenes/levels/volcan_2_1.tscn"
const DIR := "res://assets/sprites/tiles/jungle/"
const GEYSER_SCRIPT := "res://scripts/hazards/geyser.gd"
const NEXT_LEVEL := "res://scenes/levels/banquise_3_1.tscn"
const LAVA_COLOR := Color("#ff5a1f")
## Green jungle raptors become orange-red lava raptors here.
const RAPTOR_HUE_SHIFT := 0.72
const LAVA_SHADER := "res://scripts/fx/lava.gdshader"
const WARM := Color(1.0, 0.72, 0.6)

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
	[0, 16, GY],      # A: gentle start
	[20, 31, GY],     # B: after a 3-tile lava gap
	[34, 48, GY],     # C: bush (only a 2-tile gap after the raptor)
	[51, 60, GY - 1], # D: step up, checkpoint 1
	[64, 78, GY],     # E: geyser, platforms
	[82, 95, GY],     # F: raptors
	[99, 106, GY],    # G: geyser island, solid ground on both sides (no trap behind it)
	[107, 124, GY - 1], # H: checkpoint 2, bush
	# Second half (added after the review: the level was too short).
	[128, 140, GY],   # J: a raptor and a bolt
	[143, 150, GY - 1], # K: step up, checkpoint, high platform
	[153, 164, GY],   # L: geyser to the high stars
	[167, 180, GY],   # M: two raptors, stone steps
	[184, 213, GY],   # N: Ankylosaure arena (one screen), finish flag
]
const PLATFORMS: Array = [
	[24, 26, GY - 2],
	[56, 58, GY - 3],
	[70, 72, GY - 4],
	[88, 90, GY - 2],
	[114, 116, GY - 3],
	[147, 149, GY - 4],
	[156, 159, GY - 5],
]
const BRIDGES: Array = []
const STONES: Array = [
	[40, GY - 1], [41, GY - 2], [42, GY - 2], [43, GY - 1],
	[173, GY - 1], [174, GY - 2], [175, GY - 1],
]

const SPAWN_COL := 3
## A flag every ~30 columns: a fall never costs more than a few seconds.
const CHECKPOINT_COLS: Array = [[22, GY], [54, GY - 1], [94, GY], [110, GY - 1], [144, GY - 1], [169, GY]]
const FINISH_COL := 210
const ARENA_COL := 184
const ARENA_TILES := 30
const ARENA_SCRIPT := "res://scripts/level/boss_arena.gd"
const BOSS_SCENE := "res://scenes/enemies/ankylosaure_boss.tscn"
const BUSH_SCALE := 1.3
const BUSH_COLS: Array = [[37, GY], [85, GY], [120, GY - 1]]
## Geysers (trampolines): [column, surface row]. All gaps stay jumpable
## without them; geysers only give access to high stars.
const GEYSER_COLS: Array = [[67, GY], [101, GY], [156, GY]]

const STAR_ARCS: Array = [
	[8.0, GY, 5, 5.0, 40.0],
	[18.0, GY, 3, 3.0, 150.0],
	[25.0, GY - 2, 3, 2.4, 30.0],
	[32.5, GY, 3, 3.0, 150.0],
	[49.0, GY, 3, 3.0, 150.0],
	[57.0, GY - 3, 3, 2.4, 30.0],
	[71.0, GY - 4, 3, 2.4, 30.0],
	[67.0, GY, 3, 1.0, 330.0],
	[80.0, GY, 3, 3.0, 150.0],
	[97.0, GY, 3, 3.0, 150.0],
	[101.0, GY, 3, 1.0, 330.0],
	[105.5, GY, 3, 3.0, 150.0],
	[115.0, GY - 3, 3, 2.4, 30.0],
	[126.0, GY, 3, 3.0, 150.0],
	[134.0, GY, 3, 3.0, 40.0],
	[141.5, GY, 3, 2.4, 150.0],
	[148.0, GY - 4, 3, 2.4, 30.0],
	[152.0, GY, 3, 3.0, 150.0],
	[157.5, GY - 5, 4, 3.0, 30.0],
	[165.5, GY, 3, 2.4, 150.0],
	[174.0, GY - 2, 3, 2.4, 40.0],
	[182.0, GY, 3, 3.0, 150.0],
	[191.0, GY, 5, 5.0, 40.0],
]
const BOLTS: Array = [
	[12, GY, 60], [30, GY, 60], [72, GY - 4, 60], [89, GY - 2, 60], [116, GY - 3, 60],
	[137, GY, 60], [158, GY - 5, 60],
]
const RAPTORS: Array = [[27, GY], [75, GY], [112, GY - 1], [171, GY], [189, GY]]
## Sausage dogs: bark, dash a little, then pant (easy to stomp).
const SAUSAGE_DOGS: Array = [[44, GY], [90, GY], [136, GY], [178, GY]]
const PTERODACTYLS: Array = [[46, GY - 7], [93, GY - 7], [118, GY - 8], [131, GY - 7]]
## Decorations: [texture name, column (float), surface row, flip].
const DECOR: Array = [
	["rock", 2.0, GY, false], ["dino_bones", 9.0, GY, false], ["rock", 14.0, GY, true],
	["rock", 22.0, GY, false], ["dino_bones", 29.0, GY, true], ["rock", 35.5, GY, false],
	["rock", 45.0, GY, true], ["dino_bones", 53.0, GY - 1, false], ["rock", 62.0, GY - 1, true],
	["rock", 76.0, GY, false], ["dino_bones", 84.0, GY, true], ["rock", 93.0, GY, false],
	["rock", 109.0, GY - 1, true], ["dino_bones", 122.0, GY - 1, false], ["rock", 130.0, GY, false],
	["dino_bones", 138.0, GY, true], ["rock", 146.0, GY - 1, false], ["dino_bones", 160.0, GY, false],
	["rock", 169.0, GY, true], ["dino_bones", 186.0, GY, true], ["rock", 194.0, GY, false],
	["rock", 203.0, GY, false],
]
const BACKGROUNDS: Array = [["bg_1_sky", 0.1], ["bg_2_hills", 0.35], ["bg_3_spires", 0.6]]
const BG_DIR := "res://assets/sprites/tiles/volcano/painted/"


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	var StarScene: PackedScene = load(STAR_SCENE)
	var BoltScene: PackedScene = load(BOLT_SCENE)
	var root := Node2D.new()
	root.name = "Volcan_2_1"
	root.set_script(load(LEVEL_SCRIPT))
	root.set(&"level_id", "volcan")
	root.set(&"music", &"volcano_loop")
	root.set(&"raptor_hue_shift", RAPTOR_HUE_SHIFT)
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

	decor.modulate = WARM
	var lava := ColorRect.new()
	lava.color = LAVA_COLOR
	lava.position = Vector2(-64, GY * TILE + 40)
	lava.size = Vector2(216 * TILE, 6 * TILE)
	var lava_material := ShaderMaterial.new()
	lava_material.shader = load(LAVA_SHADER)
	lava_material.set_shader_parameter(&"rect_size", lava.size)
	lava.material = lava_material
	_add(root, root, lava, "Lava")
	var embers := CPUParticles2D.new()
	embers.amount = 220
	embers.lifetime = 3.0
	embers.preprocess = 3.0
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(108 * TILE, 20)
	embers.position = Vector2(108 * TILE, GY * TILE + 40)
	embers.direction = Vector2.UP
	embers.spread = 25.0
	embers.initial_velocity_min = 80.0
	embers.initial_velocity_max = 260.0
	embers.gravity = Vector2(0, -40)
	embers.scale_amount_min = 3.0
	embers.scale_amount_max = 6.0
	embers.color = Color("#ffb347")
	_add(root, root, embers, "Embers")

	var ground := TileMapLayer.new()
	ground.tile_set = load(TILESET)
	_paint(ground)
	ground.self_modulate = WARM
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
		bush.scale = Vector2(BUSH_SCALE, BUSH_SCALE)
		bush.add_to_group(&"hazards", true)
		_add(root, hazards, bush, "SpikyBush%d" % (i + 1))

	for i in GEYSER_COLS.size():
		var geyser := Area2D.new()
		geyser.set_script(load(GEYSER_SCRIPT))
		geyser.position = _feet(GEYSER_COLS[i][0], GEYSER_COLS[i][1])
		_add(root, hazards, geyser, "Geyser%d" % (i + 1))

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
	for i in RAPTORS.size():
		var m := Marker2D.new()
		m.position = _feet(RAPTORS[i][0], RAPTORS[i][1])
		_add(root, markers, m, "Raptor%d" % (i + 1))
	for i in SAUSAGE_DOGS.size():
		var m := Marker2D.new()
		m.position = _feet(SAUSAGE_DOGS[i][0], SAUSAGE_DOGS[i][1])
		_add(root, markers, m, "SausageDog%d" % (i + 1))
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
