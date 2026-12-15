extends Node2D
## Dresses a level's painted ground (see painted_ground.gdshader):
## - gives the ground shader a small map of the soil cells (depth below the surface,
##   which sides are open) so it can shade with depth, round outer corners and soften
##   exposed sides;
## - draws small decorations along the grassy surface, one set per world (tufts,
##   flowers, shells, gumdrops, crystals...), so the line between ground and sky is
##   never a straight ruler line. Purely visual: no collision.
## Created by level.gd: `GroundDressing.dress(level)`.

const TILE := 64.0
const LEFT := 1
const RIGHT := 2
const UP := 4
const DOWN := 8
const SOIL := 16

## Shader style per tileset folder (see the style list in painted_ground.gdshader).
const STYLES := {
	"jungle": 0, "jardin": 1, "volcano": 2, "ice": 3,
	"beach": 4, "bonbons": 5, "lune": 6, "nuages": 7,
}

const SWAY := preload("res://scripts/fx/ground_sway.gdshader")

var style := 0
## Surface cells to decorate (top of a grassy soil tile, nothing above).
var surface: Array[Vector2i] = []
var cell_origin := Vector2.ZERO


## Pure: shader style for a tileset resource path (0 = jungle look by default).
static func style_for_path(path: String) -> int:
	for key: String in STYLES:
		if path.contains("/%s/" % key):
			return STYLES[key]
	return 0


## Pure: (solid soil cells above, open-side flags) of `cell`.
## `soil` holds the soil cells; `occupied` every cell holding any tile.
static func cell_info(cell: Vector2i, soil: Dictionary, occupied: Dictionary) -> Vector2i:
	if not soil.has(cell):
		return Vector2i.ZERO
	var flags := SOIL
	if not occupied.has(cell + Vector2i.LEFT):
		flags |= LEFT
	if not occupied.has(cell + Vector2i.RIGHT):
		flags |= RIGHT
	if not occupied.has(cell + Vector2i.UP):
		flags |= UP
	if not occupied.has(cell + Vector2i.DOWN):
		flags |= DOWN
	var above := 0
	var c := cell + Vector2i.UP
	while soil.has(c) and above < 255:
		above += 1
		c += Vector2i.UP
	return Vector2i(above, flags)


static func _soil_top(data: TileData) -> float:
	if data == null or not (data.material is ShaderMaterial):
		return -1.0
	var v: Variant = (data.material as ShaderMaterial).get_shader_parameter(&"soil_top")
	return float(v) if v != null else -1.0


## Adds one dressing per tileset used by the level's TileMapLayers.
static func dress(level: Node) -> void:
	var by_set := {}
	for child in level.get_children():
		var layer := child as TileMapLayer
		if layer != null and layer.tile_set != null and layer.visible:
			if not by_set.has(layer.tile_set):
				by_set[layer.tile_set] = []
			(by_set[layer.tile_set] as Array).append(layer)
	for ts: TileSet in by_set:
		var layers: Array = by_set[ts]
		var node: Node2D = (load("res://scripts/fx/ground_dressing.gd") as GDScript).new()
		node.name = "GroundDressing"
		level.add_child(node)
		var first := layers[0] as TileMapLayer
		level.move_child(node, first.get_index() + 1)
		node.modulate = first.self_modulate
		node.z_index = first.z_index
		node.call(&"setup", ts, layers)


func setup(ts: TileSet, layers: Array) -> void:
	style = style_for_path(ts.resource_path)
	var soil := {}
	var occupied := {}
	var caps := {}
	var materials := {}
	var rect := Rect2i()
	var first := true
	for l in layers:
		var layer := l as TileMapLayer
		for cell in layer.get_used_cells():
			occupied[cell] = true
			var data := layer.get_cell_tile_data(cell)
			if data != null and data.material is ShaderMaterial:
				materials[data.material] = true
			var top := _soil_top(data)
			if top >= 0.0 and layer.collision_enabled:
				soil[cell] = true
				if top > 0.0:
					caps[cell] = true
				rect = Rect2i(cell, Vector2i.ONE) if first else rect.expand(cell).expand(cell + Vector2i.ONE)
				first = false
	cell_origin = (layers[0] as TileMapLayer).global_position
	for cell: Vector2i in caps:
		if not occupied.has(cell + Vector2i.UP):
			surface.append(cell)
	var map: ImageTexture = null
	if not first:
		var img := Image.create(rect.size.x, rect.size.y, false, Image.FORMAT_RGBA8)
		for cell: Vector2i in soil:
			var info := cell_info(cell, soil, occupied)
			img.set_pixelv(cell - rect.position, Color8(info.x, info.y, 0, 255))
		map = ImageTexture.create_from_image(img)
	for m: ShaderMaterial in materials:
		m.set_shader_parameter(&"style", style)
		m.set_shader_parameter(&"has_map", map != null)
		if map != null:
			m.set_shader_parameter(&"cell_map", map)
			m.set_shader_parameter(&"map_origin", cell_origin + Vector2(rect.position) * TILE)
			m.set_shader_parameter(&"map_cells", Vector2(rect.size))
	var mat := ShaderMaterial.new()
	mat.shader = SWAY
	material = mat
	queue_redraw()


