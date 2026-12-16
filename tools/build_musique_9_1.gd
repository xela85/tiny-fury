extends SceneTree
## Builds scenes/levels/musique_9_1.tscn (the 9th world added, played 8th on
## the map, just before the cloud finale: the Music world, Pays de la Musique).
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/build_musique_9_1.gd
## Re-run after editing the layout; the scene file is fully regenerated.
##
## Units: tile columns / rows of 64 px; the bottom path is row GY. Jump budget
## of the heroine: ~3.4 tiles high, ~5.8 long. A DRUM throws her ~9 tiles up.
##
## Signature mechanic: THE LEVEL IS AN INSTRUMENT (docs/LEVEL_DESIGN.md,
## world 9). Singing xylophone keys (scripts/level/music/xylophone.gd: each
## key sings its note when she lands on it, a row is a scale), bouncy drums
## (drum.gd) and dancing notes that hop on the beat (beat_platform.gd).
## Ki 0-44: a singing bridge of keys over a pit, a drum that throws her to a
## big star. Sho 45-112: a drum over a tall wall, keys down (scale going
## down), a bridge of dancing notes, a staircase of keys up a cliff (scale
## going up). Ten 113-172: the organ plateau (drum up), a long bridge of
## dancing notes high over a valley (a drum in the valley brings her back up
## if she falls: nothing is lost). Ketsu 173-235: keys down, a last singing
## bridge, the Maestro's stage (236-265): repeat his three notes.

const PowerProps := preload("res://tools/power_props.gd")
const LEVEL_SCRIPT := "res://scripts/level/level.gd"
const CHECKPOINT_SCRIPT := "res://scripts/level/checkpoint.gd"
const FINISH_SCRIPT := "res://scripts/level/finish_flag.gd"
const XYLO_SCRIPT := "res://scripts/level/music/xylophone.gd"
const DRUM_SCRIPT := "res://scripts/level/music/drum.gd"
const BEAT_SCRIPT := "res://scripts/level/music/beat_platform.gd"
const PROP_SCRIPT := "res://scripts/level/music/music_prop.gd"
const AMBIENCE_SCRIPT := "res://scripts/fx/music_ambience.gd"
const ANIMAL_SCRIPT := "res://scripts/level/music/music_animal.gd"
const HAMSTER_SCRIPT := "res://scripts/enemies/hamster_enemy.gd"
const SIGN_SCRIPT := "res://scripts/level/hint_sign.gd"
const STAR_SCENE := "res://scenes/pickups/star.tscn"
const BOLT_SCENE := "res://scenes/pickups/bolt.tscn"
const TILESET := "res://assets/sprites/tiles/musique/musique_tileset.tres"
const OUT := "res://scenes/levels/musique_9_1.tscn"
const LEVEL_NAME := "Musique_9_1"
const LEVEL_ID := "musique"
const MUSIC := &"musique_loop"
## Pink-violet raptors (jungle green + 0.6 turns).
const RAPTOR_HUE_SHIFT := 0.6
## Top colour of bg_1_sky.png: fills the sky above the painted backgrounds.
const SKY_TOP := Color("#3b2a7a")

const TILE := 64
const GY := 12
const GRASS_TOP := 6

const GRASS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
const DIRT := [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]

