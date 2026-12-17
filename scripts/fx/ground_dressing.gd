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
	# One look of their own (#150): a giant piano, a riding-school sand ring.
	"musique": 8,
	"poney": 9,
	"cirque": 10, # a circus ring: sawdust, confetti, red and cream curb
	"horloge": 11, # inside a giant clock: honey wood planks, brass trim
}

const SWAY := preload("res://scripts/fx/ground_sway.gdshader")

var style := 0
## Surface cells to decorate (top of a grassy soil tile, nothing above).
var surface: Array[Vector2i] = []
var cell_origin := Vector2.ZERO
## Width of one decoration mesh (px): small enough to cull, big enough to keep draw calls few.
const CHUNK := 1024.0
const CIRCLE_POINTS := 20
var _xf := Transform2D.IDENTITY
var _chunks := {}
const _NO_CHUNK := -2147483648
var _chunk_key := _NO_CHUNK
var _verts := PackedVector2Array()
var _cols := PackedColorArray()
var _uvs := PackedVector2Array()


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
	_build()


# --- decorations -------------------------------------------------------------

## Builds every decoration into a few meshes (one per CHUNK px of level width) instead of
## thousands of draw_* commands: one draw call per visible chunk, and chunks off screen are
## culled. (Drawing them in _draw cost ~2000 draw calls every frame, the whole level long.)
func _build() -> void:
	surface.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
	for cell in surface:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(Vector3i(cell.x, cell.y, style))
		var count := rng.randi_range(1, 3)
		for i in count:
			var at := cell_origin + Vector2(cell.x * TILE + rng.randf_range(4.0, 60.0), cell.y * TILE + 10.0)
			var s := rng.randf_range(1.4, 1.9)
			_use_chunk(int(floor(at.x / CHUNK)))
			# scale around the item's foot
			_set_xf(at * (1.0 - s), 0.0, Vector2(s, s))
			_item(rng, at)
	_set_xf(Vector2.ZERO)
	_use_chunk(_NO_CHUNK)
	for key: int in _chunks:
		var c: Array = _chunks[key]
		if (c[0] as PackedVector2Array).is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = c[0]
		arrays[Mesh.ARRAY_COLOR] = c[1]
		arrays[Mesh.ARRAY_TEX_UV] = c[2]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mi := MeshInstance2D.new()
		mi.name = "Chunk%d" % key
		mi.mesh = mesh
		mi.use_parent_material = true
		add_child(mi)
	_chunks.clear()


# Mesh builders with the same signatures as the CanvasItem draw_* calls they replace.

func _set_xf(pos: Vector2, rot := 0.0, scl := Vector2.ONE) -> void:
	_xf = Transform2D(rot, scl, 0.0, pos)


## Switches the mesh being built (packed arrays are copied on write, so the current chunk's
## arrays live in members and go back to _chunks only when another chunk starts).
func _use_chunk(key: int) -> void:
	if key == _chunk_key:
		return
	if _chunk_key != _NO_CHUNK:
		_chunks[_chunk_key] = [_verts, _cols, _uvs]
	_chunk_key = key
	var c: Array = _chunks.get(key, [PackedVector2Array(), PackedColorArray(), PackedVector2Array()])
	_chunks.erase(key)
	_verts = c[0]
	_cols = c[1]
	_uvs = c[2]
	c.clear()


func _tri(a: Vector2, b: Vector2, c: Vector2, col: Color, ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO) -> void:
	_verts.append(_xf * a)
	_verts.append(_xf * b)
	_verts.append(_xf * c)
	_cols.append(col)
	_cols.append(col)
	_cols.append(col)
	_uvs.append(ua)
	_uvs.append(ub)
	_uvs.append(uc)


func _poly(pts: PackedVector2Array, col: Color, uvs := PackedVector2Array()) -> void:
	var idx := Geometry2D.triangulate_polygon(pts)
	var has_uv := uvs.size() == pts.size()
	for t in range(0, idx.size(), 3):
		var i := idx[t]
		var j := idx[t + 1]
		var k := idx[t + 2]
		if has_uv:
			_tri(pts[i], pts[j], pts[k], col, uvs[i], uvs[j], uvs[k])
		else:
			_tri(pts[i], pts[j], pts[k], col)


func _disc(c: Vector2, r: float, col: Color) -> void:
	var n := CIRCLE_POINTS
	var prev := c + Vector2(r, 0.0)
	for k in range(1, n + 1):
		var a := TAU * k / n
		var p := c + Vector2(cos(a), sin(a)) * r
		_tri(c, prev, p, col)
		prev = p


