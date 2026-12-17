extends SceneTree
## Builds scenes/levels/horloge_12_1.tscn (the 12th world, played just before
## the cloud finale: inside a giant cuckoo clock, climbed from the bottom to
## the top).
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/build_horloge_12_1.gd
## Re-run after editing the layout; the scene file is fully regenerated.
##
## Units: tile columns / rows of 64 px. The tower is 30 columns wide (one
## screen, walls in columns 0 and 29), ten storeys of 6 rows: floor rows F[i].
## Each floor is a slab with a hole; two little steps (2 rows each) lead up
## to the hole. A jump is ~3.4 tiles high, ~5.8 tiles long.
##
## Signature mechanic: REWIND TIME (scripts/level/horloge/time_rewind.gd).
## Hold LB / RB (L): she flies back along her path, the gears, pendulums and
## crumbling floors run backwards, the music plays backwards. Golden things
## are immune to time (the golden gear she carries, the Cuckoo).
## Ki S0-S1: the rewind LESSON first: a clock-face bridge gives way, she lands
##   in a safe pit too deep to jump out of; the bubble shows LB pressing itself
##   (rewind starts on its own after 8 s); rewound, the bridge stays mended.
##   Then climbing steps; any long fall shows the LB bubble.
## Sho S2-S4: a pendulum over a gap, a gear wheel with planks (lift), a
##   boulder wall (rage) after a fury crystal.
## Ten S5: the golden gear on a bridge over the gear shaft: take it, the
##   bridge collapses, she falls, rewinds: back on the safe side WITH the gear
##   (immune), its lock opens the golden door.
## Ketsu S6-S9: crumbling steps over the void, two pendulums to hop across,
##   raptors on the last floor, then the Cuckoo's arena to the right of the top.

const LEVEL_SCRIPT := "res://scripts/level/level.gd"
const CHECKPOINT_SCRIPT := "res://scripts/level/checkpoint.gd"
const FINISH_SCRIPT := "res://scripts/level/finish_flag.gd"
const WHEEL_SCRIPT := "res://scripts/level/horloge/gear_wheel.gd"
const PENDULUM_SCRIPT := "res://scripts/level/horloge/pendulum.gd"
const CRUMBLE_SCRIPT := "res://scripts/level/horloge/crumble_floor.gd"
const GEAR_SCRIPT := "res://scripts/level/horloge/gold_gear.gd"
const DOOR_SCRIPT := "res://scripts/level/horloge/gold_door.gd"
const PROP_SCRIPT := "res://scripts/level/horloge/clock_prop.gd"
const ZONE_SCRIPT := "res://scripts/level/horloge/camera_zone.gd"
const SIGN_SCRIPT := "res://scripts/level/hint_sign.gd"
const STAR_SCENE := "res://scenes/pickups/star.tscn"
const BOLT_SCENE := "res://scenes/pickups/bolt.tscn"
const TILESET := "res://assets/sprites/tiles/horloge/horloge_tileset.tres"
const OUT := "res://scenes/levels/horloge_12_1.tscn"
const LEVEL_NAME := "Horloge_12_1"
const LEVEL_ID := "horloge"
const MUSIC := &"horloge_loop"
## Honey-brown clockwork raptors.
const RAPTOR_HUE_SHIFT := 0.85
const SKY_TOP := Color("#4a2c1c")

const TILE := 64
const GRASS_TOP := 6
const GRASS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
const DIRT := [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]

## Floor rows, bottom (F0) to top (F9, also the arena floor).
const F: Array[int] = [12, 6, 0, -6, -12, -18, -24, -30, -36, -42]
const TOWER_RIGHT := 29
const ARENA_COL := 30
const ARENA_TILES := 30

