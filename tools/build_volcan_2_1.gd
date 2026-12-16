extends SceneTree
## Builds scenes/levels/volcan_2_1.tscn (world 1, level 1) from the layout below.
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/build_volcan_2_1.gd
## Re-run after editing the layout; the scene file is fully regenerated.
##
## Layout: 4 acts around the signature mechanics, the LAVA RAFTS and the
## rhythmic GEYSERS (docs/LEVEL_DESIGN.md): Ki 0-62 (first raft over a wide
## lava pit, first sausage dog), Sho 63-136 (rafts in relay, geysers as lifts
## to stars), Ten 137-152 (the CHIMNEY: a tall climb on rhythmic geysers,
## the camera follows up to row -21), Ketsu 153-262 (rock slide down, an
## honour raft, then the Ankylosaure arena 228-257). Pits wider than 3 tiles
## always have a raft (see RAFT_PITS); the layout test skips those columns.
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
	[0, 26, GY],       # Ki: gentle start, first sausage dog alone
	[38, 62, GY],      # Ki: after the first raft; hidden cellar at 48-53
	[71, 75, GY],      # Sho: island between two rafts
	[85, 112, GY],     # Sho: geysers as lifts to stars
	[119, 152, GY],    # Ten: rest, then the chimney floor (140-149)
	[195, 212, GY],    # Ketsu: flat run after the rock slide
	[223, 262, GY],    # Ketsu: after the honour raft, boss arena 228-257
]
## The rock slide: a staircase of 2 columns per row going down from the top
## of the chimney: first column, row of the first step, number of steps.
const SLIDE := [153, -9, 21]
## Chimney (Ten): columns 140-149 inside, walls on both sides.
const CHIMNEY_LEFT_WALL: Array = [137, 139, -21, 8]   # columns, top row, last row (door below)
const CHIMNEY_RIGHT_WALL: Array = [150, 152, -10, GY - 1]
## Thin one-way platforms: [first column, last column, row].
const PLATFORMS: Array = [
	[95, 98, GY - 5],    # Sho: reached by the first geyser lift
	[104, 107, GY - 5],  # Sho: reached by the second geyser lift
	# Chimney ledges span the whole chimney: a child who holds right stays
	# against the right wall, where a geyser waits on every floor (issue #90).
	[140, 149, GY - 5],
	[140, 149, 2],
	[140, 149, -3],
	[140, 149, -8],
	[145, 149, -13],     # the top of the chimney
]
const BRIDGES: Array = []
const STONES: Array = []
## Hidden cellar behind the lava fall: [first column, last column, floor row].
const CELLAR: Array = [48, 53, GY + 2]
## Lava pits crossed by a raft: [first lava column, last lava column, phase].
## The raft starts flush with the bank on the left and ends flush with the
## bank on the right.
const RAFT_PITS: Array = [
	[27, 37, 0.0],     # Ki: very wide, a bank on each side
	[63, 70, 0.0],     # Sho: relay 1
	[76, 84, 0.0],     # Sho: relay 2 (the secret raft passes above it)
	[113, 118, 0.0],   # Sho: short one
	[213, 222, 0.0],   # Ketsu: honour raft
]
const RAFT_TILES := 3
## The secret raft goes the other way, 2.7 tiles above the relay-2 raft.
const SECRET_RAFT_PIT := 2
const SECRET_RAFT_TILES := 4
const SECRET_RAFT_LIFT := 175.0
const RAFT_SCRIPT := "res://scripts/level/lava_raft.gd"
const SECRET_SCRIPT := "res://scripts/level/secret_area.gd"
const SIGN_SCRIPT := "res://scripts/level/hint_sign.gd"
## Rhythm of all geysers: 3 s cycle, active 1.5 s, warning the last 1 s of the rest.
const GEYSER_PERIOD := 3.0
const GEYSER_ACTIVE := 1.5
const GEYSER_WARNING := 1.0
## The chimney geysers stay up longer (a 6-year-old never waits more than a
## second on a floor; the bot waited 3 s, issue #153).
const CHIMNEY_ACTIVE := 2.2
const CHIMNEY_WARNING := 0.5
const CHIMNEY_FIRST_COL := 143

const SPAWN_COL := 3
## A flag at the start of each act and before each new idea (<= 25 columns).
const CHECKPOINT_COLS: Array = [[22, GY], [41, GY], [60, GY], [73, GY], [88, GY], [108, GY],
		[122, GY], [135, GY], [147, 2], [147, -8], [145, -13], [169, -1], [189, 9], [200, GY],
		[210, GY], [225, GY]]
