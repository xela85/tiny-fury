extends SceneTree
## Builds scenes/levels/plage_4_1.tscn (world 4, level 1: the beach) from the layout below.
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/build_plage_4_1.gd
## Re-run after editing the layout; the scene file is fully regenerated.
##
## Units: tile columns / rows of 64 px. Jump budget of the heroine: ~3.4 tiles
## high and ~5.8 tiles long, so every gap is <= 3 tiles and every step up
## is <= 2 tiles, with a wide safety margin for a 6-year-old.
##
## Signature mechanic: the TIDE (docs/LEVEL_DESIGN.md, scripts/level/tide.gd).
## The dry sand is row DRY and never floods. Sand bars (row BAR) only show at
## low tide; buoys (scripts/level/buoy.gd) float up level with the sand at
## high tide. Falling in the water = "plouf", back at the last flag.
## 4 acts: Ki 0-66 (meet the tide: a pool with a buoy, first bodybuilder
## alone), Sho 67-140 (sand bar at low tide, buoys at high tide, the
## lighthouse, a wide bar that needs low tide), Ten 141-177 (the jetty: a long
## run on buoys while the tide rises, bodybuilders flexing on buoys, up onto
## the stranded boat), Ketsu 178-214 (dry sand, star trail) + Champion arena.

## Gameplay scripts use the Fx autoload, which only exists once the tree is
## running: they are loaded in _build() (deferred), not preloaded.
const PowerProps := preload("res://tools/power_props.gd")
const LEVEL_SCRIPT := "res://scripts/level/level.gd"
const CHECKPOINT_SCRIPT := "res://scripts/level/checkpoint.gd"
const FINISH_SCRIPT := "res://scripts/level/finish_flag.gd"
const SPIKY_BUSH_SCRIPT := "res://scripts/hazards/spiky_bush.gd"
const TIDE_SCRIPT := "res://scripts/level/tide.gd"
const BUOY_SCRIPT := "res://scripts/level/buoy.gd"
const TIDE_SHELL_SCRIPT := "res://scripts/level/tide_shell.gd"
const PROP_SCRIPT := "res://scripts/level/beach_prop.gd"
const SECRET_SCRIPT := "res://scripts/level/secret_area.gd"
const SIGN_SCRIPT := "res://scripts/level/hint_sign.gd"
const STAR_SCENE := "res://scenes/pickups/star.tscn"
const BOLT_SCENE := "res://scenes/pickups/bolt.tscn"
const TILESET := "res://assets/sprites/tiles/beach/beach_tileset.tres"

const OUT := "res://scenes/levels/plage_4_1.tscn"
const DIR := "res://assets/sprites/tiles/jungle/"
const NEXT_LEVEL := "res://scenes/levels/jardin_7_1.tscn"
const SEA_COLOR := Color("#3fb6d8")
const SEA_SHADER := "res://scripts/fx/sea.gdshader"

const TILE := 64
## Dry sand (never flooded), the little steps down to the sea, the sand bars
## (dry only at low tide) and the deepest row.
const DRY := 10
const STEP := 12
const BAR := 14
const BOTTOM := 15
## Collision top of grass tiles inside the tile (see build_jungle_tileset.gd).
const GRASS_TOP := 6
## Water line (px) at low tide (just under the bars) and high tide (just under
## the dry sand): 4 tiles of tide.
const LOW_Y := 944.0
const HIGH_Y := 688.0

const GRASS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
const DIRT := [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]
const STONE := Vector2i(3, 0)
const THIN := [Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)]

