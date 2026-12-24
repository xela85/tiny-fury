extends SceneTree
## Builds scenes/levels/menage_13_1.tscn (13th world, played between the Clock
## and the clouds): cleaning the flat.
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/build_menage_13_1.gd
## Re-run after editing the layout; the scene file is fully regenerated.
##
## Units: tile columns / rows of 64 px; the floor is row GY. She is tiny in a
## giant dirty flat of four rooms. Signature mechanic: CLEANING (grime.gd):
## walking on the grime wipes it, the room gets brighter, and a spotless room
## gives a big star (docs/LEVEL_DESIGN.md, world 13).
## Ki 0-55 living room: grime, dust sheep, piles of books. Sho 56-112
## kitchen: sponges that slide over soapy water. Ten 113-165 bathroom: vacuum
## hoses that carry her up and over. Ketsu 166-205 bedroom: all of it, then
## the Aspirosaure (206-235).

const Common := preload("res://tools/builder_common.gd")
const PowerProps := preload("res://tools/power_props.gd")
const Raft := "res://scripts/level/menage/sponge_raft.gd"
const DIR := "res://scripts/level/menage/"
const PAINTED := "res://assets/sprites/tiles/menage/painted/"
const TILESET := "res://assets/sprites/tiles/menage/menage_tileset.tres"
const OUT := "res://scenes/levels/menage_13_1.tscn"
## The ceiling above the walls (seen on a phone held upright).
const SKY_TOP := Color("#c9b79d")

const TILE := 64
const GY := 12
const GRASS_TOP := 6

const GRASS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
const DIRT := [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]

## First column of each room but the first (same in menage_tileset.tres, room_edges).
const DOORS: Array[int] = [56, 113, 166]
const ROOMS: Array[String] = ["salon", "cuisine", "bain", "chambre"]
## Ground pieces: [first column, last column, surface row, thickness].
const GROUND: Array = [
	[0, 62, GY, 3],
	[75, 82, GY, 3],        # kitchen, between the two sinks
	[98, 121, GY, 3],
	[130, 140, GY - 6, 9],  # the edge of the bath
	[141, 145, GY - 3, 6],
	[146, 152, GY, 3],
	[163, 170, GY, 3],
	[181, 186, GY, 3],
	[187, 196, GY - 6, 9],  # the bunk bed
	[197, 200, GY - 3, 6],
	[201, 237, GY, 3],
]
## Sponges: [last column of the left bank, first column of the right bank, tiles].
const RAFTS: Array = [[62, 75, 4], [82, 98, 4], [170, 181, 4]]
## Pits under the hoses: soapy water too, so they never look like a floor.
const HOSE_PITS: Array = [[121, 130], [152, 163]]
## Vacuum hoses: [column, row of the floor, points in tiles from there].
const TUBES: Array = [
	[121, GY, [[0, -1.25], [3.2, -1.6], [4.0, -6.0], [6.6, -9.8], [10.4, -10.6], [12.0, -8.6]]],
	[152, GY, [[0, -1.25], [4.6, -2.0], [7.3, -4.7], [4.6, -7.4], [1.9, -4.7], [4.6, -2.0], [9.4, -3.9], [12.2, -4.6], [13.6, -2.9]]],
	[183, GY, [[0, -1.25], [2.0, -2.0], [2.4, -4.4], [0.2, -6.6], [-0.4, -9.4], [2.0, -11.4], [4.6, -10.2], [5.0, -8.4]]],
]
## Solid piles: [kind, first column, surface row, width, height].
const BLOCKS: Array = [
	["book", 17, GY, 3, 2], ["book", 34, GY, 3, 2], ["book", 37, GY, 4, 4],
	["plate", 102, GY, 3, 2], ["plate", 105, GY, 4, 4],
	["towel", 138, GY - 6, 3, 2],
	["cube", 193, GY - 6, 2, 2],
]
## Grimy floor: [first column, surface row, tiles].
const GRIME: Array = [
	[7, GY, 3], [12, GY, 3], [17, GY - 2, 3], [25, GY, 5], [37, GY - 4, 4], [43, GY, 4], [49, GY, 5],
	[58, GY, 4], [76, GY, 6], [98, GY, 3], [105, GY - 4, 4], [109, GY, 3],
	[115, GY, 5], [131, GY - 6, 5], [142, GY - 3, 3], [147, GY, 4],
	[167, GY, 3], [182, GY, 3], [188, GY - 6, 4], [198, GY - 3, 2], [202, GY, 3],
]
## Stains on the wall, wiped by touching them in a jump or by a scream: [column, row of the centre].
const STAINS: Array = [[22.5, GY - 3.2], [31.0, GY - 3.2], [80.0, GY - 3.2], [111.0, GY - 3.2], [150.0, GY - 3.4], [190.0, GY - 9.4]]
## Giant things behind the path: [kind, column, foot row, height px, tilt].
const PROPS: Array = [
	["broom", 10.5, GY, 620.0, 0.1], ["bucket", 28.0, GY, 300.0, 0.0], ["basket", 47.0, GY, 280.0, 0.0],
	["spray", 60.0, GY, 440.0, 0.0], ["mug", 78.0, GY, 260.0, 0.0], ["plates", 100.0, GY, 250.0, 0.0],
	["duck", 117.5, GY, 300.0, 0.0], ["toothbrush", 133.0, GY - 6, 360.0, 0.0], ["bucket", 149.0, GY, 280.0, 0.0],
	["blocks", 167.5, GY, 330.0, 0.0], ["books", 189.5, GY - 6, 230.0, 0.0], ["basket", 204.0, GY, 260.0, 0.0],
]