## Ground pieces: [first column, last column, surface row, thickness].
## Holes are 7 wide; the two steps sit INSIDE the hole's columns (free air
## above them: full jumps), the higher one at the edge of the floor above.
## The low step stands on the floor (2 thick): no low slot to get wedged in.
const GROUND: Array = [
	[0, 0, -52, 67],             # left wall
	[29, 29, -41, 56],           # right wall (open above the top floor: the arena)
	[1, 10, 12, 3], [18, 28, 12, 3],          # F0, split by the lesson pit (11-17)
	[10, 10, 15, 5], [18, 18, 15, 5], [11, 17, 20, 2],   # the lesson pit: walls + floor
	[26, 28, 10, 2], [22, 23, 8, 1],          # S0 steps (hole 22-28)
	[1, 21, 6, 1],               # F1
	[1, 3, 4, 2], [6, 7, 2, 1],               # S1 steps (hole 1-7)
	[8, 11, 0, 1], [20, 28, 0, 1],            # F2: left part, right part (gap: pendulum)
	[26, 28, -2, 2], [22, 23, -4, 1],         # S2 steps (hole 22-28)
	[1, 21, -6, 1],              # F3
	[1, 2, -12, 1], [15, 28, -12, 1],         # F4 (the gear shaft is open)
	[26, 28, -14, 2], [22, 23, -16, 1],       # S4 steps (hole 22-28)
	[1, 2, -18, 1], [15, 21, -18, 1],         # F5 (the bridge 3-14 crumbles)
	[18, 19, -20, 2], [15, 16, -22, 1],       # S5 steps (hole 15-21; she lands from S4 on 20-21)
	[1, 14, -24, 1], [22, 28, -24, 1],        # F6 (the golden door at col 7)
	[6, 9, -30, 1], [23, 28, -30, 1],         # F7: left part, right part (gap: two pendulums)
	[27, 28, -32, 2], [23, 24, -34, 1],       # S7 steps (hole 22-28)
	[1, 21, -36, 1],             # F8
	[1, 3, -38, 2], [6, 7, -40, 1],           # S8 steps (hole 1-7)
	[8, 29, -42, 1],             # F9
	[30, 59, -42, 3],            # the arena floor
]
## Gear wheels: [centre x col (float), centre y row (float), radius px, planks, period s].
const WHEELS: Array = [[8.0, -11.0, 256.0, 4, -12.0]]
## Pendulums: [pivot col (float), pivot row (float), length px, period, amplitude, phase].
const PENDULUMS: Array = [
	[15.5, -5.0, 256.0, 3.4, 0.85, 0.0],
	[12.0, -35.0, 256.0, 3.0, 0.6, 0.0],
	[18.5, -35.0, 256.0, 3.0, 0.6, 0.5],
]
## Crumbling clock-face floors: [first col, row, tiles, auto, rows] (rows 2 =
## down to the floor: no low slot under it).
const CRUMBLES: Array = [
	[3, -18, 12, false, 1],   # the golden gear's bridge over the gear shaft
	[4, -26, 2, true, 2],     # S6 steps behind the golden door: they crumble
	[1, -28, 2, true, 1],
	[11, 12, 7, true, 1, true],  # the rewind lesson's bridge (gives way once, then mended)
]
## The rewind lesson: the pit under that bridge, [first col, last col, top row, floor row].
const LESSON_PIT := [11, 17, 13, 20]
const LESSON_SCRIPT := "res://scripts/level/horloge/rewind_lesson.gd"
## The golden gear: [col (float), row (float)], on the bridge (CRUMBLES[0]).
const GOLD_GEAR := [8.5, -19.6]
## The golden door on F6 (floor to F7): [col, floor row, height in tiles], lock col.
const DOOR := [7, -24, 5]
const LOCK_COL := 10

## Decor: [kind, col (float), row (float), size, spin (turns/s), phase].
const PROPS: Array = [
	["clock", 14.0, 1.5, 150.0, 0.05, 0.0],
	["gear", 4.0, 7.0, 90.0, 0.08, 0.0], ["gear", 6.6, 8.8, 60.0, -0.12, 0.1],
	["gear", 24.0, -9.0, 120.0, -0.05, 0.0], ["gear", 21.0, -7.6, 70.0, 0.085, 0.3],
	["clock", 22.0, -27.0, 110.0, 0.07, 0.25],
	["gear", 5.0, -33.0, 100.0, 0.06, 0.0], ["gear", 27.0, -38.5, 80.0, -0.08, 0.0],
	["gear", 16.0, -46.0, 130.0, 0.04, 0.0], ["clock", 8.0, -48.0, 120.0, 0.06, 0.5],
	["gear", 26.0, -20.5, 70.0, 0.1, 0.0],
]

const SPAWN_COL := 3
## Flags (feet on the floor): [column, row].
const CHECKPOINT_COLS: Array = [[5, 12], [18, 6], [9, 0], [19, -6], [16, -12], [21, -18],
		[12, -24], [7, -30], [18, -36], [10, -42], [26, -42]]
