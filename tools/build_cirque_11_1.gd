extends SceneTree
## Builds scenes/levels/cirque_11_1.tscn (the 11th world, played just before
## the cloud finale: the Circus, ridden on her pony).
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/build_cirque_11_1.gd
## Re-run after editing the layout; the scene file is fully regenerated.
##
## Units: tile columns / rows of 64 px; the bottom path is row GY. She rides
## her pony all level (Level.pony): ~8.9 tiles/s, a jump ~4 tiles high and
## ~8 tiles long.
##
## Signature mechanic: CONFETTI CANNONS (docs/LEVEL_DESIGN.md, world 11,
## scripts/level/cirque/cannon.gd). She rides into a cannon, A fires her (or
## it fires by itself), she flies on a fixed arc that cannot miss.
## Ki 0-48: one cannon over a pit too wide to jump. Sho 49-125: a cannon up
## a tower too tall to jump (aimed higher at times: secret), a swinging
## cannon (aimed high = a secret platform). Ten 126-205: a chain of three
## cannons hanging from balloons over the big pit. Ketsu 206-239: the parade
## in front of the audience, then Triclown's high wire (240-269): three
## cannons in the ring, fire when he walks above.

const PowerProps := preload("res://tools/power_props.gd")
const Cannon := preload("res://scripts/level/cirque/cannon.gd")
const LEVEL_SCRIPT := "res://scripts/level/level.gd"
const CHECKPOINT_SCRIPT := "res://scripts/level/checkpoint.gd"
const FINISH_SCRIPT := "res://scripts/level/finish_flag.gd"
const CANNON_SCRIPT := "res://scripts/level/cirque/cannon.gd"
const PROP_SCRIPT := "res://scripts/level/cirque/cirque_prop.gd"
const PONEY_PROP_SCRIPT := "res://scripts/level/poney/poney_prop.gd"
const SEAL_SCRIPT := "res://scripts/enemies/seal_enemy.gd"
const ANIMAL_SCRIPT := "res://scripts/level/music/music_animal.gd"
const SIGN_SCRIPT := "res://scripts/level/hint_sign.gd"
const STAR_SCENE := "res://scenes/pickups/star.tscn"
const BOLT_SCENE := "res://scenes/pickups/bolt.tscn"
const TILESET := "res://assets/sprites/tiles/cirque/cirque_tileset.tres"
const OUT := "res://scenes/levels/cirque_11_1.tscn"
const LEVEL_NAME := "Cirque_11_1"
const LEVEL_ID := "cirque"
const MUSIC := &"cirque_loop"
## Purple circus raptors.
const RAPTOR_HUE_SHIFT := 0.55
## Top colour of bg_1_sky.png: fills the sky above the painted backgrounds.
const SKY_TOP := Color("#3b2a78")

const TILE := 64
const GY := 12
const GRASS_TOP := 6

const GRASS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
const DIRT := [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]