const SPAWN_COL := 3
const CHECKPOINT_COLS: Array = [[23, GY], [42, GY], [57, GY], [76, GY], [99, GY], [114, GY], [131, GY - 6],
		[146, GY], [165, GY], [181, GY], [188, GY - 6], [202, GY]]
const FINISH_COL := 232
const ARENA_COL := 206
const ARENA_TILES := 30
const BOSS_SCENE := "res://scenes/enemies/aspiro_boss.tscn"
const NEXT_LEVEL := "res://scenes/levels/nuages_5_1.tscn"
## Wordless hint signs: [column, surface row, button, arrow].
const SIGNS: Array = [[15, GY, "A", "upright"], [20.7, GY, "X", "right"]]

## Star arcs: [centre column (float), surface row under the arc, count, width in tiles, height in px].
const STAR_ARCS: Array = [
	[18.0, GY - 2, 3, 2.0, 60.0], [27.5, GY, 4, 5.0, 90.0], [38.5, GY - 4, 4, 3.0, 40.0], [51.0, GY, 4, 4.0, 90.0],
	[68.5, GY, 6, 9.0, 70.0], [90.0, GY, 6, 11.0, 80.0], [106.5, GY - 4, 4, 3.0, 40.0],
	[134.0, GY - 6, 3, 3.0, 60.0], [143.0, GY - 3, 3, 2.0, 60.0],
	[175.5, GY, 5, 7.0, 70.0], [191.0, GY - 6, 3, 3.0, 60.0],
]
## Big stars (worth 5), one per secret: [column (float), row (float)].
const BIG_STARS: Array = [
	[39.5, GY - 7.4],  # secret 1: a jump from the top of the pile of books
	[90.0, GY - 4.4],  # secret 2: jump while the sponge slides
	[139.0, GY - 11.2], # secret 3: over the pile of towels
]
const BOLTS: Array = [[30, GY, 60], [81, GY, 60], [148, GY, 60], [184, GY, 60]]
const RAPTORS: Array = [[28, GY], [53, GY], [80, GY], [111, GY], [150, GY], [191, GY - 6]]
const PTERODACTYLS: Array = [[46, GY - 6], [100, GY - 6], [144, GY - 10]]


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	var StarScene: PackedScene = load(Common.STAR_SCENE)
	var BoltScene: PackedScene = load(Common.BOLT_SCENE)
	var root := Node2D.new()
	root.name = "Menage_13_1"
	root.set_script(load(Common.LEVEL_SCRIPT))
	root.set(&"background_sway", 0.0)
	root.set(&"level_id", "menage")
	root.set(&"music", &"menage_loop")
	root.set(&"next_level", NEXT_LEVEL)

	var sky_layer := CanvasLayer.new()
	sky_layer.layer = -100
	Common.add(root, root, sky_layer, "Sky")
	var sky := ColorRect.new()
	sky.color = SKY_TOP
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Common.add(root, sky_layer, sky, "SkyColor")

	# One wall and its furniture per room, each cut at the room's own walls.
	var background := Common.add(root, root, Node2D.new(), "Background")
	for i in ROOMS.size():
		for part: Array in [["Wall", 0.25, 1.0], ["Near", 0.5, 0.35]]:
			var parallax := Parallax2D.new()
			parallax.scroll_scale = Vector2(part[1], 1.0)
			parallax.repeat_size = Vector2(1920, 0)
			parallax.repeat_times = 3
			Common.add(root, background, parallax, ROOMS[i] + String(part[0]))
			var mat := ShaderMaterial.new()
			mat.shader = load("res://scripts/fx/room_wall.gdshader")
			mat.set_shader_parameter(&"room", Vector2(-1e6 if i == 0 else float(DOORS[i - 1] * TILE),
					1e6 if i == DOORS.size() else float(DOORS[i] * TILE)))
			mat.set_shader_parameter(&"dust", load(PAINTED + "dust.png"))
			mat.set_shader_parameter(&"dust_amount", part[2])
			mat.set_shader_parameter(&"clean", 0.0)
			var sprite := Sprite2D.new()
			sprite.texture = load(PAINTED + "%s_%s.png" % [ROOMS[i], String(part[0]).to_lower()])
			sprite.material = mat
			sprite.centered = false
			sprite.scale = Vector2(1.5, 1.5)
			sprite.position = Vector2(0, (GY + 3) * TILE - 1400)
			Common.add(root, parallax, sprite, "Sprite2D")

	# The walls between two rooms, seen edge on: she walks through the door.
	var doors := Common.add(root, root, Node2D.new(), "Doors")
	for i in DOORS.size():
		var door := Sprite2D.new()
		door.texture = load("res://assets/ai/menage/doorway.png")
		door.position = Vector2(DOORS[i] * TILE, _feet_y(GY) - 604 + 4)
		Common.add(root, doors, door, "Door%d" % (i + 1))

	var props := Common.add(root, root, Node2D.new(), "Props")
	for i in PROPS.size():
		var pr: Array = PROPS[i]
		var prop := _scripted(Node2D.new(), "house_prop", Vector2(float(pr[1]) * TILE + TILE / 2.0, _feet_y(pr[2]) + 4))
		prop.set(&"kind", pr[0])
		prop.set(&"height", float(pr[3]))
		prop.set(&"tilt", float(pr[4]))
		Common.add(root, props, prop, "Prop%d" % (i + 1))

	var suds := Common.add(root, root, Node2D.new(), "Suds")
	var pits := RAFTS + HOSE_PITS
	for i in pits.size():
		var pit: Array = pits[i]
		var water := _scripted(Node2D.new(), "suds", Vector2((int(pit[0]) + 1) * TILE - 24, _feet_y(GY) + 62))
		water.set(&"size", Vector2((int(pit[1]) - int(pit[0]) - 1) * TILE + 48, 130))
		Common.add(root, suds, water, "Suds%d" % (i + 1))

	var ground := TileMapLayer.new()
	ground.tile_set = load(TILESET)
	_paint(ground)
	Common.add(root, root, ground, "Ground")

	# On a tall screen: a cornice on top of the walls, and under the floor a
	# dark cellar instead of the wall going on forever.
	for band: Array in [["Cellar", (GY + 3) * TILE - 6, 2600, Color("#4b3a46")], ["CellarEdge", (GY + 3) * TILE - 6, 12, Color("#2f2030")],
			["Cornice", (GY + 3) * TILE - 1424, 60, Color("#2f2030")], ["CorniceLight", (GY + 3) * TILE - 1416, 44, Color("#fff3dc")],
			["CorniceShade", (GY + 3) * TILE - 1386, 14, Color("#dcc39c")]]:
		var strip := Polygon2D.new()
		var from := Vector2(-2000, band[1])
		var to := Vector2(240 * TILE + 2000, float(band[1]) + float(band[2]))
		strip.polygon = PackedVector2Array([from, Vector2(to.x, from.y), to, Vector2(from.x, to.y)])
		strip.color = band[3]
		Common.add(root, root, strip, band[0])

	var blocks := Common.add(root, root, Node2D.new(), "Blocks")
	for i in BLOCKS.size():
		var bl: Array = BLOCKS[i]
		var block := _scripted(StaticBody2D.new(), "house_block", Vector2((int(bl[1]) + int(bl[3]) / 2.0) * TILE, _feet_y(bl[2])))
		block.set(&"kind", bl[0])
		block.set(&"tiles", Vector2i(bl[3], bl[4]))
		Common.add(root, blocks, block, "Block%d" % (i + 1))

	var grimes := Common.add(root, root, Node2D.new(), "Grime")
	for i in GRIME.size():
		var gr: Array = GRIME[i]
		var grime := _scripted(Node2D.new(), "grime", Vector2(int(gr[0]) * TILE, _feet_y(gr[1])))
		grime.set(&"tiles", int(gr[2]))
		Common.add(root, grimes, grime, "Grime%d" % (i + 1))
	for i in STAINS.size():
		var stain := _scripted(Node2D.new(), "grime", Vector2(float(STAINS[i][0]) * TILE, float(STAINS[i][1]) * TILE))
		stain.set(&"wall", true)
		Common.add(root, grimes, stain, "Stain%d" % (i + 1))

	var rafts := Common.add(root, root, Node2D.new(), "Rafts")
	for i in RAFTS.size():
		var rf: Array = RAFTS[i]
		var left := (int(rf[0]) + 1) * TILE
		var right := int(rf[1]) * TILE
		var width := int(rf[2]) * TILE
		var raft := AnimatableBody2D.new()
		raft.set_script(load(Raft))
		raft.position = Vector2(left + width / 2.0, _feet_y(GY))
		raft.set(&"tiles", int(rf[2]))
		raft.set(&"travel", Vector2(right - left - width, 0))
		Common.add(root, rafts, raft, "Sponge%d" % (i + 1))

	var tubes := Common.add(root, root, Node2D.new(), "Cannons")
	for i in TUBES.size():
		var tb: Array = TUBES[i]
		var tube := _scripted(Node2D.new(), "vacuum_tube", _feet(tb[0], tb[1]))
		Common.add(root, tubes, tube, "Tube%d" % (i + 1))
		for q in (tb[2] as Array).size():
			var point := Marker2D.new()
			point.position = Vector2(tb[2][q][0], tb[2][q][1]) * TILE
			Common.add(root, tube, point, "P%d" % q)

	var signs := Common.add(root, root, Node2D.new(), "Signs")
	for i in SIGNS.size():
		var sg: Array = SIGNS[i]
		var sign_node := Node2D.new()
		sign_node.set_script(load(Common.SIGN_SCRIPT))
		sign_node.position = _feet(sg[0], sg[1])
		sign_node.set(&"button", sg[2])
		sign_node.set(&"arrow", sg[3])
		Common.add(root, signs, sign_node, "HintSign%d" % (i + 1))

	var spawn := Marker2D.new()
	spawn.position = _feet(SPAWN_COL, GY)
	Common.add(root, root, spawn, "PlayerSpawn")

	var checkpoints := Common.add(root, root, Node2D.new(), "Checkpoints")
	for i in CHECKPOINT_COLS.size():
		var cp := Area2D.new()
		cp.set_script(load(Common.CHECKPOINT_SCRIPT))
		cp.position = _feet(CHECKPOINT_COLS[i][0], CHECKPOINT_COLS[i][1])
		Common.add(root, checkpoints, cp, "Checkpoint%d" % (i + 1))

	var finish := Area2D.new()
	finish.set_script(load(Common.FINISH_SCRIPT))
	finish.position = _feet(FINISH_COL, GY)
	Common.add(root, root, finish, "Finish")

	var arena := Node2D.new()
	arena.set_script(load(Common.ARENA_SCRIPT))
	arena.position = Vector2(ARENA_COL * TILE, _feet_y(GY))
	arena.set(&"width", float(ARENA_TILES * TILE))
	arena.set(&"boss_start", 1540.0)
	arena.set(&"boss_scene", load(BOSS_SCENE))
	Common.add(root, root, arena, "BossArena")

	var pickups := Common.add(root, root, Node2D.new(), "Pickups")
	var points: Array[Vector2] = []
	for arc: Array in STAR_ARCS:
		points.append_array(_arc(arc))
	# Stars floating inside the hoses: the ride picks them up.
	for tb: Array in TUBES:
		for q in range(2, (tb[2] as Array).size() - 1):
			points.append(_feet(tb[0], tb[1]) + Vector2(tb[2][q][0], tb[2][q][1]) * TILE)
	for i in points.size():
		var star := StarScene.instantiate()
		star.position = points[i]
		Common.add(root, pickups, star, "Star%d" % i)
	for i in BIG_STARS.size():
		var big := StarScene.instantiate()
		big.set(&"value", 5)
		big.position = Vector2(float(BIG_STARS[i][0]) * TILE + TILE / 2.0, float(BIG_STARS[i][1]) * TILE)
		Common.add(root, pickups, big, "BigStar%d" % (i + 1))
	# One per room, hidden until it is spotless (clean_house.gd).
	for i in ROOMS.size():
		var from := 0 if i == 0 else DOORS[i - 1]
		var gift := StarScene.instantiate()
		gift.set(&"value", 5)
		gift.position = Vector2((from + 8) * TILE, (GY - 9) * TILE)
		Common.add(root, pickups, gift, "RoomStar%d" % (i + 1))
	for i in BOLTS.size():
		var bolt := BoltScene.instantiate()
		bolt.position = _feet(BOLTS[i][0], BOLTS[i][1]) + Vector2(0, -float(BOLTS[i][2]))
		Common.add(root, pickups, bolt, "Bolt%d" % i)

	var markers := Common.add(root, root, Node2D.new(), "EnemyMarkers")
	for i in RAPTORS.size():
		_marker(root, markers, "Raptor%d" % (i + 1), _feet(RAPTORS[i][0], RAPTORS[i][1]))
	for i in PTERODACTYLS.size():
		_marker(root, markers, "Pterodactyl%d" % (i + 1),
				Vector2(PTERODACTYLS[i][0] * TILE + TILE / 2.0, PTERODACTYLS[i][1] * TILE))

	var house := _scripted(Node2D.new(), "clean_house", Vector2.ZERO)
	Common.add(root, root, house, "CleanHouse")

	PowerProps.apply(root)
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, OUT)
	print("saved %s (%s): %d stars + %d big stars (max %d), %d bolts" % [OUT, error_string(err),
			points.size(), BIG_STARS.size() + ROOMS.size(), points.size() + 5 * (BIG_STARS.size() + ROOMS.size()), BOLTS.size()])
	root.free()
	quit(0 if err == OK else 1)


func _scripted(node: Node2D, script: String, at: Vector2) -> Node2D:
	node.set_script(load(DIR + script + ".gd"))
	node.position = at
	return node


func _marker(root: Node, parent: Node, marker_name: String, pos: Vector2) -> void:
	var m := Marker2D.new()
	m.position = pos
	Common.add(root, parent, m, marker_name)


func _feet_y(row: int) -> float:
	return row * TILE + GRASS_TOP


func _feet(col: float, row: int) -> Vector2:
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
			for r in range(top, top + int(g[3])):
				# Rounded edge tiles only where a side is open (a pit or a step).
				var side := 1
				if c == c0 and not _has_ground(c - 1, r):
					side = 0
				elif c == c1 and not _has_ground(c + 1, r):
					side = 2
				layer.set_cell(Vector2i(c, r), 0, GRASS[side] if r == top else DIRT[side])


func _has_ground(col: int, row: int) -> bool:
	for g: Array in GROUND:
		if col >= g[0] and col <= g[1] and row >= g[2] and row < g[2] + g[3]:
			return true
	return false