const FINISH_COL := 56
const ARENA_SCRIPT := "res://scripts/level/boss_arena.gd"
const BOSS_SCENE := "res://scenes/enemies/coucou_boss.tscn"
## The clock with Coucou stands near the right of the arena.
const BOSS_START := 1640.0
const NEXT_LEVEL := "res://scenes/levels/nuages_5_1.tscn"
## Wordless hint signs: [column, surface row, button, arrow].
const SIGNS: Array = [[7, 12, "A", "upright"]]

## Star arcs: [centre column (float), surface row under the arc, count, width in tiles, height px].
const STAR_ARCS: Array = [
	[14.0, 12, 3, 3.0, 110.0], [24.5, 8, 3, 2.5, 130.0], [14.0, 6, 3, 3.0, 90.0], [4.5, 2, 3, 2.5, 130.0],
	[24.0, 0, 3, 3.0, 90.0], [12.0, -6, 3, 3.0, 90.0], [24.0, -12, 3, 3.0, 90.0],
	[17.0, -18, 3, 2.0, 120.0], [3.0, -24, 3, 2.5, 90.0], [12.0, -36, 5, 6.0, 90.0],
	[16.0, -42, 5, 6.0, 90.0], [38.0, -42, 3, 3.0, 90.0],
]
## Single stars: [column (float), row (float)] (on the rides: pendulums, wheel, crumbles).
const STAR_POINTS: Array = [
	[15.5, -2.5], [8.0, -16.6], [12.5, -14.0], [3.5, -13.0], [4.5, -27.5], [1.5, -29.5],
	[12.0, -32.0], [18.5, -32.0], [15.25, -33.0],
]
## Big stars (worth 5), one per secret: [column (float), row (float)].
const BIG_STARS: Array = [
	[1.5, -19.5],   # across the bridge, on the tiny ledge by the left wall
	[1.5, -13.5],   # on the left ledge of F4, beside the gear shaft
]
const BOLTS: Array = [[12, 6, 60], [16, -36, 60]]
## Walkers: [column, surface row, animal]. The 2nd and 4th are raptors with a
## spiked helmet (scream); the others are alarm clocks and wind-up mice.
const RAPTORS: Array = [[23, 12], [12, 6], [10, -36, "windup_mouse"], [15, -36],
		[25, -24], [16, -42, "windup_mouse"]]