## Ground pieces: [first column, last column, surface row, thickness].
const GROUND: Array = [
	[0, 15, GY, 3],          # Ki: the circus entrance, cannon 1; pit 16-29
	[30, 58, GY, 3],         # Ki: a seal, a hoop; Sho: cannon 2 at the tower foot
	[59, 70, GY - 8, 11],    # Sho: the tower (8 tiles: only the cannon gets up)
	[66, 68, GY - 11, 3],    # Sho: secret drum on the tower (big star)
	[71, 74, GY - 4, 7],     # Sho: steps down
	[75, 90, GY, 3],         # Sho: the swinging cannon; pit 91-101
	[96, 99, GY - 8, 1],     # Sho: secret platform over the pit (big star)
	[102, 128, GY, 3],       # Sho/Ten: raptors, seal, cannon 4; the big pit 129-170
	[171, 271, GY, 3],       # Ten/Ketsu: landing, parade + arena (240-269)
]
## Cannons: [name, column, row of the origin (ground: feet row, air: pivot
## row, float), style, target column, target feet row, alt col, alt row,
## arc height, alt arc height]. A target column of -1 = the next cannon;
## an alt column of -2 = the same landing by a much higher arc (a big star
## waits at its top).
const CANNONS: Array = [
	["Cannon1", 13, GY, "ground", 33, GY, -1, 0, 260.0, 0.0],
	["Cannon2", 54, GY, "ground", 63, GY - 8, 67, GY - 11, 200.0, 160.0],
	["Cannon3", 86, GY, "ground", 106, GY, 97, GY - 8, 220.0, 120.0],
	["Cannon4", 126, GY, "ground", -1, 0, -1, 0, 160.0, 0.0],
	["Cannon5", 137, GY - 5.0, "air", -1, 0, -1, 0, 200.0, 0.0],
	["Cannon6", 148, GY - 7.0, "air", -1, 0, -2, 0, 160.0, 460.0],
	["Cannon7", 159, GY - 4.0, "air", 177, GY, -1, 0, 260.0, 0.0],
	# The boss ring: straight up to the high wire, fired with A only.
	["RingCannon1", 245, GY, "ring", 245, GY - 8.75, -1, 0, 1.0, 0.0],
	["RingCannon2", 253, GY, "ring", 253, GY - 8.75, -1, 0, 1.0, 0.0],
	["RingCannon3", 261, GY, "ring", 261, GY - 8.75, -1, 0, 1.0, 0.0],
]
## Decor: [script ("c" circus / "p" pony), kind, column (float), row of foot, size].
const PROPS: Array = [
	["c", "tent", 3.0, GY, 1.0], ["c", "balloons", 9.0, GY, 1.0], ["p", "flags", 33.0, GY, 6.0],
	["c", "popcorn", 47.0, GY, 1.0], ["c", "spotlight", 20.0, GY + 2, 1.2], ["c", "spotlight", 26.0, GY + 2, 1.0],
	["c", "drum", 57.0, GY, 0.8], ["c", "balloons", 69.5, GY - 8, 0.9], ["c", "drum", 79.0, GY, 1.0],
	["p", "flags", 104.0, GY, 5.0], ["c", "tent", 116.0, GY, 0.8], ["c", "spotlight", 135.0, GY + 2, 1.3],
	["c", "spotlight", 152.0, GY + 2, 1.3], ["c", "spotlight", 166.0, GY + 2, 1.2], ["c", "balloons", 174.0, GY, 1.1],
	["c", "popcorn", 186.0, GY, 0.9], ["p", "flags", 194.0, GY, 6.0], ["p", "tribune", 210.0, GY, 1.2],
	["c", "drum", 218.0, GY, 0.9], ["p", "tribune", 226.0, GY, 1.2], ["c", "balloons", 234.0, GY, 1.0],
]
## Giant hoops (stars float through them): [column (float), row of centre (float), size].
const HOOPS: Array = [[44.0, GY - 3.2, 0.9], [112.5, GY - 3.2, 0.9], [184.0, GY - 3.2, 0.9], [214.0, GY - 3.2, 0.9], [222.5, GY - 3.2, 0.9]]
## Audience (music_animal.gd): [kind, column (float), row of foot, size, faces left, beat delay].
const ANIMALS: Array = [
	["hamster", 208.8, GY - 2.5, 1.0, false, 0.0], ["bunny", 210.4, GY - 2.5, 1.0, false, 0.25],
	["frog", 212.0, GY - 2.5, 1.0, true, 0.5], ["hamster", 224.8, GY - 2.5, 1.0, false, 0.0],
	["bird", 226.4, GY - 2.5, 1.0, true, 0.25], ["bunny", 228.0, GY - 2.5, 1.0, true, 0.5],
	["bird", 5.5, GY - 4.6, 0.9, false, 0.0],
]
## Performing seals (stomp to pop): [column, surface row, faces left].
const SEALS: Array = [[44, GY, true], [122, GY, false], [190, GY, true], [200, GY, false]]

