extends SceneTree
## Builds scenes/levels/nuages_5_1.tscn (world 5, level 1: the castle in the clouds).
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/build_nuages_5_1.gd
## Re-run after editing the layout; the scene file is fully regenerated.
##
## Units: tile columns / rows of 64 px; the bottom path is row GY. Rows above
## it are negative-going (GY - n): the level is TALL, the camera follows her
## up the sky tower. Jump budget of the heroine: ~3.4 tiles high, ~5.8 long.
## Every gap is <= 3 tiles or filled by a WIND CURRENT (UPDRAFTS) that catches
## her and lifts her; every step up > 2 tiles has a current right before it.
## Falling just puts her back on the last flag: nothing is ever lost.
##
## Signature mechanic: the WIND (docs/LEVEL_DESIGN.md, world 5), in 4 acts:
## Ki 0-58 (rainbow): currents over safe ground, a cloud wall only the wind
## climbs. Sho 59-128 (balloon): currents over pits, a moving cloud, two
## currents in a row. Ten 129-171 (castle): the sky tower, a staircase of
## currents with helpful gusts. Ketsu 172-231: the finale, a descent through a
## small medley of the other worlds (a vine, a geyser, an ice slab, a buoy and
## a conch, their critters), then the Nuagosaure (232-261) and the BRAVO screen.

const PowerProps := preload("res://tools/power_props.gd")
const LEVEL_SCRIPT := "res://scripts/level/level.gd"
const CHECKPOINT_SCRIPT := "res://scripts/level/checkpoint.gd"
const FINISH_SCRIPT := "res://scripts/level/finish_flag.gd"
const MOVING_SCRIPT := "res://scripts/level/moving_cloud.gd"
const UPDRAFT_SCRIPT := "res://scripts/level/updraft.gd"
const GUST_SCRIPT := "res://scripts/level/gust.gd"
const VINE_SCRIPT := "res://scripts/level/vine.gd"
const SECRET_SCRIPT := "res://scripts/level/secret_area.gd"
const SIGN_SCRIPT := "res://scripts/level/hint_sign.gd"
const CARRIER_SCRIPT := "res://scripts/level/carried_star.gd"
const LANDMARK_SCRIPT := "res://scripts/level/sky_landmark.gd"
const GEYSER_SCRIPT := "res://scripts/hazards/geyser.gd"
const BUOY_SCRIPT := "res://scripts/level/buoy.gd"
const TIDE_SHELL_SCRIPT := "res://scripts/level/tide_shell.gd"
const STAR_SCENE := "res://scenes/pickups/star.tscn"
const BOLT_SCENE := "res://scenes/pickups/bolt.tscn"
const TILESET := "res://assets/sprites/tiles/nuages/nuages_tileset.tres"
const ICE_TILESET := "res://assets/sprites/tiles/ice/ice_tileset.tres"
const OUT := "res://scenes/levels/nuages_5_1.tscn"
## Pink raptors (jungle green + 0.55 turns).
const RAPTOR_HUE_SHIFT := 0.55
## Top colour of nuages_far.jpg: fills the sky above the painted backgrounds.
const SKY_TOP := Color8(107, 162, 200)

const TILE := 64
const GY := 12
## Default island thickness (rows); below is open sky.
const THICKNESS := 3
const GRASS_TOP := 6

const GRASS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
const DIRT := [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]
const THIN := [Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)]
const ICE := [Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3)]