## Ground pieces: [first column, last column, surface row].
const GROUND: Array = [
	[0, 29, DRY],      # Ki: safe beach, parasol
	[30, 31, STEP],    # Ki: tide pool, filled by a buoy
	[32, 66, DRY],     # Ki: first bodybuilder alone
	[67, 76, BAR],     # Sho: sand bar (low tide) under two buoys (high tide)
	[77, 88, DRY],
	# 89-96: deep water, buoys only (high tide)
	[97, 112, DRY],    # Sho: the lighthouse island
	[113, 124, BAR],   # Sho: wide sand bar (buoys at high tide); cave mouth on its left
	[125, 140, DRY],
	# 141-168: the jetty (buoys), with an islet
	[154, 156, DRY],
	[169, 177, 8],     # Ten: the stranded boat (deck)
	[178, 244, DRY],   # Ketsu + Champion arena (215-244)
]
## Low-tide cave (secret 1), dug under the lighthouse island, its mouth
## facing the wide bar (one walks BACK left to find it): [first col, last col,
## top row, bottom row]. Its floor is the bar level; fake sand hides it.
const CAVE: Array = [108, 112, 11, 13]
## Thin one-way platforms: [first column, last column, row].
const PLATFORMS: Array = [
	[14, 16, DRY - 3],
	[67, 68, STEP], [75, 76, STEP],     # steps down to / up from the bar
	[123, 124, STEP],
	[106, 108, 7], [109, 111, 4], [106, 108, 1], # lighthouse balconies (secret 2)
	[167, 168, 9],                      # step from the last jetty buoy up to the boat deck (#89)
]
## Buoys: [first column, width in tiles, sand row under it (-1 = deep water)].
const BUOYS: Array = [
	[30, 2, STEP],                               # Ki: fills the tide pool
	[69, 2, BAR], [72, 2, BAR],                  # Sho: over the bar
	[90, 2, -1], [93, 3, -1],                    # Sho: deep water (one-tile gaps only)
	[113, 2, BAR], [116, 2, BAR], [119, 2, BAR], [122, 2, BAR], # Sho: over the wide bar; the first buoy replaces the drowned step (#149)
	[142, 2, -1], [145, 2, -1], [148, 3, -1],    # Ten: the jetty
	[158, 2, -1], [161, 3, -1], [165, 2, -1],
]
## Where the water shows in front of the sand (pool, channels, jetty).
const WATER_FRONT: Array = [[30, 31], [67, 76], [89, 96], [108, 124], [141, 177]]

const SPAWN_COL := 3
## A flag at the start of each act and before each new idea (<= 25 columns).
const CHECKPOINT_COLS: Array = [[18, DRY], [40, DRY], [60, DRY], [79, DRY], [98, DRY], [111, DRY],
		[133, DRY], [155, DRY], [179, DRY], [198, DRY]]
## The finish flag is locked (hidden) until the Champion is calm.
const FINISH_COL := 241
const ARENA_COL := 215
const ARENA_TILES := 30
const ARENA_SCRIPT := "res://scripts/level/boss_arena.gd"
const BOSS_SCENE := "res://scenes/enemies/bodybuilder_boss.tscn"
const BUSH_SCALE := 1.3
const BUSH_COLS: Array = [[52, DRY], [101, DRY], [127, DRY]]
## Tide shells (they glow before the sea moves): [column, surface row].
const TIDE_SHELLS: Array = [[27, DRY], [64, DRY], [87, DRY], [111, DRY], [140, DRY]]
## Wordless hint signs: [column, surface row, button, arrow].
const SIGNS: Array = [[5, DRY, "A", "up"], [41, DRY, "X", "right"], [138, DRY, "A", "upright"]]
## Landmarks: [kind, x column (float), surface row, size].
const PROPS: Array = [
	["parasol", 9.0, DRY, Vector2.ZERO],
	["lighthouse", 108.5, DRY, Vector2(0, 576)],
	["wreck", 173.0, 8, Vector2(576, 506)],
]
## The boat's cabin (secret 3): its front wall fades when she walks in.
## [first column, last column, height in rows] standing on the deck (row 8).
const CABIN: Array = [173, 176, 3]