# --- decorations -------------------------------------------------------------

func _draw() -> void:
	for cell in surface:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(Vector3i(cell.x, cell.y, style))
		var count := rng.randi_range(1, 3)
		for i in count:
			var at := cell_origin + Vector2(cell.x * TILE + rng.randf_range(4.0, 60.0), cell.y * TILE + 10.0)
			var s := rng.randf_range(1.4, 1.9)
			# scale around the item's foot
			draw_set_transform(at * (1.0 - s), 0.0, Vector2(s, s))
			_item(rng, at)
		draw_set_transform(Vector2.ZERO)


func _item(rng: RandomNumberGenerator, at: Vector2) -> void:
	var r := rng.randf()
	match style:
		0: # jungle
			if r < 0.5:
				_tuft(at, Color("2f7a2c"), Color("8fd05a"), rng.randf_range(12, 22), rng)
			elif r < 0.68:
				_fern(at, rng)
			elif r < 0.82:
				_flower(at, [Color("ff6b5a"), Color("ffd23f"), Color("ff8fd0")][rng.randi() % 3], rng)
			elif r < 0.92:
				_mushroom(at, rng)
			else:
				_rock(at, rng.randf_range(6, 10), Color("6e6258"), Color("c9b9a5"))
		1: # garden
			if r < 0.38:
				_tuft(at, Color("3d8a33"), Color("a6e070"), rng.randf_range(10, 18), rng)
			elif r < 0.75:
				_flower(at, [Color("ffffff"), Color("ffd23f"), Color("ff7eb6"), Color("b48cff")][rng.randi() % 4], rng)
			elif r < 0.9:
				_clover(at, rng)
			else:
				_mushroom(at, rng)
		2: # volcano
			if r < 0.45:
				_ember_rock(at, rng)
			elif r < 0.8:
				_tuft(at, Color("4a3428"), Color("a8784e"), rng.randf_range(8, 14), rng)
			else:
				_crystal(at, Color("ff8a3d"), Color("ffe08a"), rng)
		3: # ice
			if r < 0.4:
				_snow_mound(at, rng)
			elif r < 0.75:
				_crystal(at, Color("7cc4f0"), Color("e8f8ff"), rng)
			else:
				_tuft(at, Color("6f9ab0"), Color("eef8ff"), rng.randf_range(8, 14), rng)
		4: # beach
			if r < 0.3:
				_shell(at, rng)
			elif r < 0.5:
				_starfish(at, rng)
			elif r < 0.85:
				_tuft(at, Color("7a8a3a"), Color("d8d07a"), rng.randf_range(12, 22), rng)
			else:
				_rock(at, rng.randf_range(5, 9), Color("8a7a6a"), Color("e8dccb"))
		5: # candy
			if r < 0.5:
				_gumdrop(at, [Color("ff5f8f"), Color("5fc8ff"), Color("ffd84f"), Color("7fe07a"), Color("c48cff")][rng.randi() % 5], rng)
			elif r < 0.75:
				_lolly(at, rng)
			else:
				_sprinkles(at, rng)
		6: # moon
			if r < 0.45:
				_rock(at, rng.randf_range(5, 11), Color("4c3f7a"), Color("b8aee8"))
			elif r < 0.8:
				_crystal(at, Color("b46cff"), Color("f2dcff"), rng)
			else:
				_glow_dot(at, rng)
		_: # clouds
			if r < 0.55:
				_puff(at, rng)
			elif r < 0.8:
				_star_flower(at, rng)
			else:
				_glow_dot(at, rng)


static func _ellipse(c: Vector2, rx: float, ry: float, half := false) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := 14
	for i in n + 1:
		var a := (PI if half else TAU) * float(i) / n + (PI if half else 0.0)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _shadow(at: Vector2, w: float) -> void:
	draw_colored_polygon(_ellipse(at + Vector2(0, 1), w, w * 0.22), Color(0, 0, 0, 0.16))