## Ground pieces: [first column, last column, surface row, thickness].
const GROUND: Array = [
	[0, 15, GY, 3],          # Ki: start; pit 16-25 under the first singing bridge
	[26, 44, GY, 3],         # Ki: the teaching drum, then a drum before the wall
	[45, 54, GY - 6, 9],     # Sho: the ledge only a drum reaches
	[55, 73, GY, 3],         # Sho: keys down from the ledge; pit 74-82 (dancing notes)
	[83, 96, GY, 3],
	[97, 112, GY - 4, 7],    # Sho: the cliff, a staircase of keys up
	[113, 127, GY, 3],
	[128, 140, GY - 7, 10],  # Ten: the organ plateau (drum up)
	[141, 158, GY, 3],       # Ten: the valley under the long bridge of dancing notes
	[159, 172, GY - 7, 10],
	[173, 200, GY, 3],       # Ketsu: keys down; pit 201-207 under the last bridge
	[208, 267, GY, 3],       # Ketsu + the Maestro's stage (236-265)
]
## Singing xylophones: [left (column, float), surface row of the first key,
## extra px up, key count, rise px per key, first note].
const XYLOPHONES: Array = [
	[15.75, GY, 0.0, 6, 0.0, 0],     # Ki: the first singing bridge (pit 16-25)
	[55.0, GY - 6, 0.0, 6, -64.0, 0], # Sho: down from the ledge, the scale going down
	[88.375, GY, 34.0, 5, 34.0, 0],   # Sho: a staircase up the cliff (the last key reachable from its foot)
	[173.0, GY - 7, 0.0, 6, -64.0, 2], # Ketsu: down from the plateau
	[199.3, GY, 0.0, 6, 0.0, 3],      # Ketsu: the last bridge (pit 201-207)
]
## Bouncy drums: [centre column (float), surface row].
## A drum before a wall stands right against it (no gap to get stuck in).
const DRUMS: Array = [[32.5, GY], [43.9, GY], [126.9, GY], [157.9, GY], [190.5, GY]]
## Dancing notes: [centre column (float), surface row, note]. A row of them
## touching each other hops together (never a step to trip on).
const BEATS: Array = [
	[75.5, GY, 0], [78.5, GY, 2], [81.5, GY, 4],
	[142.5, GY - 7, 0], [145.5, GY - 7, 1], [148.5, GY - 7, 2], [151.5, GY - 7, 3], [154.5, GY - 7, 4], [157.5, GY - 7, 5],
]
## Decor that dances: [kind, column (float), row of foot, size].
const PROPS: Array = [
	["speaker", 6.0, GY, 0.9], ["metronome", 11.0, GY, 0.8], ["notes", 21.0, GY - 3, 1.0],
	["gramophone", 37.0, GY, 0.9], ["metronome", 51.0, GY - 6, 0.8], ["speaker", 68.0, GY, 1.0],
	["notes", 78.0, GY - 4, 1.0], ["gramophone", 92.0, GY, 0.8], ["metronome", 108.0, GY - 4, 0.9],
	["speaker", 118.0, GY, 1.0], ["organ", 134.0, GY - 7, 0.9], ["notes", 150.0, GY - 10, 1.2],
	["speaker", 167.0, GY - 7, 0.9], ["metronome", 186.0, GY, 0.9], ["notes", 204.0, GY - 3, 1.0],
	["gramophone", 214.0, GY, 1.0], ["speaker", 228.0, GY, 1.1], ["speaker", 237.0, GY, 1.2],
	["speaker", 264.0, GY, 1.2],
]
## Animals dancing and playing music (decor): [kind, column (float), row of
## foot, size, faces left, beat delay]. Hamster troupes dance in a wave.
const ANIMALS: Array = [
	["hamster", 5.0, GY, 1.0, false, 0.0], ["hamster", 6.6, GY, 0.9, false, 0.25], ["hamster", 8.2, GY, 1.0, true, 0.5],
	["frog", 12.0, GY, 1.0, true, 0.0], ["bird", 34.5, GY, 1.0, false, 0.0],
	["hamster", 48.0, GY - 6, 1.0, false, 0.0], ["hamster", 49.4, GY - 6, 1.0, true, 0.5],
	["bunny", 59.5, GY, 1.0, false, 0.0], ["frog", 69.5, GY, 1.0, true, 0.0],
	["hamster", 85.0, GY, 0.9, false, 0.0], ["hamster", 86.4, GY, 1.0, false, 0.25], ["hamster", 87.8, GY, 0.9, true, 0.5],
	["bird", 102.0, GY - 4, 1.0, true, 0.0], ["bunny", 110.0, GY - 4, 1.0, true, 0.0],
	["hamster", 130.0, GY - 7, 1.0, false, 0.0], ["frog", 131.6, GY - 7, 1.0, false, 0.0], ["bunny", 137.6, GY - 7, 1.0, true, 0.0],
	["bird", 138.8, GY - 7, 0.9, true, 0.5], ["hamster", 145.0, GY, 1.0, false, 0.0], ["hamster", 152.0, GY, 1.0, true, 0.25],
	["frog", 162.0, GY - 7, 1.0, false, 0.0], ["hamster", 169.0, GY - 7, 1.0, false, 0.0], ["hamster", 170.4, GY - 7, 1.0, true, 0.5],
	["bunny", 182.0, GY, 1.0, false, 0.0], ["bird", 193.5, GY, 1.0, true, 0.0],
	["hamster", 210.0, GY, 1.0, false, 0.0], ["hamster", 211.4, GY, 0.9, false, 0.25], ["hamster", 212.8, GY, 1.0, false, 0.5],
	["hamster", 214.2, GY, 0.9, true, 0.75], ["frog", 226.0, GY, 1.0, true, 0.0], ["bunny", 231.0, GY, 1.0, false, 0.0],
	# The audience of the Maestro's stage.
	["hamster", 236.6, GY, 1.1, false, 0.0], ["hamster", 238.6, GY, 1.0, false, 0.5],
]