## Star arcs: [centre column (float), surface row under the arc, count,
## width in tiles, height in px].
const STAR_ARCS: Array = [
	[8.0, DRY, 3, 4.0, 40.0],
	[15.0, DRY - 3, 3, 2.4, 30.0],
	[68.0, BAR, 3, 3.0, 30.0],       # on the bar: low tide
	[92.5, DRY, 4, 6.0, 120.0],      # over the deep buoys: high tide
	[107.0, 7, 3, 2.4, 30.0],        # up the lighthouse
	[118.0, BAR, 4, 6.0, 40.0],      # the wide bar
	[113.5, BAR, 3, 2.0, 0.0],       # ...leading back into the cave mouth
	[146.0, DRY, 4, 7.0, 100.0],     # the jetty
	[155.0, DRY, 3, 2.0, 40.0],
	[162.5, DRY, 4, 7.0, 100.0],
	[172.0, 8, 3, 4.0, 40.0],        # the deck
	[184.0, DRY, 3, 4.0, 40.0],
	[200.0, DRY, 5, 14.0, 30.0],     # sprint to the Champion
]
## A column of stars the pool buoy carries her through: [column, top y px,
## bottom y px, count].
const STAR_COLUMNS: Array = [[30.5, 560.0, 720.0, 3]]
## Big stars (worth 5), one per secret: [x column (float), y row (float)].
const BIG_STARS: Array = [
	[109.0, 13.0],   # secret 1: the cave under the island, only at low tide
	[107.0, 0.2],    # secret 2: on top of the lighthouse
	[175.0, 5.9],    # secret 3: in the boat's cabin
]
## Bolts: [column, surface row, height above the ground in px].
const BOLTS: Array = [[12, DRY, 60], [84, DRY, 60], [107, 7, 60], [155, DRY, 90], [188, DRY, 60]]
## Crabs and bodybuilders: [column, surface row]; on a buoy: [column, -1]
## (feet on the buoy at low tide, when the level starts).
const CRABS: Array = [[56, DRY], [86, DRY], [183, DRY], [206, DRY]]
## First bodybuilder alone on flat sand, after the X sign.
const BODYBUILDERS: Array = [[46, DRY], [82, DRY], [104, DRY], [135, DRY], [149, -1], [162, -1], [192, DRY]]
## Decorations: [texture name, column (float), surface row, flip].
const DECOR: Array = [
	["rock", 2.0, DRY, false], ["bush", 21.0, DRY, false], ["rock", 36.0, DRY, true],
	["bush", 58.0, DRY, false], ["rock", 80.0, DRY, false], ["bush", 99.0, DRY, true],
	["rock", 131.0, DRY, false], ["bush", 181.0, DRY, false], ["rock", 196.0, DRY, true],
	["bush", 222.0, DRY, false], ["rock", 236.0, DRY, true],
]
## AI-painted layers (assets/ai/background, 2084x960), scaled to 1080 px high.
const BACKGROUNDS: Array = [
	["bg_1_sky", 0.1, "res://assets/ai/background/plage_far.jpg"],
	["bg_2_islands", 0.35, "res://assets/ai/background/plage_mid.png"],
]
const BG_SCALE := 1080.0 / 960.0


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

	# The tide: its y is the water line; the sea pictures ride along.
	var tide := Node2D.new()
	tide.set_script(load(TIDE_SCRIPT))
	tide.set(&"low_y", LOW_Y)
	tide.set(&"high_y", HIGH_Y)
	tide.position = Vector2(0, LOW_Y)
	_add(root, root, tide, "Tide")
	_add_sea(root, tide, "Sea", -64, 260 * TILE, -1)
	for i in WATER_FRONT.size():
		var w: Array = WATER_FRONT[i]
		_add_sea(root, tide, "WaterFront%d" % (i + 1), int(w[0]) * TILE, (int(w[1]) - int(w[0]) + 1) * TILE, 1)
	var spray := CPUParticles2D.new()
	spray.amount = 120
	spray.lifetime = 2.0
	spray.preprocess = 2.0
	spray.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	spray.emission_rect_extents = Vector2(130 * TILE, 10)
	spray.position = Vector2(130 * TILE, 0)
	spray.direction = Vector2.UP
	spray.spread = 25.0
	spray.initial_velocity_min = 60.0
	spray.initial_velocity_max = 180.0
	spray.gravity = Vector2(0, 200)
	spray.scale_amount_min = 3.0
	spray.scale_amount_max = 6.0
	spray.color = Color(1, 1, 1, 0.8)
	spray.z_index = 1
	_add(root, tide, spray, "Spray")

	var props := _add(root, root, Node2D.new(), "Landmarks")
	for i in PROPS.size():
		var p: Array = PROPS[i]
		var prop := Node2D.new()
		prop.set_script(load(PROP_SCRIPT))
		prop.set(&"kind", p[0])
		if p[3] != Vector2.ZERO:
			prop.set(&"size", p[3])
		prop.position = Vector2(float(p[1]) * TILE + TILE / 2.0, _feet_y(p[2]))
		_add(root, props, prop, String(p[0]).to_pascal_case())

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

	# The wreck's hull is drawn over its tiles (added after the ground).
	var hull: Node2D = props.get_node("Wreck")
	props.remove_child(hull)
	hull.owner = null
	_add(root, root, hull, "Wreck")

	# Fake sand over the low-tide cave: drawn in front, no collision.
	var cover := TileMapLayer.new()
	cover.tile_set = ground.tile_set
	cover.collision_enabled = false
	cover.z_index = 5
	for c in range(CAVE[0], CAVE[1] + 1):
		for r in range(CAVE[2], CAVE[3] + 1):
			cover.set_cell(Vector2i(c, r), 0, DIRT[1])
	_add(root, root, cover, "Foreground")

	var cabin := Node2D.new()
	cabin.set_script(load(PROP_SCRIPT))
	cabin.set(&"kind", "cabin")
	cabin.set(&"size", Vector2((CABIN[1] - CABIN[0] + 1) * TILE, CABIN[2] * TILE))
	cabin.position = Vector2(CABIN[0] * TILE, _feet_y(8))
	cabin.z_index = 5
	_add(root, root, cabin, "Cabin")

	var buoys := _add(root, root, Node2D.new(), "Buoys")
	for i in BUOYS.size():
		var b: Array = BUOYS[i]
		var buoy := AnimatableBody2D.new()
		buoy.set_script(load(BUOY_SCRIPT))
		buoy.set(&"tiles", b[1])
		if int(b[2]) >= 0:
			buoy.set(&"floor_y", _feet_y(b[2]))
		buoy.set(&"bob_phase", float(i) * 1.3)
		buoy.position = Vector2((float(b[0]) + float(b[1]) / 2.0) * TILE, _buoy_low_top(b))
		_add(root, buoys, buoy, "Buoy%d" % (i + 1))

	var shells := _add(root, root, Node2D.new(), "TideShells")
	for i in TIDE_SHELLS.size():
		var shell := Node2D.new()
		shell.set_script(load(TIDE_SHELL_SCRIPT))
		shell.position = _feet(TIDE_SHELLS[i][0], TIDE_SHELLS[i][1])
		_add(root, shells, shell, "TideShell%d" % (i + 1))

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
	_add(root, secrets, cave_zone, "Cave")
	cave_zone.set(&"cover_path", cave_zone.get_path_to(cover))
	var cabin_zone := Area2D.new()
	cabin_zone.set_script(load(SECRET_SCRIPT))
	cabin_zone.position = Vector2(CABIN[0] * TILE + 32, _feet_y(8) - CABIN[2] * TILE)
	cabin_zone.set(&"size", Vector2((CABIN[1] - CABIN[0] + 1) * TILE - 32, CABIN[2] * TILE - 8))
	_add(root, secrets, cabin_zone, "CabinInside")
	cabin_zone.set(&"cover_path", cabin_zone.get_path_to(cabin))

	var arena := Node2D.new()
	arena.set_script(load(ARENA_SCRIPT))
	arena.position = Vector2(ARENA_COL * TILE, _feet_y(DRY))
	arena.set(&"width", float(ARENA_TILES * TILE))
	arena.set(&"boss_scene", load(BOSS_SCENE))
	_add(root, root, arena, "BossArena")

	var spawn := Marker2D.new()
	spawn.position = _feet(SPAWN_COL, DRY)
	_add(root, root, spawn, "PlayerSpawn")

	var checkpoints := _add(root, root, Node2D.new(), "Checkpoints")
	for i in CHECKPOINT_COLS.size():
		var cp := Area2D.new()
		cp.set_script(load(CHECKPOINT_SCRIPT))
		cp.position = _feet(CHECKPOINT_COLS[i][0], CHECKPOINT_COLS[i][1])
		_add(root, checkpoints, cp, "Checkpoint%d" % (i + 1))

	var finish := Area2D.new()
	finish.set_script(load(FINISH_SCRIPT))
	finish.position = _feet(FINISH_COL, DRY)
	_add(root, root, finish, "Finish")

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
	var star_points: Array[Vector2] = []
	for arc: Array in STAR_ARCS:
		star_points.append_array(_arc(arc))
	for col: Array in STAR_COLUMNS:
		for i in int(col[3]):
			var t := float(i) / maxf(1.0, float(col[3]) - 1.0)
			star_points.append(Vector2(float(col[0]) * TILE + TILE / 2.0, lerpf(col[1], col[2], t)))
	for pos in star_points:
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
	for i in CRABS.size():
		var m := Marker2D.new()
		m.position = _feet(CRABS[i][0], CRABS[i][1])
		_add(root, markers, m, "Crab%d" % (i + 1))
	for i in BODYBUILDERS.size():
		var m := Marker2D.new()
		var col: int = BODYBUILDERS[i][0]
		var row: int = BODYBUILDERS[i][1]
		m.position = _feet(col, row) if row >= 0 else Vector2(col * TILE + TILE / 2.0, LOW_Y - 14.0)
		_add(root, markers, m, "Bodybuilder%d" % (i + 1))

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


