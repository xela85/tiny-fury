extends SceneTree
## Builds scenes/levels/nuages_5_1.tscn (world 5, level 1: the castle in the clouds).
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/build_nuages_5_1.gd
## Re-run after editing the layout; the scene file is fully regenerated.
##
## Units: tile columns / rows of 64 px; main surface row GY. Jump budget of the
## heroine: ~3.4 tiles high, ~5.8 tiles long. Every normal gap is <= 3 tiles;
## wider gaps are crossed on a MOVING CLOUD that starts flush with one side and
## ends flush with the other, and bouncy clouds (6 tiles high) reach bonus stars.
## Falling just puts her back on the last flag: nothing is ever lost.

const LEVEL_SCRIPT := "res://scripts/level/level.gd"
const CHECKPOINT_SCRIPT := "res://scripts/level/checkpoint.gd"
const FINISH_SCRIPT := "res://scripts/level/finish_flag.gd"
const BOUNCE_SCRIPT := "res://scripts/hazards/bounce_cloud.gd"
const MOVING_SCRIPT := "res://scripts/level/moving_cloud.gd"
const STAR_SCENE := "res://scenes/pickups/star.tscn"
const BOLT_SCENE := "res://scenes/pickups/bolt.tscn"
const TILESET := "res://assets/sprites/tiles/nuages/nuages_tileset.tres"
const BG_DIR := "res://assets/sprites/tiles/nuages/painted/"
const OUT := "res://scenes/levels/nuages_5_1.tscn"
## Pink raptors (jungle green + 0.55 turns).
const RAPTOR_HUE_SHIFT := 0.55

const TILE := 64
const GY := 12
## Islands are 3 tiles thick; below is open sky.
const THICKNESS := 3
const BOTTOM := GY + THICKNESS - 1
const GRASS_TOP := 6

const GRASS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
const DIRT := [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]
const THIN := [Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)]

## Ground pieces: [first column, last column, surface row].
const GROUND: Array = [
	[0, 14, GY],        # A: start
	[18, 28, GY],       # B: bouncy cloud, checkpoint
	[38, 50, GY],       # C: after the first moving cloud
	[53, 62, GY - 1],   # D
	[75, 88, GY - 1],   # E: after the long moving cloud
	[91, 102, GY],      # F: bouncy cloud to high stars
	[106, 118, GY],     # G
	[122, 132, GY],     # H: bouncy cloud
	[134, 142, GY - 1], # I: foot of the lift
	[147, 156, GY - 6], # J: top of the lift (high island)
	[159, 213, GY - 1], # K: the castle road, then the boss arena, finish flag
]
const PLATFORMS: Array = [
	[67, 69, GY - 3],
	[78, 80, GY - 4],
	[97, 100, GY - 5],
	[111, 113, GY - 3],
	[125, 128, GY - 5],
	[165, 167, GY - 4],
]
## Bouncy clouds: [column, surface row].
const BOUNCE_COLS: Array = [[24, GY], [96, GY], [124, GY], [139, GY - 1], [172, GY - 1]]
## Moving clouds: [start centre column (float), surface row, travel x tiles, travel y tiles, period, phase].
## Start / end are flush with the islands on both sides of the gap.
const MOVING: Array = [
	[30.5, GY, 6.0, 0.0, 5.0, 0.0],
	[64.5, GY - 1, 9.0, 0.0, 8.0, 0.0],
	[145.5, GY - 1, 0.0, -5.0, 7.0, 0.0],
]

