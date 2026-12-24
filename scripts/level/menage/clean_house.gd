extends Node2D
## Flat world (world 13): keeps count of the grime (grime.gd) of each room.
## The cleaner a room, the brighter its painted wall (room_wall.gdshader);
## when almost all is wiped the rest goes by itself, the whole room shines
## and a hidden big star flies to her. A little wordless gauge (goo -> star)
## shows how far she is. Child of the level.

const Bubble := preload("res://scripts/level/menage/bubble.gd")
const Meter := preload("res://scripts/level/menage/clean_meter.gd")

signal room_done(index: int)

## The room is done from this share of clean cells: no hunt for the last one.
const ENOUGH := 0.8
## The notes of a cleaning streak (semitones, major pentatonic).
const NOTES: Array[int] = [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24]
const STREAK_TIME := 1.4
const STAR_SPEED := 900.0

## Rooms of the background: "<name>Wall" and "<name>Near" under Background.
const ROOMS: Array[String] = ["salon", "cuisine", "bain", "chambre"]

## World x of the walls between the rooms (the level's Doors).
var edges: PackedFloat32Array:
	get:
		if _edges.is_empty() and get_parent() != null:
			for d in get_parent().get_node(^"Doors").get_children():
				_edges.append((d as Node2D).position.x)
		return _edges
var rooms: PackedStringArray = PackedStringArray(ROOMS)
var _edges := PackedFloat32Array()

var total: Array[int] = []
var clean: Array[int] = []
var done: Array[bool] = []
var meter: Meter
var _shown: Array[float] = []
var _shimmer: Array[float] = []
var _materials: Array[Array] = []
var _layers: Array[Array] = []
var _stars: Array[Node2D] = []
var _flying: Array[Node2D] = []
var _streak := 0
var _bright_anyway := false
var _since := 99.0


## Pure: index of the room at `x`.
static func room_at(x: float, walls: PackedFloat32Array) -> int:
	var i := 0
	for e in walls:
		if x >= e:
			i += 1
	return i


## Pure: how bright the room looks for a share of clean cells.
static func brightness(share: float) -> float:
	return clampf(share / ENOUGH, 0.0, 1.0)


func _ready() -> void:
	var level := get_parent()
	for i in rooms.size():
		total.append(0)
		clean.append(0)
		done.append(false)
		_shown.append(0.0)
		_shimmer.append(0.0)
		var layers := []
		var mats := []
		for part in ["Wall", "Near"]:
			var layer := level.get_node_or_null("Background/%s%s" % [rooms[i], part]) as Parallax2D
			if layer == null:
				continue
			layers.append(layer)
			mats.append((layer.get_child(0) as Sprite2D).material)
		_layers.append(layers)
		_materials.append(mats)
		_stars.append(level.get_node_or_null("Pickups/RoomStar%d" % (i + 1)))
		_hide_star(_stars[i])
	for g in get_tree().get_nodes_in_group(&"grime"):
		if not level.is_ancestor_of(g):
			continue
		var r := room_at((g as Node2D).global_position.x, edges)
		total[r] += int(g.call(&"cells"))
		g.connect(&"cleaned", _on_cleaned.bind(r))
	var arena := level.get_node_or_null(^"BossArena")
	if arena != null and arena.has_signal(&"won"):
		arena.connect(&"won", _on_boss_calm)
	meter = Meter.new()
	add_child(meter)
	_paint()


func _hide_star(star: Node2D) -> void:
	if star != null:
		star.visible = false
		star.set_deferred(&"monitoring", false)


## The vacuum dino is a friend now: the last room shines whatever is left.
func _on_boss_calm() -> void:
	var last := rooms.size() - 1
	_bright_anyway = true
	_shimmer[last] = 0.001


func share(i: int) -> float:
	return 1.0 if total[i] == 0 else float(clean[i]) / total[i]


func _on_cleaned(at: Vector2, i: int) -> void:
	clean[i] += 1
	if done[i]:
		return
	_streak = _streak + 1 if _since < STREAK_TIME else 0
	_since = 0.0
	Sfx.play_pitched("scrub", pow(2.0, NOTES[mini(_streak, NOTES.size() - 1)] / 12.0))
	meter.bump(share(i) / ENOUGH)
	if share(i) >= ENOUGH:
		_finish_room(i, at)


func _finish_room(i: int, at: Vector2) -> void:
	done[i] = true
	for g in get_tree().get_nodes_in_group(&"grime"):
		if get_parent().is_ancestor_of(g) and room_at((g as Node2D).global_position.x, edges) == i:
			g.call(&"wipe_all")
	_shimmer[i] = 0.001
	Fx.confetti(at + Vector2(0, -160), 60)
	Fx.shake(4.0, 0.25)
	Sfx.play("cheer")
	Sfx.play("fury_full")
	if _stars[i] != null:
		var star := _stars[i]
		star.global_position = at + Vector2(0, -420)
		star.reset_physics_interpolation()
		star.visible = true
		star.set_deferred(&"monitoring", true)
		_flying.append(star)
	room_done.emit(i)


func _physics_process(delta: float) -> void:
	_since += delta
	var p := get_tree().get_first_node_in_group(&"player") as Node2D
	if p == null:
		return
	for star in _flying:
		if is_instance_valid(star):
			star.global_position = star.global_position.move_toward(p.global_position, STAR_SPEED * delta)
	_flying = _flying.filter(func(s: Variant) -> bool: return is_instance_valid(s))


func _process(delta: float) -> void:
	var changed := false
	for i in rooms.size():
		var goal := 1.0 if done[i] or (_bright_anyway and i == rooms.size() - 1) else brightness(share(i))
		if not is_equal_approx(_shown[i], goal):
			_shown[i] = move_toward(_shown[i], goal, delta * 0.8)
			changed = true
		if _shimmer[i] > 0.0 and _shimmer[i] < 1.0:
			_shimmer[i] = minf(1.0, _shimmer[i] + delta / 1.6)
			changed = true
	if changed:
		_paint()
	# Only the rooms on screen are drawn.
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	for i in rooms.size():
		var from: float = -1e9 if i == 0 else edges[i - 1]
		var to: float = 1e9 if i >= edges.size() else edges[i]
		for layer: CanvasItem in _layers[i]:
			layer.visible = view.end.x >= from and view.position.x <= to


func _paint() -> void:
	for i in rooms.size():
		for m: ShaderMaterial in _materials[i]:
			m.set_shader_parameter(&"clean", _shown[i])
			m.set_shader_parameter(&"shimmer", _shimmer[i])