## A sea picture hanging from the water line: `z` -1 behind the sand, 1 in
## front of it (where the water covers the bars, the pool, the jetty).
func _add_sea(root: Node, tide: Node, node_name: String, x: int, width: int, z: int) -> void:
	var sea := ColorRect.new()
	sea.color = SEA_COLOR
	sea.position = Vector2(x, -14)
	sea.size = Vector2(width, 8 * TILE)
	sea.z_index = z
	sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sea_material := ShaderMaterial.new()
	sea_material.shader = load(SEA_SHADER)
	sea_material.set_shader_parameter(&"rect_size", sea.size)
	if z > 0:
		# See-through in front, so the sand bars show under shallow water.
		sea_material.set_shader_parameter(&"shallow", Color(0.5, 0.92, 0.9, 0.55))
		sea_material.set_shader_parameter(&"deep", Color(0.1, 0.5, 0.8, 0.85))
	sea.material = sea_material
	_add(root, tide, sea, node_name)


## Top of a buoy at low tide (where it starts).
func _buoy_low_top(b: Array) -> float:
	var top := LOW_Y - 10.0
	if int(b[2]) >= 0:
		top = minf(top, _feet_y(b[2]))
	return top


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
	# The boat's hull: stone under its deck.
	for c in range(169, 178):
		for r in range(9, BOTTOM + 1):
			layer.set_cell(Vector2i(c, r), 0, STONE)
	for c in range(CAVE[0], CAVE[1] + 1):
		for r in range(CAVE[2], CAVE[3] + 1):
			layer.erase_cell(Vector2i(c, r))


## Painted decor (PR 37) when it exists, else the SVG.
static func _decor_path(decor_name: String) -> String:
	var painted := DIR + "painted/%s.png" % decor_name
	return painted if ResourceLoader.exists(painted) else DIR + "decor/%s.svg" % decor_name