func _seg(a: Vector2, b: Vector2, col: Color, width := 1.0) -> void:
	var d := b - a
	if d.length_squared() < 0.0001:
		return
	var n := d.normalized().orthogonal() * (width * 0.5)
	_tri(a + n, b + n, b - n, col)
	_tri(a + n, b - n, a - n, col)


func _box(r: Rect2, col: Color) -> void:
	_tri(r.position, r.position + Vector2(r.size.x, 0), r.end, col)
	_tri(r.position, r.end, r.position + Vector2(0, r.size.y), col)


func _arc_line(c: Vector2, r: float, from: float, to: float, points: int, col: Color, width := 1.0) -> void:
	var prev := c + Vector2(cos(from), sin(from)) * r
	for k in range(1, points):
		var a := from + (to - from) * k / (points - 1)
		var p := c + Vector2(cos(a), sin(a)) * r
		_seg(prev, p, col, width)
		prev = p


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
		8: # music meadow: pink tufts and little flowers
			if r < 0.55:
				_tuft(at, Color("c04a96"), Color("ff9ad8"), rng.randf_range(10, 18), rng)
			else:
				_flower(at, [Color("ffffff"), Color("ffd23f"), Color("7fd8ff"), Color("b48cff")][rng.randi() % 4], rng)
		9: # riding school: hay tufts, a few flowers
			if r < 0.7:
				_tuft(at, Color("b08a30"), Color("f4dc7e"), rng.randf_range(10, 18), rng)
			elif r < 0.9:
				_flower(at, [Color("ffffff"), Color("ffd23f"), Color("ff7eb6")][rng.randi() % 3], rng)
			else:
				_clover(at, rng)
		10: # circus ring: confetti flowers and star flowers, a few tufts
			if r < 0.45:
				_star_flower(at, rng)
			elif r < 0.8:
				_flower(at, [Color("ff6f91"), Color("ffd24a"), Color("6fd0ff"), Color("b48cff")][rng.randi() % 4], rng)
			else:
				_tuft(at, Color("b08a30"), Color("f4dc7e"), rng.randf_range(8, 14), rng)
		11: # clock: little brass cogs, screws and springs on the floor boards
			if r < 0.45:
				_cog(at, rng)
			elif r < 0.75:
				_rock(at, rng.randf_range(3, 5), Color("8a6224"), Color("ffd98a"))
			else:
				_spring(at, rng)
		_: # clouds
			if r < 0.55:
				_puff(at, rng)
			elif r < 0.8:
				_star_flower(at, rng)
			else:
				_glow_dot(at, rng)


func _cog(at: Vector2, rng: RandomNumberGenerator) -> void:
	var r := rng.randf_range(6.0, 11.0)
	var c := at + Vector2(0, -r * 0.55)
	_shadow(at, r * 1.6)
	var pts := PackedVector2Array()
	var rot := rng.randf() * TAU
	for i in 32:
		var a := rot + i * TAU / 32.0
		var rr := r if i % 4 < 2 else r * 0.78
		pts.append(c + Vector2(cos(a), sin(a) * 0.55) * rr)
	_poly(pts, Color("b88a3a"))
	_disc(c, r * 0.3, Color("5a3a18"))
	_disc(c + Vector2(-r * 0.3, -r * 0.2), r * 0.18, Color("ffe7a6"))


func _spring(at: Vector2, rng: RandomNumberGenerator) -> void:
	var h := rng.randf_range(10.0, 16.0)
	_shadow(at, 10.0)
	for i in 5:
		var y := -i * h / 5.0
		_seg(at + Vector2(-5, y), at + Vector2(5, y - h / 10.0), Color("d8d0c0"), 2.0)


static func _ellipse(c: Vector2, rx: float, ry: float, half := false) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := 14
	for i in n + 1:
		var a := (PI if half else TAU) * float(i) / n + (PI if half else 0.0)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _shadow(at: Vector2, w: float) -> void:
	_poly(_ellipse(at + Vector2(0, 1), w, w * 0.22), Color(0, 0, 0, 0.16))


## Grass blades: UV.y = 1 at the tips so the sway shader bends them.
func _tuft(at: Vector2, dark: Color, light: Color, h: float, rng: RandomNumberGenerator) -> void:
	var blades := rng.randi_range(4, 7)
	for i in blades:
		var t := (float(i) / (blades - 1)) - 0.5
		var tip := at + Vector2(t * h * 0.9 + rng.randf_range(-2, 2), -h * rng.randf_range(0.6, 1.0))
		var col := dark.lerp(light, rng.randf_range(0.2, 0.9))
		_poly(PackedVector2Array([at + Vector2(t * 6 - 2, 2), tip, at + Vector2(t * 6 + 2, 2)]), col,
				PackedVector2Array([Vector2(0, 0), Vector2(0, 1), Vector2(0, 0)]))