## Grass blades: UV.y = 1 at the tips so the sway shader bends them.
func _tuft(at: Vector2, dark: Color, light: Color, h: float, rng: RandomNumberGenerator) -> void:
	var blades := rng.randi_range(4, 7)
	for i in blades:
		var t := (float(i) / (blades - 1)) - 0.5
		var tip := at + Vector2(t * h * 0.9 + rng.randf_range(-2, 2), -h * rng.randf_range(0.6, 1.0))
		var col := dark.lerp(light, rng.randf_range(0.2, 0.9))
		draw_colored_polygon(PackedVector2Array([at + Vector2(t * 6 - 2, 2), tip, at + Vector2(t * 6 + 2, 2)]), col,
				PackedVector2Array([Vector2(0, 0), Vector2(0, 1), Vector2(0, 0)]))


func _fern(at: Vector2, rng: RandomNumberGenerator) -> void:
	var dir := -1.0 if rng.randf() < 0.5 else 1.0
	for k in 3:
		var a := deg_to_rad(-90.0 + dir * (15.0 + k * 22.0))
		var tip := at + Vector2(cos(a), sin(a)) * (22.0 - k * 4.0)
		var mid := (at + tip) * 0.5
		var side := Vector2(-(tip - at).y, (tip - at).x).normalized() * 4.0
		draw_colored_polygon(PackedVector2Array([at, mid + side, tip, mid - side]), Color("3d8f3a").lerp(Color("7cc958"), k * 0.3),
				PackedVector2Array([Vector2.ZERO, Vector2(0, 0.5), Vector2(0, 1), Vector2(0, 0.5)]))


func _flower(at: Vector2, petal: Color, rng: RandomNumberGenerator) -> void:
	var h := rng.randf_range(10, 18)
	var head := at + Vector2(rng.randf_range(-3, 3), -h)
	draw_line(at, head, Color("3f8a35"), 2.0)
	draw_colored_polygon(_ellipse(at + Vector2(3, -h * 0.35), 3.5, 1.6), Color("5aa845"))
	for k in 5:
		var a := TAU * k / 5.0 + rng.randf()
		draw_circle(head + Vector2(cos(a), sin(a)) * 3.2, 2.8, petal)
	draw_circle(head, 2.2, Color("ffcf3a") if petal != Color("ffd23f") else Color("c96a2a"))


func _clover(at: Vector2, rng: RandomNumberGenerator) -> void:
	var c := at + Vector2(0, -6)
	draw_line(at, c, Color("3f8a35"), 1.5)
	for k in 3:
		var a := -PI / 2 + TAU * k / 3.0 + rng.randf() * 0.3
		draw_circle(c + Vector2(cos(a), sin(a)) * 3.0, 3.0, Color("4fae46").lightened(k * 0.08))


func _mushroom(at: Vector2, rng: RandomNumberGenerator) -> void:
	var s := rng.randf_range(0.8, 1.25)
	_shadow(at, 7 * s)
	draw_rect(Rect2(at + Vector2(-2.5, -9) * s, Vector2(5, 9) * s), Color("f4ead8"))
	draw_colored_polygon(_ellipse(at + Vector2(0, -8) * s, 8 * s, 7 * s, true), Color("e2473b"))
	draw_circle(at + Vector2(-3, -11) * s, 1.4 * s, Color.WHITE)
	draw_circle(at + Vector2(2.5, -12.5) * s, 1.1 * s, Color.WHITE)


func _rock(at: Vector2, size: float, dark: Color, light: Color) -> void:
	_shadow(at, size * 1.2)
	draw_colored_polygon(_ellipse(at + Vector2(0, -size * 0.35), size, size * 0.7), dark)
	draw_colored_polygon(_ellipse(at + Vector2(-size * 0.25, -size * 0.55), size * 0.6, size * 0.38), light)


func _ember_rock(at: Vector2, rng: RandomNumberGenerator) -> void:
	var s := rng.randf_range(6, 11)
	_rock(at, s, Color("1e1416"), Color("5a4646"))
	draw_line(at + Vector2(-s * 0.5, -s * 0.3), at + Vector2(s * 0.1, -s * 0.6), Color("ff8a2a"), 1.6)
	draw_line(at + Vector2(s * 0.1, -s * 0.6), at + Vector2(s * 0.5, -s * 0.2), Color("ffc04a"), 1.2)


func _crystal(at: Vector2, base: Color, tip: Color, rng: RandomNumberGenerator) -> void:
	var n := rng.randi_range(2, 3)
	for k in n:
		var a := deg_to_rad(rng.randf_range(-28, 28))
		var h := rng.randf_range(9, 17)
		var dir := Vector2(sin(a), -cos(a))
		var side := Vector2(-dir.y, dir.x) * 3.0
		var root := at + Vector2((k - n * 0.5) * 4.0, 1)
		draw_colored_polygon(PackedVector2Array([root - side, root + dir * h * 0.75 - side, root + dir * h, root + dir * h * 0.75 + side, root + side]), base.lerp(tip, 0.25 * k))
		draw_line(root + dir * 2.0, root + dir * h * 0.8, Color(tip, 0.8), 1.0)