const SPAWN_COL := 3
const CHECKPOINT_COLS: Array = [[22, GY], [41, GY], [56, GY - 1], [80, GY - 1], [96, GY], [110, GY], [128, GY], [137, GY - 1], [150, GY - 6], [163, GY - 1], [180, GY - 1]]
const FINISH_COL := 210
const ARENA_COL := 184
const ARENA_TILES := 30
const ARENA_SCRIPT := "res://scripts/level/boss_arena.gd"
const BOSS_SCENE := "res://scenes/enemies/nuagosaure_boss.tscn"
const NEXT_LEVEL := "res://scenes/ui/ending.tscn"
## Extra star arcs: [centre col, surface row, count, width tiles, height px].
const STAR_ARCS: Array = [
	[32.5, GY, 3, 3.0, 150.0], [66.5, GY - 1, 5, 5.0, 150.0], [68.0, GY - 3, 3, 2.4, 30.0],
	[24.0, GY - 6, 4, 3.0, 30.0], [96.0, GY - 6, 4, 3.0, 30.0], [124.0, GY - 6, 4, 3.0, 30.0],
	[139.0, GY - 7, 4, 3.0, 30.0], [172.0, GY - 7, 5, 4.0, 30.0], [79.0, GY - 4, 3, 2.4, 30.0],
	[98.5, GY - 5, 3, 2.4, 30.0], [112.0, GY - 3, 3, 2.4, 30.0], [126.5, GY - 5, 3, 2.4, 30.0],
	[166.0, GY - 4, 3, 2.4, 30.0], [145.5, GY - 4, 3, 1.0, 30.0], [8.0, GY, 5, 5.0, 40.0],
]
const BOLTS: Array = [[12, GY, 60], [47, GY, 60], [84, GY - 1, 60], [109, GY, 60], [153, GY - 6, 60], [175, GY - 1, 60]]
const RAPTORS: Array = [[43, GY], [57, GY - 1], [82, GY - 1], [94, GY], [114, GY], [130, GY], [162, GY - 1], [168, GY - 1]]
const PTERODACTYLS: Array = [[20, GY - 7], [59, GY - 8], [100, GY - 9], [170, GY - 9]]
## Krakoukass: bouncy cloud critters (centre of their flight).
const KRAKOUKASS: Array = [[45, GY - 7], [85, GY - 8], [116, GY - 8], [152, GY - 12]]
const BACKGROUNDS: Array = [["bg_1_sky", 0.1], ["bg_2_clouds", 0.3], ["bg_3_puffs", 0.55]]


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	var StarScene: PackedScene = load(STAR_SCENE)
	var BoltScene: PackedScene = load(BOLT_SCENE)
	var root := Node2D.new()
	root.name = "Nuages_5_1"
	root.set_script(load(LEVEL_SCRIPT))
	root.set(&"raptor_hue_shift", RAPTOR_HUE_SHIFT)
	root.set(&"level_id", "nuages")
	root.set(&"music", &"nuages_loop")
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

	# Soft drifting sparkles in the sky.
	var drift := CPUParticles2D.new()
	drift.amount = 90
	drift.lifetime = 5.0
	drift.preprocess = 5.0
	drift.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	drift.emission_rect_extents = Vector2(92 * TILE, 500)
	drift.position = Vector2(92 * TILE, 300)
	drift.direction = Vector2.LEFT
	drift.spread = 20.0
	drift.initial_velocity_min = 30.0
	drift.initial_velocity_max = 90.0
	drift.gravity = Vector2.ZERO
	drift.scale_amount_min = 2.0
	drift.scale_amount_max = 5.0
	drift.color = Color(1, 1, 1, 0.6)
	_add(root, root, drift, "Drift")

	var ground := TileMapLayer.new()
	ground.tile_set = load(TILESET)
	_paint(ground)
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
	finish.position = _feet(FINISH_COL, GY - 1)
	_add(root, root, finish, "Finish")

	var arena := Node2D.new()
	arena.set_script(load(ARENA_SCRIPT))
	arena.position = Vector2(ARENA_COL * TILE, _feet_y(GY - 1))
	arena.set(&"width", float(ARENA_TILES * TILE))
	arena.set(&"boss_scene", load(BOSS_SCENE))
	_add(root, root, arena, "BossArena")

	var hazards := _add(root, root, Node2D.new(), "Hazards")
	for i in BOUNCE_COLS.size():
		var cloud := Area2D.new()
		cloud.set_script(load(BOUNCE_SCRIPT))
		cloud.position = _feet(BOUNCE_COLS[i][0], BOUNCE_COLS[i][1])
		_add(root, hazards, cloud, "BounceCloud%d" % (i + 1))

	var movers := _add(root, root, Node2D.new(), "MovingClouds")
	for i in MOVING.size():
		var m: Array = MOVING[i]
		var cloud := AnimatableBody2D.new()
		cloud.set_script(load(MOVING_SCRIPT))
		cloud.position = Vector2(float(m[0]) * TILE + TILE / 2.0 - TILE / 2.0, _feet_y(m[1]))
		cloud.set(&"travel", Vector2(float(m[2]), float(m[3])) * TILE)
		cloud.set(&"period", float(m[4]))
		cloud.set(&"phase", float(m[5]))
		_add(root, movers, cloud, "MovingCloud%d" % (i + 1))

	var pickups := _add(root, root, Node2D.new(), "Pickups")
	var star_index := 0
	var arcs: Array = STAR_ARCS.duplicate()
	# A trail of stars along every island.
	for g: Array in GROUND:
		var c: int = g[0] + 3
		while c < g[1] - 1:
			arcs.append([float(c), g[2], 3, 3.0, 150.0])
			c += 6
	for arc: Array in arcs:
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
	for i in KRAKOUKASS.size():
		var m := Marker2D.new()
		m.position = Vector2(KRAKOUKASS[i][0] * TILE + TILE / 2.0, KRAKOUKASS[i][1] * TILE)
		_add(root, markers, m, "Krakoukass%d" % (i + 1))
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
			for r in range(top + 1, top + THICKNESS):
				layer.set_cell(Vector2i(c, r), 0, DIRT[side])
	for p: Array in PLATFORMS:
		for c in range(p[0], p[1] + 1):
			var side := 0 if c == p[0] else (2 if c == p[1] else 1)
			layer.set_cell(Vector2i(c, p[2]), 0, THIN[side])