const FINISH_COL := 255
const ARENA_COL := 228
const ARENA_TILES := 30
const ARENA_SCRIPT := "res://scripts/level/boss_arena.gd"
const BOSS_SCENE := "res://scenes/enemies/ankylosaure_boss.tscn"
const BUSH_SCALE := 1.3
## No bush in the Ketsu run: a stomp on the raptor at 200 landed on it.
const BUSH_COLS: Array = [[59, GY], [110, GY], [125, GY]]
## Geysers: [column, surface row, phase 0..1]. All rhythmic (they launch only
## while erupting). Every pit has a raft: geysers only lift to stars and up
## the chimney.
const GEYSER_COLS: Array = [
	[92, GY, 0.0], [101, GY, 0.5],
	# Chimney: one geyser per floor, stacked against the right wall, so that
	# holding right is enough to climb (no zig-zag to the left).
	[143, GY, 0.5], [149, GY, 0.0], [149, GY - 5, 0.5], [149, 2, 0.0], [149, -3, 0.5], [149, -8, 0.0],
	[148, -13, 0.0],   # optional: lifts to the big star above the chimney
]
## Wordless hint signs: [column, surface row, button, arrow].
const SIGNS: Array = [
	[24, GY, "A", "right"], [74, GY, "A", "up"], [89, GY, "A", "up"], [141, GY, "A", "up"],
	[149, -13, "A", "up"],
]