const SPAWN_COL := 3
## A flag at the start of each act and before each new idea (<= 25 columns).
const CHECKPOINT_COLS: Array = [[10, GY], [31, GY], [50, GY], [64, GY - 8], [76, GY], [103, GY], [123, GY],
		[172, GY], [188, GY], [204, GY], [222, GY], [237, GY]]
const FINISH_COL := 266
const ARENA_COL := 240
const ARENA_TILES := 30
const ARENA_SCRIPT := "res://scripts/level/boss_arena.gd"
const BOSS_SCENE := "res://scenes/enemies/triclown_boss.tscn"
## Triclown starts in the middle of his wire.
const BOSS_START := 960.0
const NEXT_LEVEL := "res://scenes/levels/nuages_5_1.tscn"
## Wordless hint signs: [column, surface row, button, arrow].
const SIGNS: Array = [[8, GY, "A", "upright"], [242, GY, "A", "up"]]

## Star arcs: [centre column (float), surface row under the arc, count,
## width in tiles, height in px]. Through the hoops, on the jump.
const STAR_ARCS: Array = [
	[44.0, GY, 3, 3.0, 130.0], [112.5, GY, 3, 3.0, 130.0], [184.0, GY, 3, 3.0, 130.0],
	[214.0, GY, 3, 3.0, 130.0], [222.5, GY, 3, 3.0, 130.0], [64.5, GY - 8, 3, 3.0, 60.0],
	[228.0, GY, 5, 8.0, 0.0],
]
## Single stars: [column (float), row (float)].
const STAR_POINTS: Array = [[72.0, GY - 5.2], [73.5, GY - 5.2], [176.0, GY - 1.2], [178.0, GY - 1.2]]
## Stars along each cannon flight (fractions of the flight time).
const FLIGHT_STARS: Array[float] = [0.3, 0.5, 0.7]
## Big stars (worth 5), one per secret: [column (float), row (float)].
const BIG_STARS: Array = [
	[67.0, GY - 12.5],   # secret 1: the tower cannon, fired when aimed high
	[97.5, GY - 9.5],    # secret 2: the swinging cannon, fired when aimed high
]
## Secret 3 is added at the top of Cannon6's high arc (fired when aimed high).
const BOLTS: Array = [[48, GY, 60], [108, GY, 60], [180, GY, 60], [230, GY, 60]]
## Enemy markers. Ground walkers: [column, surface row] (at their feet).
const RAPTORS: Array = [[37, GY], [116, GY], [196, GY]]
## Painted layers (tools/paint/cirque.py), 1920x1080, tile horizontally.
const BACKGROUNDS: Array = [
	["bg_1_sky", 0.1, "res://assets/sprites/tiles/cirque/painted/bg_1_sky.png"],
	["bg_2_tents", 0.3, "res://assets/sprites/tiles/cirque/painted/bg_2_tents.png"],
	["bg_3_barrier", 0.55, "res://assets/sprites/tiles/cirque/painted/bg_3_barrier.png"],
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
	root.set(&"pony", true)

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

	var props := _add(root, root, Node2D.new(), "Props")
	for i in PROPS.size():
		var pr: Array = PROPS[i]
		var prop := Node2D.new()
		prop.set_script(load(PROP_SCRIPT if pr[0] == "c" else PONEY_PROP_SCRIPT))
		prop.position = Vector2(float(pr[2]) * TILE + TILE / 2.0, _feet_y(pr[3]) + 4)
		prop.set(&"kind", pr[1])
		prop.set(&"size", float(pr[4]))
		prop.z_index = 0
		_add(root, props, prop, "%s%d" % [String(pr[1]).to_pascal_case(), i + 1])
	for i in HOOPS.size():
		var hp: Array = HOOPS[i]
		var hoop := Node2D.new()
		hoop.set_script(load(PROP_SCRIPT))
		hoop.position = Vector2(float(hp[0]) * TILE + TILE / 2.0, float(hp[1]) * TILE)
		hoop.set(&"kind", "hoop")
		hoop.set(&"size", float(hp[2]))
		_add(root, props, hoop, "Hoop%d" % (i + 1))

	var animals := _add(root, root, Node2D.new(), "Animals")
	for i in ANIMALS.size():
		var an: Array = ANIMALS[i]
		var animal := Node2D.new()
		animal.set_script(load(ANIMAL_SCRIPT))
		animal.position = Vector2(float(an[1]) * TILE + TILE / 2.0, float(an[2]) * TILE + GRASS_TOP)
		animal.set(&"kind", an[0])
		animal.set(&"size", float(an[3]))
		animal.set(&"flip", bool(an[4]))
		animal.set(&"delay", float(an[5]))
		_add(root, animals, animal, "%s%d" % [String(an[0]).to_pascal_case(), i + 1])

	# Confetti drifting down under the evening sky.
	var drift := CPUParticles2D.new()
	drift.amount = 110
	drift.lifetime = 18.0
	drift.preprocess = 18.0
	drift.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	drift.emission_rect_extents = Vector2(134 * TILE, 3 * TILE)
	drift.position = Vector2(134 * TILE, (GY - 14) * TILE)
	drift.direction = Vector2.DOWN
	drift.spread = 25.0
	drift.initial_velocity_min = 30.0
	drift.initial_velocity_max = 70.0
	drift.gravity = Vector2.ZERO
	drift.scale_amount_min = 3.0
	drift.scale_amount_max = 6.0
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	ramp.colors = PackedColorArray([Color("#ff6f91"), Color("#ffd24a"), Color("#6fd0ff"), Color("#9be06a"), Color("#b48cff")])
	drift.color_initial_ramp = ramp
	_add(root, root, drift, "Drift")

	var ground := TileMapLayer.new()
	ground.tile_set = load(TILESET)
	_paint(ground)
	_add(root, root, ground, "Ground")

	var cannons := _add(root, root, Node2D.new(), "Cannons")
	var flight_points: Array[Vector2] = []
	var made: Array[Node2D] = []
	var secret_points: Array[Vector2] = []
	for i in CANNONS.size():
		var cn: Array = CANNONS[i]
		var cannon := Node2D.new()
		cannon.set_script(load(CANNON_SCRIPT))
		var style: String = cn[3]
		cannon.set(&"style", "air" if style == "air" else "ground")
		cannon.position = _cannon_origin(cn)
		cannon.set(&"arc_height", float(cn[8]))
		if style == "ring":
			cannon.set(&"auto_fire", false)
		_add(root, cannons, cannon, cn[0])
		made.append(cannon)
	for i in CANNONS.size():
		var cn: Array = CANNONS[i]
		var cannon := made[i]
		var land: Vector2
		if int(cn[4]) < 0:
			# Lands her (centre) on the next cannon's pivot.
			var nxt := made[i + 1]
			var piv := nxt.position + (Vector2.ZERO if CANNONS[i + 1][3] == "air" else Cannon.PIVOT_GROUND)
			land = piv + Vector2(0, Cannon.HALF_HEIGHT)
		else:
			land = Vector2(float(cn[4]) * TILE + TILE / 2.0, float(cn[5]) * TILE + GRASS_TOP)
		cannon.set(&"target", land - cannon.position)
		if int(cn[6]) == -2:
			cannon.set(&"alt_target", land - cannon.position)
			cannon.set(&"alt_arc_height", float(cn[9]))
			var top := _flight_stars(cannon.position, cn[3] == "air", land - Vector2(0, Cannon.HALF_HEIGHT), float(cn[9]), true)
			secret_points.append(top[0])
		elif int(cn[6]) >= 0:
			var alt := Vector2(float(cn[6]) * TILE + TILE / 2.0, float(cn[7]) * TILE + GRASS_TOP)
			cannon.set(&"alt_target", alt - cannon.position)
			cannon.set(&"alt_arc_height", float(cn[9]))
		if cn[3] != "ring":
			flight_points.append_array(_flight_stars(cannon.position, cn[3] == "air", land - Vector2(0, Cannon.HALF_HEIGHT), float(cn[8])))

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
	_add(root, root, arena, "BossArena")

	var pickups := _add(root, root, Node2D.new(), "Pickups")
	var points: Array[Vector2] = []
	for arc: Array in STAR_ARCS:
		points.append_array(_arc(arc))
	for p: Array in STAR_POINTS:
		points.append(Vector2(float(p[0]) * TILE + TILE / 2.0, float(p[1]) * TILE))
	points.append_array(flight_points)
	for i in points.size():
		var star := StarScene.instantiate()
		star.position = points[i]
		_add(root, pickups, star, "Star%d" % i)
	var bigs: Array[Vector2] = []
	for b: Array in BIG_STARS:
		bigs.append(Vector2(float(b[0]) * TILE + TILE / 2.0, float(b[1]) * TILE))
	bigs.append_array(secret_points)
	for i in bigs.size():
		var big := StarScene.instantiate()
		big.set(&"value", 5)
		big.position = bigs[i]
		_add(root, pickups, big, "BigStar%d" % (i + 1))
	for i in BOLTS.size():
		var bolt := BoltScene.instantiate()
		bolt.position = _feet(BOLTS[i][0], BOLTS[i][1]) + Vector2(0, -float(BOLTS[i][2]))
		_add(root, pickups, bolt, "Bolt%d" % i)

	var seals := _add(root, root, Node2D.new(), "Seals")
	for i in SEALS.size():
		var sl: Array = SEALS[i]
		var seal: Node2D = load(SEAL_SCRIPT).new()
		seal.position = _feet(sl[0], sl[1])
		seal.set(&"flip", bool(sl[2]))
		# Its nodes are made in _init() (no owner): only the body is saved.
		_add(root, seals, seal, "Seal%d" % (i + 1))

	var markers := _add(root, root, Node2D.new(), "EnemyMarkers")
	for i in RAPTORS.size():
		_marker(root, markers, "Raptor%d" % (i + 1), _feet(RAPTORS[i][0], RAPTORS[i][1]))

	PowerProps.apply(root)
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, OUT)
	print("saved %s (%s): %d stars + %d big stars (max %d), %d bolts" % [OUT, error_string(err),
			points.size(), bigs.size(), points.size() + 5 * bigs.size(), BOLTS.size()])
	root.free()
	quit(0 if err == OK else 1)


## Cannon origin: on the ground (feet row) or at the pivot (air).
func _cannon_origin(cn: Array) -> Vector2:
	var x := float(cn[1]) * TILE + TILE / 2.0
	if cn[3] == "air":
		return Vector2(x, float(cn[2]) * TILE)
	return Vector2(x, _feet_y(int(cn[2])))


## Stars along a cannon flight (her centre), as cannon.gd will fly it.
func _flight_stars(origin: Vector2, air: bool, land_centre: Vector2, height: float, apex := false) -> Array[Vector2]:
	var piv := origin + (Vector2.ZERO if air else Cannon.PIVOT_GROUND)
	var f0 := Cannon.flight(piv, land_centre, height)
	var start := piv + Vector2(f0.x, f0.y).normalized() * Cannon.BARREL_LENGTH
	var f := Cannon.flight(start, land_centre, height)
	var out: Array[Vector2] = []
	if apex:
		return [Cannon.arc_point(start, f, -f.y / Cannon.FLIGHT_GRAVITY)]
	for u in FLIGHT_STARS:
		out.append(Cannon.arc_point(start, f, u * f.z))
	return out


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