func _fern(at: Vector2, rng: RandomNumberGenerator) -> void:
	var dir := -1.0 if rng.randf() < 0.5 else 1.0
	for k in 3:
		var a := deg_to_rad(-90.0 + dir * (15.0 + k * 22.0))
		var tip := at + Vector2(cos(a), sin(a)) * (22.0 - k * 4.0)
		var mid := (at + tip) * 0.5
		var side := Vector2(-(tip - at).y, (tip - at).x).normalized() * 4.0
		_poly(PackedVector2Array([at, mid + side, tip, mid - side]), Color("3d8f3a").lerp(Color("7cc958"), k * 0.3),
				PackedVector2Array([Vector2.ZERO, Vector2(0, 0.5), Vector2(0, 1), Vector2(0, 0.5)]))


func _flower(at: Vector2, petal: Color, rng: RandomNumberGenerator) -> void:
	var h := rng.randf_range(10, 18)
	var head := at + Vector2(rng.randf_range(-3, 3), -h)
	_seg(at, head, Color("3f8a35"), 2.0)
	_poly(_ellipse(at + Vector2(3, -h * 0.35), 3.5, 1.6), Color("5aa845"))
	for k in 5:
		var a := TAU * k / 5.0 + rng.randf()
		_disc(head + Vector2(cos(a), sin(a)) * 3.2, 2.8, petal)
	_disc(head, 2.2, Color("ffcf3a") if petal != Color("ffd23f") else Color("c96a2a"))


func _clover(at: Vector2, rng: RandomNumberGenerator) -> void:
	var c := at + Vector2(0, -6)
	_seg(at, c, Color("3f8a35"), 1.5)
	for k in 3:
		var a := -PI / 2 + TAU * k / 3.0 + rng.randf() * 0.3
		_disc(c + Vector2(cos(a), sin(a)) * 3.0, 3.0, Color("4fae46").lightened(k * 0.08))


func _mushroom(at: Vector2, rng: RandomNumberGenerator) -> void:
	var s := rng.randf_range(0.8, 1.25)
	_shadow(at, 7 * s)
	_box(Rect2(at + Vector2(-2.5, -9) * s, Vector2(5, 9) * s), Color("f4ead8"))
	_poly(_ellipse(at + Vector2(0, -8) * s, 8 * s, 7 * s, true), Color("e2473b"))
	_disc(at + Vector2(-3, -11) * s, 1.4 * s, Color.WHITE)
	_disc(at + Vector2(2.5, -12.5) * s, 1.1 * s, Color.WHITE)


func _rock(at: Vector2, size: float, dark: Color, light: Color) -> void:
	_shadow(at, size * 1.2)
	_poly(_ellipse(at + Vector2(0, -size * 0.35), size, size * 0.7), dark)
	_poly(_ellipse(at + Vector2(-size * 0.25, -size * 0.55), size * 0.6, size * 0.38), light)


func _ember_rock(at: Vector2, rng: RandomNumberGenerator) -> void:
	var s := rng.randf_range(6, 11)
	_rock(at, s, Color("1e1416"), Color("5a4646"))
	_seg(at + Vector2(-s * 0.5, -s * 0.3), at + Vector2(s * 0.1, -s * 0.6), Color("ff8a2a"), 1.6)
	_seg(at + Vector2(s * 0.1, -s * 0.6), at + Vector2(s * 0.5, -s * 0.2), Color("ffc04a"), 1.2)


func _crystal(at: Vector2, base: Color, tip: Color, rng: RandomNumberGenerator) -> void:
	var n := rng.randi_range(2, 3)
	for k in n:
		var a := deg_to_rad(rng.randf_range(-28, 28))
		var h := rng.randf_range(9, 17)
		var dir := Vector2(sin(a), -cos(a))
		var side := Vector2(-dir.y, dir.x) * 3.0
		var root := at + Vector2((k - n * 0.5) * 4.0, 1)
		_poly(PackedVector2Array([root - side, root + dir * h * 0.75 - side, root + dir * h, root + dir * h * 0.75 + side, root + side]), base.lerp(tip, 0.25 * k))
		_seg(root + dir * 2.0, root + dir * h * 0.8, Color(tip, 0.8), 1.0)