## Star arcs: [centre column (float), surface row under the arc, count,
## width in tiles, height in px].
const STAR_ARCS: Array = [
	[9.0, GY, 3, 4.0, 40.0],       # first steps
	[32.5, GY, 5, 7.0, 70.0],      # along the first raft's trip
	[50.5, GY, 3, 4.0, 70.0],      # leads over the secret cellar
	[66.5, GY, 3, 4.0, 70.0],      # relay 1
	[80.0, GY, 3, 5.0, 70.0],      # relay 2
	[96.5, GY - 5, 3, 3.0, 30.0],  # geyser lift 1
	[105.5, GY - 5, 3, 3.0, 30.0], # geyser lift 2
	[115.5, GY, 3, 4.0, 60.0],     # short raft
	[147.0, GY - 5, 2, 1.5, 20.0], # chimney ledges, on the way to the wall
	[147.0, 2, 2, 1.5, 20.0],
	[147.0, -3, 2, 1.5, 20.0],
	[147.0, -8, 2, 1.5, 20.0],
	[147.0, -13, 3, 2.0, 20.0],    # the top
	[158.0, -7, 3, 3.0, 40.0],     # rock slide
	[217.5, GY, 3, 6.0, 60.0],     # honour raft
]
## Big stars (worth 5), one per secret: [x column (float), y row (float)].
const BIG_STARS: Array = [
	[50.5, GY + 1.0],  # secret 1: hidden cave behind the lava fall
	[148.0, -18.0],    # secret 2: above the chimney (optional geyser)
]
## Bolts: [column, surface row, height above the ground in px].
const BOLTS: Array = [
	[18, GY, 60], [57, GY, 60], [86, GY, 60], [128, GY, 60], [206, GY, 60],
]
## Enemy markers. Raptors / sausage dogs: [column, surface row] (on the ground).
## Pterodactyls: [column, row] (centre of flight). First dog alone, flat ground.
const RAPTORS: Array = [[50, GY], [200, GY], [240, GY]]
const SAUSAGE_DOGS: Array = [[14, GY], [97, GY], [208, GY], [236, GY]]
const PTERODACTYLS: Array = [[46, GY - 7], [130, GY - 7], [203, GY - 7]]
## Decorations: [texture name, column (float), surface row, flip].
const DECOR: Array = [
	["rock", 2.0, GY, false], ["dino_bones", 11.0, GY, false], ["rock", 20.0, GY, true],
	["dino_bones", 40.0, GY, true], ["rock", 58.0, GY, false], ["rock", 72.5, GY, true],
	["dino_bones", 87.0, GY, false], ["rock", 110.0, GY, true], ["dino_bones", 121.0, GY, true],
	["rock", 131.0, GY, false], ["rock", 198.0, GY, false], ["dino_bones", 209.0, GY, true],
	["rock", 226.0, GY, false], ["dino_bones", 234.0, GY, true], ["rock", 246.0, GY, false],
	["rock", 260.0, GY, true],
]
const LEVEL_COLUMNS := 262
## Top of the extra sky above the painted one (px) and its colour.
const SKY_FILL_TOP := -2400.0
const SKY_TOP_COLOR := Color("#9d6188")
## AI-painted layers (assets/ai/background, 2084x960), scaled to 1080 px high.
const BACKGROUNDS: Array = [
	["bg_1_sky", 0.1, "res://assets/ai/background/volcan_far.jpg"],
	["bg_2_hills", 0.35, "res://assets/ai/background/volcan_mid.png"],
	["bg_3_spires", 0.6, "res://assets/ai/background/volcan_near.png"],
]
const BG_SCALE := 1080.0 / 960.0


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
	# The chimney is taller than the painted sky: a gradient fills the sky
	# above it (same colour as the top of the painted picture).
	var fill := TextureRect.new()
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([SKY_TOP_COLOR.darkened(0.45), SKY_TOP_COLOR])
	var gradient_texture := GradientTexture2D.new()
	gradient_texture.gradient = gradient
	gradient_texture.fill_from = Vector2(0, 0)
	gradient_texture.fill_to = Vector2(0, 1)
	gradient_texture.width = 4
	gradient_texture.height = 256
	fill.texture = gradient_texture
	fill.stretch_mode = TextureRect.STRETCH_SCALE
	fill.position = Vector2(-640, SKY_FILL_TOP)
	fill.size = Vector2((LEVEL_COLUMNS + 20) * TILE, -(float(BOTTOM + 1) * TILE - 1080.0) - SKY_FILL_TOP + 2.0)
	_add(root, background, fill, "SkyFill")
	background.move_child(fill, 0)

	_add_lava_fall(root)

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
	lava.size = Vector2(LEVEL_COLUMNS * TILE, 6 * TILE)
	var lava_material := ShaderMaterial.new()
	lava_material.shader = load(LAVA_SHADER)
	lava_material.set_shader_parameter(&"rect_size", lava.size)
	lava.material = lava_material
	_add(root, root, lava, "Lava")
	var embers := CPUParticles2D.new()
	embers.amount = 300
	embers.lifetime = 3.0
	embers.preprocess = 3.0
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(LEVEL_COLUMNS * TILE / 2.0, 20)
	embers.position = Vector2(LEVEL_COLUMNS * TILE / 2.0, GY * TILE + 40)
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

	# Fake ground over the hidden cave: drawn in front, no collision.
	var cover := TileMapLayer.new()
	cover.tile_set = ground.tile_set
	cover.collision_enabled = false
	cover.z_index = 5
	cover.self_modulate = WARM
	for c in range(CELLAR[0], CELLAR[1] + 1):
		var side := 0 if c == CELLAR[0] else (2 if c == CELLAR[1] else 1)
		cover.set_cell(Vector2i(c, GY), 0, GRASS[side])
		for r in range(GY + 1, CELLAR[2]):
			cover.set_cell(Vector2i(c, r), 0, DIRT[side])
	_add(root, root, cover, "Foreground")

	var smoke := CPUParticles2D.new()
	smoke.amount = 30
	smoke.lifetime = 4.0
	smoke.preprocess = 4.0
	smoke.direction = Vector2.UP
	smoke.spread = 15.0
	smoke.initial_velocity_min = 40.0
	smoke.initial_velocity_max = 90.0
	smoke.gravity = Vector2(0, -10)
	smoke.scale_amount_min = 14.0
	smoke.scale_amount_max = 28.0
	smoke.color = Color(0.45, 0.4, 0.42, 0.5)
	smoke.position = Vector2(CHIMNEY_LEFT_WALL[0] * TILE + 96, CHIMNEY_LEFT_WALL[2] * TILE)
	_add(root, root, smoke, "ChimneySmoke")

	var rafts := _add(root, root, Node2D.new(), "Rafts")
	var raft_script: Script = load(RAFT_SCRIPT)
	var secret_period := 0.0
	for i in RAFT_PITS.size():
		var pit: Array = RAFT_PITS[i]
		var trip: Vector2 = raft_script.call(&"trip_between", float(pit[0]) * TILE, float(pit[1] + 1) * TILE, RAFT_TILES)
		var raft := AnimatableBody2D.new()
		raft.set_script(raft_script)
		raft.position = Vector2(trip.x, _feet_y(GY))
		raft.set(&"travel", Vector2(trip.y, 0))
		raft.set(&"tiles", RAFT_TILES)
		raft.set(&"phase", float(pit[2]))
		var period: float = raft_script.call(&"period_for_speed", trip.y)
		raft.set(&"period", period)
		if i == SECRET_RAFT_PIT:
			secret_period = period
		_add(root, rafts, raft, "LavaRaft%d" % (i + 1))
	var spit: Array = RAFT_PITS[SECRET_RAFT_PIT]
	var strip: Vector2 = raft_script.call(&"trip_between", float(spit[0]) * TILE, float(spit[1] + 1) * TILE, SECRET_RAFT_TILES)
	var secret_raft := AnimatableBody2D.new()
	secret_raft.set_script(raft_script)
	secret_raft.position = Vector2(strip.x + strip.y, _feet_y(GY) - SECRET_RAFT_LIFT)
	secret_raft.set(&"travel", Vector2(-strip.y, 0))
	secret_raft.set(&"tiles", SECRET_RAFT_TILES)
	secret_raft.set(&"period", secret_period)
	_add(root, rafts, secret_raft, "SecretRaft")
	var raft_star: Node2D = StarScene.instantiate()
	raft_star.set(&"value", 5)
	raft_star.position = Vector2(0, -90)
	_add(root, secret_raft, raft_star, "BigStar3")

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
	cave_zone.position = Vector2(CELLAR[0] * TILE, GY * TILE)
	cave_zone.set(&"size", Vector2((CELLAR[1] - CELLAR[0] + 1) * TILE, (CELLAR[2] - GY) * TILE))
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

	for i in GEYSER_COLS.size():
		var geyser := Area2D.new()
		geyser.set_script(load(GEYSER_SCRIPT))
		geyser.position = _feet(GEYSER_COLS[i][0], GEYSER_COLS[i][1])
		geyser.set(&"rhythm_period", GEYSER_PERIOD)
		var in_chimney: bool = GEYSER_COLS[i][0] >= CHIMNEY_FIRST_COL
		geyser.set(&"rhythm_active", CHIMNEY_ACTIVE if in_chimney else GEYSER_ACTIVE)
		geyser.set(&"rhythm_warning", CHIMNEY_WARNING if in_chimney else GEYSER_WARNING)
		geyser.set(&"rhythm_phase", float(GEYSER_COLS[i][2]))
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

	PowerProps.apply(root)
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err == OK:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
		err = ResourceSaver.save(packed, OUT)
	print("saved %s (%s): %d stars + %d big stars (max %d), %d bolts" % [OUT, error_string(err),
			star_index, BIG_STARS.size() + 1, star_index + 5 * (BIG_STARS.size() + 1), BOLTS.size()])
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
	for wall: Array in [CHIMNEY_LEFT_WALL, CHIMNEY_RIGHT_WALL]:
		for c in range(wall[0], wall[1] + 1):
			for r in range(wall[2], wall[3] + 1):
				layer.set_cell(Vector2i(c, r), 0, STONE)
	for k in SLIDE[2]:
		for side in 2:
			var c: int = SLIDE[0] + 2 * k + side
			var top: int = SLIDE[1] + k
			layer.set_cell(Vector2i(c, top), 0, GRASS[0 if side == 0 else 2])
			for r in range(top + 1, BOTTOM + 1):
				layer.set_cell(Vector2i(c, r), 0, DIRT[0 if side == 0 else 2])
	for c in range(CELLAR[0], CELLAR[1] + 1):
		for r in range(GY, CELLAR[2]):
			layer.erase_cell(Vector2i(c, r))
		layer.set_cell(Vector2i(c, CELLAR[2]), 0, GRASS[1])