## Ground pieces: [first column, last column, surface row, thickness].
const GROUND: Array = [
	[0, 44, GY, 3],        # Ki: start (secret current at the far left), first
	                       # krakoukass alone, current before the wall
	[2, 5, GY - 10, 1],    # secret 1: the treasure cloud, above the start
	[45, 56, GY - 4, 7],   # Ki: the cloud wall (only the wind gets you up)
	[57, 66, GY, 3],       # Sho
	[73, 82, GY - 1, 3],   # Sho: after the first current over a pit
	[91, 100, GY - 1, 3],  # Sho: after the moving cloud
	[107, 118, GY - 3, 3], # Sho: the krakoukass with the big star
	[123, 124, GY - 4, 2], # Sho: little island between two currents
	[129, 140, GY - 1, 3], # Ten: foot of the sky tower
	[145, 149, GY - 5, 2], # Ten: tower ledge 1
	[154, 158, GY - 9, 2], # Ten: tower ledge 2
	[163, 167, GY - 13, 2], # Ten: tower ledge 3
	[161, 167, GY - 18, 2], # secret 2: floor of the room in the cloud
	[161, 167, GY - 21, 1], # secret 2: its roof
	[172, 190, GY - 17, 2], # Ketsu: summit (castle gate, a jungle vine)
	[191, 198, GY - 13, 2], # Ketsu: volcano step (geyser)
	[199, 208, GY - 9, 2],  # Ketsu: ice step (slippery slab)
	[209, 216, GY - 5, 2],  # Ketsu: beach step (buoy, conch)
	[217, 261, GY, 3],      # Ketsu: way to the arena (232-261)
]
## Solid cloud blocks: [first column, last column, first row, last row].
const SOLID: Array = [[161, 161, GY - 20, GY - 19]]
## The cloud room, covered by a fake cloud (no collision) until found:
## [first column, last column, first row, last row] (entry on the right).
const ROOM: Array = [162, 167, GY - 20, GY - 19]
## Thin one-way platforms: [first column, last column, row].
const PLATFORMS: Array = [[16, 19, GY - 5]]
## Slippery ice on the surface: [first column, last column, row].
const ICE_PATCHES: Array = [[200, 207, GY - 9]]
## Wind currents: [first column, last column, top row, bottom row, faint].
## She hovers with her body centre on the top row's top edge, so the land
## she drifts onto is at least one row lower.
const UPDRAFTS: Array = [
	[0, 1, GY - 11, GY, true],       # secret 1 (faint, a trail of stars)
	[12, 15, GY - 6, GY, false],     # Ki: over safe ground, to a platform
	[41, 44, GY - 5, GY, false],     # Ki: up the cloud wall
	[67, 72, GY - 5, GY + 3, false], # Sho: over a pit
	[101, 106, GY - 6, GY + 3, false], # Sho: over a pit, up to higher land
	[119, 122, GY - 7, GY + 3, false], # Sho: two in a row
	[125, 128, GY - 6, GY + 3, false],
	[141, 144, GY - 6, GY + 3, false], # Ten: the sky tower
	[150, 153, GY - 10, GY + 3, false],
	[159, 162, GY - 14, GY + 3, false],
	[168, 171, GY - 19, GY + 3, false], # also reaches the secret room
]
## Helpful gusts (the twist): [first column, last column, top row, bottom row, start offset s].
const GUSTS: Array = [
	[145, 149, GY - 7, GY - 5, 0.0],
	[154, 158, GY - 11, GY - 9, 1.5],
	[163, 167, GY - 15, GY - 13, 3.0],
	[173, 180, GY - 19, GY - 17, 0.5],
]
## Moving clouds: [start centre column (float), surface row, travel x tiles,
## travel y tiles, period, phase]. Flush with the islands on both sides.
const MOVING: Array = [[84.5, GY - 1, 6.0, 0.0, 6.0, 0.0]]
## Finale medley: a vine (jungle) [hook column, hook row, length, phase].
const VINES: Array = [[182.5, GY - 24, 224.0, 0.0]]
## Geysers (volcano): [column, surface row].
const GEYSERS: Array = [[194, GY - 13]]
## Beach: a buoy as a stepping stone (no tide here: it stays put), [left
## column, top row], and a conch on the sand, [column, surface row].
const BUOYS: Array = [[211, GY - 7]]
const TIDE_SHELLS: Array = [[215, GY - 5]]

const SPAWN_COL := 3
## A flag at the start of each act and before each new idea (<= 25 columns).
const CHECKPOINT_COLS: Array = [[19, GY], [29, GY], [47, GY - 4], [59, GY], [74, GY - 1],
		[92, GY - 1], [108, GY - 3], [130, GY - 1], [146, GY - 5], [155, GY - 9], [164, GY - 13],
		[173, GY - 17], [192, GY - 13], [200, GY - 9], [210, GY - 5], [218, GY]]
const FINISH_COL := 258
const ARENA_COL := 232
const ARENA_TILES := 30
const ARENA_SCRIPT := "res://scripts/level/boss_arena.gd"
const BOSS_SCENE := "res://scenes/enemies/nuagosaure_boss.tscn"
const NEXT_LEVEL := "res://scenes/ui/ending.tscn"
## Wordless hint signs: [column, surface row, button, arrow].
const SIGNS: Array = [[8, GY, "A", "up"], [111, GY - 3, "X", "up"], [136, GY - 1, "A", "up"]]
## Landmarks (one per act): [kind, column (float), row of their foot].
const LANDMARKS: Array = [["rainbow", 14.0, GY], ["balloon", 96.0, GY - 1], ["castle", 180.0, GY - 17]]

