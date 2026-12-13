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
## Main ground row and the deepest dirt row. The chimney (act 3) climbs ~30
## rows above GY: the camera follows her up (Level.camera_limits).
const GY := 12
const BOTTOM := 15
## Collision top of grass tiles inside the tile (see build_jungle_tileset.gd).
const GRASS_TOP := 6

const GRASS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
const DIRT := [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]
const STONE := Vector2i(3, 0)
const BRIDGE := Vector2i(3, 1)
const THIN := [Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)]

## Layout: 4 acts around the signature mechanic, ROCK RAFTS on lava and
## RHYTHMIC GEYSERS (docs/LEVEL_DESIGN.md): Ki 0-58 (first raft over a wide
## pool with a bank on each side, first sausage dog alone), Sho 59-127 (rafts
## that relay each other, geyser elevators to stars, obsidian bridge), Ten
## 128-152 (THE CHIMNEY: a 30-row climb on geyser elevators and small ledges),
## Ketsu 153-193 (rock slide down, a last easy raft), then the Ankylosaure
## arena 194-223. Pits wider than 3 tiles always have a raft (see RAFTS).
## Ground pieces: [first column, last column, surface row] (filled down to BOTTOM).
const GROUND: Array = [
	[0, 2, GY],         # secret 3: islet reached by the raft that drifts LEFT
	[9, 24, GY],        # Ki: gentle start, first sausage dog alone
	[35, 44, GY],       # Ki: after the first raft
	[45, 58, GY - 3],   # Ki: cliff with the lava fall (cave hidden inside)
	[61, 70, GY],       # Sho: first geyser elevator
	[85, 92, GY],       # Sho: after the two relay rafts
	[101, 110, GY],     # Sho: after the obsidian bridge, second elevator
	[123, 127, GY],     # Sho: rest before the chimney
	[128, 145, GY],     # Ten: chimney floor
	[146, 152, GY - 30], # Ten: the smoking summit (top of the mountain)
	[173, 180, GY],     # Ketsu: bottom of the slide, geyser fireworks
	[188, 223, GY],     # Ketsu: rest + Ankylosaure arena (194-223)
]
## Solid walls painted from `top` down to BOTTOM: [first column, last column, top row].
const WALLS: Array = [
	[128, 129, GY - 28], # left side of the chimney (tunnel cut at its foot)
]
## Tunnel into the chimney: [first column, last column, first row, last row] erased.
const TUNNEL: Array = [128, 129, GY - 3, GY - 1]
## Cave behind the lava fall (secret 1), dug in the cliff at ground level and
## hidden by a fake rock face (Foreground, no collision): [c0, c1, r0, r1].
const CAVE: Array = [45, 50, GY - 2, GY - 1]
## Rock slide (Ketsu): steps of 3 rows, 2 columns wide, from the summit down.
const SLIDE_FIRST_COL := 153
const SLIDE_STEPS := 10
## Thin one-way platforms: [first column, last column, row].
const PLATFORMS: Array = [
	[40, 42, GY - 2],   # Ki: hop up to the cliff
	[64, 68, GY - 5],   # Sho: geyser elevator 1 (stars)
	[104, 108, GY - 5], # Sho: geyser elevator 2 (stars, bolt)
	# The chimney: geyser (5 rows) / hop (2 rows) / hop, zig-zag up.
	[134, 139, GY - 5],
	[141, 144, GY - 7],
	[140, 144, GY - 12],
	[135, 138, GY - 14],
	[130, 133, GY - 16],
	[130, 134, GY - 21],
	[136, 139, GY - 23],
	[141, 144, GY - 25],
	[141, 145, GY - 30],
	# Secret 2: a side ledge left of the top, its geyser and the nest above.
	[134, 137, GY - 29],
	[133, 137, GY - 34],
]
## Obsidian bridge over the lava (Sho landmark): [first column, last column, row].
const BRIDGES: Array = [[93, 100, GY - 1]]
const STONES: Array = []