## Painted decor (PR 37) when it exists, else the SVG.
static func _decor_path(decor_name: String) -> String:
	var painted := DIR + "painted/%s.png" % decor_name
	return painted if ResourceLoader.exists(painted) else DIR + "decor/%s.svg" % decor_name


## Backdrop landmark of act Ki: a rock outcrop with a lava fall pouring down
## above the secret cave (the star trail leads over it).
func _add_lava_fall(root: Node) -> void:
	var cliff := Polygon2D.new()
	var base := _feet_y(GY)
	cliff.polygon = PackedVector2Array([
		Vector2(44.5 * TILE, base), Vector2(45.2 * TILE, 4.5 * TILE), Vector2(46.2 * TILE, 2.2 * TILE),
		Vector2(47.5 * TILE, 1.4 * TILE), Vector2(48.8 * TILE, 2.4 * TILE), Vector2(49.8 * TILE, 4.5 * TILE),
		Vector2(50.4 * TILE, base)])
	cliff.color = Color("#3b2622")
	_add(root, root, cliff, "LavaFallCliff")
	var fall := ColorRect.new()
	fall.color = LAVA_COLOR
	fall.position = Vector2(47.0 * TILE, 1.9 * TILE)
	fall.size = Vector2(0.9 * TILE, base - 1.9 * TILE + 4.0)
	var fall_material := ShaderMaterial.new()
	fall_material.shader = load(LAVA_SHADER)
	fall_material.set_shader_parameter(&"rect_size", fall.size)
	fall.material = fall_material
	_add(root, root, fall, "LavaFall")
	var splash := CPUParticles2D.new()
	splash.amount = 24
	splash.lifetime = 0.8
	splash.direction = Vector2.UP
	splash.spread = 50.0
	splash.initial_velocity_min = 60.0
	splash.initial_velocity_max = 170.0
	splash.gravity = Vector2(0, 420)
	splash.scale_amount_min = 3.0
	splash.scale_amount_max = 6.0
	splash.color = Color("#ffb347")
	splash.position = Vector2(47.45 * TILE, base)
	_add(root, root, splash, "LavaFallSplash")