## Star arcs: [centre column (float), surface row under the arc, count,
## width in tiles, height in px].
const STAR_ARCS: Array = [
	[17.5, GY - 5, 3, 2.4, 30.0],  # platform at the top of the first current
	[26.0, GY, 3, 3.0, 120.0],     # a hop
	[50.5, GY - 4, 4, 6.0, 40.0],  # on the cloud wall
	[87.0, GY - 1, 3, 4.0, 120.0], # moving cloud
	[112.0, GY - 3, 3, 4.0, 40.0], # under the krakoukass
	[147.0, GY - 5, 3, 3.0, 30.0], # tower ledges
	[156.0, GY - 9, 3, 3.0, 30.0],
	[165.0, GY - 13, 3, 3.0, 30.0],
	[182.5, GY - 17, 5, 5.0, 70.0], # along the vine's swing
	[203.5, GY - 9, 5, 7.0, 40.0], # ice slide
]
## Vertical star trails (show where the wind goes): [column (float), bottom
## row, top row, count].
const STAR_TRAILS: Array = [
	[0.5, GY - 2, GY - 9, 3],     # secret 1: up the faint current
	[13.5, GY - 1, GY - 5, 3],
	[69.5, GY - 2, GY - 5, 2],
	[142.5, GY - 2, GY - 5, 2],
	[151.5, GY - 6, GY - 9, 2],
	[160.5, GY - 10, GY - 13, 2],
	[169.5, GY - 14, GY - 18, 2],
	[194.0, GY - 15, GY - 19, 3], # geyser
	[212.0, GY - 8, GY - 10, 3],  # above the buoy
]
## Single stars: [column (float), row (float)]. Two lead into the cloud room.
const STAR_POINTS: Array = [[168.3, GY - 19.5], [167.6, GY - 19.5]]
## Big stars (worth 5), one per secret: [column (float), row (float)].
## The third one is carried by the krakoukass CARRIER (see below).
const BIG_STARS: Array = [
	[4.0, GY - 11.0],  # secret 1: the treasure cloud on top of the faint current
	[164.0, GY - 19.5], # secret 2: inside the cloud room
	[113.0, GY - 5.0], # secret 3: carried, falls when the krakoukass pops
]
const CARRIER := "Krakoukass3"
const BOLTS: Array = [[10, GY, 60], [50, GY - 4, 60], [96, GY - 1, 60], [134, GY - 1, 60], [178, GY - 17, 60], [220, GY, 60]]
## Enemy markers. Ground walkers: [column, surface row] (at their feet).
## Flyers: [column, row] (centre of flight), always walkable under.
const RAPTORS: Array = [[22, GY], [62, GY], [79, GY - 1], [96, GY - 1], [133, GY - 1], [188, GY - 17]]
const KRAKOUKASS: Array = [[36, GY - 6], [78, GY - 7], [113, GY - 7], [226, GY - 6]]
const SAUSAGE_DOGS: Array = [[197, GY - 13]]
const BODYBUILDERS: Array = [[223, GY]]
## AI-painted layers (assets/ai/background, 2084x960), scaled to 1080 px high.
const BACKGROUNDS: Array = [
	["bg_1_sky", 0.1, "res://assets/ai/background/nuages_far.jpg"],
	["bg_2_clouds", 0.3, "res://assets/ai/background/nuages_mid.png"],
	["bg_3_puffs", 0.55, "res://assets/ai/background/nuages_near.png"],
]
const BG_SCALE := 1080.0 / 960.0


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

	# Plain sky behind everything (the tower goes higher than the paintings).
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
		parallax.repeat_size = Vector2(2344, 0)
		parallax.repeat_times = 3
		_add(root, background, parallax, String(layer[0]).to_pascal_case())
		var sprite := Sprite2D.new()
		sprite.texture = load(layer[2])
		sprite.scale = Vector2(BG_SCALE, BG_SCALE)
		sprite.centered = false
		sprite.position = Vector2(0, (GY + THICKNESS) * TILE - 1080)
		_add(root, parallax, sprite, "Sprite2D")

	var landmarks := _add(root, root, Node2D.new(), "Landmarks")
	for i in LANDMARKS.size():
		var lm: Array = LANDMARKS[i]
		var node := Node2D.new()
		node.set_script(load(LANDMARK_SCRIPT))
		node.position = Vector2(float(lm[1]) * TILE + TILE / 2.0, _feet_y(lm[2]) + 10)
		node.set(&"kind", lm[0])
		if lm[0] == "castle":
			node.set(&"height", 9.0 * TILE)
		_add(root, landmarks, node, String(lm[0]).to_pascal_case())

	# Soft drifting sparkles in the sky (the whole height).
	var drift := CPUParticles2D.new()
	drift.amount = 120
	drift.lifetime = 5.0
	drift.preprocess = 5.0
	drift.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	drift.emission_rect_extents = Vector2(131 * TILE, 15 * TILE)
	drift.position = Vector2(131 * TILE, (GY - 10) * TILE)
	drift.direction = Vector2.LEFT
	drift.spread = 20.0
	drift.initial_velocity_min = 30.0
	drift.initial_velocity_max = 90.0
	drift.gravity = Vector2.ZERO
	drift.scale_amount_min = 2.0
	drift.scale_amount_max = 5.0
	drift.color = Color(1, 1, 1, 0.6)
	_add(root, root, drift, "Drift")

	var updrafts := _add(root, root, Node2D.new(), "Updrafts")
	for i in UPDRAFTS.size():
		var u: Array = UPDRAFTS[i]
		var area := Area2D.new()
		area.set_script(load(UPDRAFT_SCRIPT))
		area.position = Vector2(int(u[0]) * TILE, int(u[2]) * TILE)
		area.set(&"size", Vector2((int(u[1]) - int(u[0]) + 1) * TILE, (int(u[3]) - int(u[2])) * TILE))
		area.set(&"faint", u[4])
		_add(root, updrafts, area, "Updraft%d" % (i + 1))

	var ground := TileMapLayer.new()
	ground.tile_set = load(TILESET)
	_paint(ground)
	_add(root, root, ground, "Ground")

	var ice := TileMapLayer.new()
	ice.tile_set = load(ICE_TILESET)
	for p: Array in ICE_PATCHES:
		for c in range(p[0], p[1] + 1):
			var side := 0 if c == p[0] else (2 if c == p[1] else 1)
			ice.set_cell(Vector2i(c, p[2]), 0, ICE[side])
	_add(root, root, ice, "Ice")

	# Fake cloud in front of the secret room: drawn in front, no collision.
	var cover := TileMapLayer.new()
	cover.tile_set = ground.tile_set
	cover.collision_enabled = false
	cover.z_index = 5
	for c in range(ROOM[0], ROOM[1] + 1):
		for r in range(ROOM[2], ROOM[3] + 1):
			cover.set_cell(Vector2i(c, r), 0, DIRT[1])
	_add(root, root, cover, "Foreground")

	var secrets := _add(root, root, Node2D.new(), "Secrets")
	var room_zone := Area2D.new()
	room_zone.set_script(load(SECRET_SCRIPT))
	room_zone.position = Vector2(ROOM[0] * TILE, ROOM[2] * TILE)
	room_zone.set(&"size", Vector2((ROOM[1] - ROOM[0] + 1) * TILE, (ROOM[3] - ROOM[2] + 1) * TILE))
	_add(root, secrets, room_zone, "CloudRoom")
	room_zone.set(&"cover_path", room_zone.get_path_to(cover))

	var gusts := _add(root, root, Node2D.new(), "Gusts")
	for i in GUSTS.size():
		var g: Array = GUSTS[i]
		var area := Area2D.new()
		area.set_script(load(GUST_SCRIPT))
		area.position = Vector2(int(g[0]) * TILE, int(g[2]) * TILE)
		area.set(&"size", Vector2((int(g[1]) - int(g[0]) + 1) * TILE, (int(g[3]) - int(g[2])) * TILE + GRASS_TOP))
		area.set(&"offset", float(g[4]))
		_add(root, gusts, area, "Gust%d" % (i + 1))

	var vines := _add(root, root, Node2D.new(), "Vines")
	for i in VINES.size():
		var v: Array = VINES[i]
		var vine := Node2D.new()
		vine.set_script(load(VINE_SCRIPT))
		vine.position = Vector2(float(v[0]) * TILE + TILE / 2.0, int(v[1]) * TILE)
		vine.set(&"length", float(v[2]))
		vine.set(&"phase", float(v[3]))
		_add(root, vines, vine, "Vine%d" % (i + 1))

	var medley := _add(root, root, Node2D.new(), "Medley")
	for i in GEYSERS.size():
		var geyser := Area2D.new()
		geyser.set_script(load(GEYSER_SCRIPT))
		geyser.position = _feet(GEYSERS[i][0], GEYSERS[i][1])
		_add(root, medley, geyser, "Geyser%d" % (i + 1))
	for i in BUOYS.size():
		var buoy := AnimatableBody2D.new()
		buoy.set_script(load(BUOY_SCRIPT))
		buoy.set(&"tiles", 2)
		buoy.position = Vector2((int(BUOYS[i][0]) + 1) * TILE, _feet_y(BUOYS[i][1]))
		_add(root, medley, buoy, "Buoy%d" % (i + 1))
	for i in TIDE_SHELLS.size():
		var conch := Node2D.new()
		conch.set_script(load(TIDE_SHELL_SCRIPT))
		conch.position = _feet(TIDE_SHELLS[i][0], TIDE_SHELLS[i][1])
		_add(root, medley, conch, "Conch%d" % (i + 1))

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

	var movers := _add(root, root, Node2D.new(), "MovingClouds")
	for i in MOVING.size():
		var m: Array = MOVING[i]
		var cloud := AnimatableBody2D.new()
		cloud.set_script(load(MOVING_SCRIPT))
		cloud.position = Vector2(float(m[0]) * TILE, _feet_y(m[1]))
		cloud.set(&"travel", Vector2(float(m[2]), float(m[3])) * TILE)
		cloud.set(&"period", float(m[4]))
		cloud.set(&"phase", float(m[5]))
		_add(root, movers, cloud, "MovingCloud%d" % (i + 1))

	var pickups := _add(root, root, Node2D.new(), "Pickups")
	var points: Array[Vector2] = []
	for arc: Array in STAR_ARCS:
		points.append_array(_arc(arc))
	for trail: Array in STAR_TRAILS:
		for k in int(trail[3]):
			var t := float(k) / maxf(1.0, float(trail[3]) - 1.0)
			points.append(Vector2(float(trail[0]) * TILE + TILE / 2.0, lerpf(float(trail[1]), float(trail[2]), t) * TILE))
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

	var carrier := Node2D.new()
	carrier.set_script(load(CARRIER_SCRIPT))
	carrier.set(&"enemy_name", CARRIER)
	_add(root, root, carrier, "StarCarrier")
	carrier.set(&"star_path", carrier.get_path_to(pickups.get_node("BigStar3")))

	var markers := _add(root, root, Node2D.new(), "EnemyMarkers")
	for i in RAPTORS.size():
		_marker(root, markers, "Raptor%d" % (i + 1), _feet(RAPTORS[i][0], RAPTORS[i][1]))
	for i in SAUSAGE_DOGS.size():
		_marker(root, markers, "SausageDog%d" % (i + 1), _feet(SAUSAGE_DOGS[i][0], SAUSAGE_DOGS[i][1]))
	for i in BODYBUILDERS.size():
		_marker(root, markers, "Bodybuilder%d" % (i + 1), _feet(BODYBUILDERS[i][0], BODYBUILDERS[i][1]))
	for i in KRAKOUKASS.size():
		_marker(root, markers, "Krakoukass%d" % (i + 1),
				Vector2(KRAKOUKASS[i][0] * TILE + TILE / 2.0, KRAKOUKASS[i][1] * TILE))

	PowerProps.apply(root)
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err == OK:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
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
	for s: Array in SOLID:
		for c in range(s[0], s[1] + 1):
			for r in range(s[2], s[3] + 1):
				layer.set_cell(Vector2i(c, r), 0, DIRT[1])
	for p: Array in PLATFORMS:
		for c in range(p[0], p[1] + 1):
			var side := 0 if c == p[0] else (2 if c == p[1] else 1)
			layer.set_cell(Vector2i(c, p[2]), 0, THIN[side])
	# The ice slab replaces the cloud surface there (Ice layer).
	for p: Array in ICE_PATCHES:
		for c in range(p[0], p[1] + 1):
			layer.erase_cell(Vector2i(c, p[2]))