## Fury crystal and boulder wall (rage) on F4: [gem col, gate col, row].
const RAGE := [16, 19, -12]
## Painted layers (tools/paint/horloge.py), 1920x1080, tile both ways.
const BACKGROUNDS: Array = [
	["bg_1_wall", 0.15, "res://assets/sprites/tiles/horloge/painted/bg_1_wall.png"],
	["bg_2_gears", 0.35, "res://assets/sprites/tiles/horloge/painted/bg_2_gears.png"],
	["bg_3_beams", 0.6, "res://assets/sprites/tiles/horloge/painted/bg_3_beams.png"],
]
## The bot's route (tools/bot_run.gd): feet points, in order, with an action.
## "go" walk/jump to it; "ride" wait on a moving plank until this high;
## "board" jump onto the nearest plank when it comes; "rewind" hold LB.
const ROUTE: Array = [
	["go", 9.5, 12], ["go", 27.0, 10], ["go", 22.5, 8], ["go", 20.0, 6],
	["go", 2.0, 4], ["go", 6.5, 2], ["go", 9.0, 0],
	["board", 11.0, 0], ["hop", 21.0, 0], ["go", 21.0, 0],
	["go", 27.0, -2], ["go", 22.5, -4], ["go", 20.0, -6],
	["board", 13.0, -6], ["ride", 13.0, -12.2], ["go", 16.0, -12],
	["go", 27.0, -14], ["go", 22.5, -16], ["go", 20.5, -18],
	["grab", 8.5, -18], ["rewind", 20.5, -18],
	["go", 18.5, -20], ["go", 15.5, -22], ["go", 13.0, -24], ["go", 9.0, -24],
	["go", 4.5, -26], ["go", 1.5, -28], ["go", 7.0, -30],
	["go", 9.0, -30], ["board", 9.0, -30], ["board", 15.0, -30], ["hop", 24.0, -30],
	["go", 27.5, -32], ["go", 23.5, -34], ["go", 20.0, -36],
	["go", 2.0, -38], ["go", 6.5, -40], ["go", 10.0, -42], ["go", 40.0, -42],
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
	root.set(&"rewind", true)
	root.set(&"background_sway", 0.0)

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
		parallax.scroll_scale = Vector2(layer[1], layer[1])
		parallax.repeat_size = Vector2(1920, 1080)
		parallax.repeat_times = 4
		_add(root, background, parallax, String(layer[0]).to_pascal_case())
		var sprite := Sprite2D.new()
		sprite.texture = load(layer[2])
		sprite.centered = false
		_add(root, parallax, sprite, "Sprite2D")

	var props := _add(root, root, Node2D.new(), "Props")
	for i in PROPS.size():
		var pr: Array = PROPS[i]
		var prop := Node2D.new()
		prop.set_script(load(PROP_SCRIPT))
		prop.position = Vector2(float(pr[1]) * TILE + TILE / 2.0, float(pr[2]) * TILE)
		prop.set(&"kind", pr[0])
		prop.set(&"size", float(pr[3]))
		prop.set(&"spin", float(pr[4]))
		prop.set(&"phase", float(pr[5]))
		prop.z_index = -1
		_add(root, props, prop, "%s%d" % [String(pr[0]).to_pascal_case(), i + 1])

	# Dust motes floating in the light of the tower.
	var drift := CPUParticles2D.new()
	drift.amount = 90
	drift.lifetime = 16.0
	drift.preprocess = 16.0
	drift.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	drift.emission_rect_extents = Vector2(15 * TILE, 30 * TILE)
	drift.position = Vector2(15 * TILE, -16 * TILE)
	drift.direction = Vector2.UP
	drift.spread = 40.0
	drift.initial_velocity_min = 6.0
	drift.initial_velocity_max = 18.0
	drift.gravity = Vector2.ZERO
	drift.scale_amount_min = 2.0
	drift.scale_amount_max = 4.0
	drift.color = Color(1, 0.9, 0.6, 0.45)
	_add(root, root, drift, "Drift")

	var ground := TileMapLayer.new()
	ground.tile_set = load(TILESET)
	_paint(ground)
	_add(root, root, ground, "Ground")

	var rides := _add(root, root, Node2D.new(), "Rides")
	for i in WHEELS.size():
		var w: Array = WHEELS[i]
		var wheel := Node2D.new()
		wheel.set_script(load(WHEEL_SCRIPT))
		wheel.position = Vector2(float(w[0]) * TILE + TILE / 2.0, float(w[1]) * TILE)
		wheel.set(&"radius", float(w[2]))
		wheel.set(&"count", int(w[3]))
		wheel.set(&"period", float(w[4]))
		_add(root, rides, wheel, "GearWheel%d" % (i + 1))
	for i in PENDULUMS.size():
		var pd: Array = PENDULUMS[i]
		var pend := Node2D.new()
		pend.set_script(load(PENDULUM_SCRIPT))
		pend.position = Vector2(float(pd[0]) * TILE + TILE / 2.0, float(pd[1]) * TILE)
		pend.set(&"length", float(pd[2]))
		pend.set(&"period", float(pd[3]))
		pend.set(&"amplitude", float(pd[4]))
		pend.set(&"phase", float(pd[5]))
		_add(root, rides, pend, "Pendulum%d" % (i + 1))

	var crumbles := _add(root, root, Node2D.new(), "Crumbles")
	var made_crumbles: Array[Node] = []
	for i in CRUMBLES.size():
		var cr: Array = CRUMBLES[i]
		var floor_node := StaticBody2D.new()
		floor_node.set_script(load(CRUMBLE_SCRIPT))
		floor_node.position = Vector2(int(cr[0]) * TILE, int(cr[1]) * TILE)
		floor_node.set(&"tiles", int(cr[2]))
		floor_node.set(&"auto", bool(cr[3]))
		floor_node.set(&"rows", int(cr[4]))
		if cr.size() > 5:
			floor_node.set(&"once", bool(cr[5]))
		_add(root, crumbles, floor_node, "Crumble%d" % (i + 1))
		made_crumbles.append(floor_node)

	var lesson := Node2D.new()
	lesson.set_script(load(LESSON_SCRIPT))
	lesson.set(&"pit", Rect2(LESSON_PIT[0] * TILE, LESSON_PIT[2] * TILE,
			(LESSON_PIT[1] - LESSON_PIT[0] + 1) * TILE, (LESSON_PIT[3] - LESSON_PIT[2]) * TILE + 8.0))
	_add(root, root, lesson, "RewindLesson")
	lesson.set(&"bridge_path", lesson.get_path_to(made_crumbles[made_crumbles.size() - 1]))

	var golden := _add(root, root, Node2D.new(), "Golden")
	var gear := Node2D.new()
	gear.set_script(load(GEAR_SCRIPT))
	gear.position = Vector2(float(GOLD_GEAR[0]) * TILE, float(GOLD_GEAR[1]) * TILE)
	_add(root, golden, gear, "GoldGear")
	gear.set(&"collapse_path", gear.get_path_to(made_crumbles[0]))
	var door := StaticBody2D.new()
	door.set_script(load(DOOR_SCRIPT))
	door.position = Vector2(int(DOOR[0]) * TILE + TILE / 2.0, int(DOOR[1]) * TILE)
	door.set(&"height", float(int(DOOR[2]) * TILE))
	var lock := Vector2(LOCK_COL * TILE + TILE / 2.0, int(DOOR[1]) * TILE - 52.0)
	door.set(&"lock_offset", lock - door.position)
	_add(root, golden, door, "GoldDoor")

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
	spawn.position = _feet(SPAWN_COL, F[0])
	_add(root, root, spawn, "PlayerSpawn")

	var checkpoints := _add(root, root, Node2D.new(), "Checkpoints")
	for i in CHECKPOINT_COLS.size():
		var cp := Area2D.new()
		cp.set_script(load(CHECKPOINT_SCRIPT))
		cp.position = _feet(CHECKPOINT_COLS[i][0], CHECKPOINT_COLS[i][1])
		_add(root, checkpoints, cp, "Checkpoint%d" % (i + 1))

	var finish := Area2D.new()
	finish.set_script(load(FINISH_SCRIPT))
	finish.position = _feet(FINISH_COL, F[9])
	_add(root, root, finish, "Finish")

	var arena := Node2D.new()
	arena.set_script(load(ARENA_SCRIPT))
	arena.position = Vector2(ARENA_COL * TILE, _feet_y(F[9]))
	arena.set(&"width", float(ARENA_TILES * TILE))
	arena.set(&"boss_scene", load(BOSS_SCENE))
	arena.set(&"boss_start", BOSS_START)
	arena.set(&"camera_bottom", 3.0 * TILE)
	_add(root, root, arena, "BossArena")

	var zone := Node.new()
	zone.set_script(load(ZONE_SCRIPT))
	zone.set(&"tower_right", float((TOWER_RIGHT + 1) * TILE))
	zone.set(&"top_y", float(F[9] * TILE) + 32.0)
	_add(root, root, zone, "CameraZone")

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
		var m := Marker2D.new()
		m.position = _feet(RAPTORS[i][0], RAPTORS[i][1])
		if i == 1 or i == 3:
			m.set_meta(&"spiked", true)
		if RAPTORS[i].size() > 2:
			m.set_meta(&"critter", RAPTORS[i][2])
		_add(root, markers, m, "Raptor%d" % (i + 1))
	var power := _add(root, root, Node2D.new(), "PowerMarkers")
	var gem := Marker2D.new()
	gem.position = Vector2((int(RAGE[0]) + 0.5) * TILE, int(RAGE[2]) * TILE - 70.0)
	_add(root, power, gem, "FuryGem1")
	var gate := Marker2D.new()
	gate.position = Vector2((int(RAGE[1]) + 0.5) * TILE, int(RAGE[2]) * TILE)
	_add(root, power, gate, "RageGate1")

	var route := _add(root, root, Node2D.new(), "BotRoute")
	for i in ROUTE.size():
		var r: Array = ROUTE[i]
		var m := Marker2D.new()
		m.position = Vector2(float(r[1]) * TILE + TILE / 2.0, _feet_y(r[2]) if float(r[2]) == floorf(float(r[2])) else float(r[2]) * TILE)
		m.set_meta(&"do", r[0])
		_add(root, route, m, "Step%02d" % i)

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
	# Edge tiles (atlas x 0 / 2) only on a side open to the air.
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