## Rock rafts on the lava: [left column at start, tiles, travel in tiles
## (negative = to the left), round trip seconds, phase]. They start and end
## flush with a bank (or with the next relay raft).
## They wait at their start until she climbs on (scripts/level/lava_raft.gd).
const RAFTS: Array = [
	[6, 3, -3, 6.0, 0.0],    # secret 3: drifts LEFT from the start to the islet
	[25, 3, 7, 9.0, 0.0],    # Ki: the first raft, bank to bank
	[71, 3, 4, 7.0, 0.0],    # Sho: relay rafts: the first one brings her to
	[78, 3, 4, 7.0, 0.0],    # the second, waiting in the middle of the lava
	[111, 3, 9, 11.0, 0.0],  # Sho: long ride under the pterodactyl
	[181, 3, 4, 6.0, 0.0],   # Ketsu: victory raft
]
## Geysers: [column, surface row, rhythmic, phase]. Rhythmic ones are elevators
## (1.5 s on / 1.5 s off, 1 s of bubbling warning): stand and wait.
const GEYSERS: Array = [
	[66, GY, true, 0.0],
	[106, GY, true, 0.5],
	[137, GY, true, 0.0],
	[143, GY - 7, true, 0.3],
	[131, GY - 16, true, 0.6],
	[143, GY - 25, true, 0.0],
	[135, GY - 29, true, 0.5], # secret 2
	[176, GY, false, 0.0],     # Ketsu: fireworks trampoline
]

const SPAWN_COL := 12
## A flag at the start of each act, before each new idea and every 2 ledges
## of the chimney (<= 25 columns apart).
const CHECKPOINT_COLS: Array = [
	[23, GY], [36, GY], [52, GY - 3], [62, GY], [86, GY], [102, GY], [124, GY],
	[132, GY], [141, GY - 7], [133, GY - 16], [141, GY - 25], [148, GY - 30],
	[173, GY], [189, GY],
]
const FINISH_COL := 220
const ARENA_COL := 194
const ARENA_TILES := 30
const ARENA_SCRIPT := "res://scripts/level/boss_arena.gd"
const BOSS_SCENE := "res://scenes/enemies/ankylosaure_boss.tscn"
const RAFT_SCRIPT := "res://scripts/level/lava_raft.gd"
const SECRET_SCRIPT := "res://scripts/level/secret_area.gd"
const SIGN_SCRIPT := "res://scripts/level/hint_sign.gd"
const BUSH_SCALE := 1.3
const BUSH_COLS: Array = [[39, GY], [91, GY]]
## Wordless hint signs: [column, surface row, button, arrow].
const SIGNS: Array = [[15, GY, "A", "up"], [22, GY, "A", "right"], [130, GY, "A", "up"]]