func _snow_mound(at: Vector2, rng: RandomNumberGenerator) -> void:
	var w := rng.randf_range(10, 18)
	draw_colored_polygon(_ellipse(at + Vector2(1, 1), w, w * 0.5, true), Color("a9c9e6"))
	draw_colored_polygon(_ellipse(at, w, w * 0.5, true), Color("f6fbff"))
	draw_circle(at + Vector2(-w * 0.35, -w * 0.3), 1.6, Color.WHITE)


func _shell(at: Vector2, rng: RandomNumberGenerator) -> void:
	var s := rng.randf_range(5, 8)
	var col: Color = [Color("ffd2c4"), Color("fff0d6"), Color("ffb8a8")][rng.randi() % 3]
	_shadow(at, s)
	draw_colored_polygon(_ellipse(at, s, s * 1.1, true), col)
	for k in 4:
		var a := PI + PI * (k + 1) / 5.0
		draw_line(at, at + Vector2(cos(a), sin(a)) * s * 1.0, col.darkened(0.25), 1.0)


func _starfish(at: Vector2, rng: RandomNumberGenerator) -> void:
	var s := rng.randf_range(5, 8)
	var c := at + Vector2(0, -s * 0.5)
	var pts := PackedVector2Array()
	var rot := rng.randf() * TAU
	for k in 10:
		var a := rot + TAU * k / 10.0
		pts.append(c + Vector2(cos(a), sin(a) * 0.6) * (s if k % 2 == 0 else s * 0.42))
	draw_colored_polygon(pts, Color("ff8a5a"))
	draw_circle(c, 1.2, Color("ffd0a0"))


func _gumdrop(at: Vector2, col: Color, rng: RandomNumberGenerator) -> void:
	var w := rng.randf_range(6, 9)
	_shadow(at, w)
	draw_colored_polygon(_ellipse(at, w, w * 1.15, true), col)
	draw_colored_polygon(_ellipse(at + Vector2(-w * 0.35, -w * 0.7), w * 0.22, w * 0.32), Color(1, 1, 1, 0.7))
	for k in 4:
		draw_circle(at + Vector2(rng.randf_range(-w * 0.6, w * 0.6), -rng.randf_range(2, w)), 0.8, Color(1, 1, 1, 0.8))


func _lolly(at: Vector2, rng: RandomNumberGenerator) -> void:
	var h := rng.randf_range(12, 18)
	var c := at + Vector2(0, -h)
	draw_line(at, c, Color("fff6ea"), 2.0)
	var col: Color = [Color("ff5f8f"), Color("5fc8ff"), Color("ffb03a")][rng.randi() % 3]
	draw_circle(c, 6.0, col)
	draw_arc(c, 3.5, 0.0, TAU * 0.8, 12, Color(1, 1, 1, 0.85), 1.5)


func _sprinkles(at: Vector2, rng: RandomNumberGenerator) -> void:
	for k in 5:
		var p := at + Vector2(rng.randf_range(-9, 9), -rng.randf_range(0, 3))
		var a := rng.randf() * PI
		var d := Vector2(cos(a), sin(a)) * 2.5
		draw_line(p - d, p + d, [Color("ff5f8f"), Color("5fc8ff"), Color("ffd84f"), Color("7fe07a"), Color.WHITE][k], 2.0)


func _glow_dot(at: Vector2, rng: RandomNumberGenerator) -> void:
	var c := at + Vector2(0, -rng.randf_range(4, 14))
	draw_circle(c, 5.0, Color(1, 0.95, 0.7, 0.18))
	draw_circle(c, 1.8, Color(1, 0.98, 0.85, 0.9))


func _star_flower(at: Vector2, rng: RandomNumberGenerator) -> void:
	var h := rng.randf_range(8, 13)
	var c := at + Vector2(0, -h)
	draw_line(at, c, Color("9fd8a0"), 1.5)
	var pts := PackedVector2Array()
	for k in 10:
		var a := -PI / 2 + TAU * k / 10.0
		pts.append(c + Vector2(cos(a), sin(a)) * (6.5 if k % 2 == 0 else 3.0))
	draw_colored_polygon(pts, [Color("ffd23f"), Color("ff8fc8"), Color("6cc8ff")][rng.randi() % 3])
	draw_circle(c, 1.2, Color.WHITE)


func _puff(at: Vector2, rng: RandomNumberGenerator) -> void:
	var w := rng.randf_range(7, 12)
	for k in 3:
		var o := Vector2((k - 1) * w * 0.7, -w * (0.35 if k == 1 else 0.15))
		draw_circle(at + o + Vector2(0, 2.0), w * (0.75 if k == 1 else 0.55), Color("a99ee0"))
		draw_circle(at + o, w * (0.75 if k == 1 else 0.55), Color("fbf9ff"))