const SPAWN_COL := 3
## A flag at the start of each act and before each new idea (<= 25 columns).
const CHECKPOINT_COLS: Array = [[13, GY], [27, GY], [47, GY - 6], [62, GY], [85, GY], [100, GY - 4],
		[115, GY], [131, GY - 7], [144, GY], [161, GY - 7], [180, GY], [196, GY], [212, GY]]
const FINISH_COL := 262
const ARENA_COL := 236
const ARENA_TILES := 30
const ARENA_SCRIPT := "res://scripts/level/boss_arena.gd"
const BOSS_SCENE := "res://scenes/enemies/maestro_boss.tscn"
## The Maestro stands on his podium on the right of the stage.
const BOSS_START := 1720.0
const NEXT_LEVEL := "res://scenes/levels/poney_10_1.tscn"
## Wordless hint signs: [column, surface row, button, arrow].
const SIGNS: Array = [[29, GY, "A", "up"]]

## Star arcs: [centre column (float), surface row under the arc, count,
## width in tiles, height in px]. Every key and dancing note also carries one.
const STAR_ARCS: Array = [
	[50.0, GY - 6, 4, 6.0, 80.0],
	[66.0, GY, 3, 4.0, 100.0],
	[104.5, GY - 4, 5, 8.0, 120.0],
	[120.0, GY, 3, 4.0, 100.0],
	[134.0, GY - 7, 4, 8.0, 260.0],
	[149.5, GY, 5, 10.0, 60.0],
	[165.5, GY - 7, 4, 8.0, 120.0],
	[220.0, GY, 5, 8.0, 120.0],
]
## Single stars: [column (float), row (float)]: columns above the drums.
const STAR_POINTS: Array = [
	[32.5, GY - 3.0], [32.5, GY - 4.5], [32.5, GY - 6.0],
	[190.5, GY - 3.0], [190.5, GY - 5.0], [190.5, GY - 7.0],
]
## Big stars (worth 5), one per secret: [column (float), row (float)].
const BIG_STARS: Array = [
	[32.5, GY - 8.2],   # secret 1: the full bounce of the teaching drum
	[157.9, GY - 9.2],  # secret 2: the drum of the valley, straight up
	[175.5, GY - 1.0],  # secret 3: under the keys going down
]
const BOLTS: Array = [[30, GY, 60], [100, GY - 4, 60], [165, GY - 7, 60], [215, GY, 60]]
## Enemy markers. Ground walkers: [column, surface row] (at their feet).
## Flyers: [column, row] (centre of flight), always walkable under.
const RAPTORS: Array = [[8, GY], [64, GY], [106, GY - 4], [147, GY], [184, GY], [224, GY]]
const FLYERS: Array = [[68, GY - 7], [216, GY - 7], [229, GY - 7]]
const FLYER_PREFIX := "Pterodactyl"
## Painted layers (tools/paint/musique.py), 1920x1080, tile horizontally.
const BACKGROUNDS: Array = [
	["bg_1_sky", 0.1, "res://assets/sprites/tiles/musique/painted/bg_1_sky.png"],
	["bg_2_pipes", 0.3, "res://assets/sprites/tiles/musique/painted/bg_2_pipes.png"],
	["bg_3_keys", 0.55, "res://assets/sprites/tiles/musique/painted/bg_3_keys.png"],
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

	# Shaders: ribbons of sound and light-notes in the sky, backgrounds that
	# glow on the beat (in front of the painted sky, behind everything else).
	var ambience := Node2D.new()
	ambience.set_script(load(AMBIENCE_SCRIPT))
	ambience.position = Vector2(0, (GY - 30) * TILE)
	ambience.set(&"size", Vector2(268 * TILE, 33 * TILE))
	ambience.set(&"ribbon_y", float((GY - 9) * TILE))
	_add(root, root, ambience, "MusicAmbience")

	var props := _add(root, root, Node2D.new(), "Props")
	for i in PROPS.size():
		var pr: Array = PROPS[i]
		var prop := Node2D.new()
		prop.set_script(load(PROP_SCRIPT))
		prop.position = Vector2(float(pr[1]) * TILE + TILE / 2.0, _feet_y(pr[2]) + 8)
		prop.set(&"kind", pr[0])
		prop.set(&"size", float(pr[3]))
		# z 0: in front of the opaque painted sky (z -1 hides it), behind her.
		prop.z_index = 0
		_add(root, props, prop, "%s%d" % [String(pr[0]).to_pascal_case(), i + 1])

	var animals := _add(root, root, Node2D.new(), "Animals")
	for i in ANIMALS.size():
		var an: Array = ANIMALS[i]
		# Hamsters are gentle enemies (stomp to pop); the others only play.
		var animal: Node2D
		if an[0] == "hamster":
			animal = load(HAMSTER_SCRIPT).new()
		else:
			animal = Node2D.new()
			animal.set_script(load(ANIMAL_SCRIPT))
		animal.position = Vector2(float(an[1]) * TILE + TILE / 2.0, _feet_y(an[2]))
		if an[0] != "hamster":
			animal.set(&"kind", an[0])
		animal.set(&"size", float(an[3]))
		animal.set(&"flip", bool(an[4]))
		animal.set(&"delay", float(an[5]))
		_add(root, animals, animal, "%s%d" % [String(an[0]).to_pascal_case(), i + 1])

	# Rainbow sparkles rising slowly, like notes in the air.
	var drift := CPUParticles2D.new()
	drift.amount = 140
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
	ramp.colors = PackedColorArray([Color("#ff5b6e"), Color("#ffd93b"), Color("#5fd36a"), Color("#4fb3ff"), Color("#ff7ad9")])
	drift.color_initial_ramp = ramp
	_add(root, root, drift, "Drift")

	var ground := TileMapLayer.new()
	ground.tile_set = load(TILESET)
	_paint(ground)
	_add(root, root, ground, "Ground")

	var pickups_points: Array[Vector2] = []
	var music := _add(root, root, Node2D.new(), "Music")
	for i in XYLOPHONES.size():
		var xy: Array = XYLOPHONES[i]
		var xylo := Node2D.new()
		xylo.set_script(load(XYLO_SCRIPT))
		xylo.position = Vector2(float(xy[0]) * TILE, _feet_y(xy[1]) - float(xy[2]))
		xylo.set(&"count", int(xy[3]))
		xylo.set(&"rise", float(xy[4]))
		xylo.set(&"first_note", int(xy[5]))
		_add(root, music, xylo, "Xylophone%d" % (i + 1))
		for k in int(xy[3]):
			pickups_points.append(xylo.position + Vector2(k * 112.0 + 52.0, -k * float(xy[4]) - 70.0))
	for i in DRUMS.size():
		var drum := StaticBody2D.new()
		drum.set_script(load(DRUM_SCRIPT))
		drum.position = Vector2(float(DRUMS[i][0]) * TILE, _feet_y(DRUMS[i][1]))
		_add(root, music, drum, "Drum%d" % (i + 1))
	for i in BEATS.size():
		var bt: Array = BEATS[i]
		var beat := AnimatableBody2D.new()
		beat.set_script(load(BEAT_SCRIPT))
		# Its top is level with the ground at the top of each hop, never above:
		# nothing to trip on when she walks onto it.
		beat.position = Vector2(float(bt[0]) * TILE, _feet_y(bt[1]) + 18.0)
		beat.set(&"note", int(bt[2]))
		_add(root, music, beat, "BeatNote%d" % (i + 1))
		pickups_points.append(beat.position + Vector2(0, -88.0))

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
	arena.set(&"fight_music", "")
	_add(root, root, arena, "BossArena")

	var pickups := _add(root, root, Node2D.new(), "Pickups")
	var points: Array[Vector2] = []
	for arc: Array in STAR_ARCS:
		points.append_array(_arc(arc))
	for p: Array in STAR_POINTS:
		points.append(Vector2(float(p[0]) * TILE, float(p[1]) * TILE))
	points.append_array(pickups_points)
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