func _snow_mound(at: Vector2, rng: RandomNumberGenerator) -> void:
	var w := rng.randf_range(10, 18)
	_poly(_ellipse(at + Vector2(1, 1), w, w * 0.5, true), Color("a9c9e6"))
	_poly(_ellipse(at, w, w * 0.5, true), Color("f6fbff"))
	_disc(at + Vector2(-w * 0.35, -w * 0.3), 1.6, Color.WHITE)


func _shell(at: Vector2, rng: RandomNumberGenerator) -> void:
	var s := rng.randf_range(5, 8)
	var col: Color = [Color("ffd2c4"), Color("fff0d6"), Color("ffb8a8")][rng.randi() % 3]
	_shadow(at, s)
	_poly(_ellipse(at, s, s * 1.1, true), col)
	for k in 4:
		var a := PI + PI * (k + 1) / 5.0
		_seg(at, at + Vector2(cos(a), sin(a)) * s * 1.0, col.darkened(0.25), 1.0)


func _starfish(at: Vector2, rng: RandomNumberGenerator) -> void:
	var s := rng.randf_range(5, 8)
	var c := at + Vector2(0, -s * 0.5)
	var pts := PackedVector2Array()
	var rot := rng.randf() * TAU
	for k in 10:
		var a := rot + TAU * k / 10.0
		pts.append(c + Vector2(cos(a), sin(a) * 0.6) * (s if k % 2 == 0 else s * 0.42))
	_poly(pts, Color("ff8a5a"))
	_disc(c, 1.2, Color("ffd0a0"))


func _gumdrop(at: Vector2, col: Color, rng: RandomNumberGenerator) -> void:
	var w := rng.randf_range(6, 9)
	_shadow(at, w)
	_poly(_ellipse(at, w, w * 1.15, true), col)
	_poly(_ellipse(at + Vector2(-w * 0.35, -w * 0.7), w * 0.22, w * 0.32), Color(1, 1, 1, 0.7))
	for k in 4:
		_disc(at + Vector2(rng.randf_range(-w * 0.6, w * 0.6), -rng.randf_range(2, w)), 0.8, Color(1, 1, 1, 0.8))


func _lolly(at: Vector2, rng: RandomNumberGenerator) -> void:
	var h := rng.randf_range(12, 18)
	var c := at + Vector2(0, -h)
	_seg(at, c, Color("fff6ea"), 2.0)
	var col: Color = [Color("ff5f8f"), Color("5fc8ff"), Color("ffb03a")][rng.randi() % 3]
	_disc(c, 6.0, col)
	_arc_line(c, 3.5, 0.0, TAU * 0.8, 12, Color(1, 1, 1, 0.85), 1.5)


func _sprinkles(at: Vector2, rng: RandomNumberGenerator) -> void:
	for k in 5:
		var p := at + Vector2(rng.randf_range(-9, 9), -rng.randf_range(0, 3))
		var a := rng.randf() * PI
		var d := Vector2(cos(a), sin(a)) * 2.5
		_seg(p - d, p + d, [Color("ff5f8f"), Color("5fc8ff"), Color("ffd84f"), Color("7fe07a"), Color.WHITE][k], 2.0)


func _glow_dot(at: Vector2, rng: RandomNumberGenerator) -> void:
	var c := at + Vector2(0, -rng.randf_range(4, 14))
	_disc(c, 5.0, Color(1, 0.95, 0.7, 0.18))
	_disc(c, 1.8, Color(1, 0.98, 0.85, 0.9))


func _star_flower(at: Vector2, rng: RandomNumberGenerator) -> void:
	var h := rng.randf_range(8, 13)
	var c := at + Vector2(0, -h)
	_seg(at, c, Color("9fd8a0"), 1.5)
	var pts := PackedVector2Array()
	for k in 10:
		var a := -PI / 2 + TAU * k / 10.0
		pts.append(c + Vector2(cos(a), sin(a)) * (6.5 if k % 2 == 0 else 3.0))
	_poly(pts, [Color("ffd23f"), Color("ff8fc8"), Color("6cc8ff")][rng.randi() % 3])
	_disc(c, 1.2, Color.WHITE)


func _puff(at: Vector2, rng: RandomNumberGenerator) -> void:
	var w := rng.randf_range(7, 12)
	for k in 3:
		var o := Vector2((k - 1) * w * 0.7, -w * (0.35 if k == 1 else 0.15))
		_disc(at + o + Vector2(0, 2.0), w * (0.75 if k == 1 else 0.55), Color("a99ee0"))
		_disc(at + o, w * (0.75 if k == 1 else 0.55), Color("fbf9ff"))