## Star arcs: [centre column (float), surface row under the arc, count,
## width in tiles, height in px].
const STAR_ARCS: Array = [
	[17.0, GY, 3, 4.0, 40.0],       # first steps
	[29.0, GY, 4, 5.0, 30.0],       # riding the first raft
	[44.5, GY, 3, 2.0, 0.0],        # into the lava fall (hint to the cave)
	[50.5, GY - 3, 3, 4.0, 40.0],   # cliff top
	[66.0, GY - 5, 3, 3.0, 30.0],   # geyser elevator 1
	[78.0, GY, 3, 4.0, 40.0],       # relay rafts
	[96.5, GY - 1, 3, 5.0, 60.0],   # obsidian bridge
	[106.0, GY - 5, 3, 3.0, 30.0],  # geyser elevator 2
	[116.5, GY, 4, 7.0, 40.0],      # long raft ride
	[137.0, GY - 5, 3, 3.0, 30.0],  # chimney ledges...
	[142.0, GY - 12, 3, 3.0, 30.0],
	[131.5, GY - 21, 3, 3.0, 30.0],
	[148.5, GY - 30, 3, 4.0, 40.0], # summit
	[153.5, GY - 27, 1, 0.0, 0.0],  # down the slide, one per other step
	[157.5, GY - 21, 1, 0.0, 0.0],
	[161.5, GY - 15, 1, 0.0, 0.0],
	[165.5, GY - 9, 1, 0.0, 0.0],
	[169.5, GY - 3, 1, 0.0, 0.0],
	[176.0, GY - 6, 3, 2.0, 40.0],  # fireworks geyser
	[184.0, GY, 3, 3.0, 30.0],      # victory raft
]
## Big stars (worth 5), one per secret: [x column (float), y row (float)].
const BIG_STARS: Array = [
	[48.0, GY - 1.0],    # secret 1: cave behind the lava fall
	[135.0, GY - 35.5],  # secret 2: nest above the chimney (side geyser)
	[1.0, GY - 1.0],     # secret 3: islet left of the start (raft going left)
]
## Bolts: [column, surface row, height above the ground in px].
const BOLTS: Array = [
	[19, GY, 60], [67, GY - 5, 60], [107, GY - 5, 60], [150, GY - 30, 60], [186, GY, 60],
]
## Enemy markers: [column, surface row] (feet). The first sausage dog is
## alone on flat ground. Nobody near the rafts nor inside the chimney.
const RAPTORS: Array = [[56, GY - 3], [179, GY]]
const SAUSAGE_DOGS: Array = [[20, GY], [88, GY], [108, GY], [191, GY]]
## Pterodactyls fly 8-9 rows up, well above the bridge and the rafts.
const PTERODACTYLS: Array = [[96, GY - 8], [116, GY - 9]]
## Decorations: [texture name, column (float), surface row, flip].
const DECOR: Array = [
	["rock", 0.5, GY, false], ["dino_bones", 10.0, GY, false], ["rock", 14.0, GY, true],
	["rock", 36.5, GY, false], ["dino_bones", 38.0, GY, true],
	["rock", 54.0, GY - 3, false], ["dino_bones", 63.0, GY, false], ["rock", 69.0, GY, true],
	["rock", 86.0, GY, false], ["dino_bones", 91.0, GY, true], ["rock", 102.0, GY, false],
	["dino_bones", 124.0, GY, true], ["rock", 146.5, GY - 30, false], ["dino_bones", 151.5, GY - 30, true],
	["rock", 179.0, GY, true], ["dino_bones", 196.0, GY, true], ["rock", 205.0, GY, false],
	["rock", 215.0, GY, false],
]
const BACKGROUNDS: Array = [["bg_1_sky", 0.1], ["bg_2_hills", 0.35], ["bg_3_spires", 0.6]]
const BG_DIR := "res://assets/sprites/tiles/volcano/painted/"
## Night sky above the painted backdrop (the chimney climbs past it).
const HIGH_SKY_TOP := Color("#1c1030")
const HIGH_SKY_BOTTOM := Color("#3c2b60")
const CHIMNEY_INSIDE := Color("#3a1d18")
## Width of the lava river (columns).
const LEVEL_COLS := 224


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

	# Night sky above the painted backdrop (y < 0): the chimney climbs into it.
	var sky := Polygon2D.new()
	var sky_top := -40.0 * TILE
	sky.polygon = PackedVector2Array([Vector2(-2 * TILE, sky_top), Vector2((LEVEL_COLS + 2) * TILE, sky_top),
			Vector2((LEVEL_COLS + 2) * TILE, 8.0), Vector2(-2 * TILE, 8.0)])
	sky.vertex_colors = PackedColorArray([HIGH_SKY_TOP, HIGH_SKY_TOP, HIGH_SKY_BOTTOM, HIGH_SKY_BOTTOM])
	_add(root, root, sky, "HighSky")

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
	# Inside of the chimney: dark warm rock behind the ledges.
	var inside := ColorRect.new()
	inside.color = CHIMNEY_INSIDE
	inside.position = Vector2(128 * TILE, (GY - 36) * TILE)
	inside.size = Vector2(18 * TILE, 36 * TILE)
	_add(root, root, inside, "ChimneyInside")
	# Smoke rising from the summit (landmark of act 3).
	var smoke := CPUParticles2D.new()
	smoke.amount = 40
	smoke.lifetime = 4.0
	smoke.preprocess = 4.0
	smoke.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	smoke.emission_rect_extents = Vector2(8 * TILE, 10)
	smoke.position = Vector2(137 * TILE, (GY - 31) * TILE)
	smoke.direction = Vector2.UP
	smoke.spread = 20.0
	smoke.initial_velocity_min = 30.0
	smoke.initial_velocity_max = 70.0
	smoke.gravity = Vector2(10, -10)
	smoke.scale_amount_min = 18.0
	smoke.scale_amount_max = 34.0
	smoke.color = Color(0.55, 0.48, 0.5, 0.35)
	_add(root, root, smoke, "SummitSmoke")
	var lava := ColorRect.new()
	lava.color = LAVA_COLOR
	lava.position = Vector2(-64, GY * TILE + 40)
	lava.size = Vector2((LEVEL_COLS + 2) * TILE, 6 * TILE)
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
	embers.emission_rect_extents = Vector2(LEVEL_COLS * TILE / 2.0, 20)
	embers.position = Vector2(LEVEL_COLS * TILE / 2.0, GY * TILE + 40)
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

	# Lava fall pouring down the cliff face, in front of the hidden cave.
	var fall := ColorRect.new()
	fall.color = LAVA_COLOR
	fall.position = Vector2(CAVE[0] * TILE - 20, (GY - 3) * TILE + GRASS_TOP)
	fall.size = Vector2(56, 3 * TILE + 34)
	var fall_material := ShaderMaterial.new()
	fall_material.shader = load(LAVA_SHADER)
	fall_material.set_shader_parameter(&"rect_size", fall.size)
	fall.material = fall_material
	fall.z_index = 6
	_add(root, root, fall, "LavaFall")

	# Fake rock face over the cave: drawn in front, no collision.
	var cover := TileMapLayer.new()
	cover.tile_set = ground.tile_set
	cover.collision_enabled = false
	cover.self_modulate = WARM
	cover.z_index = 5
	for c in range(CAVE[0], CAVE[1] + 1):
		for r in range(CAVE[2], CAVE[3] + 1):
			cover.set_cell(Vector2i(c, r), 0, DIRT[0] if c == CAVE[0] else DIRT[1])
	_add(root, root, cover, "Foreground")

	var rafts := _add(root, root, Node2D.new(), "Rafts")
	for i in RAFTS.size():
		var rf: Array = RAFTS[i]
		var raft := AnimatableBody2D.new()
		raft.set_script(load(RAFT_SCRIPT))
		raft.position = Vector2((float(rf[0]) + float(rf[1]) / 2.0) * TILE, _feet_y(GY))
		raft.set(&"tiles", int(rf[1]))
		raft.set(&"travel", Vector2(float(rf[2]) * TILE, 0))
		raft.set(&"period", float(rf[3]))
		raft.set(&"phase", float(rf[4]))
		_add(root, rafts, raft, "Raft%d" % (i + 1))

	var signs := _add(root, root, Node2D.new(), "Signs")
	for i in SIGNS.size():
		var sg: Array = SIGNS[i]
		var sign_node := Node2D.new()
		sign_node.set_script(load(SIGN_SCRIPT))
		sign_node.position = _feet(sg[0], sg[1])
		sign_node.set(&"button", sg[2])
		sign_node.set(&"arrow", sg[3])
		_add(root, signs, sign_node, "HintSign%d" % (i + 1))

	var secrets := _add(root, root, Node2D.new(), "Secrets")
	var cave_zone := Area2D.new()
	cave_zone.set_script(load(SECRET_SCRIPT))
	cave_zone.position = Vector2(CAVE[0] * TILE, CAVE[2] * TILE)
	cave_zone.set(&"size", Vector2((CAVE[1] - CAVE[0] + 1) * TILE, (CAVE[3] - CAVE[2] + 1) * TILE))
	_add(root, secrets, cave_zone, "LavaFallCave")
	cave_zone.set(&"cover_path", cave_zone.get_path_to(cover))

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

	for i in GEYSERS.size():
		var g: Array = GEYSERS[i]
		var geyser := Area2D.new()
		geyser.set_script(load(GEYSER_SCRIPT))
		geyser.position = _feet(g[0], g[1])
		geyser.set(&"rhythm", g[2])
		geyser.set(&"phase", g[3])
		_add(root, hazards, geyser, "Geyser%d" % (i + 1))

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
	for k in SLIDE_STEPS:
		var c0 := SLIDE_FIRST_COL + 2 * k
		var top := GY - 30 + 3 * (k + 1)
		for c in range(c0, c0 + 2):
			layer.set_cell(Vector2i(c, top), 0, GRASS[1])
			for r in range(top + 1, BOTTOM + 1):
				layer.set_cell(Vector2i(c, r), 0, DIRT[1])
	for w: Array in WALLS:
		for c in range(w[0], w[1] + 1):
			for r in range(w[2], BOTTOM + 1):
				layer.set_cell(Vector2i(c, r), 0, GRASS[1] if r == w[2] else DIRT[1])
	for c in range(TUNNEL[0], TUNNEL[1] + 1):
		for r in range(TUNNEL[2], TUNNEL[3] + 1):
			layer.erase_cell(Vector2i(c, r))
		layer.set_cell(Vector2i(c, TUNNEL[3] + 1), 0, GRASS[1])
	for c in range(CAVE[0], CAVE[1] + 1):
		for r in range(CAVE[2], CAVE[3] + 1):
			layer.erase_cell(Vector2i(c, r))
		layer.set_cell(Vector2i(c, CAVE[3] + 1), 0, GRASS[1])


## Painted decor (PR 37) when it exists, else the SVG.
static func _decor_path(decor_name: String) -> String:
	var painted := DIR + "painted/%s.png" % decor_name
	return painted if ResourceLoader.exists(painted) else DIR + "decor/%s.svg" % decor_name
